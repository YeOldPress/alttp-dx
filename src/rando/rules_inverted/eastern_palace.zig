//! Eastern Palace, Inverted: a port of VT's app/Region/Inverted/
//! EasternPalace.php (github.com/sporchia/alttp_vt_randomizer, MIT), over
//! the Standard rules it extends. A Light World dungeon: Link wants the
//! pearl, or a sword to fight as a bunny can't.
const r = @import("../rules.zig");
const c = @import("common.zig");
const standard = @import("../rules/eastern_palace.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .rules = &.{
        .{ .loc = .eastern_palace_compass_chest, .req = swordOrLink },
        .{ .loc = .eastern_palace_big_chest, .req = bigChest },
        .{ .loc = .eastern_palace_big_key_chest, .req = bigKeyChest },
        .{ .loc = .eastern_palace_boss, .req = boss },
    },
});

fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.dungeonDoor(w, it) and w.canEnter(.north_east_light_world, it);
}

fn swordOrLink(w: *const r.World, it: *const r.Items) bool {
    return it.hasSword(1) or c.linkOrRevive(w, it);
}

fn bigChest(w: *const r.World, it: *const r.Items) bool {
    return swordOrLink(w, it) and it.has(.big_key_p1);
}

fn bigKeyChest(w: *const r.World, it: *const r.Items) bool {
    return swordOrLink(w, it) and w.lamp(it);
}

fn boss(w: *const r.World, it: *const r.Items) bool {
    return it.canShootArrows(1) and
        c.linkOrRevive(w, it) and
        (w.lamp(it) or (w.cfg.item_placement == .advanced and it.has(.fire_rod))) and
        it.has(.big_key_p1) and
        r.canBeat(w.boss(.eastern_palace), w, it) and
        c.mapAndCompass(w, it, .eastern_palace_boss, .compass_p1, .map_p1);
}
