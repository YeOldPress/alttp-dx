//! Tests for the dungeons' glitched routes (VT's app/Region/Standard
//! dungeon files, their `config('canX')` branches) and Retro's generic keys.
const std = @import("std");
const r = @import("../rules.zig");
const fill = @import("../fill.zig");

const Config = @FieldType(r.World, "cfg");

/// One of everything, and enough of what comes in levels and counts.
fn everything() r.Items {
    var it = r.Items{};
    for (std.enums.values(r.Item)) |item| it.add(item);
    for (0..3) |_| it.add(.progressive_sword);
    it.add(.progressive_glove);
    for (0..2) |_| it.add(.progressive_shield);
    it.add(.progressive_armor);
    for (0..3) |_| it.add(.bottle);
    for (std.enums.values(r.Item)) |item| {
        if (r.itemKind(item) == .key) for (0..8) |_| it.add(item);
    }
    for (0..24) |_| it.add(.piece_of_heart);
    for (0..10) |_| it.add(.boss_heart_container);
    return it;
}

fn without(it: r.Items, gone: []const r.Item) r.Items {
    var out = it;
    for (gone) |g| out.n[@backingInt(g)] = 0;
    return out;
}

fn world(glitches: Config.Glitches) r.World {
    var w = r.World.init(.{ .glitches = glitches });
    w.placed[@backingInt(r.Loc.turtle_rock_medallion)] = .quake;
    w.placed[@backingInt(r.Loc.misery_mire_medallion)] = .ether;
    return w;
}

test "the boots clip into the Desert Palace and up to the Tower of Hera" {
    var it = r.Items{};
    it.add(.rescue_zelda);
    it.add(.pegasus_boots);
    const none = world(.none);
    try std.testing.expect(!none.canEnter(.desert_palace, &it));
    try std.testing.expect(!none.canEnter(.tower_of_hera, &it));
    const owg = world(.overworld);
    try std.testing.expect(owg.canEnter(.desert_palace, &it));
    try std.testing.expect(owg.canEnter(.tower_of_hera, &it));
}

test "Turtle Rock opens by its ledges without the medallion, with glitches" {
    const it = without(everything(), &.{ .bombos, .ether, .quake });
    const none = world(.none);
    try std.testing.expect(!none.canEnter(.turtle_rock, &it));
    const owg = world(.overworld);
    try std.testing.expect(owg.canEnter(.turtle_rock, &it));
    try std.testing.expect(owg.canAccess(.turtle_rock_chain_chomps, &it));
}

test "Ganon's Tower lets a boots clip past the crystals" {
    const it = without(everything(), &.{ .crystal1, .crystal2, .crystal3, .crystal4, .crystal5, .crystal6, .crystal7 });
    const none = world(.none);
    try std.testing.expect(!none.canEnter(.ganons_tower, &it));
    const owg = world(.overworld);
    try std.testing.expect(owg.canEnter(.ganons_tower, &it));
}

test "Ice Palace needs nothing to melt the door with a one-frame clip" {
    const it = without(everything(), &.{ .fire_rod, .bombos });
    try std.testing.expect(!world(.none).canEnter(.ice_palace, &it));
    try std.testing.expect(!world(.overworld).canEnter(.ice_palace, &it));
    try std.testing.expect(world(.hybrid_major).canEnter(.ice_palace, &it));
}

test "the Swamp Palace's first key stays put unless the logic can clip past it" {
    const it = r.Items{};
    var none = world(.none);
    try std.testing.expect(!none.canFill(.swamp_palace_entrance, .key_d3, &it, false));
    try std.testing.expect(none.canFill(.swamp_palace_entrance, .key_d2, &it, false));
    var hmg = world(.hybrid_major);
    try std.testing.expect(hmg.canFill(.swamp_palace_entrance, .twenty_rupees, &it, false));
}

test "the Swamp Palace's hammer pegs can be clipped past from the Tower of Hera" {
    const it = without(everything(), &.{.hammer});
    try std.testing.expect(!world(.overworld).canAccess(.swamp_palace_boss, &it));
    try std.testing.expect(world(.hybrid_major).canAccess(.swamp_palace_boss, &it));
}

test "the bottle glitch keeps Link from turning into a bunny at the doors" {
    const it = without(everything(), &.{.moon_pearl});
    try std.testing.expect(!world(.none).canEnter(.thieves_town, &it));
    try std.testing.expect(world(.major).canEnter(.thieves_town, &it));
    try std.testing.expect(world(.major).canEnter(.palace_of_darkness, &it));
}

test "Retro's shop key opens every small key door" {
    const no_keys = without(everything(), &.{ .key_d1, .key_d5, .key_a2, .key_d7, .shop_key });
    var bought = no_keys;
    bought.add(.shop_key);
    const w = r.World.init(.{ .mode = .retro });
    for ([_]r.Loc{ .palace_of_darkness_big_key_chest, .ganons_tower_moldorm_chest }) |loc| {
        try std.testing.expect(!w.canAccess(loc, &no_keys));
        try std.testing.expect(w.canAccess(loc, &bought));
    }
    // The Ice Palace's spike room takes the hookshot, or a key, or the shop's.
    const no_hookshot = without(no_keys, &.{.hookshot});
    var bought_no_hookshot = no_hookshot;
    bought_no_hookshot.add(.shop_key);
    try std.testing.expect(!w.canAccess(.ice_palace_spike_room, &no_hookshot));
    try std.testing.expect(w.canAccess(.ice_palace_spike_room, &bought_no_hookshot));
}

test "the glitched logics fill seeds that can be finished" {
    for ([_]Config.Glitches{ .overworld, .hybrid_major, .major }) |g| {
        var seed: u64 = 1;
        while (seed <= 6) : (seed += 1) {
            var w = try fill.generate(seed, .{ .glitches = g });
            try std.testing.expect(fill.beatable(&w));
        }
    }
}
