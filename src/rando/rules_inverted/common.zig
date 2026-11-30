//! What the Inverted region files share: the clauses VT's app/Region/
//! Inverted files (github.com/sporchia/alttp_vt_randomizer, MIT) write out
//! again and again, and the Bomb Merchant's bomb.
const r = @import("../rules.zig");

/// Link, not a bunny, in the Light World, as most of VT's Inverted files
/// write it: `has('MoonPearl') || (config('canBunnyRevive') &&
/// canBunnyRevive()) || (config('canOWYBA') && hasABottle())`, in whatever
/// order.
pub fn link(w: *const r.World, it: *const r.Items) bool {
    return it.pearlOrOWYBA(w.cfg);
}

/// `link`, or a super bunny with the mirror:
/// `(config('canSuperBunny') && has('MagicMirror'))` added in.
pub fn linkOrSuperBunny(w: *const r.World, it: *const r.Items) bool {
    return link(w, it) or (w.cfg.canSuperBunny() and it.has(.magic_mirror));
}

/// The Light World dungeons' way of being Link inside: `link`, or dungeon
/// revive (`config('canDungeonRevive')`).
pub fn linkOrRevive(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canDungeonRevive() or link(w, it);
}

/// The Light World dungeons' doors: `canDungeonRevive`, a super bunny with
/// the mirror, a bunny revive, a bottle's YBA, or the pearl.
pub fn dungeonDoor(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canDungeonRevive() or linkOrSuperBunny(w, it);
}

/// Ganon's Tower's `has('MoonPearl') || config('canDungeonRevive') ||
/// ((config('canOneFrameClipOW') || (config('canBootsClip') &&
/// has('PegasusBoots'))) && ((config('canBunnyRevive') && canBunnyRevive())
/// || (config('canOWYBA') && hasABottle())))`, which every one of its
/// chests asks.
pub fn gtLink(w: *const r.World, it: *const r.Items) bool {
    return it.has(.moon_pearl) or w.cfg.canDungeonRevive() or
        ((w.cfg.canOneFrameClipOW() or (w.cfg.canBootsClip() and it.has(.pegasus_boots))) and
            (it.canBunnyReviveGlitch(w.cfg) or (w.cfg.canOWYBA() and it.hasABottle())));
}

/// VT's `has('BigRedBomb')`. In Inverted the Bomb Merchant, a prize event in
/// the South Light World, holds the bomb from the start, and it takes the
/// fifth and sixth crystals and Link (or a super bunny) at the shop to have
/// it. Rather than a location of its own, every rule wanting the bomb asks
/// for the merchant, which comes to the same. The bomb itself counts too,
/// as VT's has() would have it: no seed hands it over any other way, but
/// VT's tests do (tests/Inverted/DarkWorld/NorthEastTest.php's Pyramid
/// Fairy rows hold it without the crystals).
pub fn bigRedBomb(w: *const r.World, it: *const r.Items) bool {
    return it.has(.big_red_bomb) or bombMerchant(w, it);
}

/// The Bomb Merchant's own rule, VT's app/Region/Inverted/LightWorld/
/// South.php lines 90 to 93, in its region.
pub fn bombMerchant(w: *const r.World, it: *const r.Items) bool {
    return w.canEnter(.south_light_world, it) and
        (it.has(.moon_pearl) or w.cfg.canSuperBunny()) and
        it.has(.crystal5) and it.has(.crystal6);
}

/// VT's `$this->world->config('region.cantTakeDamage', false)`. No setting
/// alttpr.com has turns it on.
pub fn cantTakeDamage(w: *const r.World) bool {
    _ = w;
    return false;
}

/// The bosses' `(!config('region.wildCompasses') || has(compass) ||
/// hasItem(compass)) && (the same for the map)`.
pub fn mapAndCompass(w: *const r.World, it: *const r.Items, comptime loc: r.Loc, comptime compass: r.Item, comptime map: r.Item) bool {
    return (!w.cfg.wildCompasses() or it.has(compass) or w.hasItemAt(loc, compass)) and
        (!w.cfg.wildMaps() or it.has(map) or w.hasItemAt(loc, map));
}

/// A boss's setFillRules: no dungeon item, unless bosses may hold them.
pub fn bossFill(w: *const r.World, item: r.Item, it: *const r.Items) bool {
    _ = it;
    if (!w.cfg.boss_normal_location) switch (r.itemKind(item)) {
        .key, .big_key, .map, .compass => return false,
        else => {},
    };
    return true;
}

/// A boss's setAlwaysAllow: its dungeon's compass and map, if bosses may
/// hold them.
pub fn BossAlways(comptime compass: r.Item, comptime map: r.Item) r.FillFn {
    return &struct {
        fn f(w: *const r.World, item: r.Item, it: *const r.Items) bool {
            _ = it;
            return w.cfg.boss_normal_location and (item == compass or item == map);
        }
    }.f;
}

/// The Swamp Palace's and Tower of Hera's `$mire`: through Misery Mire and a
/// one-frame clip underworld, with enough of its keys.
pub fn mireClip(w: *const r.World, it: *const r.Items) bool {
    return w.cfg.canOneFrameClipUW() and
        (((w.hasItemAt(.misery_mire_compass_chest, .big_key_d6) or w.hasItemAt(.misery_mire_big_key_chest, .big_key_d6)) and
            it.hasN(.key_d6, 2)) or it.hasN(.key_d6, 3)) and
        w.canEnter(.misery_mire, it);
}

/// The basic placement's wish for a dungeon: a sword (or swordless) and
/// `hearts`, with `bottles` or the armor.
pub fn basicReady(w: *const r.World, it: *const r.Items, comptime sword: u8, comptime hearts: f32, comptime late: bool) bool {
    if (w.cfg.item_placement != .basic) return true;
    if (!(w.cfg.swordless() or it.hasSword(sword)) or !it.hasHealth(hearts)) return false;
    return if (late) it.hasBottle(2) or it.hasArmor(1) else it.hasABottle();
}
