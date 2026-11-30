//! South Dark World: a port of VT's app/Region/Standard/DarkWorld/South.php
//! (github.com/sporchia/alttp_vt_randomizer, MIT), glitched routes and all,
//! each gated on the glitch it takes (world.Config's canX switches). Its
//! shops are left out.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .south_dark_world,
    .enter = enter,
    .rules = &.{
        .{ .loc = .hype_cave_top, .req = moonPearl },
        .{ .loc = .hype_cave_middle_right, .req = moonPearl },
        .{ .loc = .hype_cave_middle_left, .req = moonPearl },
        .{ .loc = .hype_cave_bottom, .req = moonPearl },
        .{ .loc = .hype_cave_npc, .req = moonPearl },
        .{ .loc = .stumpy, .req = stumpy },
        .{ .loc = .digging_game, .req = moonPearl },
    },
};

/// The Hype Cave and the Digging Game: as Link, or kept Link by a glitch.
fn moonPearl(w: *const r.World, it: *const r.Items) bool {
    return it.pearlOrOWYBA(w.cfg);
}

/// Stumpy talks to a bunny mirror-wrapped from the Light World too.
fn stumpy(w: *const r.World, it: *const r.Items) bool {
    return it.pearlOrOWYBA(w.cfg) or
        (it.has(.magic_mirror) and w.cfg.canMirrorWrap());
}

fn enter(w: *const r.World, it: *const r.Items) bool {
    const c = w.cfg;
    return it.has(.rescue_zelda) and
        ((c.canOWYBA() and it.hasABottle()) or
            ((it.has(.moon_pearl) or it.canBunnyReviveGlitch(c)) and
                (w.canEnter(.north_east_dark_world, it) and
                    (it.has(.hammer) or
                        (c.canSuperSpeed() and it.canSpinSpeed() and
                            (c.canFakeFlipper() or it.has(.flippers)))))) or
            w.canEnter(.north_west_dark_world, it));
}
