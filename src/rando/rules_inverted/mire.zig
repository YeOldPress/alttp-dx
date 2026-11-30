//! The Mire, Inverted: a port of VT's app/Region/Inverted/DarkWorld/
//! Mire.php (github.com/sporchia/alttp_vt_randomizer, MIT). Link's no bunny
//! there, so the Mire Shed has no rule.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .mire,
    .enter = enter,
};

/// Flown in, or mirrored over from the desert.
fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.canFly() or
        (it.has(.magic_mirror) and w.canEnter(.south_light_world, it)) or
        (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
        (w.cfg.canOWYBA() and it.hasABottle()) or
        w.cfg.canOneFrameClipOW();
}
