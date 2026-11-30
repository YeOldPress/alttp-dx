//! Ganon's Tower, Inverted: a port of VT's app/Region/Inverted/
//! GanonsTower.php (github.com/sporchia/alttp_vt_randomizer, MIT), over the
//! Standard rules it extends. The tower stands where Hyrule Castle's
//! Agahnim tower does in the other modes, in the Light World, so every
//! chest wants Link to be Link (common.zig's gtLink); Bob's Torch and the
//! Hope Room keep Standard's rules.
const r = @import("../rules.zig");
const c = @import("common.zig");
const keys = @import("../rules/keys.zig");
const standard = @import("../rules/ganons_tower.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .complete = complete,
    .rules = &.{
        .{ .loc = .ganons_tower_dms_room_top_left, .req = dmsRoom },
        .{ .loc = .ganons_tower_dms_room_top_right, .req = dmsRoom },
        .{ .loc = .ganons_tower_dms_room_bottom_left, .req = dmsRoom },
        .{ .loc = .ganons_tower_dms_room_bottom_right, .req = dmsRoom },
        .{ .loc = .ganons_tower_randomizer_room_top_left, .req = randomizerTopLeft },
        .{ .loc = .ganons_tower_randomizer_room_top_right, .req = randomizerTopRight },
        .{ .loc = .ganons_tower_randomizer_room_bottom_left, .req = randomizerBottomLeft },
        .{ .loc = .ganons_tower_randomizer_room_bottom_right, .req = randomizerBottomRight },
        .{ .loc = .ganons_tower_firesnake_room, .req = firesnakeRoom },
        .{ .loc = .ganons_tower_map_chest, .req = mapChest, .always = mapChestAlways, .fill = mapChestFill },
        .{ .loc = .ganons_tower_big_chest, .req = bigChest, .fill = notBigKey },
        .{ .loc = .ganons_tower_bobs_chest, .req = bobsChest },
        .{ .loc = .ganons_tower_tile_room, .req = tileRoom },
        .{ .loc = .ganons_tower_compass_room_top_left, .req = compassTopLeft },
        .{ .loc = .ganons_tower_compass_room_top_right, .req = compassTopRight },
        .{ .loc = .ganons_tower_compass_room_bottom_left, .req = compassBottomLeft },
        .{ .loc = .ganons_tower_compass_room_bottom_right, .req = compassBottomRight },
        .{ .loc = .ganons_tower_big_key_chest, .req = bigKeyRoom },
        .{ .loc = .ganons_tower_big_key_room_left, .req = bigKeyRoom },
        .{ .loc = .ganons_tower_big_key_room_right, .req = bigKeyRoom },
        .{ .loc = .ganons_tower_mini_helmasaur_room_left, .req = upstairs, .fill = notBigKey },
        .{ .loc = .ganons_tower_mini_helmasaur_room_right, .req = upstairs, .fill = notBigKey },
        .{ .loc = .ganons_tower_pre_moldorm_chest, .req = upstairs, .fill = notBigKey },
        .{ .loc = .ganons_tower_moldorm_chest, .req = moldormChest, .fill = moldormChestFill },
        .{ .loc = .agahnim_2, .req = complete },
    },
});

/// VT's `$locations->itemInLocations(Item::get('BigKeyA2'), [...])`.
fn bigKeyIn(w: *const r.World, comptime where: []const r.Loc) bool {
    inline for (where) |loc| {
        if (w.hasItemAt(loc, .big_key_a2)) return true;
    }
    return false;
}

fn keysA2(w: *const r.World, it: *const r.Items, n: u8) bool {
    return keys.has(w, it, .key_a2, n);
}

fn hammerAndHookshot(it: *const r.Items) bool {
    return it.has(.hammer) and it.has(.hookshot);
}

fn fireAndSomaria(it: *const r.Items) bool {
    return it.has(.fire_rod) and it.has(.cane_of_somaria);
}

fn dmsRoom(w: *const r.World, it: *const r.Items) bool {
    return hammerAndHookshot(it) and c.gtLink(w, it);
}

/// The randomizer room's chests: three keys if the big key's in one of the
/// `others`, four if not.
fn randomizerRoom(w: *const r.World, it: *const r.Items, comptime others: []const r.Loc) bool {
    return hammerAndHookshot(it) and
        ((bigKeyIn(w, others) and keysA2(w, it, 3)) or keysA2(w, it, 4)) and
        c.gtLink(w, it);
}

fn randomizerTopLeft(w: *const r.World, it: *const r.Items) bool {
    return randomizerRoom(w, it, &.{
        .ganons_tower_randomizer_room_top_right,
        .ganons_tower_randomizer_room_bottom_left,
        .ganons_tower_randomizer_room_bottom_right,
    });
}

fn randomizerTopRight(w: *const r.World, it: *const r.Items) bool {
    return randomizerRoom(w, it, &.{
        .ganons_tower_randomizer_room_top_left,
        .ganons_tower_randomizer_room_bottom_left,
        .ganons_tower_randomizer_room_bottom_right,
    });
}

fn randomizerBottomLeft(w: *const r.World, it: *const r.Items) bool {
    return randomizerRoom(w, it, &.{
        .ganons_tower_randomizer_room_top_right,
        .ganons_tower_randomizer_room_top_left,
        .ganons_tower_randomizer_room_bottom_right,
    });
}

fn randomizerBottomRight(w: *const r.World, it: *const r.Items) bool {
    return randomizerRoom(w, it, &.{
        .ganons_tower_randomizer_room_top_right,
        .ganons_tower_randomizer_room_top_left,
        .ganons_tower_randomizer_room_bottom_left,
    });
}

fn firesnakeRoom(w: *const r.World, it: *const r.Items) bool {
    return hammerAndHookshot(it) and
        (((bigKeyIn(w, &.{
            .ganons_tower_randomizer_room_top_right,
            .ganons_tower_randomizer_room_top_left,
            .ganons_tower_randomizer_room_bottom_left,
            .ganons_tower_randomizer_room_bottom_right,
        }) or w.hasItemAt(.ganons_tower_firesnake_room, .key_a2)) and keysA2(w, it, 2)) or
            keysA2(w, it, 3)) and
        c.gtLink(w, it);
}

fn mapChest(w: *const r.World, it: *const r.Items) bool {
    const holds_key = w.hasItemAt(.ganons_tower_map_chest, .big_key_a2) or
        w.hasItemAt(.ganons_tower_map_chest, .key_a2);
    return it.has(.hammer) and
        (it.has(.hookshot) or (w.cfg.item_placement != .basic and it.has(.pegasus_boots))) and
        (if (holds_key) keysA2(w, it, 3) else keysA2(w, it, 4)) and
        c.gtLink(w, it);
}

fn mapChestAlways(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    return w.cfg.accessibility != .locations and item == .key_a2 and keysA2(w, it, 3);
}

fn mapChestFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return w.cfg.accessibility != .locations or item != .key_a2;
}

/// The left side or the right, either way into the middle.
fn eitherSide(it: *const r.Items) bool {
    return hammerAndHookshot(it) or fireAndSomaria(it);
}

fn bigChest(w: *const r.World, it: *const r.Items) bool {
    return it.has(.big_key_a2) and keysA2(w, it, 3) and eitherSide(it) and c.gtLink(w, it);
}

fn notBigKey(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = w;
    _ = it;
    return item != .big_key_a2;
}

fn bobsChest(w: *const r.World, it: *const r.Items) bool {
    return eitherSide(it) and keysA2(w, it, 3) and c.gtLink(w, it);
}

fn tileRoom(w: *const r.World, it: *const r.Items) bool {
    return it.has(.cane_of_somaria) and c.gtLink(w, it);
}

/// The compass room's chests: three keys if the big key's in one of the
/// `others`, four if not.
fn compassRoom(w: *const r.World, it: *const r.Items, comptime others: []const r.Loc) bool {
    return fireAndSomaria(it) and
        ((bigKeyIn(w, others) and keysA2(w, it, 3)) or keysA2(w, it, 4)) and
        c.gtLink(w, it);
}

fn compassTopLeft(w: *const r.World, it: *const r.Items) bool {
    return compassRoom(w, it, &.{
        .ganons_tower_compass_room_top_right,
        .ganons_tower_compass_room_bottom_left,
        .ganons_tower_compass_room_bottom_right,
    });
}

fn compassTopRight(w: *const r.World, it: *const r.Items) bool {
    return compassRoom(w, it, &.{
        .ganons_tower_compass_room_top_left,
        .ganons_tower_compass_room_bottom_left,
        .ganons_tower_compass_room_bottom_right,
    });
}

fn compassBottomLeft(w: *const r.World, it: *const r.Items) bool {
    return compassRoom(w, it, &.{
        .ganons_tower_compass_room_top_right,
        .ganons_tower_compass_room_top_left,
        .ganons_tower_compass_room_bottom_right,
    });
}

fn compassBottomRight(w: *const r.World, it: *const r.Items) bool {
    return compassRoom(w, it, &.{
        .ganons_tower_compass_room_top_right,
        .ganons_tower_compass_room_top_left,
        .ganons_tower_compass_room_bottom_left,
    });
}

/// The big key chest and the two beside it, past the bottom boss.
fn bigKeyRoom(w: *const r.World, it: *const r.Items) bool {
    return eitherSide(it) and keysA2(w, it, 3) and
        r.canBeat(w.boss(.gt_bottom), w, it) and
        c.gtLink(w, it);
}

/// Up the stairs past the middle boss: the mini helmasaur room and the
/// chest before Moldorm.
fn upstairs(w: *const r.World, it: *const r.Items) bool {
    return it.canShootArrows(1) and it.canLightTorches() and
        it.has(.big_key_a2) and keysA2(w, it, 3) and
        r.canBeat(w.boss(.gt_middle), w, it) and
        c.gtLink(w, it);
}

fn moldormChest(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hookshot) and
        it.canShootArrows(1) and it.canLightTorches() and
        it.has(.big_key_a2) and keysA2(w, it, 4) and
        r.canBeat(w.boss(.gt_middle), w, it) and
        r.canBeat(w.boss(.gt_top), w, it) and
        c.gtLink(w, it);
}

fn moldormChestFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = w;
    _ = it;
    return item != .key_a2 and item != .big_key_a2;
}

fn complete(w: *const r.World, it: *const r.Items) bool {
    return enter(w, it) and
        w.canAccess(.ganons_tower_moldorm_chest, it) and
        r.canBeat(.agahnim2, w, it);
}

/// The crystals open it, at Hyrule Castle's door in the Light World.
fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.basicReady(w, it, 2, 12, true) and
        (w.cfg.canDungeonRevive() or
            (w.cfg.canSuperBunny() and it.has(.magic_mirror)) or
            it.has(.moon_pearl) or
            ((w.cfg.canOneFrameClipOW() or (w.cfg.canBootsClip() and it.has(.pegasus_boots))) and
                (it.canBunnyReviveGlitch(w.cfg) or (w.cfg.canOWYBA() and it.hasABottle())))) and
        it.crystalCount() >= w.cfg.crystals_tower and
        w.canEnter(.north_east_light_world, it);
}
