//! North West Dark World: a port of VT's app/Region/Standard/DarkWorld/
//! NorthWest.php (github.com/sporchia/alttp_vt_randomizer, MIT), glitched
//! routes and all, each gated on the glitch it takes (world.Config's canX
//! switches). Its shop is left out.
const r = @import("../rules.zig");

/// VT's `config('canBunnySurf', false)`, which no logic in
/// config/logic.php sets: kept so enter reads as VT's does.
fn canBunnySurf(c: anytype) bool {
    return if (@hasDecl(@TypeOf(c), "canBunnySurf")) c.canBunnySurf() else false;
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.rescue_zelda) and
        (c.canOneFrameClipOW() or
            (c.canOWYBA() and it.hasABottle()) or
            // Mirrored down from Death Mountain.
            (w.canEnter(.west_death_mountain, it) and it.has(.magic_mirror) and
                (c.canMirrorClip() or
                    (c.canMirrorWrap() and
                        ((c.canBootsClip() and it.has(.pegasus_boots)) or
                            (c.canSuperSpeed() and it.canSpinSpeed()))))) or
            (canBunnySurf(c) and c.canMirrorWrap() and it.has(.magic_mirror) and
                it.has(.flippers) and it.has(.defeat_agahnim)) or
            (it.has(.moon_pearl) and
                ((w.canEnter(.north_east_dark_world, it) and
                    ((it.has(.hookshot) or (c.canMirrorWrap() and it.has(.magic_mirror))) and
                        (it.canLiftRocks() or it.has(.hammer) or
                            (it.has(.flippers) or it.canBunnyReviveGlitch(c))))) or
                    (it.has(.hammer) and it.canLiftRocks()) or
                    it.canLiftDarkRocks() or
                    (c.canBootsClip() and it.has(.pegasus_boots)) or
                    (c.canSuperSpeed() and it.canSpinSpeed()))));
}

fn brewery(w: *const r.World, it: *const r.Items) bool {
    return it.canBombThings() and it.pearlOrOWYBA(w.cfg);
}

/// The C-Shaped House and the Chest Game: as Link, or as a super bunny.
fn superBunny(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.moon_pearl) or c.canSuperBunny() or
        (c.canOWYBA() and it.hasABottle()) or
        it.canBunnyReviveGlitch(c);
}

/// Over the dark rocks, mirror-wrapped, or swum or fake-flippered round
/// and clipped or sped past them.
fn pastTheDarkRocks(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.canLiftDarkRocks() or
        (it.has(.magic_mirror) and c.canMirrorWrap()) or
        ((c.canFakeFlipper() or it.has(.flippers)) and
            (c.canOneFrameClipOW() or
                (c.canBootsClip() and it.has(.pegasus_boots)) or
                (c.canSuperSpeed() and it.canSpinSpeed())));
}

fn hammerPegs(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hammer) and it.pearlOrOWYBA(w.cfg) and pastTheDarkRocks(w, it);
}

fn bumperCave(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return c.canOneFrameClipOW() or
        (it.pearlOrOWYBA(c) and
            ((c.canBootsClip() and it.has(.pegasus_boots)) or
                ((c.item_placement != .basic or it.has(.hookshot)) and
                    it.canLiftRocks() and it.has(.cape))));
}

fn blacksmith(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return (c.item_placement != .basic or it.has(.magic_mirror)) and
        ((it.pearlOrOWYBA(c) and it.canLiftDarkRocks()) or
            ((c.canOWYBA() and it.hasABottle()) and
                (c.canOneFrameClipOW() or
                    (c.canBootsClip() and it.has(.pegasus_boots) and
                        (it.has(.moon_pearl) or it.hasBottle(2))))));
}

fn purpleChest(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return w.canAccess(.blacksmith, it) and
        ((it.has(.magic_mirror) and c.canMirrorWrap()) or
            (it.pearlOrOWYBA(c) and
                (it.canLiftDarkRocks() or
                    ((c.canFakeFlipper() or it.has(.flippers)) and
                        (c.canOneFrameClipOW() or
                            (c.canBootsClip() and it.has(.pegasus_boots)) or
                            (c.canSuperSpeed() and it.canSpinSpeed()))))));
}

pub const region = r.RegionRules{
    .region = .north_west_dark_world,
    .enter = enter,
    .rules = &.{
        .{ .loc = .brewery, .req = brewery },
        .{ .loc = .c_shaped_house, .req = superBunny },
        .{ .loc = .chest_game, .req = superBunny },
        .{ .loc = .hammer_pegs, .req = hammerPegs },
        .{ .loc = .bumper_cave, .req = bumperCave },
        .{ .loc = .blacksmith, .req = blacksmith },
        .{ .loc = .purple_chest, .req = purpleChest },
    },
};
