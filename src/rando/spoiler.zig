//! A seed's spoiler log: its settings by alttpr.com's names, the medallions,
//! each dungeon's prize, the bosses when they're shuffled, then every
//! location, region by region, and what the seed put there. `zelda3 tools
//! rando <seed>` prints it, and the start menu's Randomizer screen saves it
//! to a file.
const std = @import("std");
const world_mod = @import("world.zig");
const locs = @import("locations.zig");
const fill = @import("fill.zig");
const options = @import("options.zig");
const items = @import("items.zig");

const World = world_mod.World;
const Config = world_mod.Config;
const Loc = locs.Loc;

/// The ten dungeons with a prize, and where it's kept.
const kPrizes = [_]struct { name: []const u8, loc: Loc }{
    .{ .name = "Eastern Palace", .loc = .eastern_palace_prize },
    .{ .name = "Desert Palace", .loc = .desert_palace_prize },
    .{ .name = "Tower of Hera", .loc = .tower_of_hera_prize },
    .{ .name = "Palace of Darkness", .loc = .palace_of_darkness_prize },
    .{ .name = "Swamp Palace", .loc = .swamp_palace_prize },
    .{ .name = "Skull Woods", .loc = .skull_woods_prize },
    .{ .name = "Thieves' Town", .loc = .thieves_town_prize },
    .{ .name = "Ice Palace", .loc = .ice_palace_prize },
    .{ .name = "Misery Mire", .loc = .misery_mire_prize },
    .{ .name = "Turtle Rock", .loc = .turtle_rock_prize },
};

/// Names for things the log would otherwise give as their tags.
const kNames = [_][2][]const u8{
    .{ "pendant_of_courage", "Pendant of Courage (green)" },
    .{ "pendant_of_power", "Pendant of Power (blue)" },
    .{ "pendant_of_wisdom", "Pendant of Wisdom (red)" },
    .{ "crystal1", "Crystal 1" },
    .{ "crystal2", "Crystal 2" },
    .{ "crystal3", "Crystal 3" },
    .{ "crystal4", "Crystal 4" },
    .{ "crystal5", "Crystal 5 (red)" },
    .{ "crystal6", "Crystal 6 (red)" },
    .{ "crystal7", "Crystal 7" },
    .{ "bombos", "Bombos" },
    .{ "ether", "Ether" },
    .{ "quake", "Quake" },
    // The arenas.
    .{ "eastern_palace", "Eastern Palace" },
    .{ "desert_palace", "Desert Palace" },
    .{ "tower_of_hera", "Tower of Hera" },
    .{ "palace_of_darkness", "Palace of Darkness" },
    .{ "swamp_palace", "Swamp Palace" },
    .{ "skull_woods", "Skull Woods" },
    .{ "thieves_town", "Thieves' Town" },
    .{ "ice_palace", "Ice Palace" },
    .{ "misery_mire", "Misery Mire" },
    .{ "turtle_rock", "Turtle Rock" },
    .{ "gt_bottom", "Ganon's Tower (bottom)" },
    .{ "gt_middle", "Ganon's Tower (middle)" },
    .{ "gt_top", "Ganon's Tower (top)" },
    // The bosses.
    .{ "armos_knights", "Armos Knights" },
    .{ "lanmolas", "Lanmolas" },
    .{ "moldorm", "Moldorm" },
    .{ "agahnim", "Agahnim" },
    .{ "helmasaur_king", "Helmasaur King" },
    .{ "arrghus", "Arrghus" },
    .{ "mothula", "Mothula" },
    .{ "blind", "Blind" },
    .{ "kholdstare", "Kholdstare" },
    .{ "vitreous", "Vitreous" },
    .{ "trinexx", "Trinexx" },
    .{ "agahnim2", "Agahnim 2" },
};

/// The dungeons by VT's codes for them, which the dungeon items' tags end
/// in (`key_p1`, `big_key_d6`).
const kDungeonCodes = [_][2][]const u8{
    .{ "h2", "Hyrule Castle" },   .{ "p1", "Eastern Palace" },
    .{ "p2", "Desert Palace" },   .{ "p3", "Tower of Hera" },
    .{ "a1", "Agahnim's Tower" }, .{ "d1", "Palace of Darkness" },
    .{ "d2", "Swamp Palace" },    .{ "d3", "Skull Woods" },
    .{ "d4", "Thieves' Town" },   .{ "d5", "Ice Palace" },
    .{ "d6", "Misery Mire" },     .{ "d7", "Turtle Rock" },
    .{ "a2", "Ganon's Tower" },
};

/// Every dungeon item by name: "Small Key (Eastern Palace)".
const kDungeonItemNames = blk: {
    const kinds = [_][2][]const u8{
        .{ "key_", "Small Key" }, .{ "big_key_", "Big Key" },
        .{ "map_", "Map" },       .{ "compass_", "Compass" },
    };
    var out: [kinds.len * kDungeonCodes.len + 1][2][]const u8 = undefined;
    var n = 0;
    for (kinds) |k| {
        for (kDungeonCodes) |d| {
            out[n] = .{ k[0] ++ d[0], k[1] ++ " (" ++ d[1] ++ ")" };
            n += 1;
        }
    }
    out[n] = .{ "key_gk", "Small Key (any dungeon)" };
    break :blk out;
};

fn nameOf(tag: []const u8) []const u8 {
    for (kNames ++ kDungeonItemNames) |n| {
        if (std.mem.eql(u8, n[0], tag)) return n[1];
    }
    return tag;
}

fn itemName(it: ?items.Item) []const u8 {
    return nameOf(if (it) |i| @tagName(i) else "?");
}

/// Writes `w`'s placement, seed `seed`'s, to `out`: the settings, its
/// code, the medallions, the prizes and the bosses, then every location.
pub fn write(w: *const World, seed: u64, out: *std.Io.Writer) !void {
    try out.print("Seed {d}\n", .{seed});
    try writeSettings(w.cfg, out);
    // The five pictures Continue and New Seed show for it.
    try out.writeAll("Code: ");
    try @import("hash_code.zig").write(@import("hash_code.zig").ofWorld(w, seed), out);
    try out.writeAll("\n");

    try out.writeAll("\nMedallions\n");
    try out.print("  Misery Mire: {s}\n", .{itemName(w.itemAt(.misery_mire_medallion))});
    try out.print("  Turtle Rock: {s}\n", .{itemName(w.itemAt(.turtle_rock_medallion))});

    try out.writeAll("\nPrizes\n");
    for (kPrizes) |p| try out.print("  {s}: {s}\n", .{ p.name, itemName(w.itemAt(p.loc)) });

    if (w.cfg.boss_shuffle != .none) {
        try out.writeAll("\nBosses\n");
        for (std.enums.values(world_mod.BossSlot)) |slot| {
            try out.print("  {s}: {s}\n", .{ nameOf(@tagName(slot)), nameOf(@tagName(w.boss(slot))) });
        }
    }

    // Entrance shuffle's connections, as ER's spoiler lists them (rando/er).
    if (w.cfg.entrance_shuffle != .none) {
        try out.writeAll("\nEntrances\n");
        try @import("er/er.zig").writeSpoiler(w, out);
    }

    // Retro's shops and take-any caves (shops.zig).
    const shop_plan = @import("shops.zig").plan(seed, w.cfg);
    try @import("shops.zig").writeSpoiler(out, w, &shop_plan);

    // Inverted moves a few locations to other regions.
    const inverted = w.cfg.inverted();
    for (locs.kRegionNames, 0..) |rname, ri| {
        try out.print("\n{s}\n", .{rname});
        for (locs.kLocs, 0..) |l, li| {
            if (@backingInt(locs.regionIn(@fromBackingInt(@intCast(li)), inverted)) != ri) continue;
            const item = w.placed[li] orelse continue;
            try out.print("  {s}: {s}\n", .{ l.name, nameOf(@tagName(item)) });
        }
    }
}

/// The settings, one to a line, as alttpr.com names them.
fn writeSettings(cfg: Config, out: *std.Io.Writer) !void {
    try out.print("Preset: {s}\n", .{options.presetName(cfg)});
    for (std.enums.values(options.Setting)) |s| {
        try out.print("{s}: {s}\n", .{ options.title(s), options.valueName(cfg, s) });
    }
    if (cfg.legacy_v1) try out.writeAll("Made as a file from before the settings were (save version 1) makes it\n");
}

/// Seed `seed`'s spoiler log, made with `cfg`, in memory `alloc` owns.
pub fn text(alloc: std.mem.Allocator, seed: u64, cfg: Config) ![]u8 {
    const w = try fill.generate(seed, cfg);
    var out: std.Io.Writer.Allocating = .init(alloc);
    errdefer out.deinit();
    try write(&w, seed, &out.writer);
    return out.toOwnedSlice();
}

test "a spoiler names the seed, its settings, its medallions and prizes, and every placed location" {
    const a = std.testing.allocator;
    const plain = try text(a, 5, .{});
    defer a.free(plain);
    try std.testing.expect(std.mem.startsWith(u8, plain, "Seed 5\nPreset: Default\nWorld State: Open\nGlitches Required: None\n"));
    try std.testing.expect(std.mem.indexOf(u8, plain, "\nGanon Vulnerable: 7 Crystals\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, plain, "\nCode: ") != null);
    try std.testing.expect(std.mem.indexOf(u8, plain, "\nMedallions\n  Misery Mire: ") != null);
    try std.testing.expect(std.mem.indexOf(u8, plain, "\nPrizes\n  Eastern Palace: ") != null);
    // Bosses only when they're shuffled.
    try std.testing.expect(std.mem.indexOf(u8, plain, "\nBosses\n") == null);
    try std.testing.expect(std.mem.indexOf(u8, plain, "Sahasrahla's Hut - Left: ") != null);

    // Every placed location once, after the header's lines.
    const w = try fill.generate(5, .{});
    var placed: usize = 0;
    for (w.placed) |p| placed += @intFromBool(p != null);
    var lines: usize = 0;
    var it = std.mem.splitScalar(u8, plain, '\n');
    while (it.next()) |l| lines += @intFromBool(std.mem.startsWith(u8, l, "  "));
    try std.testing.expectEqual(placed + 2 + kPrizes.len, lines);

    const basic = try text(a, 5, .{ .item_placement = .basic, .accessibility = .locations, .boss_shuffle = .simple });
    defer a.free(basic);
    try std.testing.expect(std.mem.startsWith(u8, basic, "Seed 5\nPreset: Custom\n"));
    try std.testing.expect(std.mem.indexOf(u8, basic, "\nItem Placement: Basic\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, basic, "\nAccessibility: 100% Locations\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, basic, "\nBosses\n  Eastern Palace: ") != null);
    try std.testing.expect(std.mem.indexOf(u8, basic, "  Ganon's Tower (top): ") != null);
}

test "dungeon items are named for their dungeons" {
    try std.testing.expectEqualStrings("Small Key (Hyrule Castle)", nameOf("key_h2"));
    try std.testing.expectEqualStrings("Big Key (Misery Mire)", nameOf("big_key_d6"));
    try std.testing.expectEqualStrings("Compass (Ganon's Tower)", nameOf("compass_a2"));
    try std.testing.expectEqualStrings("Small Key (any dungeon)", nameOf("key_gk"));
    try std.testing.expectEqualStrings("progressive_sword", nameOf("progressive_sword"));
}
