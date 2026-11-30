//! North West Light World, Inverted: a port of VT's app/Region/Inverted/
//! LightWorld/NorthWest.php (github.com/sporchia/alttp_vt_randomizer, MIT).
//! Its shops' rules have nothing to place, so they're left out.
const r = @import("../rules.zig");
const c = @import("common.zig");

pub const region = r.RegionRules{
    .region = .north_west_light_world,
    .enter = enter,
    .rules = &.{
        .{ .loc = .master_sword_pedestal, .req = pedestal },
        .{ .loc = .kings_tomb, .req = kingsTomb },
        .{ .loc = .kakariko_tavern, .req = tavern },
        .{ .loc = .chicken_house, .req = c.link },
        .{ .loc = .kakariko_well_top, .req = bombAndLink },
        .{ .loc = .kakariko_well_left, .req = wellBottom },
        .{ .loc = .kakariko_well_middle, .req = wellBottom },
        .{ .loc = .kakariko_well_right, .req = wellBottom },
        .{ .loc = .kakariko_well_bottom, .req = wellBottom },
        .{ .loc = .blinds_hideout_top, .req = bombAndLink },
        .{ .loc = .blinds_hideout_left, .req = c.linkOrSuperBunny },
        .{ .loc = .blinds_hideout_right, .req = c.linkOrSuperBunny },
        .{ .loc = .blinds_hideout_far_left, .req = c.linkOrSuperBunny },
        .{ .loc = .blinds_hideout_far_right, .req = c.linkOrSuperBunny },
        .{ .loc = .pegasus_rocks, .req = pegasusRocks },
        .{ .loc = .magic_bat, .req = magicBat },
        .{ .loc = .sick_kid, .req = sickKid },
        .{ .loc = .lumberjack_tree, .req = lumberjackTree },
        .{ .loc = .graveyard_ledge, .req = bombAndLink },
        .{ .loc = .mushroom, .req = c.link },
        .{ .loc = .lost_woods_hideout, .req = c.link },
    },
};

fn enter(w: *const r.World, it: *const r.Items) bool {
    return w.canEnter(.north_east_light_world, it);
}

/// A bunny can pull the sword.
fn pedestal(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.pendant_of_power) and it.has(.pendant_of_wisdom) and it.has(.pendant_of_courage);
}

fn kingsTomb(w: *const r.World, it: *const r.Items) bool {
    // PHP's && before ||: the mirror clip wants the boots clip too, and the
    // one-frame clip and Death Mountain's spin speed are ways on their own.
    return it.has(.pegasus_boots) and c.link(w, it) and
        (it.canLiftDarkRocks() or
            (w.cfg.canMirrorClip() and it.has(.magic_mirror) and it.has(.moon_pearl) and
                (w.cfg.canBootsClip() and it.has(.pegasus_boots))) or
            w.cfg.canOneFrameClipOW() or
            (w.canEnter(.east_death_mountain, it) and
                (w.cfg.canSuperSpeed() and it.canSpinSpeed() and
                    (it.has(.moon_pearl) or (w.cfg.canOWYBA() and it.hasABottle())))));
}

fn tavern(w: *const r.World, it: *const r.Items) bool {
    // VT asks config('cantTakeDamage') here, not 'region.cantTakeDamage';
    // neither is ever set.
    return c.link(w, it) or
        (w.cfg.canSuperBunny() and (it.has(.magic_mirror) or !c.cantTakeDamage(w)));
}

/// Kakariko Well's top chest, Blind's Hideout's, and Graveyard Ledge:
/// behind a bombable wall.
fn bombAndLink(w: *const r.World, it: *const r.Items) bool {
    return it.canBombThings() and c.link(w, it);
}

/// The rest of Kakariko Well: a super bunny can drop down the well.
fn wellBottom(w: *const r.World, it: *const r.Items) bool {
    return c.link(w, it) or w.cfg.canSuperBunny();
}

fn pegasusRocks(w: *const r.World, it: *const r.Items) bool {
    return it.has(.pegasus_boots) and c.link(w, it);
}

fn magicBat(w: *const r.World, it: *const r.Items) bool {
    return it.has(.powder) and c.link(w, it) and
        (it.has(.hammer) or
            (((w.cfg.canBootsClip() and it.has(.pegasus_boots)) or w.cfg.canOneFrameClipOW()) and
                (w.cfg.canFakeFlipper() or it.has(.flippers))));
}

fn sickKid(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.hasABottle();
}

fn lumberjackTree(w: *const r.World, it: *const r.Items) bool {
    return it.has(.defeat_agahnim) and
        ((it.has(.pegasus_boots) and c.link(w, it)) or
            w.cfg.canOneFrameClipOW() or
            (w.cfg.canMirrorWrap() and it.has(.magic_mirror)));
}
