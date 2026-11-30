//! The logic's rules, one file a region in rando/rules/, ported from the VT
//! randomizer's app/Region files (github.com/sporchia/alttp_vt_randomizer,
//! MIT), gathered into tables indexed by region and by location.
//!
//! A region file says how the region's entered (and finished, for a
//! dungeon), which dungeon items may go in it, any items placed in it from
//! the start, and each location's rules:
//!
//! - `req`: VT's setRequirements, what it takes to get the item there, on top
//!   of entering the region.
//! - `fill`: setFillRules, whether an item may be placed there at all.
//! - `always`: setAlwaysAllow, an item that may go there whatever else holds.
//!
//! Inverted has its own region files, in rando/rules_inverted/ (VT's
//! app/Region/Inverted), and Open, Retro and Standard share rando/rules/
//! (escape.zig sees to Standard's differences). Each mode's files make a set
//! of tables, and the tables World asks of (kEnter, kReq and the rest) pick
//! the seed's mode's entry as they're called.
const std = @import("std");
const world = @import("world.zig");
const locs = @import("locations.zig");

pub const World = world.World;
pub const Items = world.Items;
pub const Item = world.Item;
pub const Loc = locs.Loc;
pub const Region = locs.Region;
pub const Boss = world.Boss;
pub const canBeat = world.canBeat;
/// What kind of item it is: VT's `instanceof Item\Key` and the like.
pub const itemKind = @import("items.zig").kind;

pub const ReqFn = *const fn (w: *const World, it: *const Items) bool;
pub const FillFn = *const fn (w: *const World, item: Item, it: *const Items) bool;

pub const Rule = struct {
    loc: Loc,
    req: ?ReqFn = null,
    fill: ?FillFn = null,
    always: ?FillFn = null,
};

pub const Preplaced = struct { loc: Loc, item: Item };

pub const RegionRules = struct {
    region: Region,
    enter: ?ReqFn = null,
    complete: ?ReqFn = null,
    /// The dungeon items that may be placed in it (VT's region_items, the
    /// keys, big keys, maps and compasses only).
    region_items: []const Item = &.{},
    rules: []const Rule = &.{},
    /// Items in it before the fill, as VT's region constructors set them.
    preplaced: []const Preplaced = &.{},
};

/// What an Inverted region class changes of the Standard one it extends,
/// after calling `parent::initalize()`.
pub const Override = struct {
    enter: ?ReqFn = null,
    complete: ?ReqFn = null,
    /// Each one's non-null rules replace its location's (VT's
    /// setRequirements, setFillRules and setAlwaysAllow each replace only
    /// their own).
    rules: []const Rule = &.{},
};

/// `base` with `o`'s changes: VT's `parent::initalize()` followed by the
/// subclass's own. Whatever `o` leaves alone is `base`'s, glitched clauses
/// and all.
pub fn inherit(comptime base: RegionRules, comptime o: Override) RegionRules {
    comptime {
        @setEvalBranchQuota(100000);
        var out: []const Rule = &.{};
        for (base.rules) |b| {
            var m = b;
            for (o.rules) |n| if (n.loc == b.loc) {
                if (n.req) |f| m.req = f;
                if (n.fill) |f| m.fill = f;
                if (n.always) |f| m.always = f;
            };
            out = out ++ &[_]Rule{m};
        }
        for (o.rules) |n| {
            var found = false;
            for (base.rules) |b| found = found or b.loc == n.loc;
            if (!found) out = out ++ &[_]Rule{n};
        }
        return .{
            .region = base.region,
            .enter = o.enter orelse base.enter,
            .complete = o.complete orelse base.complete,
            .region_items = base.region_items,
            .rules = out,
            .preplaced = base.preplaced,
        };
    }
}

const kModules = .{
    @import("rules/north_east_light_world.zig"),
    @import("rules/north_west_light_world.zig"),
    @import("rules/south_light_world.zig"),
    @import("rules/escape.zig"),
    @import("rules/eastern_palace.zig"),
    @import("rules/desert_palace.zig"),
    @import("rules/west_death_mountain.zig"),
    @import("rules/east_death_mountain.zig"),
    @import("rules/tower_of_hera.zig"),
    @import("rules/hyrule_castle_tower.zig"),
    @import("rules/east_dark_world_death_mountain.zig"),
    @import("rules/west_dark_world_death_mountain.zig"),
    @import("rules/north_east_dark_world.zig"),
    @import("rules/north_west_dark_world.zig"),
    @import("rules/south_dark_world.zig"),
    @import("rules/mire.zig"),
    @import("rules/palace_of_darkness.zig"),
    @import("rules/swamp_palace.zig"),
    @import("rules/skull_woods.zig"),
    @import("rules/thieves_town.zig"),
    @import("rules/ice_palace.zig"),
    @import("rules/misery_mire.zig"),
    @import("rules/turtle_rock.zig"),
    @import("rules/ganons_tower.zig"),
    @import("rules/medallions.zig"),
    @import("rules/fountains.zig"),
};

/// VT's World\Inverted's regions: its own for all but the medallions and
/// fountains, which it takes from Standard.
const kInvertedModules = .{
    @import("rules_inverted/north_east_light_world.zig"),
    @import("rules_inverted/north_west_light_world.zig"),
    @import("rules_inverted/south_light_world.zig"),
    @import("rules_inverted/escape.zig"),
    @import("rules_inverted/eastern_palace.zig"),
    @import("rules_inverted/desert_palace.zig"),
    @import("rules_inverted/west_death_mountain.zig"),
    @import("rules_inverted/east_death_mountain.zig"),
    @import("rules_inverted/tower_of_hera.zig"),
    @import("rules_inverted/hyrule_castle_tower.zig"),
    @import("rules_inverted/east_dark_world_death_mountain.zig"),
    @import("rules_inverted/west_dark_world_death_mountain.zig"),
    @import("rules_inverted/north_east_dark_world.zig"),
    @import("rules_inverted/north_west_dark_world.zig"),
    @import("rules_inverted/south_dark_world.zig"),
    @import("rules_inverted/mire.zig"),
    @import("rules_inverted/palace_of_darkness.zig"),
    @import("rules_inverted/swamp_palace.zig"),
    @import("rules_inverted/skull_woods.zig"),
    @import("rules_inverted/thieves_town.zig"),
    @import("rules_inverted/ice_palace.zig"),
    @import("rules_inverted/misery_mire.zig"),
    @import("rules_inverted/turtle_rock.zig"),
    @import("rules_inverted/ganons_tower.zig"),
    @import("rules/medallions.zig"),
    @import("rules/fountains.zig"),
};

const kRegionCount = locs.kRegionNames.len;
const kLocCount = locs.kLocs.len;

/// One mode's rules, by region and by location.
pub const Tables = struct {
    enter: [kRegionCount]?ReqFn,
    complete: [kRegionCount]?ReqFn,
    region_items: [kRegionCount][]const Item,
    req: [kLocCount]?ReqFn,
    fill: [kLocCount]?FillFn,
    always: [kLocCount]?FillFn,
    preplaced: []const Preplaced,

    fn build(comptime modules: anytype, comptime inverted: bool) Tables {
        @setEvalBranchQuota(200000);
        var t: Tables = .{
            .enter = @splat(null),
            .complete = @splat(null),
            .region_items = @splat(&.{}),
            .req = @splat(null),
            .fill = @splat(null),
            .always = @splat(null),
            .preplaced = &.{},
        };
        // Every region has its file, and every rule's location is in its
        // region, as this mode has them.
        var seen: [kRegionCount]bool = @splat(false);
        for (modules) |m| {
            const reg = m.region;
            const ri = @backingInt(reg.region);
            if (seen[ri]) @compileError("two files for one region");
            seen[ri] = true;
            t.enter[ri] = reg.enter;
            t.complete[ri] = reg.complete;
            t.region_items[ri] = reg.region_items;
            for (reg.rules) |r| {
                if (locs.regionIn(r.loc, inverted) != reg.region)
                    @compileError("a rule for " ++ locs.kLocs[@backingInt(r.loc)].name ++ " outside its region");
                const li = @backingInt(r.loc);
                t.req[li] = r.req;
                t.fill[li] = r.fill;
                t.always[li] = r.always;
            }
            for (reg.preplaced) |pp| {
                if (locs.regionIn(pp.loc, inverted) != reg.region)
                    @compileError("an item placed in " ++ locs.kLocs[@backingInt(pp.loc)].name ++ " outside its region");
            }
            t.preplaced = t.preplaced ++ reg.preplaced;
        }
        for (seen) |s| if (!s) @compileError("a region without its file");
        return t;
    }
};

pub const kOpenTables: Tables = Tables.build(kModules, false);
pub const kInvertedTables: Tables = Tables.build(kInvertedModules, true);

/// The tables `mode` plays by.
pub fn tables(mode: world.Config.Mode) *const Tables {
    return if (mode == .inverted) &kInvertedTables else &kOpenTables;
}

/// One rule that asks the seed's mode which of its two to follow: `open`'s,
/// or `inverted`'s in Inverted. The same rule both ways is just that rule.
fn dispatchReq(comptime open: ?ReqFn, comptime inverted: ?ReqFn) ?ReqFn {
    if (open == inverted) return open;
    return &struct {
        fn f(w: *const World, it: *const Items) bool {
            const g = if (w.cfg.mode == .inverted) inverted else open;
            return if (g) |h| h(w, it) else true;
        }
    }.f;
}

/// dispatchReq for a fill rule, where no rule allows anything. `always`
/// rules, where no rule allows nothing, go through dispatchAlways.
fn dispatchFill(comptime open: ?FillFn, comptime inverted: ?FillFn) ?FillFn {
    if (open == inverted) return open;
    return &struct {
        fn f(w: *const World, item: Item, it: *const Items) bool {
            const g = if (w.cfg.mode == .inverted) inverted else open;
            return if (g) |h| h(w, item, it) else true;
        }
    }.f;
}

fn dispatchAlways(comptime open: ?FillFn, comptime inverted: ?FillFn) ?FillFn {
    if (open == inverted) return open;
    return &struct {
        fn f(w: *const World, item: Item, it: *const Items) bool {
            const g = if (w.cfg.mode == .inverted) inverted else open;
            return if (g) |h| h(w, item, it) else false;
        }
    }.f;
}

fn dispatchAll(comptime T: type, comptime n: usize, comptime a: [n]?T, comptime b: [n]?T, comptime how: anytype) [n]?T {
    @setEvalBranchQuota(100000);
    var t: [n]?T = undefined;
    for (0..n) |i| t[i] = how(a[i], b[i]);
    return t;
}

pub const kEnter: [kRegionCount]?ReqFn = dispatchAll(ReqFn, kRegionCount, kOpenTables.enter, kInvertedTables.enter, dispatchReq);
pub const kComplete: [kRegionCount]?ReqFn = dispatchAll(ReqFn, kRegionCount, kOpenTables.complete, kInvertedTables.complete, dispatchReq);
pub const kReq: [kLocCount]?ReqFn = dispatchAll(ReqFn, kLocCount, kOpenTables.req, kInvertedTables.req, dispatchReq);
pub const kFill: [kLocCount]?FillFn = dispatchAll(FillFn, kLocCount, kOpenTables.fill, kInvertedTables.fill, dispatchFill);
pub const kAlways: [kLocCount]?FillFn = dispatchAll(FillFn, kLocCount, kOpenTables.always, kInvertedTables.always, dispatchAlways);

/// The dungeon items each region may hold. VT's Inverted regions take them
/// from the Standard ones they extend, so every mode has the same.
pub const kRegionItems: [kRegionCount][]const Item = kOpenTables.region_items;

/// The items placed before the fill. VT's Inverted regions set the same ones
/// the Standard ones do (Ganon's event only moves to another region), so
/// every mode has the same.
pub const kPreplaced: []const Preplaced = kOpenTables.preplaced;

comptime {
    @setEvalBranchQuota(100000);
    for (kOpenTables.region_items, kInvertedTables.region_items) |a, b| {
        if (a.len != b.len) @compileError("Inverted's dungeon items differ");
        for (a, b) |x, y| if (x != y) @compileError("Inverted's dungeon items differ");
    }
    if (kOpenTables.preplaced.len != kInvertedTables.preplaced.len) @compileError("Inverted's placed items differ");
    for (kOpenTables.preplaced) |a| {
        var found = false;
        for (kInvertedTables.preplaced) |b| found = found or (a.loc == b.loc and a.item == b.item);
        if (!found) @compileError("Inverted's placed items differ");
    }
}

test {
    _ = @import("rules_inverted/tests.zig");
}

test "the tables follow the seed's mode" {
    var open = World.init(.{});
    var inverted = World.init(.{ .mode = .inverted });
    var it = Items{};
    // Open's escape is open to everyone; Inverted's needs Link to be Link
    // in the Light World.
    try std.testing.expect(open.canEnter(.escape, &it));
    try std.testing.expect(!inverted.canEnter(.escape, &it));
    // Inverted starts in the Dark World, whose west and south are open.
    try std.testing.expect(inverted.canEnter(.south_dark_world, &it));
    try std.testing.expect(!open.canEnter(.south_dark_world, &it));
    it.add(.rescue_zelda);
    try std.testing.expect(inverted.canAccess(.links_house, &it));
    _ = &open;
    _ = &inverted;
}

test "Inverted moves Ganon, Link's House and two of Death Mountain's items" {
    try std.testing.expectEqual(Region.north_east_light_world, locs.regionIn(.ganon, true));
    try std.testing.expectEqual(Region.north_east_dark_world, locs.regionIn(.ganon, false));
    try std.testing.expectEqual(Region.south_dark_world, locs.regionIn(.links_house, true));
    try std.testing.expectEqual(Region.east_death_mountain, locs.regionIn(.ether_tablet, true));
    try std.testing.expectEqual(Region.east_death_mountain, locs.regionIn(.spectacle_rock, true));
    try std.testing.expectEqual(Region.west_death_mountain, locs.regionIn(.spectacle_rock, false));
}
