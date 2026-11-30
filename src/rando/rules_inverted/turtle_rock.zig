//! Turtle Rock, Inverted: a port of VT's app/Region/Inverted/
//! TurtleRock.php (github.com/sporchia/alttp_vt_randomizer, MIT). It
//! doesn't call the Standard class's initalize, so nothing of Standard's
//! rules carries over but the dungeon items. Its front door is on Dark
//! Death Mountain as usual; the middle and bottom doors open with the
//! mirror from the Light World's east side.
const r = @import("../rules.zig");
const c = @import("common.zig");
const keys = @import("../rules/keys.zig");
const standard = @import("../rules/turtle_rock.zig");

pub const region = r.RegionRules{
    .region = .turtle_rock,
    .enter = enter,
    .complete = complete,
    .region_items = standard.region.region_items,
    .rules = &.{
        .{ .loc = .turtle_rock_chain_chomps, .req = chainChomps },
        .{ .loc = .turtle_rock_roller_room_left, .req = rollerRoom },
        .{ .loc = .turtle_rock_roller_room_right, .req = rollerRoom },
        .{ .loc = .turtle_rock_compass_chest, .req = canReachTop },
        .{ .loc = .turtle_rock_big_chest, .req = bigChest, .fill = notBigKey },
        .{ .loc = .turtle_rock_big_key_chest, .req = bigKeyChest, .always = key, .fill = keyOnlyIfNotLocations },
        .{ .loc = .turtle_rock_crystaroller_room, .req = crystaroller },
        .{ .loc = .turtle_rock_eye_bridge_bottom_left, .req = eyeBridge },
        .{ .loc = .turtle_rock_eye_bridge_bottom_right, .req = eyeBridge },
        .{ .loc = .turtle_rock_eye_bridge_top_left, .req = eyeBridge },
        .{ .loc = .turtle_rock_eye_bridge_top_right, .req = eyeBridge },
        .{ .loc = .turtle_rock_boss, .req = boss, .fill = c.bossFill, .always = c.BossAlways(.compass_d7, .map_d7) },
        .{ .loc = .turtle_rock_prize, .req = complete },
    },
};

/// VT's accountForWastingKeyOnTrinexDoor: `withoutWaste` keys if
/// config('turtlerock.wastekey') says the bottom can't be reached from
/// outside, `withWaste` if not. Nothing sets it.
fn wasteKey(comptime without_waste: u8, comptime with_waste: u8) u8 {
    const turtlerock_wastekey = false;
    return if (turtlerock_wastekey) without_waste else with_waste;
}

/// The front door: the medallion, a sword to wave it, and the cane.
fn enterTop(w: *const r.World, it: *const r.Items) bool {
    return ((w.hasItemAt(.turtle_rock_medallion, .bombos) and it.has(.bombos)) or
        (w.hasItemAt(.turtle_rock_medallion, .ether) and it.has(.ether)) or
        (w.hasItemAt(.turtle_rock_medallion, .quake) and it.has(.quake))) and
        (w.cfg.swordless() or it.hasSword(1)) and
        it.has(.cane_of_somaria) and
        w.canEnter(.east_dark_world_death_mountain, it);
}

/// The ledge doors halfway down, mirrored to, or spun across to.
fn enterMiddle(w: *const r.World, it: *const r.Items) bool {
    return (w.canEnter(.east_death_mountain, it) and it.has(.magic_mirror)) or
        (w.canEnter(.east_dark_world_death_mountain, it) and w.cfg.canSuperSpeed() and it.canSpinSpeed());
}

/// The eye bridge's door, mirrored to.
fn enterBottom(w: *const r.World, it: *const r.Items) bool {
    return it.has(.magic_mirror) and w.canEnter(.east_death_mountain, it);
}

fn canReachTop(w: *const r.World, it: *const r.Items) bool {
    return it.has(.cane_of_somaria) and
        (enterTop(w, it) or
            (enterMiddle(w, it) and keys.has(w, it, .key_d7, 4)) or
            (enterBottom(w, it) and w.lamp(it) and keys.has(w, it, .key_d7, 4)));
}

fn canReachMiddle(w: *const r.World, it: *const r.Items) bool {
    return enterMiddle(w, it) or
        (enterTop(w, it) and keys.has(w, it, .key_d7, wasteKey(2, 3))) or
        (enterBottom(w, it) and w.lamp(it) and it.has(.cane_of_somaria));
}

fn canReachBottom(w: *const r.World, it: *const r.Items) bool {
    return enterBottom(w, it) or
        ((enterTop(w, it) or enterMiddle(w, it)) and
            w.lamp(it) and it.has(.cane_of_somaria) and it.has(.big_key_d7) and keys.has(w, it, .key_d7, 3));
}

fn chainChomps(w: *const r.World, it: *const r.Items) bool {
    return (enterTop(w, it) and it.has(.cane_of_somaria) and keys.has(w, it, .key_d7, wasteKey(1, 2))) or
        enterMiddle(w, it);
}

fn rollerRoom(w: *const r.World, it: *const r.Items) bool {
    return it.has(.fire_rod) and canReachTop(w, it);
}

fn bigChest(w: *const r.World, it: *const r.Items) bool {
    return it.has(.big_key_d7) and canReachMiddle(w, it) and
        (it.has(.hookshot) or it.has(.cane_of_somaria));
}

fn notBigKey(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = w;
    _ = it;
    return item != .big_key_d7;
}

fn bigKeyChest(w: *const r.World, it: *const r.Items) bool {
    return canReachMiddle(w, it) and
        (keys.has(w, it, .key_d7, 4) or w.hasItemAt(.turtle_rock_big_key_chest, .key_d7));
}

fn key(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = w;
    _ = it;
    return item == .key_d7;
}

fn keyOnlyIfNotLocations(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.accessibility != .locations or item != .key_d7;
}

fn crystaroller(w: *const r.World, it: *const r.Items) bool {
    return (it.has(.big_key_d7) and canReachMiddle(w, it)) or
        (enterBottom(w, it) and w.lamp(it) and it.has(.cane_of_somaria));
}

/// VT's config('item.overflow.count.Shield', 3): how many progressive
/// shields the pool keeps before the rest turn to something else.
fn shieldOverflow(w: *const r.World) u8 {
    return switch (w.cfg.item_pool) {
        .normal => 3,
        .hard => 2,
        .expert => 1,
    };
}

fn eyeBridge(w: *const r.World, it: *const r.Items) bool {
    return canReachBottom(w, it) and
        (w.cfg.item_placement != .basic or it.has(.cape) or it.has(.cane_of_byrna) or
            (shieldOverflow(w) >= 3 and it.canBlockLasers()));
}

fn boss(w: *const r.World, it: *const r.Items) bool {
    return canReachBottom(w, it) and
        keys.has(w, it, .key_d7, 4) and
        it.has(.big_key_d7) and it.has(.cane_of_somaria) and
        r.canBeat(w.boss(.turtle_rock), w, it) and
        c.mapAndCompass(w, it, .turtle_rock_boss, .compass_d7, .map_d7);
}

fn complete(w: *const r.World, it: *const r.Items) bool {
    return w.canAccess(.turtle_rock_boss, it);
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.basicReady(w, it, 2, 12, true) and
        (enterTop(w, it) or enterMiddle(w, it) or enterBottom(w, it));
}
