//! South Light World: a port of VT's app/Region/Standard/LightWorld/
//! South.php (github.com/sporchia/alttp_vt_randomizer, MIT), glitched
//! routes and all, each gated on the glitch it takes (world.Config's canX
//! switches). Its shops are left out.
const r = @import("../rules.zig");

/// VT's `config('canBunnySurf', false)`, which no logic in
/// config/logic.php sets: kept so Lake Hylia Island reads as VT's does.
fn canBunnySurf(c: anytype) bool {
    return if (@hasDecl(@TypeOf(c), "canBunnySurf")) c.canBunnySurf() else false;
}

/// Clipped down onto a ledge: in a frame, or with the boots.
fn clipDown(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canOneFrameClipOW() or (w.cfg.canBootsClip() and it.has(.pegasus_boots));
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.rescue_zelda);
}

fn aginahsCave(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.canBombThings();
}

fn miniMoldormCave(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.canBombThings() and it.canKillMostThings(5);
}

/// Swum to, walked on water with the boots, or fake-flippered.
fn hobo(w: *const r.World, it: *const r.Items) bool {
    return (w.cfg.canWaterWalk() and it.has(.pegasus_boots)) or
        w.cfg.canFakeFlipper() or it.has(.flippers);
}

fn bombosTablet(w: *const r.World, it: *const r.Items) bool {
    return it.has(.book_of_mudora) and
        (it.hasSword(2) or (w.cfg.swordless() and it.has(.hammer))) and
        (clipDown(w, it) or
            (it.has(.magic_mirror) and w.canEnter(.south_dark_world, it)));
}

fn cave45(w: *const r.World, it: *const r.Items) bool {
    return clipDown(w, it) or
        (it.has(.magic_mirror) and w.canEnter(.south_dark_world, it));
}

fn checkerboardCave(w: *const r.World, it: *const r.Items) bool {
    return it.canLiftRocks() and
        (clipDown(w, it) or
            (it.has(.magic_mirror) and w.canEnter(.mire, it)));
}

fn library(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.pegasus_boots);
}

fn desertLedge(w: *const r.World, it: *const r.Items) bool {
    return w.canEnter(.desert_palace, it);
}

fn lakeHyliaIsland(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return clipDown(w, it) or
        // Mirrored from the Dark World's water, walked on with the boots.
        (it.has(.magic_mirror) and c.canWaterWalk() and it.has(.pegasus_boots) and
            (it.has(.moon_pearl) or (c.canOWYBA() and it.hasABottle())) and
            w.canEnter(.north_west_dark_world, it)) or
        (it.has(.flippers) and it.has(.magic_mirror) and
            (canBunnySurf(c) or
                it.has(.moon_pearl) or (c.canOWYBA() and it.hasABottle())) and
            w.canEnter(.north_east_dark_world, it));
}

fn fluteSpot(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.shovel);
}

pub const region = r.RegionRules{
    .region = .south_light_world,
    .enter = enter,
    .rules = &.{
        .{ .loc = .aginahs_cave, .req = aginahsCave },
        .{ .loc = .mini_moldorm_cave_far_left, .req = miniMoldormCave },
        .{ .loc = .mini_moldorm_cave_left, .req = miniMoldormCave },
        .{ .loc = .mini_moldorm_cave_right, .req = miniMoldormCave },
        .{ .loc = .mini_moldorm_cave_far_right, .req = miniMoldormCave },
        .{ .loc = .mini_moldorm_cave_npc, .req = miniMoldormCave },
        .{ .loc = .hobo, .req = hobo },
        .{ .loc = .bombos_tablet, .req = bombosTablet },
        .{ .loc = .cave_45, .req = cave45 },
        .{ .loc = .checkerboard_cave, .req = checkerboardCave },
        .{ .loc = .library, .req = library },
        .{ .loc = .desert_ledge, .req = desertLedge },
        .{ .loc = .lake_hylia_island, .req = lakeHyliaIsland },
        .{ .loc = .flute_spot, .req = fluteSpot },
    },
};
