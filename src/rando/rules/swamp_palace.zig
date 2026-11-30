//! Swamp Palace: a port of the VT randomizer's
//! app/Region/Standard/SwampPalace.php (github.com/sporchia/alttp_vt_randomizer, MIT).
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .swamp_palace,
    .enter = enter,
    .complete = complete,
    .region_items = &.{ .big_key_d2, .compass_d2, .key_d2, .map_d2 },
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
        .{ .loc = .swamp_palace_boss, .req = boss, .fill = bossFill, .always = bossAlways },
        .{ .loc = .swamp_palace_prize, .req = complete },
    },
};

/// VT's $mire: a one-frame clip from Misery Mire down into the swamp.
fn mire(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canOneFrameClipUW() and
        it.hasN(.key_d6, 3) and
        w.canEnter(.misery_mire, it);
}

/// VT's $hera: a one-frame clip from the Tower of Hera.
fn hera(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canOneFrameClipUW() and
        w.canEnter(.tower_of_hera, it) and
        it.has(.big_key_p3);
}

fn entranceFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.canOneFrameClipUW() or w.cfg.wildKeys() or item == .key_d2;
}

/// Through the first door, from the front or dropped in from the Mire.
fn firstDoor(w: *const r.World, it: *const r.Items) bool {
    return it.has(.key_d2) or mire(w, it);
}

/// Past the first door and the hammer pegs, or past the pegs by clipping in.
fn keyAndHammer(w: *const r.World, it: *const r.Items) bool {
    return firstDoor(w, it) and
        (it.has(.hammer) or mire(w, it) or hera(w, it));
}

fn bigChest(w: *const r.World, it: *const r.Items) bool {
    return keyAndHammer(w, it) and
        (it.has(.big_key_d2) or
            (mire(w, it) and it.has(.big_key_d6)) or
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
    return it.canBombThings() and firstDoor(w, it);
}

fn pastTheFlood(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hookshot) and keyAndHammer(w, it);
}

fn boss(w: *const r.World, it: *const r.Items) bool {
    return pastTheFlood(w, it) and
        r.canBeat(w.boss(.swamp_palace), w, it) and
        (!w.cfg.wildCompasses() or it.has(.compass_d2) or w.hasItemAt(.swamp_palace_boss, .compass_d2)) and
        (!w.cfg.wildMaps() or it.has(.map_d2) or w.hasItemAt(.swamp_palace_boss, .map_d2));
}

fn bossFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    if (!w.cfg.boss_normal_location) {
        switch (r.itemKind(item)) {
            .key, .big_key, .map, .compass => return false,
            else => {},
        }
    }
    return true;
}

fn bossAlways(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.boss_normal_location and (item == .compass_d2 or item == .map_d2);
}

fn complete(w: *const r.World, it: *const r.Items) bool {
    return w.canAccess(.swamp_palace_boss, it);
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.has(.rescue_zelda) and
        (w.cfg.item_placement != .basic or
            ((w.cfg.swordless() or it.hasSword(1)) and it.hasHealth(7) and it.hasABottle())) and
        it.has(.flippers) and
        w.canEnter(.south_dark_world, it) and
        ((it.has(.moon_pearl) and it.has(.magic_mirror)) or
            (w.cfg.canOneFrameClipUW() and
                (it.has(.big_key_p3) or it.has(.big_key_d6)) and mire(w, it) and
                w.canAccess(.old_man, it) and
                ((it.has(.pegasus_boots) and w.cfg.canBootsClip()) or
                    (w.cfg.canSuperSpeed() and it.canSpinSpeed()) or
                    w.cfg.canOneFrameClipOW())));
}
