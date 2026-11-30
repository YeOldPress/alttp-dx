//! Skull Woods, Inverted: a port of VT's app/Region/Inverted/
//! SkullWoods.php (github.com/sporchia/alttp_vt_randomizer, MIT), over the
//! Standard rules it extends. Link needs no pearl in the Dark World, out
//! the back to the Bridge Room and the boss included.
const r = @import("../rules.zig");
const c = @import("common.zig");
const keys = @import("../rules/keys.zig");
const standard = @import("../rules/skull_woods.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .rules = &.{
        .{ .loc = .skull_woods_bridge_room, .req = bridgeRoom },
        .{ .loc = .skull_woods_boss, .req = boss },
    },
});

fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.basicReady(w, it, 1, 7, false) and w.canEnter(.north_west_dark_world, it);
}

fn bridgeRoom(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.fire_rod);
}

/// VT asks `$this->canEnter()` too, which canAccess already has.
fn boss(w: *const r.World, it: *const r.Items) bool {
    return it.has(.fire_rod) and
        (w.cfg.swordless() or it.hasSword(1)) and
        keys.has(w, it, .key_d3, 3) and
        r.canBeat(w.boss(.skull_woods), w, it) and
        c.mapAndCompass(w, it, .skull_woods_boss, .compass_d3, .map_d3);
}
