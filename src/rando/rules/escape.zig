//! The Hyrule Castle escape's rules: a port of VT's
//! app/Region/Open/HyruleCastleEscape.php and the Standard parent it
//! extends, app/Region/Standard/HyruleCastleEscape.php (MIT). VT's Standard
//! world uses the Standard class, and its Open and Retro worlds the Open one.
//! Neither has a glitched route.
//!
//! The Open class's initalize doesn't call its parent's, so none of the
//! Standard rules carry over: no can_enter or can_complete, and Sanctuary,
//! the Map Chest and Zelda have no requirements. Only the constructor's
//! Zelda prize does.
//!
//! In the Standard world everything wants something to fight with on the
//! way out, the escape's finished once Sanctuary's reached, and Zelda's
//! rescue (the prize) is had then.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .escape,
    .complete = complete,
    // VT also lists BigKeyH2 and CompassH2, which items.zig has no Item
    // for.
    .region_items = &.{ .key_h2, .map_h2 },
    .rules = &.{
        .{ .loc = .sanctuary, .req = sanctuary },
        .{ .loc = .sewers_secret_room_left, .req = secretRoom },
        .{ .loc = .sewers_secret_room_middle, .req = secretRoom },
        .{ .loc = .sewers_secret_room_right, .req = secretRoom },
        .{ .loc = .sewers_dark_cross, .req = darkCross },
        .{ .loc = .hyrule_castle_boomerang_chest, .req = keyAndKill },
        .{ .loc = .hyrule_castle_map_chest, .req = mapChest },
        .{ .loc = .hyrule_castle_zeldas_cell, .req = keyAndKill },
        .{ .loc = .secret_passage, .req = secretPassage, .fill = notDungeonItem },
        .{ .loc = .links_uncle, .fill = uncleFill },
        .{ .loc = .zelda, .req = complete },
    },
    .preplaced = &.{.{ .loc = .zelda, .item = .rescue_zelda }},
};

fn standard(w: *const r.World) bool {
    return w.cfg.mode == .standard;
}

/// Standard: the escape's done at Sanctuary. Open has no can_complete.
fn complete(w: *const r.World, it: *const r.Items) bool {
    return !standard(w) or w.canAccess(.sanctuary, it);
}

fn sanctuary(w: *const r.World, it: *const r.Items) bool {
    return !standard(w) or (it.canKillEscapeThings() and it.has(.key_h2));
}

/// Through the dark: the lamp, or the fire rod's light under advanced
/// placement.
fn lightTheWay(w: *const r.World, it: *const r.Items) bool {
    return w.lamp(it) or (w.cfg.item_placement == .advanced and it.has(.fire_rod));
}

/// Over the rocks by Sanctuary, or the long way through the sewers.
fn secretRoom(w: *const r.World, it: *const r.Items) bool {
    if (standard(w)) return it.canKillEscapeThings() and it.has(.key_h2);
    return it.canLiftRocks() or
        (lightTheWay(w, it) and it.has(.key_h2) and it.canKillMostThings(5));
}

fn darkCross(w: *const r.World, it: *const r.Items) bool {
    if (standard(w)) return it.canKillEscapeThings();
    return lightTheWay(w, it);
}

/// The Boomerang Chest and Zelda's Cell.
fn keyAndKill(w: *const r.World, it: *const r.Items) bool {
    if (standard(w)) return it.canKillEscapeThings();
    return it.has(.key_h2) and it.canKillMostThings(5);
}

fn mapChest(w: *const r.World, it: *const r.Items) bool {
    return !standard(w) or it.canKillEscapeThings();
}

fn secretPassage(w: *const r.World, it: *const r.Items) bool {
    return !standard(w) or it.canKillEscapeThings();
}

/// No dungeon item kept to its dungeon goes here.
fn notDungeonItem(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return !((!w.cfg.wildKeys() and r.itemKind(item) == .key) or
        (!w.cfg.wildBigKeys() and r.itemKind(item) == .big_key) or
        (!w.cfg.wildMaps() and r.itemKind(item) == .map) or
        (!w.cfg.wildCompasses() and r.itemKind(item) == .compass));
}

/// VT asks Sanctuary of `$this->world->collectItems()`: what's found from
/// what Link starts with, the item being tried here included, passing over
/// what the fill's sweep has already collected. In Open mode Sanctuary has
/// no requirements, so it's always so. In Standard it's what puts a weapon
/// with the uncle: the escape key's place is swept up already unless
/// nothing but the uncle's item can get Link out, which happens when the
/// last weapon that can is the one being placed, and then only the uncle
/// can take it. VT's sweep marks what it collects; this one sweeps a copy,
/// since nothing asks what's collected again before the fill's next sweep.
fn uncleFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    if (!notDungeonItem(w, item, it)) return false;
    if (w.cfg.mode != .standard) return w.canAccess(.sanctuary, it);
    var sweep = w.*;
    const got = sweep.collectItems(.{});
    return w.canAccess(.sanctuary, &got);
}
