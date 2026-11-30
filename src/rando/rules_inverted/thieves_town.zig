//! Thieves' Town, Inverted: a port of VT's app/Region/Inverted/
//! ThievesTown.php (github.com/sporchia/alttp_vt_randomizer, MIT), over the
//! Standard rules it extends. Only the way in changes: Link needs no pearl
//! in the Dark World. Standard's boss asks its own can_enter, so it's given
//! again here over this one.
const r = @import("../rules.zig");
const c = @import("common.zig");
const keys = @import("../rules/keys.zig");
const standard = @import("../rules/thieves_town.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .rules = &.{
        .{ .loc = .thieves_town_boss, .req = boss },
    },
});

fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.basicReady(w, it, 1, 7, false) and w.canEnter(.north_west_dark_world, it);
}

/// Standard's, the region's entry being asked already.
fn boss(w: *const r.World, it: *const r.Items) bool {
    return keys.has(w, it, .key_d4, 1) and it.has(.big_key_d4) and
        r.canBeat(w.boss(.thieves_town), w, it) and
        c.mapAndCompass(w, it, .thieves_town_boss, .compass_d4, .map_d4);
}
