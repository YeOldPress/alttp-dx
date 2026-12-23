//! The randomizer's saves: a folder under saves/rando/ for each seed being
//! played, named for the seed and its settings (`324618840-beginner`, and
//! `-2` on the end for a second game of the same), holding the seed's file
//! in slot 1 of a battery save of its own, that save's backup, and the
//! seed's quick saves. The start menu's Continue lists them, newest first.
//!
//! Everything about a seed comes from its file: the seed and settings from
//! the randomizer's bytes in it (save.zig), the progress from the game's
//! own. The folder's name is only for telling them apart on disk.
const std = @import("std");
const save = @import("save.zig");
const options = @import("options.zig");
const fileio = @import("../fileio.zig");
const player_name = @import("../player_name.zig");

pub const Settings = save.Settings;
pub const kFileLen = 0x500;
const kSramLen = save.kSramLen;

fn io() std.Io {
    return std.Io.Threaded.global_single_threaded.io();
}

// ------------------------------------------------------------ the file

fn word(block: []const u8, at: usize) u16 {
    return std.mem.readInt(u16, block[at..][0..2], .little);
}

/// Whether a save block's words add up as the file select wants them to.
pub fn checksumOk(block: *const [kFileLen]u8) bool {
    var sum: u16 = 0;
    for (0..0x280) |i| sum +%= word(block, i * 2);
    return sum == 0x5a5a;
}

/// Sets a block's last word so they add up again.
pub fn fixChecksum(block: *[kFileLen]u8) void {
    var sum: u16 = 0;
    for (0..0x27f) |i| sum +%= word(block, i * 2);
    std.mem.writeInt(u16, block[0x4fe..][0..2], 0x5a5a -% sum, .little);
}

/// A file that's been made, whole.
fn isFile(block: *const [kFileLen]u8) bool {
    return checksumOk(block) and word(block, 0x3e5) == 0x55aa;
}

/// Slot `k`'s file in a battery save: the file, or its copy when the
/// file's checksum is off, as the file select does.
fn slotFile(sram: *const [kSramLen]u8, k: usize) ?*const [kFileLen]u8 {
    for ([_]usize{ k * kFileLen, k * kFileLen + save.kMirror }) |o| {
        const b = sram[o..][0..kFileLen];
        if (isFile(b)) return b;
    }
    return null;
}

/// The first file in a battery save.
pub fn fileIn(sram: *const [kSramLen]u8) ?*const [kFileLen]u8 {
    for (0..3) |k| if (slotFile(sram, k)) |f| return f;
    return null;
}

/// The name a file was given, in letters: the game keeps it as six of the
/// naming screen's tile numbers.
pub fn fileName(block: *const [kFileLen]u8, buf: *[6]u8) []const u8 {
    var letters: [player_name.kLetters]player_name.Letter = undefined;
    const name = player_name.read(block, &letters);
    // The menu's font has no kana.
    if (player_name.hasKana(name)) return player_name.romaji(name, buf);
    var n: usize = 0;
    for (0..6) |i| {
        buf[n] = nameChar(word(block, 0x3d9 + i * 2)) orelse continue;
        n += 1;
    }
    return std.mem.trim(u8, buf[0..n], " ");
}

fn nameChar(t: u16) ?u8 {
    return switch (t) {
        0x00...0x0f => @intCast('A' + t),
        0x20...0x29 => @intCast('Q' + t - 0x20),
        0x2a...0x2f => @intCast('a' + t - 0x2a),
        0x40...0x4f => @intCast('g' + t - 0x40),
        0x60...0x63 => @intCast('w' + t - 0x60),
        0x64...0x6d => @intCast('0' + t - 0x64),
        0x6e => '!',
        0x6f => '?',
        0xc0 => 'i',
        0xa9 => ' ',
        else => null,
    };
}

// ------------------------------------------------------------ the list

/// A seed being played, as Continue shows it.
pub const Entry = struct {
    folder_buf: [64]u8 = undefined,
    folder_len: usize = 0,
    block: [kFileLen]u8 = undefined,
    seed: u64 = 0,
    /// Null when this version can't read them.
    settings: ?Settings = null,
    version: u8 = save.kVersion,
    /// A race seed's spoilers (rando/race.zig); null for one played in the
    /// open.
    race: ?save.Spoilers = null,
    /// Whether it's been played: false for a race kept on Continue
    /// (race.dxrace in its folder) with no file yet, whose block is zeroes.
    started: bool = true,
    /// When its save was last written, in nanoseconds since 1970.
    played: i96 = 0,

    /// Its folder's name, under saves/rando.
    pub fn folder(self: *const Entry) []const u8 {
        return self.folder_buf[0..self.folder_len];
    }

    pub fn name(self: *const Entry, buf: *[6]u8) []const u8 {
        if (!self.started) return "";
        return fileName(&self.block, buf);
    }

    pub fn hearts(self: *const Entry) u8 {
        return self.block[0x36c] / 8;
    }

    pub fn pendants(self: *const Entry) u8 {
        return @popCount(self.block[0x374] & 7);
    }

    pub fn crystals(self: *const Entry) u8 {
        return @popCount(self.block[0x37a] & 0x7f);
    }

    pub fn rupees(self: *const Entry) u16 {
        return word(&self.block, 0x360);
    }

    /// Its name in a list: its seed, or for a race, that it's one (a race's
    /// seed is never shown).
    pub fn title(self: *const Entry, buf: []u8) []const u8 {
        if (self.race != null) return "Race Seed";
        return std.fmt.bufPrint(buf, "Seed {d}", .{self.seed}) catch "Seed";
    }

    /// Whether its spoiler log can be had: always, but for a race's that
    /// keeps it hidden.
    pub fn spoilerShared(self: *const Entry) bool {
        const r = self.race orelse return true;
        return r == .on;
    }

    /// Whether its settings can be shown: always, but for a mystery race.
    pub fn settingsShown(self: *const Entry) bool {
        return self.race != .mystery;
    }

    /// The Triforce pieces found, for the hunts.
    pub fn pieces(self: *const Entry) u16 {
        return word(&self.block, 0x418);
    }

    /// Whether Ganon's been beaten: the game writes the deaths it took
    /// into the file at the end, where they show on the file select.
    pub fn beaten(self: *const Entry) bool {
        return self.started and word(&self.block, 0x405) != 0xffff;
    }

    /// The preset it's made with, Custom, or Legacy for a file from before
    /// the settings.
    pub fn presetName(self: *const Entry) []const u8 {
        if (self.race == .mystery) return "Mystery";
        const st = self.settings orelse return "Unknown";
        if (st.legacy_v1) return "Legacy";
        return options.presetShortName(st);
    }
};

/// The seeds being played, newest first, in `out`. How many there are.
pub fn list(out: []Entry) usize {
    var dir = std.Io.Dir.cwd().openDir(io(), save.kDir, .{ .iterate = true }) catch return 0;
    defer dir.close(io());
    var it = dir.iterate();
    var n: usize = 0;
    while (it.next(io()) catch null) |e| {
        if (e.kind != .directory or n == out.len) continue;
        if (load(e.name, &out[n])) n += 1;
    }
    std.mem.sort(Entry, out[0..n], {}, struct {
        fn newer(_: void, a: Entry, b: Entry) bool {
            return a.played > b.played;
        }
    }.newer);
    return n;
}

/// A race kept on Continue: its race file, copied into its folder.
pub const kRaceFile = "race.dxrace";

/// Seed folder `folder`'s entry, when it holds a randomized file, or a race
/// kept for later.
fn load(folder: []const u8, out: *Entry) bool {
    if (folder.len > out.folder_buf.len) return false;
    var pbuf: [160]u8 = undefined;
    const path = std.fmt.bufPrintSentinel(&pbuf, "{s}/{s}/sram.dat", .{ save.kDir, folder }, 0) catch return false;
    var sram: [kSramLen]u8 = undefined;
    const f = (if (readSram(path, &sram)) fileIn(&sram) else null) orelse return loadRace(folder, out);
    const info = save.read(f) orelse return false;
    out.* = .{ .block = f.*, .seed = info.seed, .settings = info.settings, .version = info.version, .race = info.race };
    @memcpy(out.folder_buf[0..folder.len], folder);
    out.folder_len = folder.len;
    const st = std.Io.Dir.cwd().statFile(io(), path, .{}) catch return true;
    out.played = st.mtime.nanoseconds;
    return true;
}

fn readSram(path: [*:0]const u8, out: *[kSramLen]u8) bool {
    const f = fileio.fopen(path, "rb") orelse return false;
    defer _ = fileio.fclose(f);
    return fileio.fread(out, 1, kSramLen, f) == kSramLen;
}

fn writeSram(path: [*:0]const u8, data: *const [kSramLen]u8) bool {
    fileio.writeWholeFile(path, data) catch return false;
    return true;
}

/// Seed folder `folder`'s race kept for later, not yet played.
fn loadRace(folder: []const u8, out: *Entry) bool {
    var pbuf: [160]u8 = undefined;
    const path = std.fmt.bufPrintSentinel(&pbuf, "{s}/{s}/" ++ kRaceFile, .{ save.kDir, folder }, 0) catch return false;
    const bytes = fileio.readWholeFile(std.heap.c_allocator, path) catch return false;
    defer std.heap.c_allocator.free(bytes);
    const race = @import("race.zig");
    out.* = .{ .block = @splat(0), .seed = 0, .started = false };
    if (race.decodeUnchecked(bytes)) |r| {
        out.seed = r.seed;
        out.settings = r.settings;
        out.race = r.spoilers;
    } else |err| switch (err) {
        // Kept by another version: listed, so it can be deleted, but not
        // playable here.
        error.OtherVersion, error.NewerFormat => out.race = .off,
        else => return false,
    }
    @memcpy(out.folder_buf[0..folder.len], folder);
    out.folder_len = folder.len;
    const st = std.Io.Dir.cwd().statFile(io(), path, .{}) catch return true;
    out.played = st.mtime.nanoseconds;
    return true;
}

/// Keeps race `r` on Continue, in its folder `dir` (from raceRun), to be
/// played later.
pub fn keepRace(dir: []const u8, r: @import("race.zig").Race) !void {
    var pbuf: [192]u8 = undefined;
    try @import("race.zig").writeAt(try std.fmt.bufPrintSentinel(&pbuf, "{s}/" ++ kRaceFile, .{dir}, 0), r, null);
}

/// Whether race folder `dir` keeps its race for later already.
pub fn raceKept(dir: []const u8) bool {
    var pbuf: [192]u8 = undefined;
    return fileio.exists(std.fmt.bufPrintSentinel(&pbuf, "{s}/" ++ kRaceFile, .{dir}, 0) catch return false);
}

/// The folder name's settings part: the preset's name, `custom-` and six
/// digits that tell one set of choices from another, or v1 for a file from
/// before the settings.
fn tag(buf: []u8, settings: ?Settings) []const u8 {
    const st = settings orelse return "unknown";
    if (st.legacy_v1) return "v1";
    return options.fileTag(buf, st) catch "custom";
}

/// A folder for a new game of seed `s`, made with `settings`: the first of
/// `<seed>-<tag>`, `<seed>-<tag>-2`, ... that holds no file yet, made if it
/// isn't there. Its path (saves/rando/...) goes in `buf`.
pub fn newRun(buf: []u8, s: u64, settings: ?Settings) ![]const u8 {
    var tbuf: [32]u8 = undefined;
    const t = tag(&tbuf, settings);
    var i: usize = 1;
    while (i < 1000) : (i += 1) {
        const path = if (i == 1)
            try std.fmt.bufPrint(buf, "{s}/{d}-{s}", .{ save.kDir, s, t })
        else
            try std.fmt.bufPrint(buf, "{s}/{d}-{s}-{d}", .{ save.kDir, s, t, i });
        var pbuf: [192]u8 = undefined;
        const sram_path = try std.fmt.bufPrintSentinel(&pbuf, "{s}/sram.dat", .{path}, 0);
        var sram: [kSramLen]u8 = undefined;
        if (readSram(sram_path, &sram) and fileIn(&sram) != null) continue;
        try std.Io.Dir.cwd().createDirPath(io(), path);
        return path;
    }
    return error.TooMany;
}

/// The folder for race `code` (rando/race.zig): `race-<code>`, named for
/// its code rather than its seed, which stays hidden. Opening the same race
/// again comes back to it. Its path (saves/rando/...) goes in `buf`, made
/// when `create` is set and it isn't there, and whether it holds a file
/// already.
pub fn raceRun(buf: []u8, code: [5]u8, create: bool) !struct { dir: []const u8, has_file: bool } {
    var tag_buf: [80]u8 = undefined;
    const path = try std.fmt.bufPrint(buf, "{s}/race-{s}", .{ save.kDir, @import("race.zig").codeTag(&tag_buf, code) });
    var pbuf: [192]u8 = undefined;
    const sram_path = try std.fmt.bufPrintSentinel(&pbuf, "{s}/sram.dat", .{path}, 0);
    var sram: [kSramLen]u8 = undefined;
    const has_file = readSram(sram_path, &sram) and fileIn(&sram) != null;
    if (create) try std.Io.Dir.cwd().createDirPath(io(), path);
    return .{ .dir = path, .has_file = has_file };
}

/// Seed folder `folder`'s path, saves/rando/..., in `buf`.
pub fn pathOf(buf: []u8, folder: []const u8) []const u8 {
    return std.fmt.bufPrint(buf, "{s}/{s}", .{ save.kDir, folder }) catch save.kDir;
}

/// Deletes seed folder `folder`, file, backup, quick saves and all.
pub fn remove(folder: []const u8) !void {
    // Never anything but one folder inside saves/rando.
    if (folder.len == 0 or std.mem.indexOfAny(u8, folder, "/\\") != null or std.mem.eql(u8, folder, "..") or std.mem.eql(u8, folder, ".")) return error.BadName;
    var buf: [160]u8 = undefined;
    try std.Io.Dir.cwd().deleteTree(io(), pathOf(&buf, folder));
}

// ------------------------------------------------- from older versions

/// Where the ordinary save is kept as it was before its randomized files
/// were taken out of it.
pub const kSplitBackup = "saves/sram.before-rando-split.dat";
/// The randomizer's own three-file save, from before seeds had folders,
/// and where it's kept once they've been moved out of it.
const kOldRandoSram = save.kDir ++ "/sram.dat";
pub const kOldRandoBackup = save.kDir ++ "/sram.before-seed-folders.dat";

/// Gives randomized files from before seeds had folders one each: those in
/// the randomizer's old three-file save, which is kept as it was in
/// kOldRandoBackup, and any still in the ordinary save, which loses them
/// (kept whole first in kSplitBackup). How many moved.
pub fn migrate() usize {
    var moved: usize = 0;
    var sram: [kSramLen]u8 = undefined;
    if (readSram(kOldRandoSram, &sram)) {
        var all = true;
        for (0..3) |k| {
            const f = slotFile(&sram, k) orelse continue;
            if (save.read(f) == null) continue;
            if (place(f, kOldRandoSram)) moved += 1 else all = false;
        }
        if (all) _ = fileio.rename(kOldRandoSram, kOldRandoBackup);
    }
    if (readSram(save.kSram, &sram)) {
        const before = sram;
        var any = false;
        for (0..3) |k| {
            const f = slotFile(&sram, k) orelse continue;
            if (save.read(f) == null) continue;
            if (!place(f, save.kSram)) continue;
            for ([_]usize{ k * kFileLen, k * kFileLen + save.kMirror }) |o| @memset(sram[o..][0..kFileLen], 0);
            moved += 1;
            any = true;
        }
        if (any) {
            if (!fileio.exists(kSplitBackup)) _ = writeSram(kSplitBackup, &before);
            _ = writeSram(save.kSram, &sram);
        }
    }
    return moved;
}

/// Puts randomized file `f`, from the save at `from`, in a seed folder of
/// its own, slot 1, saved when that save last was, so Continue's "3 days
/// ago" stays true.
fn place(f: *const [kFileLen]u8, from: []const u8) bool {
    const info = save.read(f) orelse return false;
    var dbuf: [128]u8 = undefined;
    const dir = newRun(&dbuf, info.seed, info.settings) catch return false;
    var sram: [kSramLen]u8 = @splat(0);
    @memcpy(sram[0..kFileLen], f);
    @memcpy(sram[save.kMirror..][0..kFileLen], f);
    var pbuf: [160]u8 = undefined;
    const path = std.fmt.bufPrintSentinel(&pbuf, "{s}/sram.dat", .{dir}, 0) catch return false;
    if (!writeSram(path, &sram)) return false;
    const cwd = std.Io.Dir.cwd();
    if (cwd.statFile(io(), from, .{})) |st| {
        cwd.setTimestamps(io(), path, .{ .modify_timestamp = .{ .new = st.mtime } }) catch {};
    } else |_| {}
    return true;
}

// --------------------------------------------------------------- words

/// How long ago `then` was, from `at` (both nanoseconds since 1970), in
/// words: "just now", "5 minutes ago", "yesterday", "3 weeks ago". `at` is now.
pub fn ago(buf: []u8, then: i96, at: i96) []const u8 {
    if (then == 0) return "";
    const s: i64 = @intCast(@divTrunc(@max(at - then, 0), std.time.ns_per_s));
    const units = [_]struct { secs: i64, one: []const u8, many: []const u8 }{
        .{ .secs = 365 * 86400, .one = "a year ago", .many = "years" },
        .{ .secs = 30 * 86400, .one = "a month ago", .many = "months" },
        .{ .secs = 7 * 86400, .one = "a week ago", .many = "weeks" },
        .{ .secs = 86400, .one = "yesterday", .many = "days" },
        .{ .secs = 3600, .one = "an hour ago", .many = "hours" },
        .{ .secs = 60, .one = "a minute ago", .many = "minutes" },
    };
    for (units) |u| {
        const n = @divTrunc(s, u.secs);
        if (n == 0) continue;
        if (n == 1) return u.one;
        return std.fmt.bufPrint(buf, "{d} {s} ago", .{ n, u.many }) catch "";
    }
    return "just now";
}

/// The time now, in nanoseconds since 1970.
pub fn now() i96 {
    return std.Io.Clock.real.now(io()).nanoseconds;
}

// --------------------------------------------------------------- tests

const testing = std.testing;

/// A made file of seed `s`, named LINK.
fn testFile(s: u64, settings: Settings) [kFileLen]u8 {
    var b: [kFileLen]u8 = @splat(0);
    std.mem.writeInt(u16, b[0x3e5..][0..2], 0x55aa, .little);
    std.mem.writeInt(u16, b[0x405..][0..2], 0xffff, .little);
    for ([_]u16{ 0x0b, 0x42, 0x47, 0x44, 0xa9, 0xa9 }, 0..) |t, i| std.mem.writeInt(u16, b[0x3d9 + i * 2 ..][0..2], t, .little);
    b[0x36c] = 5 * 8;
    b[0x374] = 0b101;
    b[0x37a] = 0b0100_0011;
    save.write(&b, s, settings);
    fixChecksum(&b);
    return b;
}

test "a file's name reads in letters, and its progress from its bytes" {
    var e = Entry{ .block = testFile(9, .{}) };
    var nb: [6]u8 = undefined;
    try testing.expectEqualStrings("Link", e.name(&nb));
    try testing.expectEqual(@as(u8, 5), e.hearts());
    try testing.expectEqual(@as(u8, 2), e.pendants());
    try testing.expectEqual(@as(u8, 3), e.crystals());
    try testing.expect(!e.beaten());
    e.settings = options.Preset.beginner.config();
    try testing.expectEqualStrings("Beginner", e.presetName());
    var upper: [kFileLen]u8 = e.block;
    for ([_]u16{ 0x06, 0x20, 0x0f, 0x29, 0x64, 0x6d }, 0..) |t, i| std.mem.writeInt(u16, upper[0x3d9 + i * 2 ..][0..2], t, .little);
    try testing.expectEqualStrings("GQPZ09", fileName(&upper, &nb));
    // リンク, from the Japanese naming screen.
    for ([_]player_name.Letter{ .{ .kana = 137 }, .{ .kana = 95 }, .{ .kana = 90 } }, 0..) |l, i| std.mem.writeInt(u16, upper[0x3d9 + i * 2 ..][0..2], l.word(), .little);
    for (3..6) |i| std.mem.writeInt(u16, upper[0x3d9 + i * 2 ..][0..2], 0xa9, .little);
    try testing.expectEqualStrings("Rinku", fileName(&upper, &nb));
}

test "a file whose checksum is off is read from its copy" {
    var sram: [kSramLen]u8 = @splat(0);
    const f = testFile(4, .{});
    @memcpy(sram[kFileLen..][0..kFileLen], &f);
    @memcpy(sram[kFileLen + save.kMirror ..][0..kFileLen], &f);
    sram[kFileLen + 0x100] ^= 1;
    try testing.expectEqual(@as(u64, 4), save.read(fileIn(&sram).?).?.seed);
    try testing.expect(fileIn(&sram).? == sram[kFileLen + save.kMirror ..][0..kFileLen]);
}

test "how long ago, in words" {
    var buf: [32]u8 = undefined;
    const s = std.time.ns_per_s;
    const t: i96 = 1_700_000_000 * @as(i96, s);
    try testing.expectEqualStrings("just now", ago(&buf, t, t + 30 * s));
    try testing.expectEqualStrings("5 minutes ago", ago(&buf, t, t + 300 * s));
    try testing.expectEqualStrings("yesterday", ago(&buf, t, t + 30 * 3600 * s));
    try testing.expectEqualStrings("3 weeks ago", ago(&buf, t, t + 22 * 86400 * s));
}

test "old saves move into seed folders, once, and new games get folders of their own" {
    var cwd_buf: [1024]u8 = undefined;
    const home = try fileio.workingDirectory(&cwd_buf);
    const root = ".zig-cache/seed-saves-test";
    std.Io.Dir.cwd().deleteTree(io(), root) catch {};
    try std.Io.Dir.cwd().createDirPath(io(), root ++ "/saves/rando");
    try fileio.setWorkingDirectory(root);
    defer {
        fileio.setWorkingDirectory(home) catch {};
        std.Io.Dir.cwd().deleteTree(io(), root) catch {};
    }

    // The ordinary save: file 1 ordinary, file 3 a randomized one.
    var normal: [kSramLen]u8 = @splat(0);
    var plain = testFile(1, .{});
    @memset(plain[0x4f1..0x4f3], 0);
    fixChecksum(&plain);
    @memcpy(normal[0..kFileLen], &plain);
    @memcpy(normal[0xa00..][0..kFileLen], &testFile(77, .{}));
    try fileio.writeWholeFile(save.kSram, &normal);
    // The old three-file randomizer save: two games of seed 5, Beginner.
    var old: [kSramLen]u8 = @splat(0);
    const beginner = options.Preset.beginner.config();
    @memcpy(old[kFileLen..][0..kFileLen], &testFile(5, beginner));
    @memcpy(old[0xa00..][0..kFileLen], &testFile(5, beginner));
    try fileio.writeWholeFile(kOldRandoSram, &old);

    try testing.expectEqual(@as(usize, 3), migrate());
    try testing.expect(fileio.exists(kOldRandoBackup));
    try testing.expect(!fileio.exists(kOldRandoSram));
    try testing.expect(fileio.exists(kSplitBackup));
    var left: [kSramLen]u8 = undefined;
    try testing.expect(readSram(save.kSram, &left));
    try testing.expectEqualSlices(u8, &plain, left[0..kFileLen]);
    try testing.expect(std.mem.allEqual(u8, left[0xa00..][0..kFileLen], 0));

    var entries: [8]Entry = undefined;
    const n = list(&entries);
    try testing.expectEqual(@as(usize, 3), n);
    var folders: [3][]const u8 = undefined;
    for (entries[0..n], 0..) |*e, i| folders[i] = e.folder();
    std.mem.sort([]const u8, &folders, {}, struct {
        fn lt(_: void, a: []const u8, b: []const u8) bool {
            return std.mem.lessThan(u8, a, b);
        }
    }.lt);
    try testing.expectEqualStrings("5-beginner", folders[0]);
    try testing.expectEqualStrings("5-beginner-2", folders[1]);
    try testing.expectEqualStrings("77-default", folders[2]);

    // Again: nothing left to move.
    try testing.expectEqual(@as(usize, 0), migrate());

    // A new game of seed 5 gets the next folder; one never saved in is
    // used again rather than leaving empty ones about.
    var buf: [128]u8 = undefined;
    try testing.expectEqualStrings("saves/rando/5-beginner-3", try newRun(&buf, 5, beginner));
    try testing.expectEqualStrings("saves/rando/5-beginner-3", try newRun(&buf, 5, beginner));

    try remove("5-beginner-2");
    try testing.expectEqual(@as(usize, 2), list(&entries));
    try testing.expectError(error.BadName, remove("../x"));
}

test "a race kept for later is on Continue, not started, and its seed stays hidden" {
    var cwd_buf: [1024]u8 = undefined;
    const home = try fileio.workingDirectory(&cwd_buf);
    const root = ".zig-cache/race-saves-test";
    std.Io.Dir.cwd().deleteTree(io(), root) catch {};
    try std.Io.Dir.cwd().createDirPath(io(), root ++ "/saves/rando");
    try fileio.setWorkingDirectory(root);
    defer {
        fileio.setWorkingDirectory(home) catch {};
        std.Io.Dir.cwd().deleteTree(io(), root) catch {};
    }
    const race = @import("race.zig");
    const r = race.make(.{}, .mystery).?;
    var buf: [128]u8 = undefined;
    // Opening it without keeping it leaves nothing behind.
    const look = try raceRun(&buf, r.code, false);
    try testing.expect(!look.has_file);
    var entries: [4]Entry = undefined;
    try testing.expectEqual(@as(usize, 0), list(&entries));

    const run = try raceRun(&buf, r.code, true);
    try testing.expect(!raceKept(run.dir));
    try keepRace(run.dir, r);
    try testing.expect(raceKept(run.dir));
    try testing.expectEqual(@as(usize, 1), list(&entries));
    const e = &entries[0];
    try testing.expect(!e.started);
    try testing.expect(!e.beaten());
    try testing.expectEqual(@as(?save.Spoilers, .mystery), e.race);
    try testing.expectEqual(r.seed, e.seed);
    try testing.expect(std.meta.eql(r.settings, e.settings.?));
    var tb: [32]u8 = undefined;
    try testing.expectEqualStrings("Race Seed", e.title(&tb));
    try testing.expectEqualStrings("Mystery", e.presetName());
    try testing.expect(!e.spoilerShared() and !e.settingsShown());
    var nb: [6]u8 = undefined;
    try testing.expectEqualStrings("", e.name(&nb));
    var tag_buf: [80]u8 = undefined;
    try testing.expect(std.mem.endsWith(u8, e.folder(), race.codeTag(&tag_buf, r.code)));

    try remove(e.folder());
    try testing.expectEqual(@as(usize, 0), list(&entries));
}
