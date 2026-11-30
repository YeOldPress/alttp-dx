//! Skull Woods: a port of VT's app/Region/Standard/SkullWoods.php
//! (github.com/sporchia/alttp_vt_randomizer, MIT).
const r = @import("../rules.zig");

fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.has(.rescue_zelda) and
        (w.cfg.item_placement != .basic or
            ((w.cfg.swordless() or it.hasSword(1)) and it.hasHealth(7) and it.hasABottle())) and
        (w.cfg.canDungeonRevive() or it.pearlOrOWYBA(w.cfg)) and
        w.canEnter(.north_west_dark_world, it);
}

/// Out the back to the Bridge Room and the boss: the fire rod, and the Moon
/// Pearl, or the boots and the mirror or a bottle for a dungeon revive.
fn backEntrance(w: *const r.World, it: *const r.Items) bool {
    return it.has(.fire_rod) and (it.has(.moon_pearl) or
        (w.cfg.canDungeonRevive() and it.has(.pegasus_boots) and
            (it.has(.magic_mirror) or it.hasABottle())));
}

fn complete(w: *const r.World, it: *const r.Items) bool {
    return w.canAccess(.skull_woods_boss, it);
}

/// VT's region.forceSkullWoodsKey, which its World turns on for basic
/// placement: the Pinball Room holds a key then.
fn pinballRoomFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    const force_skull_woods_key = w.cfg.item_placement == .basic;
    return !force_skull_woods_key or item == .key_d3;
}

fn bigChest(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.big_key_d3);
}

fn bigChestAlways(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.accessibility != .locations and item == .big_key_d3;
}

fn bigChestFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.accessibility != .locations or item != .big_key_d3;
}

fn bridgeRoom(w: *const r.World, it: *const r.Items) bool {
    return backEntrance(w, it);
}

fn boss(w: *const r.World, it: *const r.Items) bool {
    return enter(w, it) and
        backEntrance(w, it) and
        (w.cfg.swordless() or it.hasSword(1)) and
        it.hasN(.key_d3, 3) and
        r.canBeat(w.boss(.skull_woods), w, it) and
        (!w.cfg.wildCompasses() or it.has(.compass_d3) or w.hasItemAt(.skull_woods_boss, .compass_d3)) and
        (!w.cfg.wildMaps() or it.has(.map_d3) or w.hasItemAt(.skull_woods_boss, .map_d3));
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
    return w.cfg.boss_normal_location and (item == .compass_d3 or item == .map_d3);
}

pub const region = r.RegionRules{
    .region = .skull_woods,
    .enter = enter,
    .complete = complete,
    .region_items = &.{ .big_key_d3, .compass_d3, .key_d3, .map_d3 },
    .rules = &.{
        .{ .loc = .skull_woods_pinball_room, .fill = pinballRoomFill },
        .{ .loc = .skull_woods_big_chest, .req = bigChest, .fill = bigChestFill, .always = bigChestAlways },
        .{ .loc = .skull_woods_bridge_room, .req = bridgeRoom },
        .{ .loc = .skull_woods_boss, .req = boss, .fill = bossFill, .always = bossAlways },
        .{ .loc = .skull_woods_prize, .req = complete },
    },
};
