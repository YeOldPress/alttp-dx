//! Ice Palace, Inverted: a port of VT's app/Region/Inverted/IcePalace.php
//! (github.com/sporchia/alttp_vt_randomizer, MIT), over the Standard rules
//! it extends. Only the way in changes: Link needs no pearl in the Dark
//! World. Standard's boss asks its own can_enter, so it's given again here
//! over this one.
const r = @import("../rules.zig");
const c = @import("common.zig");
const keys = @import("../rules/keys.zig");
const standard = @import("../rules/ice_palace.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .rules = &.{
        .{ .loc = .ice_palace_boss, .req = boss },
    },
});

/// Swum to (or fake-flippered, or clipped) and melted into.
fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.basicReady(w, it, 2, 12, true) and
        (it.canMeltThings() or w.cfg.canOneFrameClipUW()) and
        ((it.has(.flippers) or
            (w.cfg.canFakeFlipper() and
                (it.canBunnyReviveGlitch(w.cfg) or
                    (!c.cantTakeDamage(w) and w.canEnter(.north_west_dark_world, it)) or
                    it.canFly() or
                    (w.canEnter(.north_west_dark_world, it) and (it.has(.hammer) or it.canLiftRocks()))))) or
            (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
            w.cfg.canOneFrameClipOW() or
            (w.cfg.canSuperSpeed() and it.canSpinSpeed()));
}

/// Standard's, the region's entry being asked already.
fn boss(w: *const r.World, it: *const r.Items) bool {
    const basic = w.cfg.item_placement == .basic;
    return it.has(.hammer) and it.canLiftRocks() and
        r.canBeat(w.boss(.ice_palace), w, it) and
        it.has(.big_key_d5) and
        ((!basic and ((it.has(.cane_of_somaria) and keys.has(w, it, .key_d5, 1)) or keys.has(w, it, .key_d5, 2))) or
            (basic and keys.has(w, it, .key_d5, 2))) and
        c.mapAndCompass(w, it, .ice_palace_boss, .compass_d5, .map_d5);
}
