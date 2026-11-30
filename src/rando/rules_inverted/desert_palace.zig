//! Desert Palace, Inverted: a port of VT's app/Region/Inverted/
//! DesertPalace.php (github.com/sporchia/alttp_vt_randomizer, MIT), over
//! the Standard rules it extends.
const r = @import("../rules.zig");
const c = @import("common.zig");
const standard = @import("../rules/desert_palace.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .rules = &.{
        .{ .loc = .desert_palace_big_key_chest, .req = bigKeyChest },
        .{ .loc = .desert_palace_boss, .req = boss },
    },
});

/// The front door: a bunny can read the Book.
fn main(w: *const r.World, it: *const r.Items) bool {
    return it.has(.book_of_mudora) and w.canEnter(.south_light_world, it);
}

/// The side doors, clipped up to.
fn side(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canOneFrameClipOW() or
        (c.link(w, it) and w.cfg.canBootsClip() and it.has(.pegasus_boots) and
            w.canEnter(.south_light_world, it));
}

/// Through Thieves' Town's floor with a one-frame clip.
fn thieves(w: *const r.World, it: *const r.Items) bool {
    return w.canEnter(.thieves_town, it) and it.has(.key_d4) and it.has(.big_key_d4) and
        w.cfg.canOneFrameClipUW();
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    return c.dungeonDoor(w, it) and (main(w, it) or side(w, it) or thieves(w, it));
}

fn bigKeyChest(w: *const r.World, it: *const r.Items) bool {
    return it.has(.key_p2) and it.canKillMostThings(5) and
        (c.linkOrRevive(w, it) or it.hasSword(1));
}

fn boss(w: *const r.World, it: *const r.Items) bool {
    return (c.link(w, it) or (w.cfg.canOneFrameClipOW() and w.cfg.canDungeonRevive())) and
        (it.canLiftRocks() or (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or w.cfg.canOneFrameClipOW()) and
        it.canLightTorches() and
        it.has(.big_key_p2) and it.has(.key_p2) and
        r.canBeat(w.boss(.desert_palace), w, it) and
        c.mapAndCompass(w, it, .desert_palace_boss, .compass_p2, .map_p2);
}
