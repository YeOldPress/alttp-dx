//! West Dark World Death Mountain, Inverted: a port of VT's app/Region/
//! Inverted/DarkWorld/DeathMountain/West.php (github.com/sporchia/
//! alttp_vt_randomizer, MIT). The Old Man's cave comes out here, with
//! Agahnim's tower on top.
const r = @import("../rules.zig");
const c = @import("common.zig");

pub const region = r.RegionRules{
    .region = .west_dark_world_death_mountain,
    .enter = enter,
    .rules = &.{
        .{ .loc = .spike_cave, .req = spikeCave },
    },
};

fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.canFly() or
        (it.canLiftRocks() and w.lamp(it)) or
        (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
        (w.cfg.canOWYBA() and it.hasABottle()) or
        w.cfg.canOneFrameClipOW();
}

/// Link's at home in the Dark World: no pearl. VT's `canExtendMagic()`
/// is two bars.
fn spikeCave(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hammer) and it.canLiftRocks() and
        ((it.canExtendMagic(2) and it.has(.cape)) or
            ((!c.cantTakeDamage(w) or it.canExtendMagic(2)) and it.has(.cane_of_byrna)));
}
