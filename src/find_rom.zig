//! Finding the ROM when it isn't called zelda3.sfc: looks at what's in a
//! folder and asks each likely file what it is, the way a dropped one is
//! asked. For desktops where dragging a file onto the window does nothing.

const std = @import("std");
const builtin = @import("builtin");
const c = @import("sdl.zig").c;
const rom_mod = @import("rom.zig");

/// The size of a ROM the assets can be built from, and what a copier's header
/// adds to it. Anything else isn't worth reading.
const kRomSize = 0x100000;
const kHeaderSize = 0x200;

/// The most files one look will read, so that a folder holding somebody's
/// whole collection doesn't hold the menu up.
const kMaxRead = 64;

/// True for a path ending in a SNES ROM extension, whatever it is called.
/// .smc is accepted alongside .sfc because it is the same image with a copier
/// header, which the loader strips; the hash check is the real gate.
pub fn looksLikeRom(path: []const u8) bool {
    if (path.len < 4) return false;
    const ext = path[path.len - 4 ..];
    return std.ascii.eqlIgnoreCase(ext, ".sfc") or std.ascii.eqlIgnoreCase(ext, ".smc");
}

const Look = struct {
    alloc: std.mem.Allocator,
    buf: []u8,
    reads_left: *usize,
    found: ?[:0]const u8 = null,
};

fn entryCallback(userdata: ?*anyopaque, dirname: [*c]const u8, fname: [*c]const u8) callconv(.c) c.SDL_EnumerationResult {
    const look: *Look = @ptrCast(@alignCast(userdata.?));
    const name = std.mem.span(fname);
    if (!looksLikeRom(name)) return c.SDL_ENUM_CONTINUE;
    // SDL's dirname comes with its separator on the end.
    const path = std.fmt.bufPrintSentinel(look.buf, "{s}{s}", .{ std.mem.span(dirname), name }, 0) catch return c.SDL_ENUM_CONTINUE;

    var info: c.SDL_PathInfo = undefined;
    if (!c.SDL_GetPathInfo(path.ptr, &info) or info.type != c.SDL_PATHTYPE_FILE) return c.SDL_ENUM_CONTINUE;
    if (info.size != kRomSize and info.size != kRomSize + kHeaderSize) return c.SDL_ENUM_CONTINUE;

    if (look.reads_left.* == 0) return c.SDL_ENUM_SUCCESS;
    look.reads_left.* -= 1;
    var rom = rom_mod.Rom.load(look.alloc, path.ptr) catch return c.SDL_ENUM_CONTINUE;
    defer rom.deinit();
    if (!rom.buildsAssets()) return c.SDL_ENUM_CONTINUE;
    look.found = path;
    return c.SDL_ENUM_SUCCESS;
}

/// The first ROM in any of `dirs` that the assets can be built from, by what
/// it is rather than what it's called. Folders inside them aren't looked in.
/// The path is in `buf`, which is scribbled on either way.
pub fn search(alloc: std.mem.Allocator, dirs: []const []const u8, buf: []u8) ?[:0]const u8 {
    var reads_left: usize = kMaxRead;
    for (dirs) |dir| {
        if (dir.len == 0) continue;
        const dir_z = alloc.dupeSentinel(u8, dir, 0) catch return null;
        defer alloc.free(dir_z);
        var look = Look{ .alloc = alloc, .buf = buf, .reads_left = &reads_left };
        _ = c.SDL_EnumerateDirectory(dir_z.ptr, entryCallback, &look);
        if (look.found) |path| return path;
    }
    return null;
}

/// The folder the AppImage itself is in, or "" when not running from one. The
/// program inside it runs from a mount somewhere under /tmp, which is no place
/// to look for anything.
pub fn appImageFolder() []const u8 {
    if (builtin.os.tag != .linux) return "";
    const image = c.SDL_getenv("APPIMAGE") orelse return "";
    return std.fs.path.dirname(std.mem.span(image)) orelse "";
}

// ------------------------------------------------------------------- tests

const testing = std.testing;

test "a dropped file is judged by its extension, not its name" {
    // The name carries no meaning - people rename their dumps - so anything
    // ending in a SNES ROM extension is worth hashing, and nothing else is.
    for ([_][]const u8{
        "zelda3.sfc", "Zelda3.SFC",        "/tmp/some rom.sfc",
        "alttp.smc",  "/a/b/HEADERED.SmC", "x.sfc",
    }) |path| try testing.expect(looksLikeRom(path));

    for ([_][]const u8{
        "zelda3.dat", "rom.zip", "sfc", ".sfc2", "", "a.sf", "zelda3.sfc.txt",
    }) |path| try testing.expect(!looksLikeRom(path));
}

test "a ROM is found by what it is, and a file only named like one isn't" {
    const fileio = @import("fileio.zig");
    const alloc = testing.allocator;
    var dir_buf: [128]u8 = undefined;
    const pid: u64 = if (builtin.os.tag == .windows) std.os.windows.GetCurrentProcessId() else @intCast(std.c.getpid());
    const dir = try std.fmt.bufPrintSentinel(&dir_buf, "zig-cache-find-rom-{d}", .{pid}, 0);
    try fileio.makeDir(dir.ptr);
    defer fileio.removeDir(dir.ptr);

    // The right size and the right name, but nobody's ROM.
    const fake = try alloc.alloc(u8, kRomSize);
    defer alloc.free(fake);
    @memset(fake, 0x5a);
    var fake_buf: [256]u8 = undefined;
    const fake_path = try std.fmt.bufPrintSentinel(&fake_buf, "{s}/zelda3.sfc", .{dir}, 0);
    try fileio.writeWholeFile(fake_path.ptr, fake);
    defer _ = c.SDL_RemovePath(fake_path.ptr);

    var buf: [4096]u8 = undefined;
    const dirs = [_][]const u8{ "", "no such folder", dir };
    try testing.expect(search(alloc, &dirs, &buf) == null);

    // The real one, when there's one here to borrow, with a name that says
    // nothing and a copier's header on the front.
    const rom = fileio.readWholeFile(alloc, "zelda3.sfc") catch return;
    defer alloc.free(rom);
    if (rom.len != kRomSize) return;
    const headered = try std.mem.concat(alloc, u8, &.{ fake[0..kHeaderSize], rom });
    defer alloc.free(headered);
    var real_buf: [256]u8 = undefined;
    const real_path = try std.fmt.bufPrintSentinel(&real_buf, "{s}/My Game (1).SMC", .{dir}, 0);
    try fileio.writeWholeFile(real_path.ptr, headered);
    defer _ = c.SDL_RemovePath(real_path.ptr);
    const found = search(alloc, &dirs, &buf) orelse return error.NotFound;
    try testing.expect(std.mem.endsWith(u8, found, "My Game (1).SMC"));
}
