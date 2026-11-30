//! North West Dark World, Inverted: a port of VT's app/Region/Inverted/
//! DarkWorld/NorthWest.php (github.com/sporchia/alttp_vt_randomizer, MIT).
//! Link starts out in the Dark World, so it has no rule to enter, and the
//! C-Shaped House and the Chest Game none either. Its shop's rule has
//! nothing to place, so it's left out.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .north_west_dark_world,
    .rules = &.{
        .{ .loc = .brewery, .req = brewery },
        .{ .loc = .hammer_pegs, .req = hammerPegs },
        .{ .loc = .bumper_cave, .req = bumperCave },
        .{ .loc = .blacksmith, .req = blacksmith },
        .{ .loc = .purple_chest, .req = purpleChest },
    },
};

fn brewery(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.canBombThings();
}

fn hammerPegs(w: *const r.World, it: *const r.Items) bool {
    return it.has(.hammer) and
        (it.canLiftDarkRocks() or
            (it.has(.magic_mirror) and w.canEnter(.north_west_light_world, it)) or
            (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
            ((w.cfg.canFakeFlipper() or it.has(.flippers)) and
                ((w.cfg.canSuperSpeed() and it.canSpinSpeed()) or w.cfg.canOneFrameClipOW())));
}

/// Up the ledge from the Light World's side, with the cape for the cave.
fn bumperCave(w: *const r.World, it: *const r.Items) bool {
    return (it.canLiftRocks() and it.has(.cape) and it.has(.moon_pearl) and it.has(.magic_mirror) and
        w.canEnter(.north_west_light_world, it)) or
        (w.cfg.canBootsClip() and it.has(.pegasus_boots)) or
        w.cfg.canOneFrameClipOW();
}

/// The smiths' frog's in the Dark World, the smithy in the Light.
fn blacksmith(w: *const r.World, it: *const r.Items) bool {
    return (it.canLiftDarkRocks() or
        it.has(.magic_mirror) or
        ((w.cfg.canOWYBA() and it.hasABottle()) and
            (w.cfg.canOneFrameClipOW() or (w.cfg.canBootsClip() and it.has(.pegasus_boots))))) and
        w.canEnter(.north_west_light_world, it);
}

/// The frog's way to the smithy, then the chest to the Light World's
/// south. PHP's && before ||: the mirror alone does, without asking the
/// North West Light World.
fn purpleChest(w: *const r.World, it: *const r.Items) bool {
    return (it.canLiftDarkRocks() or
        it.has(.magic_mirror) or
        ((w.cfg.canOWYBA() and it.hasABottle()) and
            ((w.cfg.canFakeFlipper() or it.has(.flippers)) and
                ((w.cfg.canBootsClip() and it.has(.pegasus_boots)) or w.cfg.canOneFrameClipOW())) and
            w.canEnter(.north_west_light_world, it))) and
        w.canEnter(.south_light_world, it);
}
