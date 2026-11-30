//! East Death Mountain, Inverted: a port of VT's app/Region/Inverted/
//! LightWorld/DeathMountain/East.php (github.com/sporchia/
//! alttp_vt_randomizer, MIT). It gets the Ether Tablet and Spectacle Rock
//! from West Death Mountain, its upper side being reached from here.
//! Floating Island has no rule. Its shop's rule has nothing to place, so
//! it's left out.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .east_death_mountain,
    .enter = enter,
    .rules = &.{
        .{ .loc = .spiral_cave, .req = spiralCave },
        .{ .loc = .mimic_cave, .req = mimicCave },
        .{ .loc = .paradox_cave_lower_far_left, .req = paradoxCave },
        .{ .loc = .paradox_cave_lower_left, .req = paradoxCave },
        .{ .loc = .paradox_cave_lower_right, .req = paradoxCave },
        .{ .loc = .paradox_cave_lower_far_right, .req = paradoxCave },
        .{ .loc = .paradox_cave_lower_middle, .req = paradoxCave },
        .{ .loc = .paradox_cave_upper_left, .req = paradoxCaveUpper },
        .{ .loc = .paradox_cave_upper_right, .req = paradoxCaveUpper },
        .{ .loc = .ether_tablet, .req = etherTablet },
        .{ .loc = .spectacle_rock, .req = spectacleRock },
    },
};

/// A bottle's YBA keeps Link Link. VT writes some of these
/// `hasABottle(2)`, which is hasABottle: it takes no count.
fn yba(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canOWYBA() and it.hasABottle();
}

/// Up past the rocks as Link: VT's `(has('Hookshot') ||
/// (config('canSuperSpeed') && canSpinSpeed()))`.
fn hookOrSpeed(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hookshot) or (w.cfg.canSuperSpeed() and it.canSpinSpeed());
}

fn bootsOrOneFrame(w: *const r.World, it: *const r.Items) bool {
    return (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or w.cfg.canOneFrameClipOW();
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    return (it.canLiftDarkRocks() and w.canEnter(.east_dark_world_death_mountain, it)) or
        (w.canEnter(.west_death_mountain, it) and
            (((it.has(.moon_pearl) or yba(w, it)) and
                (it.has(.hookshot) or (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
                    (w.cfg.canSuperSpeed() and it.canSpinSpeed()))) or
                (w.cfg.canMirrorWrap() and it.has(.magic_mirror)) or
                w.cfg.canOneFrameClipOW()));
}

fn spiralCave(w: *const r.World, it: *const r.Items) bool {
    return it.has(.moon_pearl) or
        (yba(w, it) and hookOrSpeed(w, it)) or
        (w.cfg.canSuperBunny() and it.has(.magic_mirror) and it.hasSword(1)) or
        (yba(w, it) and bootsOrOneFrame(w, it));
}

fn mimicCave(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hammer) and
        (it.has(.moon_pearl) or (yba(w, it) and bootsOrOneFrame(w, it)));
}

/// Paradox Cave's lower chests.
fn paradoxCave(w: *const r.World, it: *const r.Items) bool {
    return it.has(.moon_pearl) or
        (yba(w, it) and hookOrSpeed(w, it)) or
        (yba(w, it) and bootsOrOneFrame(w, it));
}

fn paradoxCaveUpper(w: *const r.World, it: *const r.Items) bool {
    return it.canBombThings() and paradoxCave(w, it);
}

fn etherTablet(w: *const r.World, it: *const r.Items) bool {
    return it.has(.book_of_mudora) and
        ((w.cfg.swordless() and it.has(.hammer)) or it.hasSword(2)) and
        ((it.has(.moon_pearl) and
            (it.has(.hammer) or
                (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
                (w.cfg.canSuperSpeed() and it.canSpinSpeed()) or
                (yba(w, it) and w.cfg.canBootsClip() and it.has(.pegasus_boots)))) or
            w.cfg.canOneFrameClipOW());
}

fn spectacleRock(w: *const r.World, it: *const r.Items) bool {
    return (it.has(.moon_pearl) and
        (it.has(.hammer) or
            (w.cfg.canSuperSpeed() and it.canSpinSpeed()) or
            (w.cfg.canBootsClip() and it.has(.pegasus_boots)))) or
        (yba(w, it) and w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
        w.cfg.canOneFrameClipOW();
}
