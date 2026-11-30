//! Swamp Palace, Inverted: a port of VT's app/Region/Inverted/
//! SwampPalace.php (github.com/sporchia/alttp_vt_randomizer, MIT), over the
//! Standard rules it extends, all of whose rules it gives again. The swamp's
//! in the Light World here, its door opened by the mirror from the Dark
//! World's dam.
const r = @import("../rules.zig");
const c = @import("common.zig");
const standard = @import("../rules/swamp_palace.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .rules = &.{
        .{ .loc = .swamp_palace_entrance, .fill = entranceFill },
        .{ .loc = .swamp_palace_big_chest, .req = bigChest, .always = bigKeyIfNotLocations, .fill = bigKeyOnlyIfNotLocations },
        .{ .loc = .swamp_palace_big_key_chest, .req = keyAndHammer },
        .{ .loc = .swamp_palace_map_chest, .req = mapChest },
        .{ .loc = .swamp_palace_west_chest, .req = keyAndHammer },
        .{ .loc = .swamp_palace_compass_chest, .req = keyAndHammer },
        .{ .loc = .swamp_palace_flooded_room_left, .req = pastTheFlood },
        .{ .loc = .swamp_palace_flooded_room_right, .req = pastTheFlood },
        .{ .loc = .swamp_palace_waterfall_room, .req = pastTheFlood },
        .{ .loc = .swamp_palace_boss, .req = boss, .fill = c.bossFill, .always = c.BossAlways(.compass_d2, .map_d2) },
    },
});

/// VT's `$hera`: a one-frame clip down from the Tower of Hera.
fn hera(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canOneFrameClipUW() and w.canEnter(.tower_of_hera, it) and
        (it.has(.big_key_p3) or (c.mireClip(w, it) and it.has(.big_key_d6)));
}

/// Past the first door: its key, or dropped in from the Mire.
fn pastFirstDoor(w: *const r.World, it: *const r.Items) bool {
    return it.has(.key_d2) or c.mireClip(w, it);
}

/// Past the first door and the hammer's pegs, or dropped in past them.
fn keyAndHammer(w: *const r.World, it: *const r.Items) bool {
    return pastFirstDoor(w, it) and (it.has(.hammer) or c.mireClip(w, it) or hera(w, it));
}

fn entranceFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    return w.cfg.wildKeys() or item == .key_d2 or c.mireClip(w, it);
}

fn bigChest(w: *const r.World, it: *const r.Items) bool {
    return keyAndHammer(w, it) and
        (it.has(.big_key_d2) or
            (c.mireClip(w, it) and it.has(.big_key_d6)) or
            (hera(w, it) and it.has(.big_key_p3)));
}

fn bigKeyIfNotLocations(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.accessibility != .locations and item == .big_key_d2;
}

fn bigKeyOnlyIfNotLocations(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.accessibility != .locations or item != .big_key_d2;
}

fn mapChest(w: *const r.World, it: *const r.Items) bool {
    return it.canBombThings() and pastFirstDoor(w, it);
}

/// The flooded room's two chests and the waterfall room's.
fn pastTheFlood(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hookshot) and keyAndHammer(w, it);
}

fn boss(w: *const r.World, it: *const r.Items) bool {
    return pastTheFlood(w, it) and
        r.canBeat(w.boss(.swamp_palace), w, it) and
        c.mapAndCompass(w, it, .swamp_palace_boss, .compass_d2, .map_d2);
}

/// Swum to as Link (or a super bunny), and opened with the mirror, or
/// clipped into from Misery Mire with the Old Man rescued.
fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.has(.flippers) and
        c.basicReady(w, it, 1, 7, false) and
        c.linkOrSuperBunny(w, it) and
        (it.has(.magic_mirror) or
            (w.cfg.canOneFrameClipUW() and it.has(.moon_pearl) and
                (it.has(.big_key_p3) or it.has(.big_key_d6)) and c.mireClip(w, it) and
                w.canAccess(.old_man, it) and
                ((it.has(.pegasus_boots) and w.cfg.canBootsClip()) or
                    (w.cfg.canSuperSpeed() and it.canSpinSpeed()) or
                    w.cfg.canOneFrameClipOW()))) and
        w.canEnter(.south_light_world, it);
}
