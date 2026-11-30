//! Misery Mire, Inverted: a port of VT's app/Region/Inverted/
//! MiseryMire.php (github.com/sporchia/alttp_vt_randomizer, MIT), over the
//! Standard rules it extends. Only the way in changes: Link needs no pearl
//! in the Dark World. Standard's boss asks its own can_enter, so it's given
//! again here over this one.
const r = @import("../rules.zig");
const c = @import("common.zig");
const standard = @import("../rules/misery_mire.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .rules = &.{
        .{ .loc = .misery_mire_boss, .req = boss },
    },
});

/// The medallion, a sword to wave it, the boots or hookshot over the
/// gaps, and something for the enemies.
fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.basicReady(w, it, 2, 12, true) and
        ((w.hasItemAt(.misery_mire_medallion, .bombos) and it.has(.bombos)) or
            (w.hasItemAt(.misery_mire_medallion, .ether) and it.has(.ether)) or
            (w.hasItemAt(.misery_mire_medallion, .quake) and it.has(.quake))) and
        (w.cfg.swordless() or it.hasSword(1)) and
        (it.has(.pegasus_boots) or it.has(.hookshot)) and
        it.canKillMostThings(8) and
        w.canEnter(.mire, it);
}

/// Standard's, the region's entry being asked already.
fn boss(w: *const r.World, it: *const r.Items) bool {
    return it.has(.cane_of_somaria) and w.lamp(it) and
        it.has(.big_key_d6) and
        r.canBeat(w.boss(.misery_mire), w, it) and
        c.mapAndCompass(w, it, .misery_mire_boss, .compass_d6, .map_d6);
}
