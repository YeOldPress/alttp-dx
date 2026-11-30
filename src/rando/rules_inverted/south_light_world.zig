//! South Light World, Inverted: a port of VT's app/Region/Inverted/
//! LightWorld/South.php (github.com/sporchia/alttp_vt_randomizer, MIT).
//! Link's House moves to the South Dark World, and the Bomb Merchant, with
//! the Big Red Bomb, takes its place (common.zig's bigRedBomb asks for
//! him). Its shops' rules have nothing to place, so they're left out.
const r = @import("../rules.zig");
const c = @import("common.zig");

pub const region = r.RegionRules{
    .region = .south_light_world,
    .enter = enter,
    .rules = &.{
        .{ .loc = .floodgate_chest, .req = c.linkOrSuperBunny },
        .{ .loc = .aginahs_cave, .req = bombAndLink },
        .{ .loc = .mini_moldorm_cave_far_left, .req = miniMoldormCave },
        .{ .loc = .mini_moldorm_cave_left, .req = miniMoldormCave },
        .{ .loc = .mini_moldorm_cave_right, .req = miniMoldormCave },
        .{ .loc = .mini_moldorm_cave_far_right, .req = miniMoldormCave },
        .{ .loc = .mini_moldorm_cave_npc, .req = miniMoldormCave },
        .{ .loc = .ice_rod_cave, .req = iceRodCave },
        .{ .loc = .hobo, .req = hobo },
        .{ .loc = .bombos_tablet, .req = bombosTablet },
        .{ .loc = .cave_45, .req = c.linkOrSuperBunny },
        .{ .loc = .checkerboard_cave, .req = checkerboardCave },
        .{ .loc = .library, .req = library },
        .{ .loc = .maze_race, .req = mazeRace },
        .{ .loc = .desert_ledge, .req = desertLedge },
        .{ .loc = .lake_hylia_island, .req = lakeHyliaIsland },
        .{ .loc = .sunken_treasure, .req = c.linkOrSuperBunny },
        .{ .loc = .flute_spot, .req = fluteSpot },
    },
};

fn enter(w: *const r.World, it: *const r.Items) bool {
    return w.canEnter(.north_east_light_world, it);
}

fn bombAndLink(w: *const r.World, it: *const r.Items) bool {
    return c.link(w, it) and it.canBombThings();
}

/// Mini Moldorm Cave's four chests and its NPC.
fn miniMoldormCave(w: *const r.World, it: *const r.Items) bool {
    return c.link(w, it) and it.canBombThings() and it.canKillMostThings(5);
}

fn iceRodCave(w: *const r.World, it: *const r.Items) bool {
    return (c.link(w, it) and it.canBombThings()) or
        (c.bigRedBomb(w, it) and w.cfg.canSuperBunny() and it.has(.magic_mirror));
}

fn hobo(w: *const r.World, it: *const r.Items) bool {
    return c.link(w, it) and
        ((w.cfg.canFakeFlipper() or it.has(.flippers)) or (w.cfg.canWaterWalk() and it.has(.pegasus_boots)));
}

fn bombosTablet(w: *const r.World, it: *const r.Items) bool {
    return it.has(.book_of_mudora) and (it.hasSword(2) or (w.cfg.swordless() and it.has(.hammer)));
}

fn checkerboardCave(w: *const r.World, it: *const r.Items) bool {
    return c.link(w, it) and it.canLiftRocks();
}

fn library(w: *const r.World, it: *const r.Items) bool {
    return c.linkOrSuperBunny(w, it) and it.has(.pegasus_boots);
}

fn mazeRace(w: *const r.World, it: *const r.Items) bool {
    return (it.has(.moon_pearl) and (it.has(.pegasus_boots) or it.canBombThings())) or
        w.cfg.canOneFrameClipOW();
}

fn desertLedge(w: *const r.World, it: *const r.Items) bool {
    return ((it.has(.moon_pearl) or w.cfg.canDungeonRevive() or
        (w.cfg.canSuperBunny() and it.has(.magic_mirror)) or
        (w.cfg.canOWYBA() and it.hasABottle())) and w.canEnter(.desert_palace, it)) or
        w.cfg.canOneFrameClipOW() or
        (w.cfg.canBootsClip() and it.has(.pegasus_boots));
}

fn lakeHyliaIsland(w: *const r.World, it: *const r.Items) bool {
    return (c.link(w, it) and
        (it.has(.flippers) or
            (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
            (w.cfg.canSuperSpeed() and it.canSpinSpeed()))) or
        w.cfg.canOneFrameClipOW();
}

fn fluteSpot(w: *const r.World, it: *const r.Items) bool {
    return c.link(w, it) and it.has(.shovel);
}
