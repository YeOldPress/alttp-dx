//! North East Dark World: a port of VT's app/Region/Standard/DarkWorld/
//! NorthEast.php (github.com/sporchia/alttp_vt_randomizer, MIT), glitched
//! routes and all, each gated on the glitch it takes (world.Config's canX
//! switches). Its shops are left out.
const r = @import("../rules.zig");

fn enter(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.rescue_zelda) and
        ((c.canOWYBA() and it.hasABottle()) or
            c.canOneFrameClipOW() or
            (it.has(.moon_pearl) and (c.canBootsClip() and it.has(.pegasus_boots))) or
            // Mirror-clipped down from Death Mountain.
            (it.has(.magic_mirror) and c.canMirrorClip() and
                w.canEnter(.west_death_mountain, it) and
                ((c.canBootsClip() and it.has(.pegasus_boots)) or
                    it.canBunnyReviveGlitch(c) or
                    (c.canSuperSpeed() and it.canSpinSpeed()) or
                    (it.has(.moon_pearl) and c.canFakeFlipper()))) or
            it.has(.defeat_agahnim) or
            (it.has(.magic_mirror) and c.canMirrorWrap() and
                it.canBunnyReviveGlitch(c) and
                ((c.canSuperSpeed() and it.canSpinSpeed()) or
                    (c.canBootsClip() and it.has(.pegasus_boots)) or
                    c.canMirrorClip()) and
                w.canEnter(.west_death_mountain, it)) or
            (it.has(.hammer) and it.canLiftRocks() and it.has(.moon_pearl)) or
            ((it.canLiftDarkRocks() or
                (w.canEnter(.west_death_mountain, it) and
                    ((c.canSuperSpeed() and it.canSpinSpeed()) or
                        (it.has(.magic_mirror) and c.canMirrorClip())))) and
                it.has(.moon_pearl) and
                // VT's region.cantTakeDamage, which nothing sets, is off,
                // which leaves the fake flipper enough.
                (it.has(.hammer) or it.has(.flippers) or
                    (it.has(.magic_mirror) and c.canMirrorWrap() and it.canLiftRocks()) or
                    it.canBunnyReviveGlitch(c) or
                    (c.canWaterWalk() and it.has(.pegasus_boots)) or
                    c.canFakeFlipper())));
}

fn catfish(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return (it.canBunnyReviveGlitch(c) or
        it.has(.moon_pearl) or (c.canOWYBA() and it.hasABottle())) and
        (c.canOneFrameClipOW() or
            (c.canBootsClip() and it.has(.pegasus_boots)) or
            it.canLiftRocks());
}

/// Into the Pyramid Fairy's cave: both crystals, and the cracked wall; or
/// mirror-clipped in.
fn pyramidFairy(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return (it.has(.crystal5) and it.has(.crystal6) and
        w.canEnter(.south_dark_world, it) and
        ((it.has(.moon_pearl) and it.has(.hammer)) or
            (c.canOWYBA() and it.hasABottle()) or
            (it.has(.magic_mirror) and it.has(.defeat_agahnim)))) or
        (c.canMirrorClip() and it.has(.magic_mirror) and
            ((c.canSuperSpeed() and it.canSpinSpeed()) or
                c.canOneFrameClipOW() or
                (c.canBootsClip() and it.has(.pegasus_boots))));
}

fn pyramidFairySword(w: *const r.World, it: *const r.Items) bool {
    return it.hasSword(1) and pyramidFairy(w, it);
}

fn pyramidFairyBow(w: *const r.World, it: *const r.Items) bool {
    return it.canShootArrows(1) and pyramidFairy(w, it);
}

/// VT's goal is 'ganon' here: the Ganon crystals, and Agahnim's second
/// round, are wanted.
fn ganon(w: *const r.World, it: *const r.Items) bool {
    if (it.crystalCount() < w.cfg.crystals_ganon) return false;

    // As VT's World sets them: basic placement wants the better bow and
    // sword, and swordless wants the silvers.
    const require_better_bow = w.cfg.item_placement == .basic or w.cfg.swordless();
    const require_better_sword = w.cfg.item_placement == .basic;
    return (it.has(.moon_pearl) or (w.cfg.canOWYBA() and it.hasABottle())) and
        it.has(.defeat_agahnim2) and
        (!require_better_bow or it.canShootArrows(2)) and
        ((w.cfg.swordless() and it.has(.hammer) and
            (w.lamp(it) or (it.has(.fire_rod) and it.canExtendMagic(1)))) or
            (!require_better_sword and (it.hasSword(2) and
                (w.lamp(it) or (it.has(.fire_rod) and it.canExtendMagic(3))))) or
            (it.hasSword(3) and (w.lamp(it) or (it.has(.fire_rod) and it.canExtendMagic(2)))));
}

pub const region = r.RegionRules{
    .region = .north_east_dark_world,
    .enter = enter,
    .rules = &.{
        .{ .loc = .catfish, .req = catfish },
        .{ .loc = .pyramid_fairy_sword, .req = pyramidFairySword },
        .{ .loc = .pyramid_fairy_bow, .req = pyramidFairyBow },
        .{ .loc = .pyramid_fairy_left, .req = pyramidFairy },
        .{ .loc = .pyramid_fairy_right, .req = pyramidFairy },
        .{ .loc = .ganon, .req = ganon },
    },
    .preplaced = &.{
        .{ .loc = .pyramid_fairy_sword, .item = .l1_sword },
        .{ .loc = .pyramid_fairy_bow, .item = .bow },
        .{ .loc = .ganon, .item = .defeat_ganon },
    },
};
