//! Inverted's rules at work: what Link reaches from his house in the Dark
//! World, and seeds that fill and can be finished whatever the settings.
const std = @import("std");
const world = @import("../world.zig");
const fill = @import("../fill.zig");
const locs = @import("../locations.zig");

const World = world.World;
const Items = world.Items;
const Config = world.Config;

fn reached(w: *World, start: Items) Items {
    w.resetCollected();
    return w.collectItems(start);
}

test "Link starts in the Dark World and needs the pearl, or a way, for the Light" {
    var w = World.init(.{ .mode = .inverted });
    var it = Items{};
    it.add(.rescue_zelda);
    // Home, and the Dark World's west and south around it.
    try std.testing.expect(w.canAccess(.links_house, &it));
    try std.testing.expect(w.canAccess(.hype_cave_top, &it));
    try std.testing.expect(w.canAccess(.c_shaped_house, &it));
    // Not the Light World, nor the east of the Dark.
    try std.testing.expect(!w.canAccess(.sahasrahlas_hut_left, &it));
    try std.testing.expect(!w.canAccess(.sanctuary, &it));
    try std.testing.expect(!w.canEnter(.north_east_dark_world, &it));

    // Agahnim's portal opens the Light World, but a bunny can't get in
    // Sahasrahla's hut.
    it.add(.defeat_agahnim);
    try std.testing.expect(w.canEnter(.north_east_light_world, &it));
    try std.testing.expect(!w.canAccess(.sahasrahlas_hut_left, &it));
    // A bunny can pull the sword, though.
    inline for (.{ .pendant_of_power, .pendant_of_wisdom, .pendant_of_courage }) |p| it.add(p);
    try std.testing.expect(w.canAccess(.master_sword_pedestal, &it));
    it.add(.moon_pearl);
    try std.testing.expect(w.canAccess(.sahasrahlas_hut_left, &it));
}

test "the Big Red Bomb is the Bomb Merchant's, in the Light World, for the fifth and sixth crystals" {
    var w = World.init(.{ .mode = .inverted });
    var it = Items{};
    inline for (.{ .rescue_zelda, .hammer, .magic_mirror, .crystal5, .crystal6 }) |i| it.add(i);
    // The hammer gets over to the pyramid, but the bomb's in the Light
    // World.
    try std.testing.expect(w.canEnter(.north_east_dark_world, &it));
    try std.testing.expect(!w.canAccess(.pyramid_fairy_left, &it));
    inline for (.{ .defeat_agahnim, .moon_pearl }) |i| it.add(i);
    try std.testing.expect(w.canAccess(.pyramid_fairy_left, &it));
    it.remove(.crystal6);
    try std.testing.expect(!w.canAccess(.pyramid_fairy_left, &it));
}

test "the Tower of Hera is over the hammer's pegs, and Agahnim's tower on Dark Death Mountain" {
    var w = World.init(.{ .mode = .inverted });
    var it = Items{};
    inline for (.{ .rescue_zelda, .ocarina_active, .lamp, .progressive_sword }) |i| it.add(i);
    try std.testing.expect(w.canEnter(.west_dark_world_death_mountain, &it));
    try std.testing.expect(w.canEnter(.hyrule_castle_tower, &it));
    try std.testing.expect(!w.canEnter(.tower_of_hera, &it));
    inline for (.{ .moon_pearl, .hookshot, .hammer }) |i| it.add(i);
    try std.testing.expect(w.canEnter(.east_death_mountain, &it));
    try std.testing.expect(w.canEnter(.tower_of_hera, &it));
}

test "Ganon's Tower opens at the castle, and Ganon's under it" {
    var w = World.init(.{ .mode = .inverted, .crystals_tower = 0 });
    var it = Items{};
    it.add(.rescue_zelda);
    try std.testing.expect(!w.canEnter(.ganons_tower, &it));
    inline for (.{ .defeat_agahnim, .moon_pearl }) |i| it.add(i);
    try std.testing.expect(w.canEnter(.ganons_tower, &it));
    try std.testing.expectEqual(locs.Region.north_east_light_world, locs.regionIn(.ganon, true));
}

test "the glitched clauses follow the logic" {
    var it = Items{};
    inline for (.{ .rescue_zelda, .pegasus_boots }) |i| it.add(i);
    var none = World.init(.{ .mode = .inverted });
    var owg = World.init(.{ .mode = .inverted, .glitches = .overworld });
    // Boots clips up Death Mountain.
    try std.testing.expect(!none.canEnter(.west_death_mountain, &it));
    try std.testing.expect(owg.canEnter(.west_death_mountain, &it));
    // A super bunny's Kakariko Well.
    var agahnim = it;
    agahnim.add(.defeat_agahnim);
    try std.testing.expect(!none.canAccess(.kakariko_well_left, &agahnim));
    try std.testing.expect(owg.canAccess(.kakariko_well_left, &agahnim));
}

test "Inverted seeds fill and can be finished, the same way each time" {
    const settings = [_]Config{
        .{ .mode = .inverted },
        .{ .mode = .inverted, .item_placement = .basic },
        .{ .mode = .inverted, .accessibility = .locations },
        .{ .mode = .inverted, .dungeon_items = .full },
        .{ .mode = .inverted, .weapons = .swordless },
        .{ .mode = .inverted, .glitches = .overworld },
        .{ .mode = .inverted, .glitches = .major },
        .{ .mode = .inverted, .goal = .fast_ganon, .crystals_tower = 3, .crystals_ganon = 2 },
        .{ .mode = .inverted, .boss_shuffle = .full },
    };
    for (settings) |cfg| {
        var seed: u64 = 1;
        while (seed <= 8) : (seed += 1) {
            var w = try fill.generate(seed, cfg);
            try std.testing.expect(fill.beatable(&w));
            var again = try fill.generate(seed, cfg);
            try std.testing.expectEqualSlices(?world.Item, &w.placed, &again.placed);
        }
    }
}

test "an Inverted seed puts the Triforce on Ganon, in the Light World" {
    var w = try fill.generate(3, .{ .mode = .inverted });
    try std.testing.expectEqual(world.Item.triforce, w.itemAt(.ganon).?);
    const got = reached(&w, .{});
    try std.testing.expect(got.has(.triforce));
}
