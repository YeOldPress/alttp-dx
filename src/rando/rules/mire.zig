//! The Mire's rules: a port of VT's app/Region/Standard/DarkWorld/Mire.php
//! (MIT), glitched routes and all, each gated on the glitch it takes
//! (world.Config's canX switches). Its fairy and hint are left out.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .mire,
    .enter = enter,
    .rules = &.{
        .{ .loc = .mire_shed_left, .req = mireShed },
        .{ .loc = .mire_shed_right, .req = mireShed },
    },
};

/// VT's `config('canBunnyRevive', false)` on its own, which no logic in
/// config/logic.php sets.
fn canBunnyReviveCfg(c: anytype) bool {
    return if (@hasDecl(@TypeOf(c), "canBunnyRevive")) c.canBunnyRevive() else false;
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.rescue_zelda) and
        ((it.canLiftDarkRocks() and (it.canFly() or
            (c.canBootsClip() and it.has(.pegasus_boots)))) or
            c.canOneFrameClipOW() or
            ((((it.has(.moon_pearl) or it.canBunnyReviveGlitch(c)) and
                (c.canBootsClip() and it.has(.pegasus_boots))) or
                (c.canMirrorWrap() and it.has(.magic_mirror))) and
                w.canEnter(.south_dark_world, it)) or
            (c.canOWYBA() and it.hasABottle()));
}

/// Both Mire Shed chests: as Link, kept Link by the bottle glitch with
/// another way to stay so, or a super bunny with the mirror.
fn mireShed(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.moon_pearl) or
        ((c.canOWYBA() and it.hasABottle()) and
            (c.canOneFrameClipOW() or it.hasBottle(2) or
                (it.has(.magic_mirror) and it.has(.bug_catching_net) and canBunnyReviveCfg(c)) or
                (c.canBootsClip() and it.has(.pegasus_boots)))) or
        (c.canSuperBunny() and it.has(.magic_mirror));
}
