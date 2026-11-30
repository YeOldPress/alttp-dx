//! North East Light World's rules: a port of VT's
//! app/Region/Standard/LightWorld/NorthEast.php (MIT), glitched routes and
//! all, each gated on the glitch it takes (world.Config's canX switches, as
//! config/logic.php sets them for each logic).
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .north_east_light_world,
    .enter = enter,
    .rules = &.{
        .{ .loc = .sahasrahla, .req = sahasrahla },
        .{ .loc = .king_zora, .req = kingZora },
        .{ .loc = .potion_shop, .req = potionShop },
        .{ .loc = .zoras_ledge, .req = zorasLedge },
        .{ .loc = .waterfall_fairy_left, .req = waterfallFairy },
        .{ .loc = .waterfall_fairy_right, .req = waterfallFairy },
    },
};

fn enter(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.rescue_zelda);
}

fn sahasrahla(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.pendant_of_courage);
}

/// Past the rocks or through the water, or around them: a fake flipper, a
/// water walk or boots clip with the boots, or a one-frame clip.
fn kingZora(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return c.canFakeFlipper() or
        ((c.canWaterWalk() or c.canBootsClip()) and it.has(.pegasus_boots)) or
        c.canOneFrameClipOW() or
        it.canLiftRocks() or it.has(.flippers);
}

fn potionShop(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.mushroom);
}

/// Swum to, or walked on water with the boots, got there by a fake
/// flipper, spin speed, a boots clip or a one-frame clip.
fn zorasLedge(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.flippers) or
        (it.has(.pegasus_boots) and
            (c.canWaterWalk() and
                (c.canFakeFlipper() or
                    (c.canSuperSpeed() and it.canSpinSpeed()) or
                    c.canBootsClip() or
                    c.canOneFrameClipOW())));
}

/// Both Waterfall Fairy chests: swum to, or walked on water with the boots
/// or after a fake flipper as Link.
fn waterfallFairy(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.flippers) or
        (c.canWaterWalk() and (it.has(.pegasus_boots) or
            (it.has(.moon_pearl) and c.canFakeFlipper())));
}
