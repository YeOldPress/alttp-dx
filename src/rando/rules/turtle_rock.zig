//! Turtle Rock: a port of the VT randomizer's
//! app/Region/Standard/TurtleRock.php (github.com/sporchia/alttp_vt_randomizer, MIT).
//! Three ways in: `$upper`, the front door; `$middle`, the ledge doors on
//! Dark Death Mountain, by a clip or super speed; and `$lower`, by a mirror
//! wrap. Without glitches only the front door's there.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .turtle_rock,
    .enter = enter,
    .complete = complete,
    .region_items = &.{ .big_key_d7, .compass_d7, .key_d7, .map_d7 },
    .rules = &.{
        .{ .loc = .turtle_rock_chain_chomps, .req = chainChomps },
        .{ .loc = .turtle_rock_roller_room_left, .req = rollerRoomLeft },
        .{ .loc = .turtle_rock_roller_room_right, .req = rollerRoomRight },
        .{ .loc = .turtle_rock_compass_chest, .req = compassChest },
        .{ .loc = .turtle_rock_big_chest, .req = bigChest, .fill = notBigKey },
        .{ .loc = .turtle_rock_big_key_chest, .req = bigKeyChest, .always = keyIfThree, .fill = keyOnlyIfNotLocations },
        .{ .loc = .turtle_rock_crystaroller_room, .req = crystaroller },
        .{ .loc = .turtle_rock_eye_bridge_bottom_left, .req = eyeBridge },
        .{ .loc = .turtle_rock_eye_bridge_bottom_right, .req = eyeBridge },
        .{ .loc = .turtle_rock_eye_bridge_top_left, .req = eyeBridge },
        .{ .loc = .turtle_rock_eye_bridge_top_right, .req = eyeBridge },
        .{ .loc = .turtle_rock_boss, .req = boss, .fill = bossFill, .always = bossAlways },
        .{ .loc = .turtle_rock_prize, .req = complete },
    },
};

/// VT's region.cantTakeDamage, off unless a preset turns it on; Config
/// doesn't carry it.
const cant_take_damage = false;

/// VT's item.overflow.count.Shield: how many progressive shields the pool
/// has before they turn into something else, which the hard and expert
/// pools cut down.
fn shieldOverflow(w: *const r.World) u8 {
    return switch (w.cfg.item_pool) {
        .normal => 3,
        .hard => 2,
        .expert => 1,
    };
}

fn bootsClip(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canBootsClip() and it.has(.pegasus_boots);
}

/// VT's `$upper`: the medallion, a sword to wave it, and up past the dark
/// rocks on East Death Mountain with the hammer, or clipped up.
fn upper(w: *const r.World, it: *const r.Items) bool {
    return ((w.hasItemAt(.turtle_rock_medallion, .bombos) and it.has(.bombos)) or
        (w.hasItemAt(.turtle_rock_medallion, .ether) and it.has(.ether)) or
        (w.hasItemAt(.turtle_rock_medallion, .quake) and it.has(.quake))) and
        (w.cfg.swordless() or it.hasSword(1)) and
        (it.has(.moon_pearl) or
            (w.cfg.canOWYBA() and it.hasABottle() and
                (bootsClip(w, it) or w.cfg.canOneFrameClipOW()))) and
        it.has(.cane_of_somaria) and
        ((it.has(.hammer) and it.canLiftDarkRocks() and w.canEnter(.east_death_mountain, it)) or
            (bootsClip(w, it) or w.cfg.canOneFrameClipOW()));
}

/// VT's `$middle`: in by the ledge doors.
fn middle(w: *const r.World, it: *const r.Items) bool {
    return ((w.cfg.canMirrorClip() and it.has(.magic_mirror) and
        (it.has(.moon_pearl) or w.cfg.canDungeonRevive())) or
        (bootsClip(w, it) and
            ((w.cfg.canOWYBA() and it.hasABottle()) or it.has(.moon_pearl))) or
        (w.cfg.canSuperSpeed() and it.has(.moon_pearl) and it.canSpinSpeed()) or
        (w.cfg.canOneFrameClipOW() and (w.cfg.canDungeonRevive() or
            it.has(.moon_pearl) or (w.cfg.canOWYBA() and it.hasABottle())))) and
        (it.has(.pegasus_boots) or it.has(.cane_of_somaria) or it.has(.hookshot) or
            !cant_take_damage or
            it.has(.cape) or it.has(.cane_of_byrna)) and
        w.canEnter(.east_dark_world_death_mountain, it);
}

/// VT's `$lower`: in by a mirror wrap.
fn lower(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canMirrorWrap() and it.has(.magic_mirror) and
        (it.has(.moon_pearl) or (w.cfg.canOWYBA() and it.hasABottle())) and
        (((bootsClip(w, it) or w.cfg.canOneFrameClipOW()) and
            w.canEnter(.west_death_mountain, it)) or
            ((w.cfg.canSuperSpeed() and it.canSpinSpeed()) and
                w.canEnter(.east_dark_world_death_mountain, it)));
}

/// VT's `$locations->itemInLocations(Item::get('BigKeyD7'), [...])`: the big
/// key's in one of them.
fn bigKeyIn(w: *const r.World, comptime where: []const r.Loc) bool {
    inline for (where) |loc| {
        if (w.hasItemAt(loc, .big_key_d7)) return true;
    }
    return false;
}

fn chainChomps(w: *const r.World, it: *const r.Items) bool {
    return (upper(w, it) and it.has(.key_d7)) or
        middle(w, it) or
        (lower(w, it) and w.lamp(it) and it.has(.cane_of_somaria));
}

/// The roller room's two chests and the compass chest: from the front, or
/// from the ledges with the keys back to them (two if the big key's in one
/// of the `others`, four if not), or from the back.
fn rollerSide(w: *const r.World, it: *const r.Items, comptime others: []const r.Loc) bool {
    return upper(w, it) or
        (middle(w, it) and ((bigKeyIn(w, others) and it.hasN(.key_d7, 2)) or
            it.hasN(.key_d7, 4))) or
        (lower(w, it) and w.lamp(it) and it.hasN(.key_d7, 4));
}

fn rollerRoomLeft(w: *const r.World, it: *const r.Items) bool {
    return it.has(.fire_rod) and it.has(.cane_of_somaria) and
        rollerSide(w, it, &.{ .turtle_rock_roller_room_right, .turtle_rock_compass_chest });
}

fn rollerRoomRight(w: *const r.World, it: *const r.Items) bool {
    return it.has(.fire_rod) and it.has(.cane_of_somaria) and
        rollerSide(w, it, &.{ .turtle_rock_roller_room_left, .turtle_rock_compass_chest });
}

fn compassChest(w: *const r.World, it: *const r.Items) bool {
    return it.has(.cane_of_somaria) and
        rollerSide(w, it, &.{ .turtle_rock_roller_room_left, .turtle_rock_roller_room_right });
}

fn bigChest(w: *const r.World, it: *const r.Items) bool {
    return it.has(.big_key_d7) and
        ((upper(w, it) and it.hasN(.key_d7, 2)) or
            (middle(w, it) and (it.has(.hookshot) or it.has(.cane_of_somaria))) or
            (lower(w, it) and w.lamp(it) and it.has(.cane_of_somaria)));
}

fn notBigKey(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = w;
    _ = it;
    return item != .big_key_d7;
}

fn bigKeyChest(w: *const r.World, it: *const r.Items) bool {
    if (!w.hasItemAt(.turtle_rock_big_key_chest, .big_key_d7) and w.cfg.wildKeys()) {
        return if (w.hasItemAt(.turtle_rock_big_key_chest, .key_d7)) it.hasN(.key_d7, 3) else it.hasN(.key_d7, 4);
    }
    return it.hasN(.key_d7, 2);
}

fn keyIfThree(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    return w.cfg.accessibility != .locations and item == .key_d7 and it.hasN(.key_d7, 3);
}

fn keyOnlyIfNotLocations(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.accessibility != .locations or item != .key_d7;
}

fn crystaroller(w: *const r.World, it: *const r.Items) bool {
    return (it.has(.big_key_d7) and
        ((upper(w, it) and it.hasN(.key_d7, 2)) or middle(w, it))) or
        (lower(w, it) and w.lamp(it) and it.has(.cane_of_somaria));
}

fn eyeBridge(w: *const r.World, it: *const r.Items) bool {
    return (lower(w, it) or
        ((upper(w, it) or middle(w, it)) and
            w.lamp(it) and it.has(.cane_of_somaria) and it.has(.big_key_d7) and it.hasN(.key_d7, 3))) and
        (w.cfg.item_placement != .basic or it.has(.cape) or it.has(.cane_of_byrna) or
            (shieldOverflow(w) >= 3 and it.canBlockLasers()));
}

fn boss(w: *const r.World, it: *const r.Items) bool {
    return enter(w, it) and
        it.hasN(.key_d7, 4) and
        ((w.cfg.canMirrorWrap() and it.has(.magic_mirror) and
            (it.has(.moon_pearl) or (w.cfg.canOWYBA() and it.hasABottle())) and
            (((bootsClip(w, it) or w.cfg.canOneFrameClipOW()) and
                w.canEnter(.west_death_mountain, it)) or
                ((w.cfg.canSuperSpeed() and it.canSpinSpeed()) and
                    w.canEnter(.east_dark_world_death_mountain, it)))) or
            w.lamp(it)) and
        it.has(.big_key_d7) and it.has(.cane_of_somaria) and
        r.canBeat(w.boss(.turtle_rock), w, it) and
        (!w.cfg.wildCompasses() or it.has(.compass_d7) or w.hasItemAt(.turtle_rock_boss, .compass_d7)) and
        (!w.cfg.wildMaps() or it.has(.map_d7) or w.hasItemAt(.turtle_rock_boss, .map_d7));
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
    return w.cfg.boss_normal_location and (item == .compass_d7 or item == .map_d7);
}

fn complete(w: *const r.World, it: *const r.Items) bool {
    return w.canAccess(.turtle_rock_boss, it);
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.has(.rescue_zelda) and
        (w.cfg.item_placement != .basic or
            ((w.cfg.swordless() or it.hasSword(2)) and it.hasHealth(12) and (it.hasBottle(2) or it.hasArmor(1)))) and
        (lower(w, it) or middle(w, it) or upper(w, it));
}
