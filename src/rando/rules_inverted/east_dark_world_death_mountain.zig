//! East Dark World Death Mountain, Inverted: a port of VT's app/Region/
//! Inverted/DarkWorld/DeathMountain/East.php (github.com/sporchia/
//! alttp_vt_randomizer, MIT). Superbunny Cave has no rule: Link's no bunny
//! here.
const r = @import("../rules.zig");
const c = @import("common.zig");

pub const region = r.RegionRules{
    .region = .east_dark_world_death_mountain,
    .enter = enter,
    .rules = &.{
        .{ .loc = .hookshot_cave_top_right, .req = hookshotCave },
        .{ .loc = .hookshot_cave_top_left, .req = hookshotCave },
        .{ .loc = .hookshot_cave_bottom_left, .req = hookshotCave },
        .{ .loc = .hookshot_cave_bottom_right, .req = hookshotCaveBottomRight },
    },
};

/// Across from the west side (VT's region.cantTakeDamage, which nothing
/// sets, would want the cane or cape), or up from the Light World's east
/// side with the mirror.
fn enter(w: *const r.World, it: *const r.Items) bool {
    return (w.canEnter(.west_dark_world_death_mountain, it) and
        (!c.cantTakeDamage(w) or it.has(.cane_of_byrna) or it.has(.cape) or
            (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or w.cfg.canOneFrameClipOW())) or
        (it.has(.magic_mirror) and it.has(.moon_pearl) and it.has(.hookshot) and
            w.canEnter(.west_death_mountain, it));
}

/// Into the cave: past the rock, mirrored down from above it, or clipped.
fn intoHookshotCave(w: *const r.World, it: *const r.Items) bool {
    return it.canLiftRocks() or
        (it.has(.magic_mirror) and it.canBombThings() and w.canEnter(.east_death_mountain, it)) or
        (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
        w.cfg.canOneFrameClipOW();
}

/// Hookshot Cave's top two and bottom left.
fn hookshotCave(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hookshot) and intoHookshotCave(w, it);
}

/// The boots can dash across to the bottom right.
fn hookshotCaveBottomRight(w: *const r.World, it: *const r.Items) bool {
    return (it.has(.hookshot) or it.has(.pegasus_boots)) and intoHookshotCave(w, it);
}
