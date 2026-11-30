//! Tower of Hera: a port of VT's app/Region/Standard/TowerOfHera.php
//! (github.com/sporchia/alttp_vt_randomizer, MIT).
const r = @import("../rules.zig");

/// The way up: VT's $main.
fn main(w: *const r.World, it: *const r.Items) bool {
    return ((it.has(.pegasus_boots) and w.cfg.canBootsClip()) or
        (w.cfg.canSuperSpeed() and it.canSpinSpeed())) or
        w.cfg.canOneFrameClipOW() or
        ((it.has(.magic_mirror) or (it.has(.hookshot) and it.has(.hammer))) and
            w.canEnter(.west_death_mountain, it));
}

/// VT's $mire: a one-frame clip up from Misery Mire, with the keys to get
/// there.
fn mire(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canOneFrameClipUW() and
        (((w.hasItemAt(.misery_mire_compass_chest, .big_key_d6) or
            w.hasItemAt(.misery_mire_big_key_chest, .big_key_d6)) and it.hasN(.key_d6, 2)) or
            it.hasN(.key_d6, 3)) and
        w.canEnter(.misery_mire, it);
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.has(.rescue_zelda) and (main(w, it) or mire(w, it));
}

fn complete(w: *const r.World, it: *const r.Items) bool {
    return w.canAccess(.tower_of_hera_boss, it);
}

fn bigKeyChest(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.canLightTorches() and it.has(.key_p3);
}

fn bigKeyChestAlways(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.accessibility != .locations and item == .key_p3;
}

fn bigKeyChestFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.accessibility != .locations or item != .key_p3;
}

fn compassChest(w: *const r.World, it: *const r.Items) bool {
    return (main(w, it) and it.has(.big_key_p3)) or mire(w, it);
}

fn bigChest(w: *const r.World, it: *const r.Items) bool {
    return (main(w, it) and it.has(.big_key_p3)) or
        (mire(w, it) and (it.has(.big_key_p3) or it.has(.big_key_d6)));
}

fn boss(w: *const r.World, it: *const r.Items) bool {
    return main(w, it) and
        r.canBeat(w.boss(.tower_of_hera), w, it) and
        (it.has(.big_key_p3) or (mire(w, it) and it.has(.big_key_d6))) and
        (!w.cfg.wildCompasses() or it.has(.compass_p3) or w.hasItemAt(.tower_of_hera_boss, .compass_p3)) and
        (!w.cfg.wildMaps() or it.has(.map_p3) or w.hasItemAt(.tower_of_hera_boss, .map_p3));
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
    return w.cfg.boss_normal_location and (item == .compass_p3 or item == .map_p3);
}

pub const region = r.RegionRules{
    .region = .tower_of_hera,
    .enter = enter,
    .complete = complete,
    .region_items = &.{ .big_key_p3, .compass_p3, .key_p3, .map_p3 },
    .rules = &.{
        .{ .loc = .tower_of_hera_big_key_chest, .req = bigKeyChest, .fill = bigKeyChestFill, .always = bigKeyChestAlways },
        .{ .loc = .tower_of_hera_compass_chest, .req = compassChest },
        .{ .loc = .tower_of_hera_big_chest, .req = bigChest },
        .{ .loc = .tower_of_hera_boss, .req = boss, .fill = bossFill, .always = bossAlways },
        .{ .loc = .tower_of_hera_prize, .req = complete },
    },
};
