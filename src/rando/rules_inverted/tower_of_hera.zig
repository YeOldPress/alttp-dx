//! Tower of Hera, Inverted: a port of VT's app/Region/Inverted/
//! TowerOfHera.php (github.com/sporchia/alttp_vt_randomizer, MIT), over the
//! Standard rules it extends. Without Spectacle Rock's mirror spot, the way
//! in is the hammer's pegs from East Death Mountain.
const r = @import("../rules.zig");
const c = @import("common.zig");
const standard = @import("../rules/tower_of_hera.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .rules = &.{
        .{ .loc = .tower_of_hera_big_key_chest, .req = bigKeyChest },
        .{ .loc = .tower_of_hera_compass_chest, .req = compassChest },
        .{ .loc = .tower_of_hera_big_chest, .req = bigChest },
        .{ .loc = .tower_of_hera_boss, .req = boss },
    },
});

/// VT's `$main`: over the pegs from the east as Link, or clipped up from
/// the west.
fn main(w: *const r.World, it: *const r.Items) bool {
    return (w.canEnter(.east_death_mountain, it) and it.has(.moon_pearl) and it.has(.hammer)) or
        (w.canEnter(.west_death_mountain, it) and
            (((it.has(.moon_pearl) or
                (w.cfg.canOWYBA() and it.hasBottle(2)) or
                (((w.cfg.canOWYBA() and it.hasABottle()) or it.canBunnyReviveGlitch(w.cfg)) and
                    ((w.cfg.canBootsClip() and it.has(.pegasus_boots)) or w.cfg.canOneFrameClipOW()))) and
                (w.cfg.canOneFrameClipOW() or
                    (w.cfg.canSuperSpeed() and it.canSpinSpeed()) or
                    (w.cfg.canBootsClip() and it.has(.pegasus_boots)))) or
                (w.cfg.canOneFrameClipOW() and it.hasSword(1) and w.cfg.canSuperBunny() and it.has(.magic_mirror))));
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    return main(w, it) or c.mireClip(w, it);
}

fn bigKeyChest(w: *const r.World, it: *const r.Items) bool {
    return it.canLightTorches() and
        ((it.has(.key_p3) and c.link(w, it)) or c.mireClip(w, it));
}

fn compassChest(w: *const r.World, it: *const r.Items) bool {
    return (main(w, it) and it.has(.big_key_p3)) or c.mireClip(w, it);
}

fn bigChest(w: *const r.World, it: *const r.Items) bool {
    return (main(w, it) and it.has(.big_key_p3)) or
        (c.mireClip(w, it) and (it.has(.big_key_p3) or it.has(.big_key_d6)));
}

fn boss(w: *const r.World, it: *const r.Items) bool {
    return main(w, it) and
        r.canBeat(w.boss(.tower_of_hera), w, it) and
        (it.has(.big_key_p3) or (c.mireClip(w, it) and it.has(.big_key_d6))) and
        c.mapAndCompass(w, it, .tower_of_hera_boss, .compass_p3, .map_p3);
}
