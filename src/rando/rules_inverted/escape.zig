//! The Hyrule Castle escape, Inverted: a port of VT's app/Region/Inverted/
//! HyruleCastleEscape.php over the Open one it extends
//! (github.com/sporchia/alttp_vt_randomizer, MIT). The castle's in the Light
//! World here, so Link wants to be Link to get in. The Dark Cross and the
//! Map Chest keep Open's rules; the rest are Inverted's own.
const r = @import("../rules.zig");
const c = @import("common.zig");
const open = @import("../rules/escape.zig");

pub const region = r.RegionRules{
    .region = .escape,
    .enter = enter,
    .region_items = open.region.region_items,
    .rules = &.{
        .{ .loc = .sanctuary, .req = sanctuary },
        .{ .loc = .sewers_secret_room_left, .req = secretRoom },
        .{ .loc = .sewers_secret_room_middle, .req = secretRoom },
        .{ .loc = .sewers_secret_room_right, .req = secretRoom },
        .{ .loc = .sewers_dark_cross, .req = darkCross },
        .{ .loc = .hyrule_castle_boomerang_chest, .req = keyAndLink },
        .{ .loc = .hyrule_castle_zeldas_cell, .req = keyAndLink },
        .{ .loc = .secret_passage, .req = secretPassage, .fill = notDungeonItem },
        .{ .loc = .links_uncle, .req = uncle, .fill = uncleFill },
    },
    .preplaced = &.{.{ .loc = .zelda, .item = .rescue_zelda }},
};

fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.dungeonDoor(w, it) and w.canEnter(.north_east_light_world, it);
}

/// Open's: through the dark with the lamp, or the fire rod's light under
/// advanced placement.
fn darkCross(w: *const r.World, it: *const r.Items) bool {
    return w.lamp(it) or (w.cfg.item_placement == .advanced and it.has(.fire_rod));
}

/// Link inside the castle: VT's `canDungeonRevive || hasSword() || ...`, a
/// bunny with a sword being as good as Link at the castle's few enemies.
fn insideLink(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canDungeonRevive() or it.hasSword(1) or c.link(w, it);
}

/// Over the rocks by Sanctuary as Link, or the long way through the
/// sewers.
fn secretRoom(w: *const r.World, it: *const r.Items) bool {
    return (it.canLiftRocks() and c.link(w, it)) or
        (w.lamp(it) and it.has(.key_h2) and insideLink(w, it));
}

/// The Boomerang Chest and Zelda's Cell.
fn keyAndLink(w: *const r.World, it: *const r.Items) bool {
    return it.has(.key_h2) and insideLink(w, it);
}

/// Through the sewers, or in at Sanctuary's door.
fn sanctuary(w: *const r.World, it: *const r.Items) bool {
    return (it.has(.key_h2) and w.lamp(it)) or
        (c.linkOrSuperBunny(w, it) and w.canEnter(.north_west_light_world, it));
}

/// Link's Uncle and the Secret Passage: in at the uncle's house. VT's
/// mirror clip down from Death Mountain asks for 'PegasusBoot', which isn't
/// an item, so only its spin speed and one-frame clip count, and the Secret
/// Passage alone wants a super bunny for it.
fn uncleWays(w: *const r.World, it: *const r.Items, comptime super_bunny: bool) bool {
    return ((w.cfg.canMirrorClip() and (!super_bunny or w.cfg.canSuperBunny()) and it.has(.magic_mirror) and
        ((w.cfg.canSuperSpeed() and it.canSpinSpeed()) or w.cfg.canOneFrameClipOW()) and
        w.canEnter(.west_death_mountain, it)) or
        c.link(w, it)) and
        w.canEnter(.north_east_light_world, it);
}

fn uncle(w: *const r.World, it: *const r.Items) bool {
    return uncleWays(w, it, false);
}

fn secretPassage(w: *const r.World, it: *const r.Items) bool {
    return uncleWays(w, it, true);
}

/// No dungeon item kept to its dungeon goes here.
fn notDungeonItem(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    return !((!w.cfg.wildKeys() and r.itemKind(item) == .key) or
        (!w.cfg.wildBigKeys() and r.itemKind(item) == .big_key) or
        (!w.cfg.wildMaps() and r.itemKind(item) == .map) or
        (!w.cfg.wildCompasses() and r.itemKind(item) == .compass));
}

/// VT asks Sanctuary of `$this->world->collectItems()`: what the items
/// placed so far find from what Link starts with, passing over the
/// locations the fill's own sweep already collected, as VT's does. Inverted
/// gives Sanctuary rules of its own, so unlike Open's that matters here.
fn uncleFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    if (!notDungeonItem(w, item, it)) return false;
    var copy = w.*;
    const got = copy.collectItems(.{});
    return copy.canAccess(.sanctuary, &got);
}
