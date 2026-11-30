//! The entrance shuffle itself: EntranceShuffle.py's link_entrances and
//! link_inverted_entrances (github.com/cassidoxa/ALttPEntranceRandomizer at
//! 8a1ac4d, the build alttpr.com runs, MIT), for alttpr.com's five modes:
//! simple, restricted, full, crossed and insanity.
//!
//! The Python works on lists it shuffles, pops from the end of and removes
//! from by value; List does the same here, so each step reads like ER's.
//! The random numbers are this port's own (a stream of the seed's salted
//! for the shuffle), so a seed doesn't shuffle as it does on alttpr.com,
//! but the same seed and settings always shuffle the same.
//!
//! VT runs ER with shuffle_ganon on (its default), so Ganon's Tower and the
//! pyramid's hole are shuffled with the rest.
const std = @import("std");
const data = @import("data.zig");
const logic = @import("logic.zig");
const world_mod = @import("../world.zig");

const Ent = data.Ent;
const Region = data.Region;
const Config = world_mod.Config;
const Mode = @FieldType(Config, "entrance_shuffle");
const Links = logic.Links;
const none = logic.none;

pub const Error = error{ShuffleFailed};

/// A cave: one exit's name (a Python str), or a tuple of its exits.
pub const Cave = struct {
    e: [4]Ent = undefined,
    n: u8 = 0,
    str: bool = false,

    fn of(def: data.CaveDef) Cave {
        var c = Cave{ .str = def.kind == .str };
        for (def.e) |x| c.push(x);
        return c;
    }

    fn one(e: Ent) Cave {
        var c = Cave{ .str = true };
        c.push(e);
        return c;
    }

    fn tuple(list: []const Ent) Cave {
        var c = Cave{};
        for (list) |x| c.push(x);
        return c;
    }

    fn push(c: *Cave, e: Ent) void {
        c.e[c.n] = e;
        c.n += 1;
    }

    pub fn slice(c: *const Cave) []const Ent {
        return c.e[0..c.n];
    }

    fn last(c: Cave) Ent {
        return c.e[c.n - 1];
    }

    /// cave[0:-1]: a tuple of all but the last.
    fn dropLast(c: Cave) Cave {
        var out = Cave{};
        for (c.e[0 .. c.n - 1]) |x| out.push(x);
        return out;
    }

    /// len() of it, taking a str as one exit as Python's len() does not
    /// (connect_caves wraps strs as 1-tuples before measuring).
    fn len(c: Cave) usize {
        return c.n;
    }

    pub fn eql(a: Cave, b: Cave) bool {
        return a.n == b.n and a.str == b.str and std.mem.eql(Ent, a.slice(), b.slice());
    }
};

fn eq(comptime T: type, a: T, b: T) bool {
    if (T == Cave) return a.eql(b);
    return a == b;
}

/// A Python list of `T`: append and pop at the end, remove by value (the
/// first), `in`, shuffle.
pub fn List(comptime T: type) type {
    return struct {
        buf: [240]T = undefined,
        n: usize = 0,

        const Self = @This();

        fn from(xs: []const T) Self {
            var l = Self{};
            l.extend(xs);
            return l;
        }

        fn items(l: *const Self) []const T {
            return l.buf[0..l.n];
        }

        fn append(l: *Self, x: T) void {
            l.buf[l.n] = x;
            l.n += 1;
        }

        fn extend(l: *Self, xs: []const T) void {
            for (xs) |x| l.append(x);
        }

        fn pop(l: *Self) Error!T {
            if (l.n == 0) return Error.ShuffleFailed;
            l.n -= 1;
            return l.buf[l.n];
        }

        fn index(l: *const Self, x: T) ?usize {
            for (l.items(), 0..) |y, i| if (eq(T, x, y)) return i;
            return null;
        }

        fn has(l: *const Self, x: T) bool {
            return l.index(x) != null;
        }

        fn removeAt(l: *Self, i: usize) T {
            const x = l.buf[i];
            std.mem.copyForwards(T, l.buf[i .. l.n - 1], l.buf[i + 1 .. l.n]);
            l.n -= 1;
            return x;
        }

        fn remove(l: *Self, x: T) Error!void {
            const i = l.index(x) orelse return Error.ShuffleFailed;
            _ = l.removeAt(i);
        }

        /// list.remove that doesn't mind the value's not there (the
        /// `if x in list: list.remove(x)` ER writes).
        fn discard(l: *Self, x: T) void {
            if (l.index(x)) |i| _ = l.removeAt(i);
        }

        fn shuffle(l: *Self, rng: std.Random) void {
            rng.shuffle(T, l.buf[0..l.n]);
        }

        fn choice(l: *const Self, rng: std.Random) Error!T {
            if (l.n == 0) return Error.ShuffleFailed;
            return l.buf[rng.uintLessThan(usize, l.n)];
        }

        /// `[x for x in l if x in other]`.
        fn keepIn(l: *Self, other: []const T) void {
            var out = Self{};
            for (l.items()) |x| {
                for (other) |y| if (eq(T, x, y)) {
                    out.append(x);
                    break;
                };
            }
            l.* = out;
        }

        /// `[x for x in l if x not in other]`.
        fn dropIn(l: *Self, other: []const T) void {
            var out = Self{};
            outer: for (l.items()) |x| {
                for (other) |y| if (eq(T, x, y)) continue :outer;
                out.append(x);
            }
            l.* = out;
        }
    };
}

const Ents = List(Ent);
const Caves = List(Cave);

fn ents(xs: []const Ent) Ents {
    return Ents.from(xs);
}

fn cat(lists: []const []const Ent) Ents {
    var l = Ents{};
    for (lists) |x| l.extend(x);
    return l;
}

// ---------------------------------------------------------------- the world

/// The world being shuffled: the connections so far, the mode's regions,
/// and the random numbers.
const Linker = struct {
    links: Links = .{},
    rng: std.Random,
    inverted: bool,
    standard: bool,
    defs: *const [logic.kRegions]?data.RegionDef,
    parent: [logic.kEnts]u16 = @splat(none),

    fn init(rng: std.Random, cfg: Config) Linker {
        var k = Linker{
            .rng = rng,
            .inverted = cfg.inverted(),
            .standard = cfg.mode == .standard,
            .defs = if (cfg.inverted()) &data.kInvertedRegions else &data.kOpenRegions,
        };
        for (k.defs, 0..) |maybe, ri| {
            const def = maybe orelse continue;
            for (def.exits) |e| k.parent[@intFromEnum(e)] = @intCast(ri);
        }
        return k;
    }

    fn parentOf(k: *const Linker, e: Ent) u16 {
        const p = k.parent[@intFromEnum(e)];
        if (p == none) @panic("ER entrance outside this world");
        return p;
    }

    fn randint01(k: *Linker) u1 {
        return k.rng.int(u1);
    }

    fn spoil(k: *Linker, e: Ent, to: u16, to_region: bool, dir: logic.Dir) void {
        // set_entrance keys on (entrance, direction): a second one replaces
        // the first where it stood.
        for (k.links.spoil[0..k.links.n_spoil]) |*sp| {
            if (sp.ent == e and sp.dir == dir) {
                sp.* = .{ .ent = e, .to = to, .to_region = to_region, .dir = dir };
                return;
            }
        }
        k.links.spoil[k.links.n_spoil] = .{ .ent = e, .to = to, .to_region = to_region, .dir = dir };
        k.links.n_spoil += 1;
    }

    /// connect_simple: an entrance that just leads somewhere.
    fn simple(k: *Linker, e: Ent, reg: Region) void {
        k.links.to[@intFromEnum(e)] = @intFromEnum(reg);
    }

    /// connect_entrance to a region: a single-entrance cave or a drop's
    /// landing, written as the region's entrance number.
    fn entranceRegion(k: *Linker, e: Ent, reg: Region) void {
        const i = @intFromEnum(e);
        k.links.to[i] = @intFromEnum(reg);
        k.links.target[i] = data.kExitIdRegion[@intFromEnum(reg)] orelse 0xff;
        k.links.via[i] = none;
        k.spoil(e, @intFromEnum(reg), true, .entrance);
    }

    /// connect_entrance to an exit: the door leads into the exit's region,
    /// written as the exit's entrance number.
    fn entranceExit(k: *Linker, e: Ent, exit: Ent) void {
        const i = @intFromEnum(e);
        k.links.to[i] = k.parentOf(exit);
        k.links.target[i] = (data.kExitIdEnt[@intFromEnum(exit)] orelse @panic("exit without id")).entrance orelse 0xff;
        k.links.via[i] = @intFromEnum(exit);
        k.spoil(e, @intFromEnum(exit), false, .entrance);
    }

    /// connect_exit: the exit comes out at the door `e`.
    fn exitTo(k: *Linker, exit: Ent, e: Ent) void {
        const i = @intFromEnum(exit);
        k.links.to[i] = k.parentOf(e);
        k.links.target[i] = (data.kExitIdEnt[i] orelse @panic("exit without id")).exit;
        k.links.via[i] = @intFromEnum(e);
        k.spoil(e, i, false, .exit);
    }

    /// connect_two_way.
    fn twoWay(k: *Linker, e: Ent, exit: Ent) void {
        const ei = @intFromEnum(e);
        const xi = @intFromEnum(exit);
        const id = data.kExitIdEnt[xi] orelse @panic("exit without id");
        k.links.to[ei] = k.parentOf(exit);
        k.links.target[ei] = id.entrance orelse 0xff;
        k.links.via[ei] = xi;
        k.links.to[xi] = k.parentOf(e);
        k.links.target[xi] = id.exit;
        k.links.via[xi] = ei;
        k.spoil(e, xi, false, .both);
    }

    fn connectedTo(k: *const Linker, e: Ent) ?Region {
        return k.links.connected(e);
    }

    // ------------------------------------------------------- the helpers

    /// connect_random.
    fn random(k: *Linker, exits: []const Ent, targets: []const Ent, two_way: bool) void {
        var t = ents(targets);
        t.shuffle(k.rng);
        for (exits, t.items()) |e, x| {
            if (two_way) k.twoWay(e, x) else k.entranceExit(e, x);
        }
    }

    fn randomRegions(k: *Linker, exits: []const Ent, targets: []const Region) void {
        var t = List(Region).from(targets);
        t.shuffle(k.rng);
        for (exits, t.items()) |e, r| k.entranceRegion(e, r);
    }

    /// connect_doors: each door, popped, to a target, popped.
    fn doors(k: *Linker, ds: *Ents, targets: *List(Region)) Error!void {
        ds.shuffle(k.rng);
        targets.shuffle(k.rng);
        while (ds.n > 0) {
            const d = try ds.pop();
            const t = try targets.pop();
            k.entranceRegion(d, t);
        }
    }

    fn door(k: *Linker, d: Ent, t: Region) Error!void {
        var ds = Ents.from(&.{d});
        var ts = List(Region).from(&.{t});
        try k.doors(&ds, &ts);
    }

    /// connect_caves: the caves with the most exits first, each into the
    /// light or the dark world's doors at random (the other when it won't
    /// fit).
    fn caves(k: *Linker, lw: *Ents, dw: *Ents, cs: *Caves) Error!void {
        lw.shuffle(k.rng);
        dw.shuffle(k.rng);
        cs.shuffle(k.rng);
        while (cs.n > 0) {
            var best: usize = 0;
            var best_len: usize = 0;
            for (cs.items(), 0..) |c, i| {
                if (c.len() > best_len) {
                    best = i;
                    best_len = c.len();
                }
            }
            const c = cs.removeAt(best);
            var target = if (k.randint01() == 0) lw else dw;
            if (target.n < c.len()) target = if (target == dw) lw else dw;
            for (c.slice()) |x| k.twoWay(try target.pop(), x);
        }
    }

    /// skull_woods_shuffle.
    fn skullWoods(k: *Linker) void {
        k.randomRegions(&.{ .@"Skull Woods First Section Hole (East)", .@"Skull Woods First Section Hole (West)", .@"Skull Woods First Section Hole (North)", .@"Skull Woods Second Section Hole" }, &.{ .@"Skull Woods First Section (Left)", .@"Skull Woods First Section (Right)", .@"Skull Woods First Section (Top)", .@"Skull Woods Second Section (Drop)" });
        k.random(&.{ .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)", .@"Skull Woods Second Section Door (West)" }, &.{ .@"Skull Woods First Section Exit", .@"Skull Woods Second Section Exit (East)", .@"Skull Woods Second Section Exit (West)" }, true);
    }

    /// simple_shuffle_dungeons: the one-door dungeons among themselves,
    /// and the four-door ones (Desert, Turtle Rock, and in Open Hyrule
    /// Castle with Agahnim's Tower) as wholes.
    fn simpleDungeons(k: *Linker) void {
        k.skullWoods();
        var d_in = Ents.from(&.{ .@"Eastern Palace", .@"Tower of Hera", .@"Thieves Town", .@"Skull Woods Final Section", .@"Palace of Darkness", .@"Ice Palace", .@"Misery Mire", .@"Swamp Palace" });
        var d_out = Ents.from(&.{ .@"Eastern Palace Exit", .@"Tower of Hera Exit", .@"Thieves Town Exit", .@"Skull Woods Final Section Exit", .@"Palace of Darkness Exit", .@"Ice Palace Exit", .@"Misery Mire Exit", .@"Swamp Palace Exit" });
        if (!k.inverted) {
            // shuffle_ganon
            d_in.append(.@"Ganons Tower");
            d_out.append(.@"Ganons Tower Exit");
        } else {
            d_in.append(.@"Inverted Agahnims Tower");
            d_out.append(.@"Inverted Agahnims Tower Exit");
        }
        k.random(d_in.items(), d_out.items(), true);

        const D = enum { desert, turtle_rock, hyrule_castle };
        var multi = List(D).from(&.{ .desert, .turtle_rock });
        // mode open, or inverted with shuffle_ganon
        const hc_shuffled = !k.standard;
        if (hc_shuffled) multi.append(.hyrule_castle);
        multi.shuffle(k.rng);
        const dp = multi.buf[0];
        const tr = multi.buf[1];
        const hc: D = if (!hc_shuffled) .hyrule_castle else multi.buf[2];

        const at_tower: Ent = if (k.inverted) .@"Inverted Ganons Tower" else .@"Agahnims Tower";
        const at_exit: Ent = if (k.inverted) .@"Inverted Ganons Tower Exit" else .@"Agahnims Tower Exit";
        // Hyrule Castle's four.
        switch (hc) {
            .hyrule_castle => {
                k.twoWay(.@"Hyrule Castle Entrance (South)", .@"Hyrule Castle Exit (South)");
                k.twoWay(.@"Hyrule Castle Entrance (East)", .@"Hyrule Castle Exit (East)");
                k.twoWay(.@"Hyrule Castle Entrance (West)", .@"Hyrule Castle Exit (West)");
                k.twoWay(at_tower, at_exit);
            },
            .desert => {
                k.twoWay(.@"Desert Palace Entrance (South)", .@"Hyrule Castle Exit (South)");
                k.twoWay(.@"Desert Palace Entrance (East)", .@"Hyrule Castle Exit (East)");
                k.twoWay(.@"Desert Palace Entrance (West)", .@"Hyrule Castle Exit (West)");
                k.twoWay(.@"Desert Palace Entrance (North)", at_exit);
            },
            .turtle_rock => if (!k.inverted) {
                k.twoWay(.@"Turtle Rock", .@"Hyrule Castle Exit (South)");
                k.twoWay(.@"Turtle Rock Isolated Ledge Entrance", .@"Hyrule Castle Exit (East)");
                k.twoWay(.@"Dark Death Mountain Ledge (West)", .@"Hyrule Castle Exit (West)");
                k.twoWay(.@"Dark Death Mountain Ledge (East)", at_exit);
            } else {
                k.twoWay(.@"Turtle Rock", .@"Hyrule Castle Exit (South)");
                k.twoWay(.@"Turtle Rock Isolated Ledge Entrance", at_exit);
                k.twoWay(.@"Dark Death Mountain Ledge (West)", .@"Hyrule Castle Exit (West)");
                k.twoWay(.@"Dark Death Mountain Ledge (East)", .@"Hyrule Castle Exit (East)");
            },
        }
        // Desert's.
        switch (dp) {
            .hyrule_castle => {
                k.twoWay(.@"Hyrule Castle Entrance (South)", .@"Desert Palace Exit (South)");
                k.twoWay(.@"Hyrule Castle Entrance (East)", .@"Desert Palace Exit (East)");
                k.twoWay(.@"Hyrule Castle Entrance (West)", .@"Desert Palace Exit (West)");
                k.twoWay(at_tower, .@"Desert Palace Exit (North)");
            },
            .desert => {
                k.twoWay(.@"Desert Palace Entrance (South)", .@"Desert Palace Exit (South)");
                k.twoWay(.@"Desert Palace Entrance (East)", .@"Desert Palace Exit (East)");
                k.twoWay(.@"Desert Palace Entrance (West)", .@"Desert Palace Exit (West)");
                k.twoWay(.@"Desert Palace Entrance (North)", .@"Desert Palace Exit (North)");
            },
            .turtle_rock => {
                k.twoWay(.@"Turtle Rock", .@"Desert Palace Exit (South)");
                k.twoWay(.@"Turtle Rock Isolated Ledge Entrance", .@"Desert Palace Exit (East)");
                k.twoWay(.@"Dark Death Mountain Ledge (West)", .@"Desert Palace Exit (West)");
                k.twoWay(.@"Dark Death Mountain Ledge (East)", .@"Desert Palace Exit (North)");
            },
        }
        // Turtle Rock's.
        switch (tr) {
            .hyrule_castle => {
                k.twoWay(.@"Hyrule Castle Entrance (South)", .@"Turtle Rock Exit (Front)");
                k.twoWay(.@"Hyrule Castle Entrance (East)", .@"Turtle Rock Ledge Exit (East)");
                k.twoWay(.@"Hyrule Castle Entrance (West)", .@"Turtle Rock Ledge Exit (West)");
                k.twoWay(at_tower, .@"Turtle Rock Isolated Ledge Exit");
            },
            .desert => {
                k.twoWay(.@"Desert Palace Entrance (South)", .@"Turtle Rock Exit (Front)");
                k.twoWay(.@"Desert Palace Entrance (North)", .@"Turtle Rock Ledge Exit (East)");
                k.twoWay(.@"Desert Palace Entrance (West)", .@"Turtle Rock Ledge Exit (West)");
                k.twoWay(.@"Desert Palace Entrance (East)", .@"Turtle Rock Isolated Ledge Exit");
            },
            .turtle_rock => {
                k.twoWay(.@"Turtle Rock", .@"Turtle Rock Exit (Front)");
                k.twoWay(.@"Turtle Rock Isolated Ledge Entrance", .@"Turtle Rock Isolated Ledge Exit");
                k.twoWay(.@"Dark Death Mountain Ledge (West)", .@"Turtle Rock Ledge Exit (West)");
                k.twoWay(.@"Dark Death Mountain Ledge (East)", .@"Turtle Rock Ledge Exit (East)");
            },
        }
    }

    /// scramble_holes (and scramble_inverted_holes): the drops and the
    /// doors beside them, as pairs, the Sanctuary's among them, and with
    /// shuffle_ganon the pyramid's.
    fn holes(k: *Linker, crossed: bool) Error!void {
        const Pair = struct { Ent, Ent };
        const Target = struct { Ent, Region };
        var entrances = List(Pair).from(&.{
            .{ .@"Kakariko Well Cave", .@"Kakariko Well Drop" },
            .{ .@"Bat Cave Cave", .@"Bat Cave Drop" },
            .{ .@"North Fairy Cave", .@"North Fairy Cave Drop" },
            .{ .@"Lost Woods Hideout Stump", .@"Lost Woods Hideout Drop" },
            .{ .@"Lumberjack Tree Cave", .@"Lumberjack Tree Tree" },
            .{ .@"Sanctuary", .@"Sanctuary Grave" },
        });
        var targets = List(Target).from(&.{
            .{ .@"Kakariko Well Exit", .@"Kakariko Well (top)" },
            .{ .@"Bat Cave Exit", .@"Bat Cave (right)" },
            .{ .@"North Fairy Cave Exit", .@"North Fairy Cave" },
            .{ .@"Lost Woods Hideout Exit", .@"Lost Woods Hideout (top)" },
            .{ .@"Lumberjack Tree Exit", .@"Lumberjack Tree (top)" },
        });
        // shuffle_ganon
        targets.append(.{ .@"Pyramid Exit", .@"Pyramid" });
        if (k.standard and !k.inverted) {
            // The uncle's cave doesn't move.
            k.twoWay(.@"Hyrule Castle Secret Entrance Stairs", .@"Hyrule Castle Secret Entrance Exit");
            k.entranceRegion(.@"Hyrule Castle Secret Entrance Drop", .@"Hyrule Castle Secret Entrance");
        } else {
            entrances.append(.{ .@"Hyrule Castle Secret Entrance Stairs", .@"Hyrule Castle Secret Entrance Drop" });
            targets.append(.{ .@"Hyrule Castle Secret Entrance Exit", .@"Hyrule Castle Secret Entrance" });
        }
        // The Sanctuary only goes down the pyramid's hole in crossed.
        if (crossed) targets.append(.{ .@"Sanctuary Exit", .@"Sewer Drop" });
        targets.shuffle(k.rng);
        const pt = try targets.pop();
        const pyramid_door: Ent = if (k.inverted) .@"Inverted Pyramid Entrance" else .@"Pyramid Entrance";
        const pyramid_hole: Ent = if (k.inverted) .@"Inverted Pyramid Hole" else .@"Pyramid Hole";
        k.twoWay(pyramid_door, pt[0]);
        k.entranceRegion(pyramid_hole, pt[1]);
        if (!crossed) targets.append(.{ .@"Sanctuary Exit", .@"Sewer Drop" });
        targets.shuffle(k.rng);
        for (entrances.items()) |p| {
            const t = try targets.pop();
            k.twoWay(p[0], t[0]);
            k.entranceRegion(p[1], t[1]);
        }
    }

    /// connect_mandatory_exits: each door that has to be a way out (a
    /// ledge you can only leave by a cave) gets a cave's last exit, and the
    /// rest of that cave somewhere you can get to.
    fn mandatory(k: *Linker, entrances: *Ents, cs: *Caves, must: *Ents) Error!void {
        entrances.shuffle(k.rng);
        cs.shuffle(k.rng);
        const inv = &g_invalid;
        inv.reset(if (k.inverted) &data.Inverted_Must_Exit_Invalid_Connections else &data.Must_Exit_Invalid_Connections);
        var inv_cave = CaveSets{};

        if (k.inverted) {
            for (0..logic.kEnts) |ei| {
                if (!inv.present.isSet(ei)) continue;
                const e: Ent = @enumFromInt(ei);
                if (k.connectedTo(e) == .@"Inverted Agahnims Tower") {
                    const src = inv.sets[ei];
                    var it = src.iterator(.{});
                    while (it.next()) |x| {
                        const s = inv.get(@enumFromInt(x));
                        s.set(@intFromEnum(Ent.@"Inverted Ganons Tower"));
                        s.set(@intFromEnum(Ent.@"Hyrule Castle Entrance (West)"));
                        s.set(@intFromEnum(Ent.@"Hyrule Castle Entrance (East)"));
                    }
                    break;
                }
            }
        }

        var used = Caves{};
        var required: usize = 0;
        while (must.n > 0) {
            const exit = try must.pop();
            var cave: ?Cave = null;
            for (cs.items()) |c| {
                if (!c.str and (used.has(c) or c.len() + required + 1 < entrances.n)) {
                    cave = c;
                    break;
                }
            }
            const cv = cave orelse return Error.ShuffleFailed;
            k.twoWay(exit, cv.last());
            if (cv.n == 2) {
                const bad = inv.get(exit).*;
                const bad_cave = inv_cave.get(cv).*;
                const entrance = try lastNotIn(entrances, &bad, &bad_cave);
                try entrances.remove(entrance);
                k.twoWay(entrance, cv.e[0]);
                if (used.has(cv)) {
                    required -= 2;
                    try used.remove(cv);
                }
                if (inv.present.isSet(@intFromEnum(entrance))) {
                    const src = inv.sets[@intFromEnum(entrance)];
                    var it = src.iterator(.{});
                    const add = inv.sets[@intFromEnum(exit)].unionWith(inv_cave.get(cv).*);
                    while (it.next()) |x| {
                        const s = inv.get(@enumFromInt(x));
                        s.* = s.unionWith(add);
                    }
                }
            } else if (cv.last() == .@"Spectacle Rock Cave Exit") {
                // Spectacle Rock only has one exit.
                var cave_entrances: [3]Ent = undefined;
                var n_ce: usize = 0;
                for (cv.e[0 .. cv.n - 1]) |cave_exit| {
                    const bad = inv.get(exit).*;
                    const entrance = try lastNotIn(entrances, &bad, null);
                    cave_entrances[n_ce] = entrance;
                    n_ce += 1;
                    try entrances.remove(entrance);
                    k.twoWay(entrance, cave_exit);
                    if (!inv.present.isSet(@intFromEnum(entrance))) inv.get(exit).* = .empty;
                }
                var all_in = true;
                for (cave_entrances[0..n_ce]) |ce| all_in = all_in and inv.present.isSet(@intFromEnum(ce));
                if (all_in) {
                    const new = inv.get(cave_entrances[0]).intersectWith(inv.get(cave_entrances[1]).*);
                    var it = new.iterator(.{});
                    const add = inv.get(exit).*;
                    while (it.next()) |x| {
                        const s = inv.get(@enumFromInt(x));
                        s.* = s.unionWith(add);
                    }
                }
            } else {
                // Save for later, so its other exits can go anywhere.
                if (used.has(cv)) {
                    required -= 1;
                    try used.remove(cv);
                } else {
                    required += cv.n - 1;
                }
                const rest = cv.dropLast();
                cs.append(rest);
                cs.shuffle(k.rng);
                used.append(rest);
                const merged = inv_cave.get(cv).unionWith(inv.get(exit).*);
                inv_cave.get(rest).* = merged;
            }
            try cs.remove(cv);
        }
        for (used.items()) |cv| {
            if (!cs.has(cv)) continue;
            for (cv.slice()) |cave_exit| {
                const bad_cave = inv_cave.get(cv).*;
                const entrance = try lastNotIn(entrances, null, &bad_cave);
                inv_cave.get(cv).* = .empty;
                try entrances.remove(entrance);
                k.twoWay(entrance, cave_exit);
            }
            try cs.remove(cv);
        }
    }
};

const EntSet = std.StaticBitSet(logic.kEnts);

/// `next(e for e in entrances[::-1] if e not in a and e not in b)`.
fn lastNotIn(entrances: *const Ents, a: ?*const EntSet, b: ?*const EntSet) Error!Ent {
    var i = entrances.n;
    while (i > 0) {
        i -= 1;
        const e = entrances.buf[i];
        const ei = @intFromEnum(e);
        if (a) |s| if (s.isSet(ei)) continue;
        if (b) |s| if (s.isSet(ei)) continue;
        return e;
    }
    return Error.ShuffleFailed;
}

/// Must_Exit_Invalid_Connections as connect_mandatory_exits uses it: a
/// defaultdict(set), where looking a key up adds it.
const InvalidSets = struct {
    present: EntSet = .empty,
    sets: [logic.kEnts]EntSet = undefined,

    fn reset(s: *InvalidSets, from: []const struct { Ent, []const Ent }) void {
        s.present = .empty;
        for (from) |row| {
            const i = @intFromEnum(row[0]);
            s.present.set(i);
            s.sets[i] = .empty;
            for (row[1]) |x| s.sets[i].set(@intFromEnum(x));
        }
    }

    fn get(s: *InvalidSets, e: Ent) *EntSet {
        const i = @intFromEnum(e);
        if (!s.present.isSet(i)) {
            s.present.set(i);
            s.sets[i] = .empty;
        }
        return &s.sets[i];
    }
};

var g_invalid: InvalidSets = .{};

/// invalid_cave_connections: a defaultdict(set) keyed by cave.
const CaveSets = struct {
    keys: [32]Cave = undefined,
    sets: [32]EntSet = undefined,
    n: usize = 0,

    fn get(s: *CaveSets, c: Cave) *EntSet {
        for (s.keys[0..s.n], 0..) |k, i| if (k.eql(c)) return &s.sets[i];
        s.keys[s.n] = c;
        s.sets[s.n] = .empty;
        s.n += 1;
        return &s.sets[s.n - 1];
    }
};

// ----------------------------------------------------------- the caves

fn caveList(defs: []const data.CaveDef) Caves {
    var l = Caves{};
    for (defs) |d| l.append(Cave.of(d));
    return l;
}

/// unbias_some_entrances: the lists among the caves put in a random order
/// (tuples stay as they are), Paradox Cave's bottom exit never first, and
/// Turtle Rock's east ledge exit always first.
fn unbias(rng: std.Random, dungeon: *Caves, cave: *Caves, old_man: *Caves, three: *Caves, kinds: anytype) Error!void {
    inline for (.{ dungeon, cave, old_man, three }, kinds) |list, ks| {
        for (list.buf[0..list.n], 0..) |*c, i| {
            if (ks[i] == .list) rng.shuffle(Ent, c.e[0..c.n]);
        }
    }
    if (three.buf[1].e[0] == .@"Paradox Cave Exit (Bottom)") {
        const i = rng.intRangeAtMost(usize, 1, 2);
        three.buf[1].e[0] = three.buf[1].e[i];
        three.buf[1].e[i] = .@"Paradox Cave Exit (Bottom)";
    }
    const tr = &dungeon.buf[dungeon.n - 1];
    const at = std.mem.indexOfScalar(Ent, tr.e[0..tr.n], .@"Turtle Rock Ledge Exit (East)") orelse return Error.ShuffleFailed;
    if (at != 0) {
        tr.e[at] = tr.e[0];
        tr.e[0] = .@"Turtle Rock Ledge Exit (East)";
    }
}

fn kindsOf(comptime defs: []const data.CaveDef) [defs.len]@TypeOf(defs[0].kind) {
    var out: [defs.len]@TypeOf(defs[0].kind) = undefined;
    for (defs, 0..) |d, i| out[i] = d.kind;
    return out;
}

fn regions(xs: []const Region) List(Region) {
    return List(Region).from(xs);
}

// --------------------------------------------------------------- the modes

fn removeFromEither(lw: *Ents, dw: *Ents, e: Ent) void {
    lw.discard(e);
    dw.discard(e);
}

/// link_entrances, for the open (and Standard and Retro) world.
fn linkOpen(k: *Linker, mode: Mode) Error!void {
    k.twoWay(.@"Links House", .@"Links House Exit");
    k.exitTo(.@"Chris Houlihan Room Exit", .@"Links House");

    var dungeon_exits = caveList(&data.Dungeon_Exits_Base);
    var cave_exits = caveList(&data.Cave_Exits_Base);
    var old_man_house = caveList(&data.Old_Man_House_Base);
    var three_exits = caveList(&data.Cave_Three_Exits_Base);
    try unbias(k.rng, &dungeon_exits, &cave_exits, &old_man_house, &three_exits, .{
        comptime kindsOf(&data.Dungeon_Exits_Base),
        comptime kindsOf(&data.Cave_Exits_Base),
        comptime kindsOf(&data.Old_Man_House_Base),
        comptime kindsOf(&data.Cave_Three_Exits_Base),
    });
    for (data.mandatory_connections) |c| k.simple(c[0], c[1]);

    const single_targets: []const Region = &data.Single_Cave_Targets;

    switch (mode) {
        .none => unreachable,
        .simple => {
            k.simpleDungeons();
            var old_man = ents(&data.Old_Man_Entrances);
            var cs = cave_exits;
            var single = ents(&data.Single_Cave_Doors);
            var bomb_doors = ents(&data.Bomb_Shop_Single_Cave_Doors);
            var smith_doors = ents(&data.Blacksmith_Single_Cave_Doors);
            var targets = regions(single_targets);

            // The two-door caves as pairs, the ones with a way they go first.
            var two = List([]const Ent).from(&data.Two_Door_Caves_Directional);
            two.shuffle(k.rng);
            cs.shuffle(k.rng);
            while (two.n > 0) {
                const pair = try two.pop();
                const c = try cs.pop();
                k.twoWay(pair[0], c.e[0]);
                k.twoWay(pair[1], c.e[1]);
            }
            two = List([]const Ent).from(&data.Two_Door_Caves);
            two.shuffle(k.rng);
            while (two.n > 0) {
                const pair = try two.pop();
                const c = try cs.pop();
                k.twoWay(pair[0], c.e[0]);
                k.twoWay(pair[1], c.e[1]);
            }
            // Only the Light World's Death Mountain doors are left: the old
            // man first, who has few places to go.
            var remaining = ents(&.{ .@"Old Man Cave (West)", .@"Old Man House (Bottom)", .@"Death Mountain Return Cave (West)", .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"Paradox Cave (Top)", .@"Fairy Ascension Cave (Bottom)", .@"Fairy Ascension Cave (Top)", .@"Spiral Cave", .@"Spiral Cave (Bottom)" });
            old_man.shuffle(k.rng);
            const old_man_exit = try old_man.pop();
            remaining.extend(old_man.items());
            remaining.shuffle(k.rng);
            const old_man_entrance = try remaining.pop();
            k.twoWay(old_man_entrance, .@"Old Man Cave Exit (West)");
            k.twoWay(old_man_exit, .@"Old Man Cave Exit (East)");
            cs.extend(old_man_house.items());
            cs.extend(three_exits.items());
            var empty = Ents{};
            try k.caves(&remaining, &empty, &cs);
            try k.holes(false);
            // The blacksmith, then the bomb shop, each with few places.
            smith_doors.shuffle(k.rng);
            const smith = try smith_doors.pop();
            k.entranceRegion(smith, .@"Blacksmiths Hut");
            bomb_doors.extend(smith_doors.items());
            bomb_doors.shuffle(k.rng);
            const bomb = try bomb_doors.pop();
            k.entranceRegion(bomb, .@"Big Bomb Shop");
            single.extend(bomb_doors.items());
            // The tavern's back door can't be shuffled yet.
            try k.door(.@"Tavern North", .@"Tavern");
            try k.doors(&single, &targets);
        },
        .restricted => {
            k.simpleDungeons();
            var lw = cat(&.{ &data.LW_Entrances, &data.LW_Single_Cave_Doors, &data.Old_Man_Entrances });
            var dw = cat(&.{ &data.DW_Entrances, &data.DW_Single_Cave_Doors });
            var dw_must = ents(&data.DW_Entrances_Must_Exit);
            var old_man = ents(&data.Old_Man_Entrances);
            var cs = cave_exits;
            cs.extend(three_exits.items());
            var bomb_doors = cat(&.{ &data.Bomb_Shop_Single_Cave_Doors, &data.Bomb_Shop_Multi_Cave_Doors });
            var smith_doors = cat(&.{ &data.Blacksmith_Single_Cave_Doors, &data.Blacksmith_Multi_Cave_Doors });
            var targets = regions(single_targets);

            try k.door(.@"Tavern North", .@"Tavern");
            // In restricted, the only mandatory exits are in the dark world.
            try k.mandatory(&dw, &cs, &dw_must);
            // The old man's exit from a few doors; his entrance anywhere.
            old_man.keepIn(lw.items());
            old_man.shuffle(k.rng);
            const old_man_exit = try old_man.pop();
            k.twoWay(old_man_exit, .@"Old Man Cave Exit (East)");
            try lw.remove(old_man_exit);
            try placeSmithAndBomb(k, &lw, &dw, &smith_doors, &bomb_doors, .@"Big Bomb Shop");
            lw.shuffle(k.rng);
            const old_man_entrance = try lw.pop();
            k.twoWay(old_man_entrance, .@"Old Man Cave Exit (West)");
            var empty = Ents{};
            var omh = old_man_house;
            try k.caves(&lw, &empty, &omh);
            try k.caves(&lw, &dw, &cs);
            try k.holes(false);
            var rest = lw;
            rest.extend(dw.items());
            try k.doors(&rest, &targets);
        },
        .full => {
            k.skullWoods();
            var lw = cat(&.{ &data.LW_Entrances, &data.LW_Dungeon_Entrances, &data.LW_Single_Cave_Doors, &data.Old_Man_Entrances });
            var dw = cat(&.{ &data.DW_Entrances, &data.DW_Dungeon_Entrances, &data.DW_Single_Cave_Doors });
            var dw_must = cat(&.{ &data.DW_Entrances_Must_Exit, &data.DW_Dungeon_Entrances_Must_Exit });
            var lw_must = ents(&data.LW_Dungeon_Entrances_Must_Exit);
            var old_man = cat(&.{ &data.Old_Man_Entrances, &.{.@"Tower of Hera"} });
            var cs = cave_exits;
            cs.extend(dungeon_exits.items());
            cs.extend(three_exits.items());
            var bomb_doors = cat(&.{ &data.Bomb_Shop_Single_Cave_Doors, &data.Bomb_Shop_Multi_Cave_Doors });
            var smith_doors = cat(&.{ &data.Blacksmith_Single_Cave_Doors, &data.Blacksmith_Multi_Cave_Doors });
            var targets = regions(single_targets);
            const omh = old_man_house.buf[0];

            try k.door(.@"Tavern North", .@"Tavern");
            if (k.standard) {
                k.twoWay(.@"Hyrule Castle Entrance (South)", .@"Hyrule Castle Exit (South)");
            } else {
                cs.append(hyruleCastleExits(k));
                lw.append(.@"Hyrule Castle Entrance (South)");
            }
            // shuffle_ganon
            dw.append(.@"Ganons Tower");
            cs.append(Cave.one(.@"Ganons Tower Exit"));

            // Which world's requirements first, at random, for a better
            // spread of dungeons; the old man's house goes in with the
            // light world's, so it can always lead to the desert one way.
            if (k.randint01() == 0) {
                cs.append(omh);
                try k.mandatory(&lw, &cs, &lw_must);
                if (cs.has(omh)) {
                    try cs.remove(omh);
                    var empty = Ents{};
                    var o = Caves.from(&.{omh});
                    try k.caves(&lw, &empty, &o);
                }
                try k.mandatory(&dw, &cs, &dw_must);
            } else {
                try k.mandatory(&dw, &cs, &dw_must);
                cs.append(omh);
                try k.mandatory(&lw, &cs, &lw_must);
                if (cs.has(omh)) {
                    try cs.remove(omh);
                    var empty = Ents{};
                    var o = Caves.from(&.{omh});
                    try k.caves(&lw, &empty, &o);
                }
            }
            if (k.standard) {
                // The rest of the castle has to be in the light world.
                var empty = Ents{};
                var hc = Caves.from(&.{Cave.tuple(&.{ .@"Hyrule Castle Exit (West)", .@"Hyrule Castle Exit (East)" })});
                try k.caves(&lw, &empty, &hc);
            }
            old_man.keepIn(lw.items());
            old_man.shuffle(k.rng);
            const old_man_exit = try old_man.pop();
            k.twoWay(old_man_exit, .@"Old Man Cave Exit (East)");
            try lw.remove(old_man_exit);
            try placeSmithAndBomb(k, &lw, &dw, &smith_doors, &bomb_doors, .@"Big Bomb Shop");
            // The old man cave's entrance somewhere in the light world.
            const old_man_entrance = try lw.pop();
            k.twoWay(old_man_entrance, .@"Old Man Cave Exit (West)");
            try k.caves(&lw, &dw, &cs);
            try k.holes(false);
            var rest = lw;
            rest.extend(dw.items());
            try k.doors(&rest, &targets);
        },
        .crossed => {
            k.skullWoods();
            var entrances = cat(&.{ &data.LW_Entrances, &data.LW_Dungeon_Entrances, &data.LW_Single_Cave_Doors, &data.Old_Man_Entrances, &data.DW_Entrances, &data.DW_Dungeon_Entrances, &data.DW_Single_Cave_Doors });
            var must = cat(&.{ &data.DW_Entrances_Must_Exit, &data.DW_Dungeon_Entrances_Must_Exit, &data.LW_Dungeon_Entrances_Must_Exit });
            var old_man = cat(&.{ &data.Old_Man_Entrances, &.{.@"Tower of Hera"} });
            var cs = cave_exits;
            cs.extend(dungeon_exits.items());
            cs.extend(three_exits.items());
            cs.extend(old_man_house.items());
            var bomb_doors = cat(&.{ &data.Bomb_Shop_Single_Cave_Doors, &data.Bomb_Shop_Multi_Cave_Doors });
            var smith_doors = cat(&.{ &data.Blacksmith_Single_Cave_Doors, &data.Blacksmith_Multi_Cave_Doors });
            var targets = regions(single_targets);

            try k.door(.@"Tavern North", .@"Tavern");
            if (k.standard) {
                k.twoWay(.@"Hyrule Castle Entrance (South)", .@"Hyrule Castle Exit (South)");
            } else {
                cs.append(hyruleCastleExits(k));
                entrances.append(.@"Hyrule Castle Entrance (South)");
            }
            entrances.append(.@"Ganons Tower");
            cs.append(Cave.one(.@"Ganons Tower Exit"));
            try k.mandatory(&entrances, &cs, &must);
            if (k.standard) {
                var empty = Ents{};
                var hc = Caves.from(&.{Cave.tuple(&.{ .@"Hyrule Castle Exit (West)", .@"Hyrule Castle Exit (East)" })});
                try k.caves(&entrances, &empty, &hc);
            }
            old_man.keepIn(entrances.items());
            old_man.shuffle(k.rng);
            const old_man_exit = try old_man.pop();
            k.twoWay(old_man_exit, .@"Old Man Cave Exit (East)");
            try entrances.remove(old_man_exit);
            smith_doors.keepIn(entrances.items());
            smith_doors.shuffle(k.rng);
            const smith = try smith_doors.pop();
            k.entranceRegion(smith, .@"Blacksmiths Hut");
            try entrances.remove(smith);
            bomb_doors.extend(smith_doors.items());
            bomb_doors.keepIn(entrances.items());
            bomb_doors.shuffle(k.rng);
            const bomb = try bomb_doors.pop();
            k.entranceRegion(bomb, .@"Big Bomb Shop");
            try entrances.remove(bomb);
            entrances.shuffle(k.rng);
            const old_man_entrance = try entrances.pop();
            k.twoWay(old_man_entrance, .@"Old Man Cave Exit (West)");
            var empty = Ents{};
            try k.caves(&entrances, &empty, &cs);
            try k.holes(true);
            try k.doors(&entrances, &targets);
        },
        .insanity => try insanity(k, false, &cave_exits, &dungeon_exits, &three_exits, single_targets),
    }
}

/// `tuple(random.sample(['Hyrule Castle Exit (South)', ... (West), ... (East)], 3))`.
fn hyruleCastleExits(k: *Linker) Cave {
    var c = Cave.tuple(&.{ .@"Hyrule Castle Exit (South)", .@"Hyrule Castle Exit (West)", .@"Hyrule Castle Exit (East)" });
    k.rng.shuffle(Ent, c.e[0..c.n]);
    return c;
}

/// The blacksmith, then the bomb shop, each to a door still free that's
/// one of its own (full and restricted).
fn placeSmithAndBomb(k: *Linker, lw: *Ents, dw: *Ents, smith_doors: *Ents, bomb_doors: *Ents, bomb_shop: Region) Error!void {
    var all = lw.*;
    all.extend(dw.items());
    smith_doors.keepIn(all.items());
    smith_doors.shuffle(k.rng);
    const smith = try smith_doors.pop();
    k.entranceRegion(smith, .@"Blacksmiths Hut");
    removeFromEither(lw, dw, smith);
    bomb_doors.extend(smith_doors.items());
    all = lw.*;
    all.extend(dw.items());
    bomb_doors.keepIn(all.items());
    bomb_doors.shuffle(k.rng);
    const bomb = try bomb_doors.pop();
    k.entranceRegion(bomb, bomb_shop);
    removeFromEither(lw, dw, bomb);
}

/// Insanity: entrances and exits apart, so going in a door and coming back
/// out can be two different places.
fn insanity(k: *Linker, inverted: bool, cave_exits: *Caves, dungeon_exits: *Caves, three_exits: *Caves, single_targets: []const Region) Error!void {
    var entrances: Ents = undefined;
    var must: Ents = undefined;
    var doors_: Ents = undefined;
    var bomb_doors: Ents = undefined;
    var smith_doors: Ents = undefined;
    var old_man: Ents = undefined;
    var targets = regions(single_targets);
    const sw_and_holes_doors = [_]Ent{ .@"Kakariko Well Cave", .@"Bat Cave Cave", .@"North Fairy Cave", .@"Sanctuary", .@"Lost Woods Hideout Stump", .@"Lumberjack Tree Cave" };
    if (!inverted) {
        entrances = cat(&.{ &data.LW_Entrances, &data.LW_Dungeon_Entrances, &data.DW_Entrances, &data.DW_Dungeon_Entrances, &data.Old_Man_Entrances, &.{ .@"Skull Woods Second Section Door (East)", .@"Skull Woods First Section Door" }, &sw_and_holes_doors });
        must = cat(&.{ &data.DW_Entrances_Must_Exit, &data.DW_Dungeon_Entrances_Must_Exit, &data.LW_Dungeon_Entrances_Must_Exit, &.{.@"Skull Woods Second Section Door (West)"} });
        doors_ = cat(&.{ &data.LW_Entrances, &data.LW_Dungeon_Entrances, &data.LW_Dungeon_Entrances_Must_Exit, &sw_and_holes_doors, &data.Old_Man_Entrances, &data.DW_Entrances, &data.DW_Dungeon_Entrances, &data.DW_Entrances_Must_Exit, &data.DW_Dungeon_Entrances_Must_Exit, &.{ .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)", .@"Skull Woods Second Section Door (West)" }, &data.LW_Single_Cave_Doors, &data.DW_Single_Cave_Doors });
        // The doors the bomb shop logic knows how to get the bomb out of.
        bomb_doors = cat(&.{ &data.Bomb_Shop_Single_Cave_Doors, &data.Bomb_Shop_Multi_Cave_Doors, &.{ .@"Desert Palace Entrance (East)", .@"Turtle Rock Isolated Ledge Entrance", .@"Bumper Cave (Top)", .@"Hookshot Cave Back Entrance" } });
        smith_doors = cat(&.{ &data.Blacksmith_Single_Cave_Doors, &data.Blacksmith_Multi_Cave_Doors });
        doors_.shuffle(k.rng);
        old_man = cat(&.{ &data.Old_Man_Entrances, &.{.@"Tower of Hera"} });
    } else {
        entrances = cat(&.{ &data.Inverted_LW_Entrances, &data.Inverted_LW_Dungeon_Entrances, &data.Inverted_DW_Entrances, &data.Inverted_DW_Dungeon_Entrances, &data.Inverted_Old_Man_Entrances, &data.Old_Man_Entrances, &.{ .@"Skull Woods Second Section Door (East)", .@"Skull Woods Second Section Door (West)", .@"Skull Woods First Section Door" }, &sw_and_holes_doors, &.{.@"Hyrule Castle Entrance (South)"} });
        must = cat(&.{ &data.Inverted_LW_Entrances_Must_Exit, &data.Inverted_LW_Dungeon_Entrances_Must_Exit });
        doors_ = cat(&.{ &data.Inverted_LW_Entrances, &data.Inverted_LW_Dungeon_Entrances, &data.Inverted_LW_Entrances_Must_Exit, &data.Inverted_LW_Dungeon_Entrances_Must_Exit, &sw_and_holes_doors, &.{.@"Hyrule Castle Secret Entrance Stairs"}, &data.Inverted_Old_Man_Entrances, &data.Inverted_DW_Entrances, &data.Inverted_DW_Dungeon_Entrances, &.{ .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)", .@"Skull Woods Second Section Door (West)" }, &data.Inverted_LW_Single_Cave_Doors, &data.Inverted_DW_Single_Cave_Doors, &.{ .@"Desert Palace Entrance (West)", .@"Desert Palace Entrance (North)" } });
        if (k.randint01() == 0) {
            must.append(.@"Desert Palace Entrance (North)");
            entrances.append(.@"Desert Palace Entrance (West)");
        } else {
            must.append(.@"Desert Palace Entrance (West)");
            entrances.append(.@"Desert Palace Entrance (North)");
        }
        bomb_doors = cat(&.{ &data.Inverted_Bomb_Shop_Single_Cave_Doors, &data.Inverted_Bomb_Shop_Multi_Cave_Doors, &.{ .@"Turtle Rock Isolated Ledge Entrance", .@"Hookshot Cave Back Entrance" } });
        smith_doors = cat(&.{ &data.Inverted_Blacksmith_Single_Cave_Doors, &data.Inverted_Blacksmith_Multi_Cave_Doors });
        doors_.shuffle(k.rng);
        old_man = cat(&.{ &data.Inverted_Old_Man_Entrances, &data.Old_Man_Entrances, &.{ .@"Tower of Hera", .@"Inverted Agahnims Tower" } });
    }

    var cs = cave_exits.*;
    cs.extend(dungeon_exits.items());
    cs.extend(three_exits.items());
    for ([_]Ent{ .@"Old Man House Exit (Bottom)", .@"Old Man House Exit (Top)", .@"Skull Woods First Section Exit", .@"Skull Woods Second Section Exit (East)", .@"Skull Woods Second Section Exit (West)", .@"Kakariko Well Exit", .@"Bat Cave Exit", .@"North Fairy Cave Exit", .@"Lost Woods Hideout Exit", .@"Lumberjack Tree Exit", .@"Sanctuary Exit" }) |e| cs.append(Cave.one(e));

    var holes_in = ents(&.{ .@"Kakariko Well Drop", .@"Bat Cave Drop", .@"North Fairy Cave Drop", .@"Lost Woods Hideout Drop", .@"Lumberjack Tree Tree", .@"Sanctuary Grave", .@"Skull Woods First Section Hole (East)", .@"Skull Woods First Section Hole (West)", .@"Skull Woods First Section Hole (North)", .@"Skull Woods Second Section Hole" });
    var holes_to = regions(&.{ .@"Kakariko Well (top)", .@"Bat Cave (right)", .@"North Fairy Cave", .@"Lost Woods Hideout (top)", .@"Lumberjack Tree (top)", .@"Sewer Drop", .@"Skull Woods Second Section (Drop)", .@"Skull Woods First Section (Left)", .@"Skull Woods First Section (Right)", .@"Skull Woods First Section (Top)" });

    try k.door(.@"Tavern North", .@"Tavern");

    if (!inverted and k.standard) {
        // The uncle's cave can't move.
        k.entranceRegion(.@"Hyrule Castle Secret Entrance Drop", .@"Hyrule Castle Secret Entrance");
        k.exitTo(.@"Hyrule Castle Secret Entrance Exit", .@"Hyrule Castle Secret Entrance Stairs");
        k.entranceExit(.@"Hyrule Castle Secret Entrance Stairs", .@"Hyrule Castle Secret Entrance Exit");
    } else {
        holes_in.append(.@"Hyrule Castle Secret Entrance Drop");
        holes_to.append(.@"Hyrule Castle Secret Entrance");
        if (!inverted) doors_.append(.@"Hyrule Castle Secret Entrance Stairs");
        entrances.append(.@"Hyrule Castle Secret Entrance Stairs");
        cs.append(Cave.one(.@"Hyrule Castle Secret Entrance Exit"));
    }
    // shuffle_ganon
    if (!inverted) {
        entrances.append(.@"Ganons Tower");
        cs.append(Cave.one(.@"Ganons Tower Exit"));
        cs.append(Cave.one(.@"Pyramid Exit"));
        holes_in.append(.@"Pyramid Hole");
        holes_to.append(.@"Pyramid");
        must.append(.@"Pyramid Entrance");
        doors_.extend(&.{ .@"Ganons Tower", .@"Pyramid Entrance" });
    } else {
        entrances.append(.@"Inverted Ganons Tower");
        cs.append(Cave.one(.@"Inverted Ganons Tower Exit"));
        cs.append(Cave.one(.@"Pyramid Exit"));
        holes_in.append(.@"Inverted Pyramid Hole");
        holes_to.append(.@"Pyramid");
        doors_.extend(&.{ .@"Inverted Ganons Tower", .@"Inverted Pyramid Entrance" });
    }

    holes_in.shuffle(k.rng);
    holes_to.shuffle(k.rng);
    entrances.shuffle(k.rng);
    for (holes_in.items()) |h| k.entranceRegion(h, try holes_to.pop());

    if (!inverted and k.standard) {
        // The castle's front has to be where it is, for the escape.
        k.entranceExit(.@"Hyrule Castle Entrance (South)", .@"Hyrule Castle Exit (South)");
        k.exitTo(.@"Hyrule Castle Exit (South)", .@"Hyrule Castle Entrance (South)");
        cs.append(Cave.tuple(&.{ .@"Hyrule Castle Exit (West)", .@"Hyrule Castle Exit (East)" }));
    } else {
        doors_.append(.@"Hyrule Castle Entrance (South)");
        if (!inverted) entrances.append(.@"Hyrule Castle Entrance (South)");
        cs.append(Cave.tuple(&.{ .@"Hyrule Castle Exit (South)", .@"Hyrule Castle Exit (West)", .@"Hyrule Castle Exit (East)" }));
    }

    if (inverted) {
        // Link's house and the Dark Sanctuary.
        var lh_doors = entrances;
        lh_doors.extend(must.items());
        lh_doors.dropIn(&(data.Inverted_Dark_Sanctuary_Doors ++ data.Isolated_LH_Doors));
        const lh = try lh_doors.choice(k.rng);
        k.twoWay(lh, .@"Inverted Links House Exit");
        if (entrances.has(lh)) {
            try entrances.remove(lh);
        } else must.discard(lh);
        try doors_.remove(lh);
        var sanc = ents(&data.Inverted_Dark_Sanctuary_Doors);
        sanc.keepIn(entrances.items());
        const sd = try sanc.choice(k.rng);
        try entrances.remove(sd);
        try doors_.remove(sd);
        try k.door(sd, .@"Inverted Dark Sanctuary");
    }

    // The doors that have to be a way out: a cave's last exit there, its
    // entrance from a door that's free, the rest of the cave to come.
    for (must.items()) |entrance| {
        cs.shuffle(k.rng);
        var found: ?usize = null;
        for (cs.items(), 0..) |c, i| {
            if (!c.str and c.n > 1) {
                // Turtle Rock's two and Spectacle Rock's peak count as
                // entrances only.
                if ((c.e[0] == .@"Turtle Rock Exit (Front)" or c.e[0] == .@"Spectacle Rock Cave Exit (Peak)") and c.n == 2) continue;
                found = i;
                break;
            }
        }
        const c = cs.removeAt(found orelse return Error.ShuffleFailed);
        const exit = c.last();
        k.exitTo(exit, entrance);
        k.entranceExit(try doors_.pop(), exit);
        cs.append(c.dropLast());
    }

    old_man.keepIn(entrances.items());
    old_man.shuffle(k.rng);
    const old_man_exit = try old_man.pop();
    try entrances.remove(old_man_exit);
    k.exitTo(.@"Old Man Cave Exit (East)", old_man_exit);
    k.entranceExit(try doors_.pop(), .@"Old Man Cave Exit (East)");
    cs.append(Cave.one(.@"Old Man Cave Exit (West)"));

    smith_doors.keepIn(doors_.items());
    smith_doors.shuffle(k.rng);
    const smith = try smith_doors.pop();
    k.entranceRegion(smith, .@"Blacksmiths Hut");
    try doors_.remove(smith);

    bomb_doors.keepIn(doors_.items());
    bomb_doors.shuffle(k.rng);
    const bomb = try bomb_doors.pop();
    k.entranceRegion(bomb, if (inverted) .@"Inverted Big Bomb Shop" else .@"Big Bomb Shop");
    try doors_.remove(bomb);

    for (cs.items()) |c| {
        for (c.slice()) |exit| {
            k.exitTo(exit, try entrances.pop());
            k.entranceExit(try doors_.pop(), exit);
        }
    }
    try k.doors(&doors_, &targets);
}

/// link_inverted_entrances.
fn linkInverted(k: *Linker, mode: Mode) Error!void {
    var dungeon_exits = caveList(&data.Inverted_Dungeon_Exits_Base);
    var cave_exits = caveList(&data.Cave_Exits_Base);
    var old_man_house = caveList(&data.Old_Man_House_Base);
    var three_exits = caveList(&data.Cave_Three_Exits_Base);
    try unbias(k.rng, &dungeon_exits, &cave_exits, &old_man_house, &three_exits, .{
        comptime kindsOf(&data.Inverted_Dungeon_Exits_Base),
        comptime kindsOf(&data.Cave_Exits_Base),
        comptime kindsOf(&data.Old_Man_House_Base),
        comptime kindsOf(&data.Cave_Three_Exits_Base),
    });
    for (data.inverted_mandatory_connections) |c| k.simple(c[0], c[1]);

    const single_targets: []const Region = &data.Inverted_Single_Cave_Targets;
    const sanc_lh_bad = data.Inverted_Dark_Sanctuary_Doors ++ data.Isolated_LH_Doors;

    switch (mode) {
        .none => unreachable,
        .simple => {
            k.simpleDungeons();
            var old_man = ents(&data.Inverted_Old_Man_Entrances);
            var cs = cave_exits;
            var single = ents(&data.Single_Cave_Doors);
            var bomb_doors = ents(&data.Inverted_Bomb_Shop_Single_Cave_Doors);
            var smith_doors = ents(&data.Inverted_Blacksmith_Single_Cave_Doors);
            var targets = regions(single_targets);

            var two = List([]const Ent).from(&data.Inverted_Two_Door_Caves_Directional);
            two.shuffle(k.rng);
            cs.shuffle(k.rng);
            while (two.n > 0) {
                const pair = try two.pop();
                const c = try cs.pop();
                k.twoWay(pair[0], c.e[0]);
                k.twoWay(pair[1], c.e[1]);
            }
            two = List([]const Ent).from(&data.Inverted_Two_Door_Caves);
            two.shuffle(k.rng);
            while (two.n > 0) {
                const pair = try two.pop();
                const c = try cs.pop();
                k.twoWay(pair[0], c.e[0]);
                k.twoWay(pair[1], c.e[1]);
            }
            // Link's house.
            var lh_doors = bomb_doors;
            lh_doors.extend(smith_doors.items());
            lh_doors.dropIn(&sanc_lh_bad);
            const lh = try lh_doors.choice(k.rng);
            k.twoWay(lh, .@"Inverted Links House Exit");
            bomb_doors.discard(lh);
            smith_doors.discard(lh);
            // The Dark Sanctuary.
            var sanc = ents(&data.Inverted_Dark_Sanctuary_Doors);
            sanc.keepIn(bomb_doors.items());
            const sd = try sanc.choice(k.rng);
            try bomb_doors.remove(sd);
            try k.door(sd, .@"Inverted Dark Sanctuary");

            var lw_dm = ents(&.{ .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"Paradox Cave (Top)", .@"Old Man House (Bottom)", .@"Fairy Ascension Cave (Bottom)", .@"Fairy Ascension Cave (Top)", .@"Spiral Cave (Bottom)", .@"Old Man Cave (East)", .@"Death Mountain Return Cave (East)", .@"Spiral Cave", .@"Old Man House (Top)", .@"Spectacle Rock Cave", .@"Spectacle Rock Cave Peak", .@"Spectacle Rock Cave (Bottom)" });
            // The old man: the bumper cave's bottom to Dark Death Mountain's
            // doors not in its east bottom.
            old_man.shuffle(k.rng);
            const old_man_exit = try old_man.pop();
            k.twoWay(.@"Bumper Cave (Bottom)", .@"Old Man Cave Exit (West)");
            k.twoWay(old_man_exit, .@"Old Man Cave Exit (East)");
            if (old_man_exit == .@"Spike Cave") {
                try bomb_doors.remove(.@"Spike Cave");
                bomb_doors.extend(old_man.items());
            }
            cs.extend(old_man_house.items());
            cs.extend(three_exits.items());
            var empty = Ents{};
            try k.caves(&lw_dm, &empty, &cs);
            try k.holes(false);
            smith_doors.shuffle(k.rng);
            const smith = try smith_doors.pop();
            k.entranceRegion(smith, .@"Blacksmiths Hut");
            bomb_doors.extend(smith_doors.items());
            bomb_doors.shuffle(k.rng);
            const bomb = try bomb_doors.pop();
            k.entranceRegion(bomb, .@"Inverted Big Bomb Shop");
            single.extend(bomb_doors.items());
            try k.door(.@"Tavern North", .@"Tavern");
            try k.doors(&single, &targets);
        },
        .restricted => {
            k.simpleDungeons();
            var lw = cat(&.{ &data.Inverted_LW_Entrances, &data.Inverted_LW_Single_Cave_Doors });
            var dw = cat(&.{ &data.Inverted_DW_Entrances, &data.Inverted_DW_Single_Cave_Doors, &data.Inverted_Old_Man_Entrances });
            var lw_must = ents(&data.Inverted_LW_Entrances_Must_Exit);
            var old_man = ents(&data.Inverted_Old_Man_Entrances);
            var cs = cave_exits;
            cs.extend(three_exits.items());
            cs.extend(old_man_house.items());
            var bomb_doors = cat(&.{ &data.Inverted_Bomb_Shop_Single_Cave_Doors, &data.Inverted_Bomb_Shop_Multi_Cave_Doors });
            var smith_doors = cat(&.{ &data.Inverted_Blacksmith_Single_Cave_Doors, &data.Inverted_Blacksmith_Multi_Cave_Doors });
            var targets = regions(single_targets);

            var lh_doors = lw;
            lh_doors.extend(dw.items());
            lh_doors.extend(lw_must.items());
            lh_doors.dropIn(&sanc_lh_bad);
            const lh = try lh_doors.choice(k.rng);
            k.twoWay(lh, .@"Inverted Links House Exit");
            if (lw.has(lh)) {
                try lw.remove(lh);
            } else if (dw.has(lh)) {
                try dw.remove(lh);
            } else lw_must.discard(lh);
            var sanc = ents(&data.Inverted_Dark_Sanctuary_Doors);
            sanc.keepIn(dw.items());
            const sd = try sanc.choice(k.rng);
            try dw.remove(sd);
            try k.door(sd, .@"Inverted Dark Sanctuary");
            try k.door(.@"Tavern North", .@"Tavern");
            try k.mandatory(&lw, &cs, &lw_must);
            old_man.keepIn(dw.items());
            old_man.shuffle(k.rng);
            const old_man_exit = try old_man.pop();
            k.twoWay(old_man_exit, .@"Old Man Cave Exit (East)");
            try dw.remove(old_man_exit);
            try placeSmithAndBomb(k, &lw, &dw, &smith_doors, &bomb_doors, .@"Inverted Big Bomb Shop");
            dw.shuffle(k.rng);
            const old_man_entrance = try dw.pop();
            k.twoWay(old_man_entrance, .@"Old Man Cave Exit (West)");
            try k.caves(&lw, &dw, &cs);
            try k.holes(false);
            var rest = lw;
            rest.extend(dw.items());
            try k.doors(&rest, &targets);
        },
        .full, .crossed => try invertedFullCrossed(k, mode == .crossed, &cave_exits, &dungeon_exits, &three_exits, &old_man_house, single_targets),
        .insanity => try insanity(k, true, &cave_exits, &dungeon_exits, &three_exits, single_targets),
    }
}

fn invertedFullCrossed(k: *Linker, crossed: bool, cave_exits: *Caves, dungeon_exits: *Caves, three_exits: *Caves, old_man_house: *Caves, single_targets: []const Region) Error!void {
    k.skullWoods();
    const sanc_lh_bad = data.Inverted_Dark_Sanctuary_Doors ++ data.Isolated_LH_Doors;
    // Crossed keeps every door in one list (lw) and dw empty.
    var lw = if (crossed)
        cat(&.{ &data.Inverted_LW_Entrances, &data.Inverted_LW_Dungeon_Entrances, &data.Inverted_LW_Single_Cave_Doors, &data.Inverted_Old_Man_Entrances, &data.Inverted_DW_Entrances, &data.Inverted_DW_Dungeon_Entrances, &data.Inverted_DW_Single_Cave_Doors })
    else
        cat(&.{ &data.Inverted_LW_Entrances, &data.Inverted_LW_Dungeon_Entrances, &data.Inverted_LW_Single_Cave_Doors });
    var dw = if (crossed) Ents{} else cat(&.{ &data.Inverted_DW_Entrances, &data.Inverted_DW_Dungeon_Entrances, &data.Inverted_DW_Single_Cave_Doors, &data.Inverted_Old_Man_Entrances });
    var must = if (crossed)
        cat(&.{ &data.Inverted_LW_Entrances_Must_Exit, &data.Inverted_LW_Dungeon_Entrances_Must_Exit })
    else
        cat(&.{ &data.Inverted_LW_Dungeon_Entrances_Must_Exit, &data.Inverted_LW_Entrances_Must_Exit });
    var old_man = cat(&.{ &data.Inverted_Old_Man_Entrances, &data.Old_Man_Entrances, &.{ .@"Inverted Agahnims Tower", .@"Tower of Hera" } });
    var cs = cave_exits.*;
    cs.extend(dungeon_exits.items());
    cs.extend(three_exits.items());
    if (crossed) cs.extend(old_man_house.items());
    var bomb_doors = cat(&.{ &data.Inverted_Bomb_Shop_Single_Cave_Doors, &data.Inverted_Bomb_Shop_Multi_Cave_Doors });
    var smith_doors = cat(&.{ &data.Inverted_Blacksmith_Single_Cave_Doors, &data.Inverted_Blacksmith_Multi_Cave_Doors });
    var targets = regions(single_targets);
    const omh = old_man_house.buf[0];

    // Which desert ledge door has to be a way out.
    if (k.randint01() == 0) {
        must.append(.@"Desert Palace Entrance (North)");
        lw.append(.@"Desert Palace Entrance (West)");
    } else {
        must.append(.@"Desert Palace Entrance (West)");
        lw.append(.@"Desert Palace Entrance (North)");
    }
    if (!crossed) try k.door(.@"Tavern North", .@"Tavern");
    cs.append(hyruleCastleExits(k));
    lw.append(.@"Hyrule Castle Entrance (South)");
    // shuffle_ganon
    lw.append(.@"Inverted Ganons Tower");
    cs.append(Cave.one(.@"Inverted Ganons Tower Exit"));
    var hc_ledge = ents(&.{ .@"Hyrule Castle Entrance (West)", .@"Hyrule Castle Entrance (East)", .@"Inverted Ganons Tower" });

    // Agahnim's Tower's door first: if it's on the castle's ledge, another
    // door there has to be a way out.
    const aga_door = blk: {
        if (crossed) break :blk try lw.choice(k.rng);
        var all = lw;
        all.extend(dw.items());
        all.shuffle(k.rng);
        break :blk try all.pop();
    };
    if (hc_ledge.has(aga_door)) {
        if (!crossed) try lw.remove(aga_door);
        try hc_ledge.remove(aga_door);
        hc_ledge.shuffle(k.rng);
        const m = try hc_ledge.pop();
        try lw.remove(m);
        must.append(m);
    }
    if (crossed) {
        try lw.remove(aga_door);
    } else if (lw.has(aga_door)) {
        try lw.remove(aga_door);
    } else dw.discard(aga_door);
    k.twoWay(aga_door, .@"Inverted Agahnims Tower Exit");
    try cs.remove(Cave.one(.@"Inverted Agahnims Tower Exit"));

    // Link's house.
    var lh_doors = lw;
    lh_doors.extend(dw.items());
    lh_doors.extend(must.items());
    lh_doors.dropIn(&sanc_lh_bad);
    const lh = try lh_doors.choice(k.rng);
    k.twoWay(lh, .@"Inverted Links House Exit");
    if (crossed) {
        if (lw.has(lh)) try lw.remove(lh) else must.discard(lh);
    } else {
        lw.discard(lh);
        dw.discard(lh);
        must.discard(lh);
    }
    // The Dark Sanctuary.
    var sanc = ents(&data.Inverted_Dark_Sanctuary_Doors);
    sanc.keepIn(if (crossed) lw.items() else dw.items());
    const sd = try sanc.choice(k.rng);
    if (crossed) try lw.remove(sd) else try dw.remove(sd);
    try k.door(sd, .@"Inverted Dark Sanctuary");

    if (crossed) {
        try k.door(.@"Tavern North", .@"Tavern");
        try k.mandatory(&lw, &cs, &must);
    } else {
        // No dark world must exits in inverted, but whether the old man's
        // house is in the light or dark world is random.
        if (k.randint01() == 0) {
            cs.append(omh);
            try k.mandatory(&lw, &cs, &must);
            if (cs.has(omh)) {
                try cs.remove(omh);
                var empty = Ents{};
                var o = Caves.from(&.{omh});
                try k.caves(&lw, &empty, &o);
            }
        } else {
            var empty = Ents{};
            var o = Caves.from(&.{omh});
            try k.caves(&dw, &empty, &o);
            try k.mandatory(&lw, &cs, &must);
        }
    }

    // The old man.
    var all = lw;
    all.extend(dw.items());
    old_man.keepIn(all.items());
    old_man.shuffle(k.rng);
    const old_man_exit = try old_man.pop();
    k.twoWay(old_man_exit, .@"Old Man Cave Exit (East)");
    const old_man_dark = dw.has(old_man_exit);
    removeFromEither(&lw, &dw, old_man_exit);

    if (crossed) {
        smith_doors.keepIn(lw.items());
        smith_doors.shuffle(k.rng);
        const smith = try smith_doors.pop();
        k.entranceRegion(smith, .@"Blacksmiths Hut");
        try lw.remove(smith);
        bomb_doors.keepIn(lw.items());
        bomb_doors.shuffle(k.rng);
        const bomb = try bomb_doors.pop();
        k.entranceRegion(bomb, .@"Inverted Big Bomb Shop");
        try lw.remove(bomb);
        lw.shuffle(k.rng);
        const old_man_entrance = try lw.pop();
        k.twoWay(old_man_entrance, .@"Old Man Cave Exit (West)");
        var empty = Ents{};
        try k.caves(&lw, &empty, &cs);
        try k.holes(true);
        try k.doors(&lw, &targets);
        return;
    }
    try placeSmithAndBomb(k, &lw, &dw, &smith_doors, &bomb_doors, .@"Inverted Big Bomb Shop");
    // The old man cave's entrance in the world he'll come out in.
    if (old_man_dark) {
        dw.shuffle(k.rng);
        k.twoWay(try dw.pop(), .@"Old Man Cave Exit (West)");
    } else {
        lw.shuffle(k.rng);
        k.twoWay(try lw.pop(), .@"Old Man Cave Exit (West)");
    }
    try k.caves(&lw, &dw, &cs);
    try k.holes(false);
    var rest = lw;
    rest.extend(dw.items());
    try k.doors(&rest, &targets);
}

// ---------------------------------------------------------------- the end

/// The shuffle for `cfg`, from the random numbers `rng`: every entrance
/// connected, and EntranceShuffle.py's checks after (the swamp's drain, the
/// potion shop, where Ganon and his tower are).
pub fn link(rng: std.Random, cfg: Config) Error!Links {
    var k = Linker.init(rng, cfg);
    if (cfg.inverted()) try linkInverted(&k, cfg.entrance_shuffle) else try linkOpen(&k, cfg.entrance_shuffle);
    const l = &k.links;
    l.swamp_patch = l.connected(.@"Dam") != .@"Dam" or l.connected(.@"Swamp Palace") != .@"Swamp Palace (Entrance)";
    l.powder_patch = l.connected(.@"Potion Shop") != .@"Potion Shop";
    const hole: Ent = if (cfg.inverted()) .@"Inverted Pyramid Hole" else .@"Pyramid Hole";
    l.ganon_at_pyramid = l.connected(hole) == .@"Pyramid";
    const gt: Ent = if (cfg.inverted()) .@"Inverted Ganons Tower" else .@"Ganons Tower";
    const gt_home: Region = if (cfg.inverted()) .@"Inverted Ganons Tower (Entrance)" else .@"Ganons Tower (Entrance)";
    l.gt_vanilla = l.connected(gt) == gt_home;
    // Every entrance of the world's leads somewhere.
    for (k.defs) |maybe| {
        const def = maybe orelse continue;
        for (def.exits) |e| if (l.to[@intFromEnum(e)] == none) return Error.ShuffleFailed;
    }
    l.key = logic.hashLinks(l, cfg);
    return k.links;
}
