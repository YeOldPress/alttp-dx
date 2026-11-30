//! The randomizer in the running game: which seed this file is, the
//! placement it makes, and what each spot that gives an item gives instead.
//! The game's own code asks here wherever it hands something over (a chest,
//! a dungeon's prize, an NPC), and gets the randomizer's item while a
//! randomized file is being played, or carries on as the game would.
//!
//! The placement isn't kept anywhere: it's made again from the seed, which
//! the save file carries (rando/save.zig), whenever that file's loaded.
const std = @import("std");
const fill = @import("fill.zig");
const world_mod = @import("world.zig");
const items_mod = @import("items.zig");
const locs = @import("locations.zig");
const chests = @import("chests.zig");

pub const Item = items_mod.Item;
pub const Loc = locs.Loc;
pub const World = world_mod.World;
pub const Config = world_mod.Config;

/// The file being played, while it's a randomized one.
var g_world: World = .{};
var g_seed: u64 = 0;
var g_active = false;

/// Whether a randomized file is being played.
pub fn active() bool {
    return g_active;
}

pub fn seed() u64 {
    return g_seed;
}

/// The settings the seed being played was made with.
pub fn config() Config {
    return g_world.cfg;
}

/// Makes seed `s`'s placement the one being played. False when it won't
/// fill (which a seed that ever made a file never does: the fill is the
/// same every time).
pub fn start(s: u64, cfg: Config) bool {
    g_world = fill.generate(s, cfg) catch return false;
    g_seed = s;
    g_alt_bow = findAltBow();
    g_active = true;
    return true;
}

/// Back to the game as it comes: a file that isn't randomized.
pub fn stop() void {
    g_active = false;
    g_race = null;
}

/// Whether the file being played is a race seed's (rando/race.zig), and
/// its spoilers; null for a seed played in the open.
var g_race: ?@import("save.zig").Spoilers = null;

pub fn race() ?@import("save.zig").Spoilers {
    return g_race;
}

pub fn setRace(r: ?@import("save.zig").Spoilers) void {
    g_race = r;
}

/// Whether the file being played keeps its spoiler log to itself: a race
/// seed's, unless the race shares it.
pub fn spoilersHidden() bool {
    const r = g_race orelse return false;
    return r != .on;
}

/// What's placed at `loc`, while randomized.
pub fn itemAt(loc: Loc) ?Item {
    if (!g_active) return null;
    return g_world.placed[@backingInt(loc)];
}

/// What's handed over at `loc`, while randomized: what's placed there,
/// but VT's alternate progressive bow (altBow) as the alternate.
pub fn handedAt(loc: Loc) ?Item {
    const item = itemAt(loc) orelse return null;
    if (item == .progressive_bow and g_alt_bow == loc) return .progressive_bow_alternate;
    return item;
}

/// The receipt number the game should hand over at `loc` right now, while
/// randomized: the placed item, progressive items worked out from what Link
/// has (receipt.zig). Null when the file isn't randomized, so the caller
/// carries on as the game would. Every spot that gives an item asks this.
pub fn giveAt(loc: Loc) ?u8 {
    const item = handedAt(loc) orelse return null;
    return @import("receipt.zig").byteFor(item);
}

/// VT's two progressive bows for Ganon's silver arrows hint (setTexts's
/// "bow hint and handling", app/Randomizer.php): two of the progressive
/// bows placed, picked at random, the first and the second. Null unless
/// there are two and the item pool lets the second be a bow too
/// (item.overflow.count.Bow); Ganon names where the silver arrows are then.
pub fn bowPair(placed: []const ?Item, s: u64, cfg: Config) ?[2]Loc {
    if (cfg.overflow().bow < 2) return null;
    var bows: [8]Loc = undefined;
    var n: usize = 0;
    for (placed, 0..) |it, i| {
        const p = it orelse continue;
        if ((p == .progressive_bow or p == .progressive_bow_alternate) and n < bows.len) {
            bows[n] = @enumFromInt(i);
            n += 1;
        }
    }
    if (n < 2) return null;
    // randomCollection(2), popped: two of them, in a random order.
    var rng = std.Random.DefaultPrng.init(s ^ 0x51_1e_e7);
    rng.random().shuffle(Loc, bows[0..n]);
    return .{ bows[0], bows[1] };
}

/// VT's alternate progressive bow: the first of bowPair's two, which
/// setTexts puts back as a ProgressiveBow handed over as z3randomizer's
/// 0x65 rather than 0x64. It's the same bow to the logic, the spoiler and
/// the receipt, but picking it up sets BowTracking's 0x20 (HandleBowTracking,
/// receipt.zig), and Ganon names where it is until it's been found, then
/// where the second is (DialogGanon2, script.zig). Files from save version
/// 1 have none, as they never had, and nor do entrance shuffle's.
var g_alt_bow: ?Loc = null;

pub fn altBow() ?Loc {
    return g_alt_bow;
}

fn findAltBow() ?Loc {
    if (g_world.cfg.legacy_v1) return null;
    // Entrance shuffle's seeds are ALttPEntranceRandomizer's, which
    // distinguishes a bow of its own (er/hints.zig).
    if (g_world.cfg.entrance_shuffle != .none)
        return @import("er/hints.zig").distinguishedBow(&g_world.placed, g_seed);
    const pair = bowPair(&g_world.placed, g_seed, g_world.cfg) orelse return null;
    if (g_world.placed[@backingInt(pair[0])] != .progressive_bow) return null;
    return pair[0];
}

/// The location of the `nth` chest (in the chest table's order) of dungeon
/// room `room`, if it's one of the randomizer's.
pub fn chestLoc(room: u16, nth: u8) ?Loc {
    for (chests.kSlots) |s| {
        if (s.room == room and s.nth == nth) return s.loc;
    }
    return null;
}

/// What the `nth` chest of room `room` hands over, while randomized.
pub fn chestItem(room: u16, nth: u8) ?Item {
    const loc = chestLoc(room, nth) orelse return null;
    return handedAt(loc);
}

/// For tests: a placement made the same way without a file.
pub fn startForTest(s: u64) void {
    _ = start(s, .{});
}

test "every table chest is one of the randomizer's, and a seed fills them all" {
    try std.testing.expect(start(3, .{}));
    defer stop();
    for (chests.kSlots) |s| {
        try std.testing.expectEqual(s.loc, chestLoc(s.room, s.nth).?);
        try std.testing.expect(chestItem(s.room, s.nth) != null);
    }
}

/// Who waits in `slot`'s arena in the file being played (its own boss when
/// the file isn't randomized).
pub fn bossIn(slot: world_mod.BossSlot) world_mod.Boss {
    if (!g_active) return slot.vanilla();
    return g_world.boss(slot);
}

/// The world being played: its placement, settings and what Link started
/// with. Only meaningful while active().
pub fn world() *const World {
    return &g_world;
}

/// For previews and tests: puts `boss` in `slot`'s arena of the file being
/// played.
pub fn setBossForTest(slot: world_mod.BossSlot, boss: world_mod.Boss) void {
    g_world.bosses[@backingInt(slot)] = boss;
}

test "one of two progressive bows is VT's alternate, handed over as 0x65's bow" {
    const receipt = @import("receipt.zig");
    defer stop();
    var seen: usize = 0;
    for (1..40) |s| {
        try std.testing.expect(start(s, .{}));
        const alt = altBow() orelse return error.NoAlternateBow;
        const pair = bowPair(&g_world.placed, s, g_world.cfg).?;
        try std.testing.expectEqual(pair[0], alt);
        try std.testing.expect(pair[1] != alt);
        // The world keeps a progressive bow there: the logic and the
        // spoiler see VT's ProgressiveBow.
        try std.testing.expectEqual(@as(?Item, .progressive_bow), itemAt(alt));
        try std.testing.expectEqual(@as(?Item, .progressive_bow_alternate), handedAt(alt));
        try std.testing.expectEqual(@as(?Item, .progressive_bow), handedAt(pair[1]));
        // Given as the bow (Link has none in a test's ram), as 0x64 is.
        try std.testing.expectEqual(receipt.byteIn(.progressive_bow, &(@as([0x500]u8, @splat(0)))), receipt.byteIn(handedAt(alt).?, &(@as([0x500]u8, @splat(0)))));
        seen += 1;
    }
    try std.testing.expect(seen > 0);
    // None in the hard pool (one bow at most), nor for version 1's files.
    try std.testing.expect(start(5, .{ .item_pool = .hard }));
    try std.testing.expectEqual(@as(?Loc, null), altBow());
    try std.testing.expect(start(5, .{ .legacy_v1 = true }));
    try std.testing.expectEqual(@as(?Loc, null), altBow());
}
