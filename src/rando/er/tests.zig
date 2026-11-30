//! Entrance shuffle's tests: each mode's seeds can be finished under ER's
//! logic, the same seed shuffles the same, and each mode's shuffle keeps to
//! its rules (simple keeps caves and dungeons whole, full keeps each in one
//! world, crossed mixes the worlds, insanity takes doors and exits apart).
const std = @import("std");
const testing = std.testing;
const data = @import("data.zig");
const logic = @import("logic.zig");
const er = @import("er.zig");
const fill = @import("../fill.zig");
const world_mod = @import("../world.zig");
const items_mod = @import("../items.zig");

const Config = world_mod.Config;
const World = world_mod.World;
const Ent = data.Ent;
const Region = data.Region;
const Mode = @FieldType(Config, "entrance_shuffle");
const kModes = [_]Mode{ .simple, .restricted, .full, .crossed, .insanity };

fn generate(seed: u64, cfg: Config) !World {
    return fill.generate(seed, cfg) catch |err| {
        std.debug.print("ER seed {d} with {any}: {s}\n", .{ seed, cfg, @errorName(err) });
        return err;
    };
}

fn expectSeeds(cfg: Config, first: u64, last: u64) !void {
    var seed = first;
    while (seed <= last) : (seed += 1) {
        var w = try generate(seed, cfg);
        try testing.expect(fill.beatable(&w));
    }
}

test "every mode in every world state fills seeds that can be finished" {
    for (kModes) |m| {
        for ([_]Config.Mode{ .open, .standard, .inverted, .retro }) |state| {
            try expectSeeds(.{ .entrance_shuffle = m, .mode = state }, 1, 3);
        }
    }
}

test "entrance shuffle mixed with other settings at random fills seeds that can be finished" {
    var prng = std.Random.DefaultPrng.init(0xe417);
    const r = prng.random();
    for (0..30) |i| {
        var cfg = Config{
            .entrance_shuffle = kModes[r.uintLessThan(usize, kModes.len)],
            .mode = r.enumValue(Config.Mode),
            .dungeon_items = r.enumValue(@FieldType(Config, "dungeon_items")),
            .accessibility = r.enumValue(Config.Accessibility),
            .goal = r.enumValue(Config.Goal),
            .item_placement = r.enumValue(Config.ItemPlacement),
            .weapons = r.enumValue(@FieldType(Config, "weapons")),
            .item_pool = r.enumValue(@FieldType(Config, "item_pool")),
            .item_functionality = r.enumValue(@FieldType(Config, "item_functionality")),
            .boss_shuffle = r.enumValue(@FieldType(Config, "boss_shuffle")),
            .crystals_tower = r.intRangeAtMost(u8, 0, 7),
            .crystals_ganon = r.intRangeAtMost(u8, 0, 7),
        };
        if (cfg.goal == .dungeons) cfg.crystals_ganon = 7;
        try expectSeeds(cfg, 300 + i, 300 + i);
    }
}

test "the same seed and settings shuffle and fill the same" {
    for (kModes) |m| {
        for ([_]Config.Mode{ .open, .inverted }) |state| {
            const cfg: Config = .{ .entrance_shuffle = m, .mode = state };
            const a = try generate(11, cfg);
            const b = try generate(11, cfg);
            try testing.expectEqualSlices(u16, &a.er.to, &b.er.to);
            try testing.expectEqualSlices(u8, &a.er.target, &b.er.target);
            try testing.expectEqualSlices(?items_mod.Item, &a.placed, &b.placed);
            // A different seed shuffles differently.
            const c = try generate(12, cfg);
            try testing.expect(!std.mem.eql(u16, &a.er.to, &c.er.to));
        }
    }
}

test "no entrance shuffle leaves the world unconnected and the placement as it was" {
    const w = try generate(5, .{});
    try testing.expectEqual(@as(u64, 0), w.er.key);
    try testing.expectEqual(@as(u16, 0), w.er.n_spoil);
}

// ------------------------------------------------------------ the modes' rules

fn doorOf(w: *const World, exit: Ent) ?Ent {
    const v = w.er.via[@intFromEnum(exit)];
    return if (v == logic.none) null else @enumFromInt(v);
}

fn inList(e: Ent, list: []const Ent) bool {
    return std.mem.indexOfScalar(Ent, list, e) != null;
}

const kLwDoors = data.LW_Entrances ++ data.LW_Dungeon_Entrances ++ data.LW_Single_Cave_Doors ++ data.Old_Man_Entrances ++ data.LW_Dungeon_Entrances_Must_Exit ++
    [_]Ent{ .@"Hyrule Castle Entrance (South)", .@"Kakariko Well Cave", .@"Bat Cave Cave", .@"North Fairy Cave", .@"Sanctuary", .@"Lost Woods Hideout Stump", .@"Lumberjack Tree Cave", .@"Hyrule Castle Secret Entrance Stairs", .@"Links House" };
const kDwDoors = data.DW_Entrances ++ data.DW_Dungeon_Entrances ++ data.DW_Single_Cave_Doors ++ data.DW_Entrances_Must_Exit ++ data.DW_Dungeon_Entrances_Must_Exit ++
    [_]Ent{ .@"Ganons Tower", .@"Pyramid Entrance", .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)", .@"Skull Woods Second Section Door (West)" };

/// Which world the door each of a cave's exits comes out at is in: 1 the
/// light, 2 the dark, both bits for a cave that crosses.
fn caveWorlds(w: *const World, cave: data.CaveDef) u2 {
    var m: u2 = 0;
    for (cave.e) |x| {
        const d = doorOf(w, x) orelse continue;
        if (inList(d, &kLwDoors)) m |= 1;
        if (inList(d, &kDwDoors)) m |= 2;
    }
    return m;
}

test "simple keeps each two-door cave behind a pair of doors that go together, and dungeons among dungeons" {
    var seed: u64 = 1;
    while (seed <= 8) : (seed += 1) {
        const w = try generate(seed, .{ .entrance_shuffle = .simple });
        // Each pair of doors leads into one cave's two exits.
        for (data.Two_Door_Caves_Directional ++ data.Two_Door_Caves) |pair| {
            const a: Ent = @enumFromInt(w.er.via[@intFromEnum(pair[0])]);
            const b: Ent = @enumFromInt(w.er.via[@intFromEnum(pair[1])]);
            var together = false;
            for (data.Cave_Exits_Base) |c| together = together or (inList(a, c.e) and inList(b, c.e));
            try testing.expect(together);
        }
        // The single-door dungeons lead to dungeons' exits.
        for ([_]Ent{ .@"Eastern Palace", .@"Tower of Hera", .@"Thieves Town", .@"Palace of Darkness", .@"Ice Palace", .@"Misery Mire", .@"Swamp Palace" }) |d| {
            const x: Ent = @enumFromInt(w.er.via[@intFromEnum(d)]);
            const name = @tagName(x);
            try testing.expect(std.mem.endsWith(u8, name, " Exit") or std.mem.endsWith(u8, name, "Exit (North)"));
        }
    }
}

test "full keeps every cave in one world, and crossed takes them across" {
    var crossed_any = false;
    var seed: u64 = 1;
    while (seed <= 8) : (seed += 1) {
        const full = try generate(seed, .{ .entrance_shuffle = .full });
        for (data.Cave_Exits_Base ++ data.Cave_Three_Exits_Base) |c| {
            const m = caveWorlds(&full, c);
            try testing.expect(m != 3);
        }
        const crossed = try generate(seed, .{ .entrance_shuffle = .crossed });
        for (data.Cave_Exits_Base ++ data.Cave_Three_Exits_Base) |c| crossed_any = crossed_any or caveWorlds(&crossed, c) == 3;
        // Or a light world dungeon behind a dark world door, and so on.
        for (data.LW_Dungeon_Entrances) |d| crossed_any = crossed_any or inList(d, &kDwDoors);
    }
    try testing.expect(crossed_any);
}

test "insanity takes doors and exits apart" {
    var apart: usize = 0;
    const w = try generate(3, .{ .entrance_shuffle = .insanity });
    for (w.er.spoiler()) |sp| {
        if (sp.dir != .entrance or sp.to_region) continue;
        // The door leads into the exit's cave, but the exit comes out at
        // some other door.
        const exit: Ent = @enumFromInt(sp.to);
        if (doorOf(&w, exit)) |d| {
            if (d != sp.ent) apart += 1;
        }
    }
    try testing.expect(apart > 20);
    // Two-way in every other mode.
    for ([_]Mode{ .simple, .restricted, .full, .crossed }) |m| {
        const v = try generate(3, .{ .entrance_shuffle = m });
        for (v.er.spoiler()) |sp| {
            if (sp.to_region or sp.dir != .both) continue;
            try testing.expectEqual(@intFromEnum(sp.ent), v.er.via[sp.to]);
        }
    }
}

test "the logic: little opens with nothing, everything with everything" {
    for (kModes) |m| {
        var w = try generate(9, .{ .entrance_shuffle = m, .accessibility = .locations });
        // Nothing but what Link starts with: Ganon's out of reach.
        try testing.expect(!w.canAccess(.ganon, &w.pre_collected));
        // Everything placed, found: every location's in reach.
        w.resetCollected();
        _ = w.collectItems(.{});
        for (w.collected, 0..) |c, i| {
            const kind = World.info(@enumFromInt(i)).kind;
            if (kind == .medallion or kind == .fountain) continue;
            if (!c) std.debug.print("{s}: {s} out of reach\n", .{ @tagName(m), World.info(@enumFromInt(i)).name });
            try testing.expect(c);
        }
    }
}

test "the spoiler lists every connection the shuffle made" {
    const w = try generate(4, .{ .entrance_shuffle = .crossed });
    var buf: [32768]u8 = undefined;
    var out = std.Io.Writer.fixed(&buf);
    try er.writeSpoiler(&w, &out);
    const text = out.buffered();
    try testing.expect(std.mem.indexOf(u8, text, "  Links House <=> Links House Exit\n") != null);
    try testing.expect(std.mem.indexOf(u8, text, "  Tavern North => Tavern\n") != null);
    var lines: usize = 0;
    for (text) |ch| lines += @intFromBool(ch == '\n');
    try testing.expectEqual(@as(usize, w.er.n_spoil), lines);
}
