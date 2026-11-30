//! VT's logic tests, run against the port's rules. The VT randomizer
//! (github.com/sporchia/alttp_vt_randomizer, MIT) keeps thousands of access
//! cases in its PHPUnit data providers, under tests/NoGlitches/,
//! tests/Inverted/ and the glitched logics' folders: a location, whether it
//! can be had, the items held, and the items taken out of a full inventory.
//! A converter script turned them into the vt_cases_*.zig tables, one suite
//! for each test class with its setUp's world, and this file runs them, as
//! VT's test methods do:
//!
//! - `access`: Location.canAccess with the items (testLocation, and
//!   testLocationWithMedallion with Turtle Rock's medallion set first).
//! - `fill`: Location.fill, the item placed and the rules asked with it
//!   there (testFillLocation).
//! - `entry` and `complete`: Region.canEnter and canComplete (testEntry,
//!   testComplete and the hand-written ones like testNothingRequiredToEnter).
//! - `region_fill`: Region.canFill, whether a dungeon item may go there at
//!   all (testRegionLockedItems), with the setting it names switched on.
//! - `bomb_merchant`: Inverted's Bomb Merchant, the prize event holding the
//!   Big Red Bomb, which the port asks rules_inverted/common.zig about
//!   instead of keeping a location for it.
//!
//! A case's items are the setUp's (RescueZelda, as a rule) and its own, or,
//! when it names items to take out, TestCase.allItemsExcept's: everything in
//! Item::all (vt_cases_items.zig) but those, with ten of every small key,
//! and then its own on top.
//!
//! VT's tests make their worlds with the 'test_rules' difficulty, which
//! nothing reads, so the port's defaults (advanced placement, randomized
//! swords, 100% inventory, bosses at home) are theirs.
const std = @import("std");
const world = @import("../world.zig");
const locs = @import("../locations.zig");
const inverted_common = @import("../rules_inverted/common.zig");
const vt_items = @import("vt_cases_items.zig");

const World = world.World;
const Items = world.Items;
const Item = world.Item;
const Loc = world.Loc;
const Region = world.Region;

pub const Kind = enum { access, fill, entry, complete, region_fill, bomb_merchant };

pub const Placed = struct { loc: Loc, item: Item };

pub const Case = struct {
    /// The row's line in VT's test file.
    line: u32,
    kind: Kind,
    expect: bool,
    loc: ?Loc = null,
    region: ?Region = null,
    /// The item a `fill` places, or a `region_fill` asks about.
    item: Item = .nothing,
    /// testLocationWithMedallion: Turtle Rock's medallion.
    medallion: ?Item = null,
    /// testRegionLockedItems' testSetConfig: the dungeon items let loose.
    wild: ?@FieldType(world.Config, "dungeon_items") = null,
    items: []const Item = &.{},
    /// allItemsExcept's list, the groups it knows (AnySword and the rest)
    /// spelled out; null for the setUp's items.
    except: ?[]const Item = null,
};

pub const Suite = struct {
    /// VT's test file, under tests/.
    file: []const u8,
    cfg: world.Config,
    /// What setUp collects.
    start: []const Item = &.{},
    /// What setUp places: the medallions, as a rule.
    placed: []const Placed = &.{},
    /// setUp's `setBoss(new Boss("Dummy Boss"))`: a boss with nothing to
    /// beat it with, which the port has no boss for.
    dummy_boss: ?Region = null,
    cases: []const Case,
};

fn itemsFor(s: *const Suite, c: *const Case) Items {
    var it: Items = .{};
    if (c.except) |ex| {
        for (vt_items.all) |a| it.n[@backingInt(a.item)] = a.count;
        for (ex) |e| it.n[@backingInt(e)] = 0;
    } else {
        for (s.start) |i| it.add(i);
    }
    for (c.items) |i| it.add(i);
    return it;
}

fn eval(s: *const Suite, c: *const Case) bool {
    var cfg = s.cfg;
    if (c.wild) |d| cfg.dungeon_items = d;
    var w = World.init(cfg);
    for (s.placed) |p| w.placed[@backingInt(p.loc)] = p.item;
    if (c.medallion) |m| w.placed[@backingInt(Loc.turtle_rock_medallion)] = m;
    const it = itemsFor(s, c);
    return switch (c.kind) {
        .access => w.canAccess(c.loc.?, &it),
        .fill => w.canFill(c.loc.?, c.item, &it, true),
        .entry => w.canEnter(c.region.?, &it),
        .complete => w.canComplete(c.region.?, &it),
        .region_fill => w.regionCanFill(c.region.?, c.item),
        .bomb_merchant => inverted_common.bombMerchant(&w, &it),
    };
}

fn describe(c: *const Case) []const u8 {
    if (c.loc) |l| return locs.kLocs[@backingInt(l)].name;
    if (c.region) |r| return locs.kRegionNames[@backingInt(r)];
    return "Bomb Merchant";
}

/// Runs every case, printing each that the port answers differently, and
/// fails if any did.
fn run(comptime name: []const u8, suites: []const Suite) !void {
    var total: usize = 0;
    var failed: usize = 0;
    for (suites) |*s| {
        for (s.cases) |*c| {
            total += 1;
            const got = eval(s, c);
            if (got == c.expect) continue;
            failed += 1;
            std.debug.print("{s}:{d}: {s} {s}: VT says {}, the port {}\n", .{ s.file, c.line, @tagName(c.kind), describe(c), c.expect, got });
        }
    }
    if (failed != 0) {
        std.debug.print("VT's {s} cases: {d} of {d} differ\n", .{ name, failed, total });
        return error.TestUnexpectedResult;
    }
}

test "VT's No Glitches cases" {
    try run("No Glitches", &@import("vt_cases_no_glitches.zig").suites);
}

test "VT's Overworld Glitches cases" {
    try run("Overworld Glitches", &@import("vt_cases_overworld_glitches.zig").suites);
}

test "VT's Major Glitches cases" {
    try run("Major Glitches", &@import("vt_cases_major_glitches.zig").suites);
}

test "VT's Inverted cases" {
    try run("Inverted", &@import("vt_cases_inverted.zig").suites);
}

test "VT's Inverted Overworld Glitches cases" {
    try run("Inverted Overworld Glitches", &@import("vt_cases_inverted_overworld_glitches.zig").suites);
}

test "VT's Inverted Major Glitches cases" {
    try run("Inverted Major Glitches", &@import("vt_cases_inverted_major_glitches.zig").suites);
}

// ------------------------------------------------------ VT's unit tests
//
// The few of VT's other tests that are about the logic and the fill, rather
// than the ROM, the website or PHP itself.

test "VT's WorldTest: glitched logics keep dungeon items vanilla unless they're let loose" {
    // tests/WorldTest.php's vanillaDungeonItemsPool: the logic, whether
    // every dungeon item is loose, and what rom.vanilla* comes to.
    const rows = [_]struct { world.Config.Glitches, bool, bool }{
        .{ .none, true, false },
        .{ .none, false, false },
        .{ .major, true, false },
        .{ .major, false, true },
        .{ .hybrid_major, true, false },
        .{ .hybrid_major, false, true },
        .{ .no_logic, true, false },
        .{ .no_logic, false, true },
    };
    for (rows) |row| {
        const cfg: world.Config = .{ .mode = .standard, .glitches = row[0], .dungeon_items = if (row[1]) .full else .standard };
        try std.testing.expectEqual(row[2], cfg.vanillaKeys());
        try std.testing.expectEqual(row[2], cfg.vanillaBigKeys());
        try std.testing.expectEqual(row[2], cfg.vanillaCompasses());
        try std.testing.expectEqual(row[2], cfg.vanillaMaps());
    }
}

test "VT's RandomizerTest: vanilla swords go where the original has them, in Standard too" {
    // testVanillaSwordsSet and testVanillaSwordsSetWithPedestalGoal, which
    // make a Standard world; fill.zig's own test makes an Open one.
    const fill = @import("../fill.zig");
    for ([_]bool{ false, true }) |pedestal| {
        const w = try fill.generate(1, .{ .mode = .standard, .weapons = .vanilla, .goal = if (pedestal) .pedestal else .ganon });
        try std.testing.expectEqual(Item.uncle_sword, w.itemAt(.links_uncle).?);
        try std.testing.expectEqual(Item.progressive_sword, w.itemAt(.pyramid_fairy_left).?);
        try std.testing.expectEqual(Item.progressive_sword, w.itemAt(.blacksmith).?);
        try std.testing.expectEqual(if (pedestal) Item.triforce else Item.progressive_sword, w.itemAt(.master_sword_pedestal).?);
    }
}

test "VT's RandomizerTest: 216 items to find in every mode" {
    // testCompletionistItemCount: World.getTotalItemCount, every location
    // but the prizes, fountains, medallions and trades. The port's
    // locations are the same in every mode (locations.regionIn), Inverted's
    // Bomb Merchant being a prize and no location.
    var n: usize = 0;
    for (locs.kLocs) |l| switch (l.kind) {
        .prize_crystal, .prize_pendant, .prize_event, .fountain, .medallion, .trade => {},
        else => n += 1,
    };
    try std.testing.expectEqual(@as(usize, 216), n);
}

test "VT's ItemTest: the items' bytes" {
    // testGetNothing and the rest, for the items whose number the port
    // gives as VT does. The progressive items, the uncle's sword and the L2
    // Sword aren't here: items.byte gives the level the game hands over
    // (the Master Sword's 0x50 for the L2 Sword, VT's 0x01), not the byte
    // VT's ROM keeps.
    const rows = [_]struct { Item, u8 }{
        .{ .nothing, 0x5a },
        .{ .l1_sword, 0x49 },
        .{ .l1_sword_and_shield, 0x00 },
        .{ .master_sword, 0x50 },
        .{ .l3_sword, 0x02 },
        .{ .l4_sword, 0x03 },
        .{ .rupoor, 0x59 },
        .{ .red_clock, 0x5b },
        .{ .blue_clock, 0x5c },
        .{ .green_clock, 0x5d },
    };
    for (rows) |row| try std.testing.expectEqual(row[1], @import("../items.zig").byte(row[0]));
}
