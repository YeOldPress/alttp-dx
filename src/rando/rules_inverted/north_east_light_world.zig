//! North East Light World, Inverted: a port of VT's app/Region/Inverted/
//! LightWorld/NorthEast.php (github.com/sporchia/alttp_vt_randomizer, MIT).
//! Inverted puts Ganon here, under the castle, and the Light World is where
//! Link's a bunny without the pearl.
const r = @import("../rules.zig");
const c = @import("common.zig");

pub const region = r.RegionRules{
    .region = .north_east_light_world,
    .enter = enter,
    .rules = &.{
        .{ .loc = .sahasrahlas_hut_left, .req = sahasrahlasHut },
        .{ .loc = .sahasrahlas_hut_middle, .req = sahasrahlasHut },
        .{ .loc = .sahasrahlas_hut_right, .req = sahasrahlasHut },
        .{ .loc = .sahasrahla, .req = sahasrahla },
        .{ .loc = .king_zora, .req = kingZora },
        .{ .loc = .potion_shop, .req = potionShop },
        .{ .loc = .zoras_ledge, .req = zorasLedge },
        .{ .loc = .waterfall_fairy_left, .req = waterfallFairy },
        .{ .loc = .waterfall_fairy_right, .req = waterfallFairy },
        .{ .loc = .ganon, .req = ganon },
    },
    .preplaced = &.{.{ .loc = .ganon, .item = .defeat_ganon }},
};

/// Into the Light World from the Dark: Agahnim's portal at the castle, the
/// pearl and a portal rock, or the flute.
fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.has(.defeat_agahnim) or
        (it.has(.moon_pearl) and ((it.has(.hammer) and it.canLiftRocks()) or it.canLiftDarkRocks())) or
        (it.canFly() and it.canLiftDarkRocks()) or
        // Glitched access from Death Mountain. VT's `hasABottle(2)` is
        // hasABottle: it takes no count.
        (w.cfg.canOWYBA() and (it.hasABottle() or (it.hasABottle() and w.lamp(it)))) or
        (w.canEnter(.west_death_mountain, it) and (it.has(.moon_pearl) or it.has(.magic_mirror)) and
            ((w.cfg.canSuperSpeed() and it.canSpinSpeed()) or (w.cfg.canBootsClip() and it.has(.pegasus_boots)))) or
        w.cfg.canOneFrameClipOW();
}

/// The three chests behind Sahasrahla's bombable wall.
fn sahasrahlasHut(w: *const r.World, it: *const r.Items) bool {
    return ((it.has(.moon_pearl) or (w.cfg.canOWYBA() and it.hasABottle())) and it.canBombThings()) or
        (w.cfg.canSuperBunny() and it.has(.pegasus_boots) and
            (it.has(.magic_mirror) or !c.cantTakeDamage(w)));
}

fn sahasrahla(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.pendant_of_courage);
}

fn kingZora(w: *const r.World, it: *const r.Items) bool {
    return ((it.has(.moon_pearl) or (w.cfg.canOWYBA() and it.hasABottle())) and
        (it.canLiftRocks() or
            (w.cfg.canFakeFlipper() or it.has(.flippers)) or
            ((w.cfg.canBootsClip() or w.cfg.canWaterWalk()) and it.has(.pegasus_boots)) or
            (w.cfg.canSuperSpeed() and it.canSpinSpeed() and w.canEnter(.east_death_mountain, it)))) or
        w.cfg.canOneFrameClipOW();
}

fn potionShop(w: *const r.World, it: *const r.Items) bool {
    return (c.link(w, it) or w.cfg.canOneFrameClipOW()) and it.has(.mushroom);
}

fn zorasLedge(w: *const r.World, it: *const r.Items) bool {
    return c.link(w, it) and
        (it.has(.flippers) or
            (w.cfg.canWaterWalk() and
                ((w.cfg.canFakeFlipper() and w.cfg.canWaterWalk() and it.has(.moon_pearl) and w.cfg.canOneFrameClipOW()) or
                    ((w.cfg.canBootsClip() or w.cfg.canOneFrameClipOW() or (w.cfg.canSuperSpeed() and it.canSpinSpeed())) and
                        it.has(.pegasus_boots)))));
}

/// Both Waterfall Fairy chests.
fn waterfallFairy(w: *const r.World, it: *const r.Items) bool {
    return c.link(w, it) and
        (w.cfg.canFakeFlipper() or
            (w.cfg.canWaterWalk() and (it.has(.pegasus_boots) or it.has(.moon_pearl))) or
            it.has(.flippers) or
            (w.canEnter(.east_death_mountain, it) and
                ((w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
                    (w.cfg.canSuperSpeed() and it.canSpinSpeed()) or
                    w.cfg.canOneFrameClipOW())));
}

/// Ganon, the region's prize, for the goals that have him.
fn ganon(w: *const r.World, it: *const r.Items) bool {
    const goal = w.cfg.goal;
    if (goal == .dungeons and
        !(it.has(.pendant_of_courage) and it.has(.pendant_of_wisdom) and it.has(.pendant_of_power) and
            it.has(.defeat_agahnim) and it.crystalCount() == 7 and it.has(.defeat_agahnim2)))
        return false;
    if ((goal == .ganon or goal == .fast_ganon) and it.crystalCount() < w.cfg.crystals_ganon) return false;

    // As VT's World sets them: basic placement wants the better bow and
    // sword, and swordless wants the silvers.
    const require_better_bow = w.cfg.item_placement == .basic or w.cfg.swordless();
    const require_better_sword = w.cfg.item_placement == .basic;
    const pearl = it.has(.moon_pearl);
    return (c.link(w, it) or
        // An invisible Ganon fight, by storing a bunny beam in Ganon's
        // Tower.
        (w.cfg.canSuperBunny() and w.cfg.canDungeonRevive() and w.canEnter(.ganons_tower, it) and
            it.has(.cane_of_somaria) and it.has(.magic_mirror) and it.hasABottle())) and
        (it.has(.defeat_agahnim2) or goal == .fast_ganon) and
        (!require_better_bow or it.canShootArrows(2)) and
        ((w.cfg.swordless() and it.has(.hammer) and
            (w.lamp(it) or (it.has(.fire_rod) and ((it.canExtendMagic(2) and pearl) or it.canExtendMagic(3))))) or
            (!require_better_sword and it.hasSword(2) and
                (w.lamp(it) or (it.has(.fire_rod) and ((it.canExtendMagic(3) and pearl) or it.canExtendMagic(4))))) or
            (it.hasSword(3) and
                (w.lamp(it) or (it.has(.fire_rod) and ((it.canExtendMagic(2) and pearl) or it.canExtendMagic(3))))));
}
