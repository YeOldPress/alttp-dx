//! South Dark World, Inverted: a port of VT's app/Region/Inverted/
//! DarkWorld/South.php (github.com/sporchia/alttp_vt_randomizer, MIT).
//! Link's House is here, where the Bomb Shop is in the other modes, and
//! has no rule; nor have Stumpy and the Digging Game, nor has the region
//! to enter. Its shops' rules have nothing to place, so they're left out.
const r = @import("../rules.zig");

pub const region = r.RegionRules{
    .region = .south_dark_world,
    .rules = &.{
        .{ .loc = .hype_cave_top, .req = bombs },
        .{ .loc = .hype_cave_middle_right, .req = bombs },
        .{ .loc = .hype_cave_middle_left, .req = bombs },
        .{ .loc = .hype_cave_bottom, .req = bombs },
        .{ .loc = .hype_cave_npc, .req = bombs },
    },
};

/// Hype Cave's bombable wall.
fn bombs(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.canBombThings();
}
