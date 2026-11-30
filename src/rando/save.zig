//! The seed travels with the save file. A randomized file says so in its own
//! save block, so copying a file copies its seed and erasing it erases the
//! seed, and loading a file is all it takes to switch randomized play on or
//! off (game.zig makes the placement again from the seed).
//!
//! Where it goes: the 13 bytes at 0x4f1 to 0x4fd, just short of the checksum
//! word at 0x4fe, and the settings in 24 bytes from 0x478. The game never
//! touches either: its last save bytes before the checksum are the death
//! counters, which end at 0x406, and it only ever zeroes, copies and
//! checksums the rest of the block whole. The randomizer ROMs
//! (z3randomizer's sram.asm) leave both unused too, so the item tracker,
//! which reads their layout from 0x400 on, never sees them.
//!
//!   0x4f1 'R'
//!   0x4f2 'X'   the marker: this file is randomized
//!   0x4f3       the format version, kVersion
//!   0x4f4       the seed, a u64, little-endian (8 bytes)
//!   0x4fc       version 1's settings, two bytes; zero from version 2 on
//!   0x478       version 2's settings: one byte a choice, in Config's order
//!               (each enum's value, a count, or 0/1), then zeroes to 0x48e
//!   0x48f       a race seed's (rando/race.zig): 0x80 and its Spoilers, or
//!               zero for a seed played in the open
//!
//! The seed is a u64 because that's what the generator takes, so every seed
//! there is fits, and one typed in is the one played. There's room for it.
//! The version says which placement a seed makes: when the fill changes in a
//! way that puts things elsewhere for the same seed, the version goes up and
//! an older file can be told apart instead of quietly getting a different
//! world.
//!
//! Version 1 had only the item placement and accessibility to choose, in
//! two bytes at 0x4fc, and kept pendants and crystals to their own kind with
//! vanilla medallions. Its files still load, as Config.legacy_v1, and make
//! the world they always made.
const std = @import("std");
const game = @import("game.zig");
const new_file = @import("new_file.zig");
const world = @import("world.zig");

pub const kOffset = 0x4f1;
pub const kMagic = [2]u8{ 'R', 'X' };
pub const kVersion: u8 = 2;
const kVersionAt = kOffset + 2;
const kSeedAt = kOffset + 3;
const kV1SettingsAt = kOffset + 11;
/// One past the last byte this uses, which is where the checksum starts.
pub const kEnd = kOffset + 13;
/// Where version 2 keeps the settings, and how much room there is.
pub const kSettingsAt = 0x478;
pub const kSettingsLen = 24;
/// The settings' last byte: whether the file is a race seed's.
const kRaceAt = kSettingsAt + kSettingsLen - 1;

comptime {
    std.debug.assert(kEnd == 0x4fe);
    std.debug.assert(kChoices.len < kSettingsLen);
}

/// A race seed's spoilers, as alttpr.com's race seeds have them: nobody
/// sees them (off), only whoever made the race file does (creator), all
/// the racers do (on), or nobody, and the settings stay hidden too
/// (mystery). A race's seed number is never shown.
pub const Spoilers = enum(u8) { off, creator, on, mystery };

/// What a seed's made with. The choices are Config's fields up to and
/// including `enemy_health`. A choice added later reads as 0 in a save made
/// before it, so each one's first value is the setting being off.
pub const Settings = world.Config;

/// The Config fields the save block keeps, in order.
const kChoices = blk: {
    const fields = @typeInfo(world.Config).@"struct".field_names;
    var n = 0;
    for (fields, 0..) |f, i| {
        if (std.mem.eql(u8, f, "enemy_health")) n = i + 1;
    }
    var names: [n][:0]const u8 = undefined;
    for (fields[0..n], 0..) |f, i| names[i] = f;
    break :blk names;
};

/// The settings as the save block keeps them.
pub fn encode(cfg: Settings) [kSettingsLen]u8 {
    var out: [kSettingsLen]u8 = @splat(0);
    inline for (kChoices, 0..) |name, i| {
        const v = @field(cfg, name);
        out[i] = switch (@typeInfo(@TypeOf(v))) {
            .@"enum" => @intCast(@backingInt(v)),
            .bool => @intFromBool(v),
            .int => v,
            else => @compileError("a setting the save can't keep: " ++ name),
        };
    }
    return out;
}

/// The settings `bytes` say, or null when they say something this version
/// doesn't know.
pub fn decode(bytes: [kSettingsLen]u8) ?Settings {
    var cfg = Settings{};
    inline for (kChoices, 0..) |name, i| {
        const b = bytes[i];
        const T = @TypeOf(@field(cfg, name));
        @field(cfg, name) = switch (@typeInfo(T)) {
            .@"enum" => std.enums.fromInt(T, b) orelse return null,
            .bool => switch (b) {
                0 => false,
                1 => true,
                else => return null,
            },
            .int => b,
            else => unreachable,
        };
    }
    // The race byte, the last, is read() and setRace()'s.
    for (bytes[kChoices.len .. kSettingsLen - 1]) |b| if (b != 0) return null;
    if (cfg.crystals_tower > 7 or cfg.crystals_ganon > 7) return null;
    return cfg;
}

/// Version 1's two bytes: bit 0 the item placement (0 advanced, 1 basic),
/// bits 1 and 2 the accessibility (0 items, 1 locations, 2 none).
pub fn decodeV1(bytes: [2]u8) ?Settings {
    if (bytes[0] & ~@as(u8, 0b111) != 0 or bytes[1] != 0) return null;
    return .{
        .legacy_v1 = true,
        .item_placement = if (bytes[0] & 1 != 0) .basic else .advanced,
        .accessibility = switch (bytes[0] >> 1) {
            0 => .items,
            1 => .locations,
            2 => .none,
            else => return null,
        },
    };
}

/// Settings as typed for testing: `name:value` pairs split by commas, each a
/// Config choice by its field name with an enum's tag, a number or 0/1
/// ("mode:inverted,goal:pedestal,crystals_tower:3,hints:0"). Anything not
/// named stays alttpr.com's default. Null on a name or value it doesn't
/// know.
pub fn parseSettings(text: []const u8) ?Settings {
    var cfg = Settings{};
    var it = std.mem.tokenizeAny(u8, text, ", ");
    pairs: while (it.next()) |pair| {
        const colon = std.mem.indexOfAny(u8, pair, ":=") orelse return null;
        const name = pair[0..colon];
        const value = pair[colon + 1 ..];
        inline for (kChoices) |field| {
            if (std.mem.eql(u8, name, field)) {
                const T = @TypeOf(@field(cfg, field));
                @field(cfg, field) = switch (@typeInfo(T)) {
                    .@"enum" => std.meta.stringToEnum(T, value) orelse return null,
                    .bool => if (std.mem.eql(u8, value, "1") or std.mem.eql(u8, value, "on"))
                        true
                    else if (std.mem.eql(u8, value, "0") or std.mem.eql(u8, value, "off"))
                        false
                    else
                        return null,
                    .int => std.fmt.parseInt(T, value, 10) catch return null,
                    else => unreachable,
                };
                continue :pairs;
            }
        }
        return null;
    }
    return cfg;
}

/// What a randomized file's block says about it.
pub const Info = struct {
    version: u8 = kVersion,
    seed: u64,
    /// Null when this version can't read them.
    settings: ?Settings = .{},
    /// A race seed's spoilers; null for a seed played in the open.
    race: ?Spoilers = null,
};

/// The seed every new file made at the file select plays, when this run
/// of the game is a randomizer one (the Randomizer screen's Play, or
/// --rando), with pending_settings.
pub var pending_seed: ?u64 = null;
/// The settings that seed is made with.
pub var pending_settings: Settings = .{};
/// Whether that seed came from a race file, and its spoilers. Set after
/// setPending or startRun, which clear it.
pub var pending_race: ?Spoilers = null;

/// Makes this run a randomizer one, whose new files are seed `s`, made
/// with `settings`.
pub fn setPending(s: u64, settings: Settings) void {
    pending_seed = s;
    pending_settings = settings;
    pending_race = null;
}

/// Whether this run plays the randomizer. Each seed being played keeps
/// its file, its backup and its quick saves in a folder of its own under
/// saves/rando/ (seed_saves.zig), apart from the ordinary game's.
pub fn session() bool {
    return pending_seed != null;
}

pub const kDir = "saves/rando";
pub const kSram = "saves/sram.dat";

/// The folder of the seed this run plays, under kDir.
var g_run_buf: [96]u8 = undefined;
var g_run_len: usize = 0;
var g_path_buf: [160]u8 = undefined;
var g_bak_buf: [160]u8 = undefined;

/// Makes this run a randomizer one that plays the seed kept in folder
/// `dir` (a path, saves/rando/...), whose new files are seed `s`, made with
/// `settings`. The file select goes straight to that seed's file, or to
/// naming one when it has none yet (takeAutoPick).
pub fn startRun(dir: []const u8, s: u64, settings: Settings) void {
    setPending(s, settings);
    const n = @min(dir.len, g_run_buf.len);
    @memcpy(g_run_buf[0..n], dir[0..n]);
    g_run_len = n;
    auto_pick = true;
}

/// The folder this run's saves go in: its seed's in a randomizer run, or
/// saves. A randomizer run never touches the ordinary game's files, so one
/// without a folder of its own (it couldn't be made) uses saves/rando, which
/// seed_saves.migrate sorts out next time.
pub fn runDir() []const u8 {
    if (!session()) return "saves";
    return if (g_run_len != 0) g_run_buf[0..g_run_len] else kDir;
}

/// Whether this randomizer run has its seed's folder yet.
pub fn hasRunDir() bool {
    return g_run_len != 0;
}

/// Where this run's three files are kept.
pub fn sramPath() [*:0]const u8 {
    return std.fmt.bufPrintSentinel(&g_path_buf, "{s}/sram.dat", .{runDir()}, 0) catch kSram;
}

/// The copy of them from before the last save.
pub fn sramBackupPath() [*:0]const u8 {
    return std.fmt.bufPrintSentinel(&g_bak_buf, "{s}/sram.bak", .{runDir()}, 0) catch "saves/sram.bak";
}

/// Where this run's quick-save slot `which` goes, in `buf`.
pub fn quickSavePath(buf: []u8, which: c_int) [:0]const u8 {
    return std.fmt.bufPrintSentinel(buf, "{s}/save{d}.sav", .{ runDir(), which }, 0) catch unreachable;
}

/// Set when a run starts: the file select loads the seed's file the
/// moment it comes up, or names a new one when there's none, so Continue
/// and New Seed go straight into the game.
pub var auto_pick = false;

/// Whether the file select should pick for the player now, once.
pub fn takeAutoPick() bool {
    defer auto_pick = false;
    return auto_pick and session();
}

/// The game's battery save: three files of 0x500 bytes, and a copy of
/// each 0xf00 on, which the file select falls back on when a file's
/// checksum is off.
pub const kSramLen = 0x2000;
pub const kMirror = 0xf00;

/// What `block` (a save block, 0x500 bytes from $7EF000) says, or null when
/// it isn't a randomized file.
pub fn read(block: []const u8) ?Info {
    if (block[kOffset] != kMagic[0] or block[kOffset + 1] != kMagic[1]) return null;
    const version = block[kVersionAt];
    const race_byte = if (version == kVersion) block[kRaceAt] else 0;
    const race: ?Spoilers = if (race_byte == 0) null else std.enums.fromInt(Spoilers, race_byte & 0x7f);
    const race_ok = race_byte == 0 or (race_byte & 0x80 != 0 and race != null);
    return .{
        .version = version,
        .race = race,
        .seed = std.mem.readInt(u64, block[kSeedAt..][0..8], .little),
        .settings = switch (version) {
            1 => decodeV1(block[kV1SettingsAt..][0..2].*),
            kVersion => if (block[kV1SettingsAt] != 0 or block[kV1SettingsAt + 1] != 0 or !race_ok)
                null
            else
                decode(block[kSettingsAt..][0..kSettingsLen].*),
            else => null,
        },
    };
}

/// Marks `block` as a randomized file of `seed`, made with `cfg`, in this
/// version's format. The checksum is the caller's to fix.
pub fn write(block: []u8, seed: u64, cfg: Settings) void {
    block[kOffset] = kMagic[0];
    block[kOffset + 1] = kMagic[1];
    block[kVersionAt] = kVersion;
    std.mem.writeInt(u64, block[kSeedAt..][0..8], seed, .little);
    block[kV1SettingsAt] = 0;
    block[kV1SettingsAt + 1] = 0;
    block[kSettingsAt..][0..kSettingsLen].* = encode(cfg);
}

/// Marks `block`, written by write(), as a race seed's with `race`'s
/// spoilers, or as one played in the open for null.
pub fn setRace(block: []u8, race: ?Spoilers) void {
    block[kRaceAt] = if (race) |r| 0x80 | @as(u8, @backingInt(r)) else 0;
}

/// Makes `block` an ordinary file again.
pub fn clear(block: []u8) void {
    @memset(block[kOffset..kEnd], 0);
    @memset(block[kSettingsAt..][0..kSettingsLen], 0);
}

/// A seed as typed: a number, or "random" for one picked now.
pub fn parseSeed(text: []const u8) ?u64 {
    if (std.ascii.eqlIgnoreCase(text, "random")) {
        var b: [8]u8 = undefined;
        std.Io.Threaded.global_single_threaded.io().random(&b);
        return std.mem.readInt(u64, &b, .little);
    }
    return std.fmt.parseInt(u64, text, 10) catch null;
}

/// For a new file just named, in `block`: in a randomizer run, marks the
/// file with the run's seed, makes that seed the one being played and sets
/// the file up for its world state and what Link starts with
/// (new_file.zig). The caller fixes the checksum after. False, and the file
/// left as the game made it, in an ordinary run or when the seed won't
/// fill.
pub fn setUpNewFile(block: []u8) bool {
    const s = pending_seed orelse return false;
    const settings = pending_settings;
    if (!startSeed(s, settings)) {
        std.debug.print("Randomizer: seed {d} would not fill; this file is an ordinary one\n", .{s});
        return false;
    }
    write(block, s, settings);
    setRace(block, pending_race);
    game.setRace(pending_race);
    new_file.apply(block, game.world());
    new_files +%= 1;
    return true;
}

/// How many randomized files have been made since the game started, so
/// what belongs to the last file (the tracker's marks, tracker_native.zig)
/// knows a new one's begun.
pub var new_files: u32 = 0;

/// What loading a file did to randomized play.
pub const Sync = enum {
    /// An ordinary file, and none was being played.
    ordinary,
    /// An ordinary file after a randomized one: randomized play is off.
    stopped,
    /// The seed already being played.
    same_seed,
    /// A randomized file, whose seed is now the one being played.
    started,
    /// A randomized file this can't play (another format, settings this
    /// version doesn't know, or a seed that won't fill): it plays as the
    /// ordinary game.
    unplayable,
};

/// Switches randomized play to match the file in `block`, just loaded:
/// on with its seed and settings if it's a randomized file, off if it isn't.
pub fn syncWithFile(block: []const u8) Sync {
    const info = read(block) orelse {
        const was = game.active();
        game.stop();
        return if (was) .stopped else .ordinary;
    };
    const settings = info.settings;
    if (settings == null) {
        game.stop();
        return .unplayable;
    }
    game.setRace(info.race);
    if (playing(info.seed, settings.?)) return .same_seed;
    return if (startSeed(info.seed, settings.?)) .started else blk: {
        game.stop();
        break :blk .unplayable;
    };
}

/// Whether seed `s` with `settings` is the one being played already.
fn playing(s: u64, settings: Settings) bool {
    return game.active() and game.seed() == s and std.meta.eql(game.config(), settings);
}

fn startSeed(s: u64, settings: Settings) bool {
    if (playing(s, settings)) return true;
    return game.start(s, settings);
}

const testing = std.testing;

test "a block reads back what was written, and an ordinary one reads as none" {
    var block: [0x500]u8 = @splat(0);
    try testing.expectEqual(@as(?Info, null), read(&block));

    const cfg = Settings{ .mode = .inverted, .goal = .triforce_hunt, .crystals_tower = 3, .hints = false, .boss_shuffle = .random };
    write(&block, 0x0123_4567_89ab_cdef, cfg);
    const info = read(&block).?;
    try testing.expectEqual(kVersion, info.version);
    try testing.expectEqual(@as(u64, 0x0123_4567_89ab_cdef), info.seed);
    try testing.expect(std.meta.eql(cfg, info.settings.?));
    // Little-endian, at the documented place.
    try testing.expectEqual(@as(u8, 'R'), block[0x4f1]);
    try testing.expectEqual(@as(u8, 0xef), block[0x4f4]);
    try testing.expectEqual(@as(u8, 0x01), block[0x4fb]);
    try testing.expectEqual(@as(u8, @backingInt(Settings.Mode.inverted)), block[0x478]);

    try testing.expectEqual(@as(?Spoilers, null), info.race);

    // A race seed's file says so, and keeps its settings.
    setRace(&block, .mystery);
    const raced = read(&block).?;
    try testing.expectEqual(@as(?Spoilers, .mystery), raced.race);
    try testing.expect(std.meta.eql(cfg, raced.settings.?));
    // A race byte this version doesn't know leaves the settings unread.
    block[0x48f] = 0x7f;
    try testing.expectEqual(@as(?Settings, null), read(&block).?.settings);
    setRace(&block, null);
    try testing.expect(std.meta.eql(cfg, read(&block).?.settings.?));

    clear(&block);
    try testing.expectEqual(@as(?Info, null), read(&block));
}

test "the marker stays out of the game's bytes and the checksum" {
    var block: [0x500]u8 = @splat(0xcc);
    write(&block, std.math.maxInt(u64), .{ .item_placement = .basic });
    for (block[0..kSettingsAt]) |b| try testing.expectEqual(@as(u8, 0xcc), b);
    for (block[kSettingsAt + kSettingsLen .. kOffset]) |b| try testing.expectEqual(@as(u8, 0xcc), b);
    for (block[kEnd..]) |b| try testing.expectEqual(@as(u8, 0xcc), b);
    clear(&block);
    for (block[kOffset..kEnd]) |b| try testing.expectEqual(@as(u8, 0), b);
    for (block[kSettingsAt..][0..kSettingsLen]) |b| try testing.expectEqual(@as(u8, 0), b);
}

test "seeds parse as numbers or random" {
    try testing.expectEqual(@as(?u64, 42), parseSeed("42"));
    try testing.expectEqual(@as(?u64, std.math.maxInt(u64)), parseSeed("18446744073709551615"));
    try testing.expectEqual(@as(?u64, null), parseSeed("-1"));
    try testing.expectEqual(@as(?u64, null), parseSeed("seed"));
    try testing.expect(parseSeed("random") != null);
    try testing.expect(parseSeed("Random") != null);
}

test "a randomizer run's new files take its seed, and loading switches play on and off" {
    defer game.stop();
    defer pending_seed = null;
    var rando_file: [0x500]u8 = @splat(0);
    var plain_file: [0x500]u8 = @splat(0);

    // An ordinary run: the new file stays ordinary.
    pending_seed = null;
    try testing.expect(!session());
    try testing.expect(!setUpNewFile(&plain_file));
    try testing.expectEqual(@as(?Info, null), read(&plain_file));

    setPending(7, .{});
    try testing.expect(session());
    try testing.expect(setUpNewFile(&rando_file));
    try testing.expectEqual(@as(u64, 7), read(&rando_file).?.seed);
    try testing.expect(game.active());
    try testing.expectEqual(@as(u64, 7), game.seed());

    // The next new file is the same seed: the run's file select is all
    // randomized files.
    var next_file: [0x500]u8 = @splat(0);
    try testing.expect(setUpNewFile(&next_file));
    try testing.expectEqual(@as(u64, 7), read(&next_file).?.seed);

    try testing.expectEqual(Sync.same_seed, syncWithFile(&rando_file));
    try testing.expectEqual(Sync.stopped, syncWithFile(&plain_file));
    try testing.expect(!game.active());
    try testing.expectEqual(Sync.ordinary, syncWithFile(&plain_file));
    try testing.expectEqual(Sync.started, syncWithFile(&rando_file));
    try testing.expect(game.active());
    try testing.expectEqual(@as(u64, 7), game.seed());

    // A copy of the file is the same seed.
    var copy = rando_file;
    try testing.expectEqual(Sync.same_seed, syncWithFile(&copy));

    // A file from a format this doesn't know plays as nothing at all.
    var future = rando_file;
    future[kVersionAt] = kVersion + 1;
    try testing.expectEqual(Sync.unplayable, syncWithFile(&future));
    try testing.expect(!game.active());
}

test "settings round-trip" {
    try testing.expect(std.meta.eql(Settings{}, decode(encode(.{})).?));
    inline for (kChoices, 0..) |name, i| {
        const T = @TypeOf(@field(Settings{}, name));
        switch (@typeInfo(T)) {
            .@"enum" => for (std.enums.values(T)) |v| {
                var cfg = Settings{};
                @field(cfg, name) = v;
                try testing.expect(std.meta.eql(cfg, decode(encode(cfg)).?));
            },
            else => {},
        }
        // A value past the last one this version knows.
        var bad = encode(.{});
        bad[i] = 0xff;
        try testing.expectEqual(@as(?Settings, null), decode(bad));
    }
    // A byte past the choices (the last is the race byte, read() and
    // setRace()'s).
    var past = encode(.{});
    past[kSettingsLen - 2] = 1;
    try testing.expectEqual(@as(?Settings, null), decode(past));
}

test "settings parse as typed" {
    try testing.expect(std.meta.eql(Settings{}, parseSettings("").?));
    const cfg = parseSettings("mode:inverted, goal:pedestal,crystals_tower:3,hints:0").?;
    try testing.expect(std.meta.eql(Settings{ .mode = .inverted, .goal = .pedestal, .crystals_tower = 3, .hints = false }, cfg));
    try testing.expectEqual(@as(?Settings, null), parseSettings("mode:sideways"));
    try testing.expectEqual(@as(?Settings, null), parseSettings("legacy_v1:1"));
    try testing.expectEqual(@as(?Settings, null), parseSettings("nonsense"));
}

test "version 1 files keep their settings and their placement" {
    try testing.expect(std.meta.eql(Settings{ .legacy_v1 = true }, decodeV1(.{ 0, 0 }).?));
    try testing.expect(std.meta.eql(Settings{ .legacy_v1 = true, .item_placement = .basic, .accessibility = .none }, decodeV1(.{ 0b101, 0 }).?));
    try testing.expectEqual(@as(?Settings, null), decodeV1(.{ 0b110, 0 }));
    try testing.expectEqual(@as(?Settings, null), decodeV1(.{ 0b1000, 0 }));
    try testing.expectEqual(@as(?Settings, null), decodeV1(.{ 0, 1 }));

    var block: [0x500]u8 = @splat(0);
    block[0x4f1] = 'R';
    block[0x4f2] = 'X';
    block[0x4f3] = 1;
    block[0x4f4] = 9;
    block[0x4fc] = 1;
    const info = read(&block).?;
    try testing.expectEqual(@as(u64, 9), info.seed);
    try testing.expect(std.meta.eql(Settings{ .legacy_v1 = true, .item_placement = .basic }, info.settings.?));
}

test "a file plays with the settings it was made with" {
    defer game.stop();
    var basic_file: [0x500]u8 = @splat(0);
    const basic = Settings{ .item_placement = .basic, .accessibility = .locations };
    setPending(7, basic);
    defer pending_seed = null;
    try testing.expect(setUpNewFile(&basic_file));
    try testing.expect(std.meta.eql(basic, read(&basic_file).?.settings.?));
    try testing.expect(std.meta.eql(basic, game.config()));

    // The same seed made with the defaults is another world, and loading
    // each switches to it.
    var plain_seed: [0x500]u8 = @splat(0);
    write(&plain_seed, 7, .{});
    try testing.expectEqual(Sync.started, syncWithFile(&plain_seed));
    try testing.expect(std.meta.eql(world.Config{}, game.config()));
    try testing.expectEqual(Sync.started, syncWithFile(&basic_file));
    try testing.expect(std.meta.eql(basic, game.config()));
    try testing.expectEqual(Sync.same_seed, syncWithFile(&basic_file));

    // Settings from a later version play as nothing at all.
    var future = basic_file;
    future[kSettingsAt + kSettingsLen - 1] = 1;
    try testing.expectEqual(Sync.unplayable, syncWithFile(&future));
    try testing.expect(!game.active());
}

test "every choice of placement and accessibility makes seeds that can be finished" {
    const fill = @import("fill.zig");
    for ([_]Settings.ItemPlacement{ .advanced, .basic }) |p| {
        for ([_]Settings.Accessibility{ .items, .locations, .none }) |a| {
            var s: u64 = 1;
            while (s <= 8) : (s += 1) {
                var w = try fill.generate(s, .{ .item_placement = p, .accessibility = a });
                try testing.expect(fill.beatable(&w));
            }
        }
    }
}

test "a randomizer run keeps its saves in its seed's folder" {
    defer pending_seed = null;
    var buf: [64]u8 = undefined;
    pending_seed = null;
    try testing.expectEqualStrings("saves/sram.dat", std.mem.span(sramPath()));
    try testing.expectEqualStrings("saves/save3.sav", quickSavePath(&buf, 3));
    startRun("saves/rando/5-default", 5, .{});
    try testing.expectEqualStrings("saves/rando/5-default/sram.dat", std.mem.span(sramPath()));
    try testing.expectEqualStrings("saves/rando/5-default/sram.bak", std.mem.span(sramBackupPath()));
    try testing.expectEqualStrings("saves/rando/5-default/save3.sav", quickSavePath(&buf, 3));
    try testing.expect(takeAutoPick());
    try testing.expect(!takeAutoPick());
}
