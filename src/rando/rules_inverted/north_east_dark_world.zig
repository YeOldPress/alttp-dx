//! North East Dark World, Inverted: a port of VT's app/Region/Inverted/
//! DarkWorld/NorthEast.php (github.com/sporchia/alttp_vt_randomizer, MIT).
//! Ganon's moved to the Light World, under the castle; the Pyramid's still
//! here, with no rule, and its fairy wants the Big Red Bomb and the mirror
//! (VT's region.swordsInPool, which is always on, gives the fairy's two
//! chests the same). Its shop's rule has nothing to place, so it's left out.
const r = @import("../rules.zig");
const c = @import("common.zig");

pub const region = r.RegionRules{
    .region = .north_east_dark_world,
    .enter = enter,
    .rules = &.{
        .{ .loc = .catfish, .req = catfish },
        .{ .loc = .pyramid_fairy_sword, .req = pyramidFairySword },
        .{ .loc = .pyramid_fairy_bow, .req = pyramidFairyBow },
        .{ .loc = .pyramid_fairy_left, .req = pyramidFairy },
        .{ .loc = .pyramid_fairy_right, .req = pyramidFairy },
    },
    // As the Standard region's constructor sets them, so they don't
    // upgrade.
    .preplaced = &.{
        .{ .loc = .pyramid_fairy_sword, .item = .l1_sword },
        .{ .loc = .pyramid_fairy_bow, .item = .bow },
    },
};

/// Over from the west across the water or the pegs, flown in, or mirrored
/// down from the Light World.
fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.canFly() or
        it.has(.hammer) or
        it.has(.flippers) or
        (it.has(.magic_mirror) and w.canEnter(.north_east_light_world, it)) or
        (w.cfg.canOWYBA() and it.hasABottle()) or
        (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
        (w.cfg.canWaterWalk() and it.has(.pegasus_boots)) or
        (w.cfg.canSuperSpeed() and it.canSpinSpeed()) or
        (!c.cantTakeDamage(w) and w.cfg.canFakeFlipper()) or
        it.canBunnyReviveGlitch(w.cfg) or
        w.cfg.canOneFrameClipOW();
}

fn catfish(w: *const r.World, it: *const r.Items) bool {
    return it.canLiftRocks() or
        (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
        w.cfg.canOneFrameClipOW() or
        (it.has(.magic_mirror) and w.canEnter(.south_light_world, it) and
            (it.has(.moon_pearl) or (w.cfg.canOWYBA() and it.hasABottle())) and
            (it.has(.flippers) or w.cfg.canFakeFlipper() or (w.cfg.canWaterWalk() and it.has(.pegasus_boots))));
}

/// Into the Pyramid Fairy's cave: the Big Red Bomb on the wall, and the
/// mirror (Link's no bunny in the Dark World, but the fairy only takes the
/// bomb from the Light World's side, as VT has it).
fn pyramidFairy(w: *const r.World, it: *const r.Items) bool {
    return c.bigRedBomb(w, it) and it.has(.magic_mirror);
}

fn pyramidFairySword(w: *const r.World, it: *const r.Items) bool {
    return it.hasSword(1) and pyramidFairy(w, it);
}

fn pyramidFairyBow(w: *const r.World, it: *const r.Items) bool {
    return it.canShootArrows(1) and pyramidFairy(w, it);
}
