//! West Dark World Death Mountain's rules: a port of VT's
//! app/Region/Standard/DarkWorld/DeathMountain/West.php (MIT), glitched
//! routes and all, each gated on the glitch it takes (world.Config's canX
//! switches). Its fairy is left out.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .west_dark_world_death_mountain,
    .enter = enter,
    .rules = &.{
        .{ .loc = .spike_cave, .req = spikeCave },
    },
};

fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.has(.rescue_zelda) and w.canEnter(.west_death_mountain, it);
}

/// VT's region.cantTakeDamage, which nothing sets, is off, which leaves
/// the Cane of Byrna enough without the magic to spare. As a bunny kept
/// Link by the bottle glitch (clipped in), there's to be magic for three
/// bars of cape, or the cane.
fn spikeCave(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return (it.has(.moon_pearl) or
        (c.canOWYBA() and it.hasABottle() and
            ((it.has(.pegasus_boots) and c.canBootsClip()) or c.canOneFrameClipOW()) and
            ((it.has(.cape) and it.canExtendMagic(3)) or it.has(.cane_of_byrna)))) and
        it.has(.hammer) and it.canLiftRocks() and
        ((it.canExtendMagic(2) and it.has(.cape)) or it.has(.cane_of_byrna));
}
