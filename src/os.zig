//! The few things the game asks of the system that C's stdio can't answer:
//! random numbers, the clock, folders and threads.
//!
//! Everywhere but the Switch that's std's. Zig has no target for the
//! Switch's system, though, so there the game is built as if for none, where
//! std has nothing to say, and platform/switch/system.c answers instead.
const std = @import("std");
const builtin = @import("builtin");

/// The Switch build, which is the only one with no system as far as zig knows.
pub const is_switch = builtin.os.tag == .freestanding;
/// Whether the game can fetch things (updates, the banner) for itself.
pub const has_network = !is_switch;
/// Whether it can run itself again to take the settings' pictures.
pub const has_processes = !is_switch;
/// Whether a file can be dropped on the window, or picked in a dialog.
pub const has_desktop = !is_switch;

const nx = struct {
    extern fn nx_random(buf: [*]u8, len: usize) void;
    extern fn nx_now() i64;
    extern fn nx_log_lock() void;
    extern fn nx_log_unlock() void;
    extern fn nx_log(text: [*]const u8, len: usize) void;
    extern fn nx_thread(run: *const fn (?*anyopaque) callconv(.c) c_int, arg: ?*anyopaque) ?*anyopaque;
    extern fn nx_thread_join(t: *anyopaque) void;
    extern fn nx_thread_detach(t: *anyopaque) void;
};

/// platform/sdl2/files.c.
pub const files = struct {
    pub const Stat = extern struct { size: i64, modified: i64, is_dir: c_int };
    pub extern fn files_stat(path: [*:0]const u8, out: *Stat) c_int;
    pub extern fn files_open_dir(path: [*:0]const u8) ?*anyopaque;
    pub extern fn files_next(d: *anyopaque) ?[*:0]const u8;
    pub extern fn files_close_dir(d: *anyopaque) void;
    pub extern fn files_make_dir(path: [*:0]const u8) c_int;
    pub extern fn files_remove(path: [*:0]const u8) c_int;
};

fn io() std.Io {
    return std.Io.Threaded.global_single_threaded.io();
}

pub fn random(buf: []u8) void {
    if (is_switch) return nx.nx_random(buf.ptr, buf.len);
    io().random(buf);
}

/// The time now, in nanoseconds since 1970.
pub fn now() i96 {
    if (is_switch) return @as(i96, nx.nx_now()) * std.time.ns_per_s;
    return std.Io.Clock.real.now(io()).nanoseconds;
}

/// When the file at `path` was last written, on the same clock, or null if
/// there's no telling.
pub fn modified(path: [:0]const u8) ?i96 {
    if (is_switch) {
        var st: files.Stat = undefined;
        if (files.files_stat(path, &st) != 0) return null;
        return @as(i96, st.modified) * std.time.ns_per_s;
    }
    const st = std.Io.Dir.cwd().statFile(io(), path, .{}) catch return null;
    return st.mtime.nanoseconds;
}

/// Gives `path` the time `from` was last written. Best effort, and nothing
/// on the Switch, which has no way to set one.
pub fn copyModified(from: []const u8, path: []const u8) void {
    if (is_switch) return;
    const cwd = std.Io.Dir.cwd();
    const st = cwd.statFile(io(), from, .{}) catch return;
    cwd.setTimestamps(io(), path, .{ .modify_timestamp = .{ .new = st.mtime } }) catch {};
}

/// Makes a folder, and whatever folders it's in. Fine if it's there already.
pub fn makePath(path: []const u8) !void {
    if (is_switch) {
        var buf: [1024]u8 = undefined;
        const z = std.fmt.bufPrintSentinel(&buf, "{s}", .{path}, 0) catch return error.NameTooLong;
        if (files.files_make_dir(z) != 0) return error.MakeDirFailed;
        return;
    }
    try std.Io.Dir.cwd().createDirPath(io(), path);
}

/// Deletes a folder and everything in it.
pub fn deleteTree(path: []const u8) !void {
    if (is_switch) {
        var buf: [1024]u8 = undefined;
        const z = std.fmt.bufPrintSentinel(&buf, "{s}", .{path}, 0) catch return error.NameTooLong;
        return deleteTreeZ(z);
    }
    try std.Io.Dir.cwd().deleteTree(io(), path);
}

fn deleteTreeZ(path: [:0]const u8) !void {
    var st: files.Stat = undefined;
    if (files.files_stat(path, &st) != 0) return;
    if (st.is_dir != 0) {
        // One at a time, from the top each time: deleting while reading a
        // folder is asking for entries to be skipped.
        while (true) {
            const d = files.files_open_dir(path) orelse return error.AccessDenied;
            var buf: [1024]u8 = undefined;
            const child: ?[:0]const u8 = if (files.files_next(d)) |name|
                std.fmt.bufPrintSentinel(&buf, "{s}/{s}", .{ path, name }, 0) catch {
                    files.files_close_dir(d);
                    return error.NameTooLong;
                }
            else
                null;
            files.files_close_dir(d);
            try deleteTreeZ(child orelse break);
        }
    }
    if (files.files_remove(path) != 0) return error.AccessDenied;
}

/// Where std.debug.print goes on the Switch: a log file beside the game, as
/// there's no terminal. Everything else about it fails, as std.Io.failing's
/// does. That one can't be printed through: its lockStderr is `unreachable`,
/// and in an optimized build whatever printed ran off its own end.
pub const log_io: std.Io = .{ .userdata = null, .vtable = &log.vtable };

const log = struct {
    const vtable: std.Io.VTable = v: {
        var v = std.Io.failing.vtable.*;
        v.swapCancelProtection = swapCancelProtection;
        v.checkCancel = checkCancel;
        v.lockStderr = lockStderr;
        v.tryLockStderr = tryLockStderr;
        v.unlockStderr = unlockStderr;
        break :v v;
    };

    /// Only its interface is ever used, and that ends up in `drain`.
    var writer: std.Io.File.Writer = .{
        .io = std.Io.failing,
        .file = undefined,
        .interface = .{ .vtable = &.{ .drain = drain }, .buffer = &.{} },
    };

    fn put(text: []const u8) void {
        if (is_switch) nx.nx_log(text.ptr, text.len) else if (builtin.is_test) testing.put(text);
    }

    fn drain(w: *std.Io.Writer, data: []const []const u8, splat: usize) std.Io.Writer.Error!usize {
        put(w.buffered());
        w.end = 0;
        var n: usize = 0;
        for (data[0 .. data.len - 1]) |text| {
            put(text);
            n += text.len;
        }
        for (0..splat) |_| put(data[data.len - 1]);
        return n + data[data.len - 1].len * splat;
    }

    fn swapCancelProtection(_: ?*anyopaque, _: std.Io.CancelProtection) std.Io.CancelProtection {
        return .unblocked;
    }

    fn checkCancel(_: ?*anyopaque) std.Io.Cancelable!void {}

    fn lockStderr(_: ?*anyopaque, _: ?std.Io.Terminal.Mode) std.Io.Cancelable!std.Io.LockedStderr {
        if (is_switch) nx.nx_log_lock();
        return .{ .file_writer = &writer, .terminal_mode = .no_color };
    }

    fn tryLockStderr(u: ?*anyopaque, mode: ?std.Io.Terminal.Mode) std.Io.Cancelable!?std.Io.LockedStderr {
        return try @This().lockStderr(u, mode);
    }

    fn unlockStderr(_: ?*anyopaque) void {
        writer.interface.flush() catch {};
        // The buffer was the printer's own.
        writer.interface.end = 0;
        writer.interface.buffer = &.{};
        if (is_switch) nx.nx_log_unlock();
    }

    const testing = struct {
        var got: [512]u8 = undefined;
        var len: usize = 0;

        fn put(text: []const u8) void {
            @memcpy(got[len..][0..text.len], text);
            len += text.len;
        }
    };
};

test "printing reaches the Switch's log, whole and in order" {
    log.testing.len = 0;
    // Longer than the 64 bytes std.debug.print buffers, then a short one.
    const long = "a first line that is a good deal longer than the sixty-four bytes it is buffered in, ";
    inline for (.{ .{ "{s}{d}\n", .{ long, 42 } }, .{ "{s:->6}|\n", .{"ab"} } }) |p| {
        var buffer: [64]u8 = undefined;
        const prev = log_io.swapCancelProtection(.blocked);
        const stderr = try log_io.lockStderr(&buffer, null);
        try stderr.file_writer.interface.print(p[0], p[1]);
        log_io.unlockStderr();
        _ = log_io.swapCancelProtection(prev);
    }
    try std.testing.expectEqualStrings(long ++ "42\n----ab|\n", log.testing.got[0..log.testing.len]);
}

/// The folders in a folder, by name.
pub const Folders = struct {
    d: if (is_switch) *anyopaque else std.Io.Dir,
    it: if (is_switch) []const u8 else std.Io.Dir.Iterator,

    pub fn open(path: [:0]const u8) ?Folders {
        if (is_switch) return .{ .d = files.files_open_dir(path) orelse return null, .it = path };
        const d = std.Io.Dir.cwd().openDir(io(), path, .{ .iterate = true }) catch return null;
        return .{ .d = d, .it = d.iterate() };
    }

    /// The next one's name, good until the one after.
    pub fn next(self: *Folders) ?[]const u8 {
        if (is_switch) {
            while (files.files_next(self.d)) |name| {
                var buf: [1024]u8 = undefined;
                const z = std.fmt.bufPrintSentinel(&buf, "{s}/{s}", .{ self.it, name }, 0) catch continue;
                var st: files.Stat = undefined;
                if (files.files_stat(z, &st) == 0 and st.is_dir != 0) return std.mem.span(name);
            }
            return null;
        }
        while (self.it.next(io()) catch null) |e| {
            if (e.kind == .directory) return e.name;
        }
        return null;
    }

    pub fn close(self: *Folders) void {
        if (is_switch) return files.files_close_dir(self.d);
        self.d.close(io());
    }
};

/// std's threads, or the Switch's with the same few calls.
pub const Thread = if (!is_switch) std.Thread else struct {
    handle: *anyopaque,

    pub const SpawnConfig = struct {};

    pub fn spawn(_: SpawnConfig, comptime f: anytype, args: anytype) !Thread {
        const Args = @TypeOf(args);
        const alloc = std.heap.c_allocator;
        const start = struct {
            fn run(p: ?*anyopaque) callconv(.c) c_int {
                const boxed: *Args = @ptrCast(@alignCast(p));
                const a = boxed.*;
                alloc.destroy(boxed);
                @call(.auto, f, a);
                return 0;
            }
        }.run;
        const boxed = try alloc.create(Args);
        errdefer alloc.destroy(boxed);
        boxed.* = args;
        return .{ .handle = nx.nx_thread(start, @ptrCast(boxed)) orelse return error.SystemResources };
    }

    pub fn join(self: Thread) void {
        nx.nx_thread_join(self.handle);
    }

    pub fn detach(self: Thread) void {
        nx.nx_thread_detach(self.handle);
    }
};
