//! Small keys, as the dungeon rules count them: VT's `$items->has('KeyD1',
//! n)` and the like.
//!
//! With Retro's generic keys (VT's rom.genericKeys) some shops sell a key
//! that opens any dungeon's doors, and VT's ItemCollection.has answers yes
//! for every small key, however many are asked for, once one of those shop
//! keys is in hand. Items.hasN does that itself now (the sweep adds
//! `.shop_key` once a shop selling it is in reach), so these just ask it.
const r = @import("../rules.zig");

/// At least `at_least` of the small key `key`, or the shop's.
pub fn has(w: *const r.World, it: *const r.Items, key: r.Item, at_least: u8) bool {
    _ = w;
    return it.hasN(key, at_least);
}

/// VT's `$items->has('ShopKey')`: a shop's generic key, bought.
pub fn shopKey(w: *const r.World, it: *const r.Items) bool {
    _ = w;
    return it.has(.shop_key);
}
