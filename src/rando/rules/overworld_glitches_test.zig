//! Tests for the overworld region files' glitched routes (VT's canX
//! switches, as config/logic.php sets them for each logic) and the
//! Standard escape.
const std = @import("std");
const world = @import("../world.zig");
const fill = @import("../fill.zig");

const World = world.World;
const Items = world.Items;
const Config = world.Config;

fn with(comptime list: []const world.Item) Items {
    var it = Items{};
    it.add(.rescue_zelda);
    for (list) |i| it.add(i);
    return it;
}

test "the glitched routes are only there under the logics that allow them" {
    const none = World.init(.{});
    const owg = World.init(.{ .glitches = .overworld });
    const mg = World.init(.{ .glitches = .major });

    // Zora's Ledge: walked on water with the boots, after a boots clip.
    const boots = with(&.{.pegasus_boots});
    try std.testing.expect(!none.canAccess(.zoras_ledge, &boots));
    try std.testing.expect(owg.canAccess(.zoras_ledge, &boots));

    // Graveyard Ledge: clipped onto in a frame with nothing at all.
    const nothing = with(&.{});
    try std.testing.expect(!none.canAccess(.graveyard_ledge, &nothing));
    try std.testing.expect(!owg.canAccess(.graveyard_ledge, &nothing));
    try std.testing.expect(mg.canAccess(.graveyard_ledge, &nothing));

    // Death Mountain by a boots clip, no flute or lamp.
    try std.testing.expect(!none.canEnter(.west_death_mountain, &boots));
    try std.testing.expect(owg.canEnter(.west_death_mountain, &boots));

    // The Dark World by a bottle, under Major Glitches only.
    const bottle = with(&.{.bottle});
    try std.testing.expect(!owg.canEnter(.north_east_dark_world, &bottle));
    try std.testing.expect(mg.canEnter(.north_east_dark_world, &bottle));
    try std.testing.expect(mg.canAccess(.hype_cave_top, &bottle));

    // A super bunny gets the Superbunny Cave without the pearl.
    const dm = with(&.{ .pegasus_boots, .titans_mitt, .hookshot, .ocarina_active });
    try std.testing.expect(!none.canAccess(.superbunny_cave_top, &dm));
    try std.testing.expect(owg.canAccess(.superbunny_cave_top, &dm));
}

test "VT's canBunnyRevive switch stays off" {
    // No logic in config/logic.php sets it, so a bunny revive never
    // counts, even with the net and a bottle.
    const it = with(&.{ .bottle, .bug_catching_net });
    const cfg: Config = .{ .glitches = .major };
    try std.testing.expect(it.canBunnyRevive(cfg));
    try std.testing.expect(!it.canBunnyReviveGlitch(cfg));
    const hard: Config = .{ .glitches = .major, .item_functionality = .hard };
    try std.testing.expect(!it.canBunnyRevive(hard));
}

test "glitched seeds fill and can be finished" {
    for ([_]Config.Glitches{ .overworld, .hybrid_major, .major }) |g| {
        var seed: u64 = 1;
        while (seed <= 8) : (seed += 1) {
            var w = try fill.generate(seed, .{ .glitches = g });
            try std.testing.expect(fill.beatable(&w));
        }
    }
}

test "the Standard escape puts something to fight with at the uncle" {
    var seed: u64 = 1;
    while (seed <= 12) : (seed += 1) {
        var w = try fill.generate(seed, .{ .mode = .standard });
        try std.testing.expect(fill.beatable(&w));
        var uncle = Items{};
        uncle.add(w.itemAt(.links_uncle).?);
        try std.testing.expect(uncle.canKillEscapeThings());
    }
}
