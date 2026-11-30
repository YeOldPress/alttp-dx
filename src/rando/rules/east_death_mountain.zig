//! East Death Mountain's rules: a port of VT's
//! app/Region/Standard/LightWorld/DeathMountain/East.php (MIT), glitched
//! routes and all, each gated on the glitch it takes (world.Config's canX
//! switches). Its shop is left out.
//!
//! Where VT asks `has('Bottle')` it means an empty bottle, the item by that
//! name, and so does this.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .east_death_mountain,
    .enter = enter,
    .rules = &.{
        .{ .loc = .mimic_cave, .req = mimicCave },
        .{ .loc = .floating_island, .req = floatingIsland },
    },
};

fn enter(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.rescue_zelda) and
        (c.canOneFrameClipOW() or
            (c.canBootsClip() and it.has(.pegasus_boots)) or
            (c.canSuperSpeed() and it.canSpinSpeed()) or
            ((((c.canMirrorClip() or c.canMirrorWrap()) and it.has(.magic_mirror)) or it.has(.hookshot)) and
                w.canEnter(.west_death_mountain, it)) or
            (it.has(.hammer) and w.canEnter(.tower_of_hera, it)));
}

fn mimicCave(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.hammer) and it.has(.magic_mirror) and
        (c.canMirrorClip() or
            (c.canBootsClip() and it.has(.pegasus_boots) and
                (it.has(.moon_pearl) or (c.canOWYBA() and it.has(.bottle)))) or
            (c.canSuperSpeed() and it.canSpinSpeed() and it.has(.moon_pearl) and
                w.canEnter(.east_dark_world_death_mountain, it)) or
            c.canOneFrameClipOW() or
            (it.hasN(.key_d7, 2) and w.canEnter(.turtle_rock, it)));
}

fn floatingIsland(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return (c.canBootsClip() and it.has(.pegasus_boots)) or
        (c.canOWYBA() and it.has(.bottle)) or
        c.canOneFrameClipOW() or
        (it.has(.magic_mirror) and
            ((it.has(.moon_pearl) and it.canBombThings() and it.canLiftRocks()) or
                c.canMirrorWrap()) and
            w.canEnter(.east_dark_world_death_mountain, it));
}
