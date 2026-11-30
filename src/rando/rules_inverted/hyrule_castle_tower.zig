//! Hyrule Castle Tower, Inverted: a port of VT's app/Region/Inverted/
//! HyruleCastleTower.php (github.com/sporchia/alttp_vt_randomizer, MIT),
//! over the Standard rules it extends. Agahnim's tower stands on Dark
//! Death Mountain here, where Ganon's Tower stands in the other modes.
const r = @import("../rules.zig");
const standard = @import("../rules/hyrule_castle_tower.zig");

pub const region = r.inherit(standard.region, .{
    .enter = enter,
    .complete = complete,
    .rules = &.{
        .{ .loc = .agahnim, .req = complete },
    },
});

fn enter(w: *const r.World, it: *const r.Items) bool {
    return it.canKillMostThings(8) and w.canEnter(.west_dark_world_death_mountain, it);
}

/// Standard's can_complete, over this enter: VT's `$this->canEnter()`
/// there is the subclass's.
fn complete(w: *const r.World, it: *const r.Items) bool {
    return enter(w, it) and it.hasN(.key_a1, 2) and w.lamp(it) and
        (it.hasSword(1) or (w.cfg.swordless() and (it.has(.hammer) or it.has(.bug_catching_net))));
}
