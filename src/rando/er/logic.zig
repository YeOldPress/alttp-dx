//! What can be reached in a shuffled world: the Entrance Randomizer's
//! CollectionState (BaseClasses.py, github.com/cassidoxa/
//! ALttPEntranceRandomizer at 8a1ac4d, MIT), over ER's own regions and
//! entrances as the shuffle connected them.
//!
//! A World made with entrance shuffle carries its connections (Links). The
//! rest is worked out from them and cached: the Plan (each mode's regions,
//! which are light and dark world, the rules Rules.py sets), and the Reach
//! for a set of items (the regions open to them, ER's events).
const std = @import("std");
const data = @import("data.zig");
const rules = @import("rules.zig");
const gen = @import("rules_gen.zig");
const world_mod = @import("../world.zig");
const items_mod = @import("../items.zig");
const locs = @import("../locations.zig");
const os = @import("../../os.zig");

const Region = data.Region;
const Ent = data.Ent;
const ErLoc = data.ErLoc;
const World = world_mod.World;
const Config = world_mod.Config;
const Items = items_mod.Items;
const Item = items_mod.Item;
const Loc = locs.Loc;

pub const kEnts = rules.kEnts;
pub const kRegions = rules.kRegions;
pub const kErLocs = rules.kErLocs;
pub const none: u16 = 0xffff;

// ------------------------------------------------------------------- links

/// The way an entrance was connected, as ER's spoiler lists it.
pub const Dir = enum(u8) { entrance, exit, both };

/// One line of ER's spoiler's Entrances: `ent` connected to `to` (an
/// entrance, or a region when `to_region`), one way or both.
pub const Spoil = struct { ent: Ent, to: u16, to_region: bool, dir: Dir };

/// The shuffle's connections: for every entrance the region it leads to and
/// what ER writes to the ROM for it (an overworld door's entrance number, an
/// exit's row in the exit table), and for an exit the door whose outside it
/// comes out of. Each is `none` (or 0xff) until connected.
pub const Links = struct {
    to: [kEnts]u16 = @splat(none),
    target: [kEnts]u8 = @splat(0xff),
    /// An exit: the door it comes out at. A door: the exit it leads to (or
    /// none for a region, a single-entrance cave or a drop's landing).
    via: [kEnts]u16 = @splat(none),
    spoil: [320]Spoil = undefined,
    n_spoil: u16 = 0,
    /// EntranceShuffle.py's checks after the shuffle.
    swamp_patch: bool = false,
    powder_patch: bool = false,
    ganon_at_pyramid: bool = true,
    gt_vanilla: bool = true,
    /// Set once the shuffle's made: a hash of the connections and the
    /// settings, which the Plan cache goes by.
    key: u64 = 0,

    pub fn connected(l: *const Links, e: Ent) ?Region {
        const v = l.to[@intFromEnum(e)];
        return if (v == none) null else @enumFromInt(v);
    }

    pub fn spoiler(l: *const Links) []const Spoil {
        return l.spoil[0..l.n_spoil];
    }
};

// -------------------------------------------------------------------- plan

/// Everything about a shuffled world that doesn't hang on items: the
/// mode's regions, each entrance's region, the entrances into each region,
/// which regions are light world and which dark (mark_light_world_regions),
/// and the rules.
pub const Plan = struct {
    key: u64 = 0,
    inverted: bool = false,
    links: Links = .{},
    defs: *const [kRegions]?data.RegionDef = &data.kOpenRegions,
    /// Each entrance's region in this mode.
    parent: [kEnts]u16 = @splat(none),
    /// Each location's region in this mode.
    loc_region: [kErLocs]u16 = @splat(none),
    /// The entrances into each region, as connected.
    in_at: [kRegions + 1]u16 = @splat(0),
    in_list: [kEnts]Ent = undefined,
    lw: std.StaticBitSet(kRegions) = .empty,
    dw: std.StaticBitSet(kRegions) = .empty,
    /// ER's location for each of the randomizer's.
    er_loc: [locs.kLocs.len]u16 = @splat(none),
    rules: rules.Rules = .{},

    pub fn incoming(p: *const Plan, reg: u16) []const Ent {
        return p.in_list[p.in_at[reg]..p.in_at[reg + 1]];
    }

    /// The first entrance connected into `reg` (`region.entrances[0]`).
    pub fn entranceInto(p: *const Plan, reg: Region) ?Ent {
        const list = p.incoming(@intFromEnum(reg));
        if (list.len == 0) return null;
        return list[0];
    }
};

fn build(p: *Plan, links: *const Links, cfg: Config) void {
    p.* = .{};
    p.key = links.key;
    p.inverted = cfg.inverted();
    p.links = links.*;
    p.defs = if (p.inverted) &data.kInvertedRegions else &data.kOpenRegions;
    for (p.defs, 0..) |maybe, ri| {
        const def = maybe orelse continue;
        for (def.exits) |e| p.parent[@intFromEnum(e)] = @intCast(ri);
        for (def.locs) |l| p.loc_region[@intFromEnum(l)] = @intCast(ri);
    }
    // The entrances into each region, in the order they were connected
    // (ER appends to region.entrances as it connects, so entrances[0] is
    // the first). The spoiler's order is the connection order for the
    // shuffled ones; the rest (mandatory connections) come after.
    var count: [kRegions]u16 = @splat(0);
    for (links.to, 0..) |t, ei| {
        if (t == none or p.parent[ei] == none) continue;
        count[t] += 1;
    }
    var at: u16 = 0;
    for (0..kRegions) |ri| {
        p.in_at[ri] = at;
        at += count[ri];
    }
    p.in_at[kRegions] = at;
    var fill: [kRegions]u16 = @splat(0);
    var order: [kEnts]u16 = undefined;
    var n_order: usize = 0;
    var placed = std.StaticBitSet(kEnts).empty;
    for (links.spoiler()) |sp| {
        const ei = @intFromEnum(sp.ent);
        if (placed.isSet(ei)) continue;
        placed.set(ei);
        order[n_order] = @intCast(ei);
        n_order += 1;
    }
    for (0..kEnts) |ei| {
        if (placed.isSet(ei)) continue;
        order[n_order] = @intCast(ei);
        n_order += 1;
    }
    for (order[0..n_order]) |ei| {
        const t = links.to[ei];
        if (t == none or p.parent[ei] == none) continue;
        p.in_list[p.in_at[t] + fill[t]] = @enumFromInt(ei);
        fill[t] += 1;
    }

    markWorlds(p);
    for (data.kOurLoc, 0..) |ours, i| {
        const l = ours orelse continue;
        p.er_loc[@backingInt(l)] = @intCast(i);
    }
    rules.build(&p.rules, p, cfg);
}

/// mark_light_world_regions (and mark_dark_world_regions, the same): from
/// every light world region, through every exit that doesn't go into a dark
/// world region, everything reached is in the light world; the same for the
/// dark. A cave that crosses over is in both.
fn markWorlds(p: *Plan) void {
    inline for (.{ data.Kind.lw, data.Kind.dw }) |kind| {
        const set = if (kind == .lw) &p.lw else &p.dw;
        const other: data.Kind = if (kind == .lw) .dw else .lw;
        var queue: [kRegions]u16 = undefined;
        var head: usize = 0;
        var tail: usize = 0;
        for (p.defs, 0..) |maybe, ri| {
            const def = maybe orelse continue;
            if (def.kind != kind) continue;
            set.set(ri);
            queue[tail] = @intCast(ri);
            tail += 1;
        }
        while (head < tail) {
            const cur = queue[head];
            head += 1;
            const def = p.defs[cur].?;
            for (def.exits) |e| {
                const t = p.links.to[@intFromEnum(e)];
                if (t == none) continue;
                const tdef = p.defs[t] orelse continue;
                if (tdef.kind == other) continue;
                if (set.isSet(t)) continue;
                set.set(t);
                queue[tail] = t;
                tail += 1;
            }
        }
    }
}

const kPlanCache = 3;
const PlanCache = struct {
    plans: [kPlanCache]Plan = undefined,
    keys: [kPlanCache]u64 = @splat(0),
    next: usize = 0,
};

/// A `T` for each thread. On the Switch, where zig's threadlocal looks for
/// them through a register nothing sets, there's one, which the main thread
/// has to itself: nothing else there makes seeds.
fn PerThread(comptime T: type) type {
    return struct {
        const each = struct {
            threadlocal var v: T = .{};
        };
        const one = struct {
            var v: T = .{};
        };
        fn get() *T {
            return if (os.is_switch) &one.v else &each.v;
        }
    };
}

/// The world's Plan, made when it isn't cached.
pub fn planFor(w: *const World) *const Plan {
    const key = w.er.key;
    const cache = PerThread(PlanCache).get();
    for (cache.keys, 0..) |k, i| {
        if (k == key and k != 0) return &cache.plans[i];
    }
    const i = cache.next;
    cache.next = (cache.next + 1) % kPlanCache;
    cache.keys[i] = 0;
    build(&cache.plans[i], &w.er, w.cfg);
    cache.keys[i] = key;
    return &cache.plans[i];
}

/// The connections' hash, with the settings that change the rules.
pub fn hashLinks(links: *const Links, cfg: Config) u64 {
    var h = std.hash.Wyhash.init(0x45524c4e);
    h.update(std.mem.asBytes(&links.to));
    h.update(std.mem.asBytes(&links.target));
    h.update(&.{ @intFromBool(links.swamp_patch), @intFromBool(links.powder_patch) });
    var c = cfg;
    // Only the settings; what's derived from them stays as it is.
    h.update(std.mem.asBytes(&c));
    const k = h.final();
    return if (k == 0) 1 else k;
}

// ------------------------------------------------------------------- reach

pub const Events = struct {
    aga1: bool = false,
    aga2: bool = false,
    floodgate: bool = false,
    frog: bool = false,
    smith: bool = false,
    purple: bool = false,
};

/// What a set of items can reach: CollectionState.reachable_regions, and the
/// events sweep_for_events would collect.
pub const Reach = struct {
    region: std.StaticBitSet(kRegions) = .empty,
    ev: Events = .{},
    lw_any: bool = false,
    dw_any: bool = false,
};

const kEventLocs = [_]struct { ErLoc, []const u8 }{
    .{ .@"Agahnim 1", "aga1" },
    .{ .@"Agahnim 2", "aga2" },
    .{ .@"Floodgate", "floodgate" },
    .{ .@"Frog", "frog" },
    .{ .@"Missing Smith", "smith" },
    .{ .@"Dark Blacksmith Ruins", "purple" },
};

/// update_reachable_regions and sweep_for_events together, to where
/// nothing more opens: a region's reached when it's always reachable, its
/// can_reach_private says so, or an entrance into it from a reached region
/// passes its rule.
fn compute(plan: *const Plan, w: *const World, it: *const Items, out: *Reach) void {
    out.* = .{};
    const r = &plan.rules;
    useLogic(w);
    var s = rules.State{ .r = r, .plan = plan, .w = w, .it = it, .reach = out };
    var changed = true;
    while (changed) {
        changed = false;
        for (0..kRegions) |ri| {
            if (out.region.isSet(ri)) continue;
            if (plan.defs[ri] == null) continue;
            var ok = r.always_root.isSet(ri);
            if (!ok) if (r.root[ri]) |f| {
                ok = f(&s);
            };
            if (!ok) {
                for (plan.incoming(@intCast(ri))) |e| {
                    const p = plan.parent[@intFromEnum(e)];
                    if (!out.region.isSet(p)) continue;
                    if (r.ent[@intFromEnum(e)].eval(&s)) {
                        ok = true;
                        break;
                    }
                }
            }
            if (ok) {
                out.region.set(ri);
                if (plan.lw.isSet(ri)) out.lw_any = true;
                if (plan.dw.isSet(ri)) out.dw_any = true;
                changed = true;
            }
        }
        if (changed) continue;
        inline for (kEventLocs) |ev| {
            if (!@field(out.ev, ev[1]) and s.reachLoc(ev[0])) {
                @field(out.ev, ev[1]) = true;
                changed = true;
            }
        }
    }
    _ = &s;
}

fn useLogic(w: *const World) void {
    items_mod.logic = .{
        .swordless = w.cfg.swordless(),
        .rupee_bow = w.cfg.rupeeBow(),
        .inverted = w.cfg.inverted(),
        .bottle_magic = w.cfg.bottleMagic(),
    };
}

/// The locations whose items a rule on an entrance may ask after.
const kWatched = blk: {
    var out: []const ErLoc = &.{};
    for (gen.kWatched ++ rules.kTrWatched) |l| {
        if (std.mem.indexOfScalar(ErLoc, out, l) == null) out = out ++ [_]ErLoc{l};
    }
    var t: [out.len]Loc = undefined;
    for (out, 0..) |l, i| t[i] = data.kOurLoc[@intFromEnum(l)].?;
    break :blk t;
};

const ReachKey = struct {
    plan: u64,
    items: Items,
    watched: [kWatched.len]?Item,
};

const kReachCache = 6;
const ReachCache = struct {
    reach: [kReachCache]Reach = undefined,
    keys: [kReachCache]ReachKey = undefined,
    valid: [kReachCache]bool = @splat(false),
    next: usize = 0,
};

fn keyFor(plan: *const Plan, w: *const World, it: *const Items) ReachKey {
    var k = ReachKey{ .plan = plan.key, .items = it.*, .watched = undefined };
    for (kWatched, 0..) |l, i| k.watched[i] = w.itemAt(l);
    return k;
}

/// The Reach for `it` in the world as placed, cached.
pub fn reachFor(plan: *const Plan, w: *const World, it: *const Items) *const Reach {
    const k = keyFor(plan, w, it);
    const cache = PerThread(ReachCache).get();
    for (0..kReachCache) |i| {
        if (cache.valid[i] and std.meta.eql(cache.keys[i], k)) return &cache.reach[i];
    }
    const i = cache.next;
    cache.next = (cache.next + 1) % kReachCache;
    cache.valid[i] = false;
    compute(plan, w, it, &cache.reach[i]);
    cache.keys[i] = k;
    cache.valid[i] = true;
    return &cache.reach[i];
}

/// What `it` reaches in `w`, not cached (the uncle's item rule).
pub fn reachWith(w: *const World, it: *const Items) Reach {
    var out: Reach = .{};
    compute(planFor(w), w, it, &out);
    return out;
}

/// get_all_state(keys=True)'s reach while the rules are still being made:
/// everything had, nothing placed.
pub fn allStateReach(r: *const rules.Rules) Reach {
    var it = Items{};
    for (&it.n) |*n| n.* = 99;
    it.n[@backingInt(Item.shop_key)] = 1;
    it.n[@backingInt(Item.shop_arrow)] = 1;
    var w = World{ .cfg = .{} };
    // The settings the rules ask (medallions aren't placed yet: every one is
    // had anyway).
    w.cfg.mode = switch (r.mode) {
        .open => .open,
        .standard => .standard,
        .inverted => .inverted,
    };
    var out: Reach = .{};
    const plan = r.plan;
    // The rules as they stand: the plan's own table is the one being made.
    compute(plan, &w, &it, &out);
    return out;
}

// --------------------------------------------------------- the World's asks

fn erLoc(plan: *const Plan, loc: Loc) ?ErLoc {
    const v = plan.er_loc[@backingInt(loc)];
    return if (v == none) null else @enumFromInt(v);
}

/// Location.can_reach for one of the randomizer's locations. The few ER
/// doesn't have go by the location ER has where they are: Zelda's by her
/// cell, the pyramid fairy's trades by her cave (and VT's own rule for the
/// trade), the medallions and fountains always.
pub fn canAccess(w: *const World, loc: Loc, it: *const Items) bool {
    const plan = planFor(w);
    const reach = reachFor(plan, w, it);
    var s = rules.State{ .r = &plan.rules, .plan = plan, .w = w, .it = it, .reach = reach };
    useLogic(w);
    const l = erLoc(plan, loc) orelse return switch (loc) {
        .zelda => s.reachLoc(.@"Hyrule Castle - Zelda's Chest"),
        .pyramid_fairy_sword, .pyramid_fairy_bow => s.reachRegion(.@"Pyramid Fairy") and vtReq(w, loc, it),
        else => true,
    };
    return s.reachLoc(l);
}

fn vtReq(w: *const World, loc: Loc, it: *const Items) bool {
    const f = @import("../rules.zig").kReq[@backingInt(loc)] orelse return true;
    return f(w, it);
}

/// Location.can_fill: always_allow, or the region's own (dungeon items at
/// home unless let loose, the World's regionCanFill), the location's item
/// rules, and reach. Standard's uncle also has to hold something that gets
/// Link to the Sanctuary.
pub fn canFill(w: *const World, loc: Loc, item: Item, it: *const Items, check_access: bool) bool {
    const plan = planFor(w);
    const l = erLoc(plan, loc) orelse {
        if (!w.regionCanFill(World.info(loc).region, item)) return false;
        return !check_access or canAccess(w, loc, it);
    };
    const r = &plan.rules;
    if (r.always[@intFromEnum(l)]) |f| {
        const reach = reachFor(plan, w, it);
        const s = rules.State{ .r = r, .plan = plan, .w = w, .it = it, .reach = reach };
        useLogic(w);
        if (f(&s, item)) return true;
    }
    if (!w.regionCanFill(World.info(loc).region, item)) return false;
    if (!r.itemAllowed(l, item)) return false;
    if (loc == .links_uncle and r.mode == .standard and !rules.uncleItemOk(w, item)) return false;
    return !check_access or canAccess(w, loc, it);
}

/// Whether region `reg` of ER's world is open to `it`.
pub fn canReachRegion(w: *const World, reg: Region, it: *const Items) bool {
    const plan = planFor(w);
    return reachFor(plan, w, it).region.isSet(@intFromEnum(reg));
}
