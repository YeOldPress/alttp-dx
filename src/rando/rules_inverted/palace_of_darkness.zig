//! Palace of Darkness, Inverted: a port of VT's app/Region/Inverted/
//! PalaceOfDarkness.php (github.com/sporchia/alttp_vt_randomizer, MIT),
//! over the Standard rules it extends. Only the way in changes: Link needs
//! no pearl in the Dark World. Standard's boss asks its own can_enter, so
//! it's given again here over this one.
const r = @import("../rules.zig");
const c = @import("common.zig");
const keys = @import("../rules/keys.zig");
const standard = @import("../rules/palace_of_darkness.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .rules = &.{
        .{ .loc = .palace_of_darkness_boss, .req = boss },
    },
});

/// VT's one-frame clip way asks `getRegion('West Death Mountain')`, the
/// region itself, which is always true: the clip alone does.
fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.basicReady(w, it, 1, 7, false) and
        (w.canEnter(.north_east_dark_world, it) or w.cfg.canOneFrameClipOW());
}

/// Standard's, the region's entry being asked already.
fn boss(w: *const r.World, it: *const r.Items) bool {
    return r.canBeat(w.boss(.palace_of_darkness), w, it) and
        it.has(.hammer) and w.lamp(it) and it.canShootArrows(1) and
        it.has(.big_key_d1) and keys.has(w, it, .key_d1, 6) and
        c.mapAndCompass(w, it, .palace_of_darkness_boss, .compass_d1, .map_d1);
}
