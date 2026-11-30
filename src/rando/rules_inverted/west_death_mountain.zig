//! West Death Mountain, Inverted: a port of VT's app/Region/Inverted/
//! LightWorld/DeathMountain/West.php (github.com/sporchia/
//! alttp_vt_randomizer, MIT). The Ether Tablet and Spectacle Rock move to
//! East Death Mountain; Spectacle Rock Cave has no rule.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .west_death_mountain,
    .enter = enter,
    .rules = &.{
        .{ .loc = .old_man, .req = oldMan },
    },
};

fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.canFly() or
        (it.canLiftRocks() and w.lamp(it)) or
        (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
        w.cfg.canOneFrameClipOW() or
        (w.cfg.canOWYBA() and it.hasABottle());
}

fn oldMan(w: *const r.World, it: *const r.Items) bool {
    return w.lamp(it);
}
