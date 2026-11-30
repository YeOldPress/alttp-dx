//! East Dark World Death Mountain's rules: a port of VT's
//! app/Region/Standard/DarkWorld/DeathMountain/East.php (MIT), glitched
//! routes and all, each gated on the glitch it takes (world.Config's canX
//! switches). Its shop is left out.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .east_dark_world_death_mountain,
    .enter = enter,
    .rules = &.{
        .{ .loc = .superbunny_cave_top, .req = superbunnyCave },
        .{ .loc = .superbunny_cave_bottom, .req = superbunnyCave },
        .{ .loc = .hookshot_cave_top_right, .req = hookshotCave },
        .{ .loc = .hookshot_cave_top_left, .req = hookshotCave },
        .{ .loc = .hookshot_cave_bottom_left, .req = hookshotCave },
        .{ .loc = .hookshot_cave_bottom_right, .req = hookshotCaveBottomRight },
    },
};

fn enter(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.rescue_zelda) and
        ((it.canLiftDarkRocks() and w.canEnter(.east_death_mountain, it)) or
            (c.canBootsClip() and it.has(.pegasus_boots) and
                (it.has(.moon_pearl) or it.has(.hammer) or
                    (c.canOWYBA() and it.hasABottle()))) or
            c.canOneFrameClipOW() or
            (w.canEnter(.west_death_mountain, it) and
                (c.canMirrorClip() or c.canMirrorWrap()) and
                it.has(.magic_mirror)));
}

/// As Link, a super bunny, or kept Link by the bottle glitch after a clip.
fn superbunnyCave(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return c.canSuperBunny() or it.has(.moon_pearl) or
        ((c.canOWYBA() and it.hasABottle()) and
            ((c.canBootsClip() and it.has(.pegasus_boots)) or c.canOneFrameClipOW()));
}

/// Into the cave: as Link, past the rock or clipped past it.
fn intoHookshotCave(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return (it.has(.moon_pearl) or (c.canOWYBA() and it.hasABottle())) and
        (it.canLiftRocks() or c.canOneFrameClipOW() or
            (c.canBootsClip() and it.has(.pegasus_boots)));
}

/// Hookshot Cave's top two and bottom left.
fn hookshotCave(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hookshot) and intoHookshotCave(w, it);
}

/// The bottom right's reached with a boots dash too, outside basic placement.
fn hookshotCaveBottomRight(w: *const r.World, it: *const r.Items) bool {
    return (it.has(.hookshot) or (w.cfg.item_placement != .basic and it.has(.pegasus_boots))) and
        intoHookshotCave(w, it);
}
