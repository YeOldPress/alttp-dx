//! Retro's shops and take-any caves on the counter: shops.zig's stock as the
//! shop room's wares, after z3randomizer's shopkeeper.asm (MIT). The game's
//! own shops spawn a sprite for each ware with its graphic and price drawn
//! in (sprite_main.zig's ShopKeeper_SpawnShopItem); a custom shop spawns the
//! same sprite type with a subtype of its own for each slot, which draws the
//! ware's item graphic and price and sells it.
//!
//! The graphics: like z3randomizer, each slot's item goes into sprite tiles
//! that the shop rooms leave unused, 0xC6, 0xC8 and 0xCA (with the row
//! below) of the wares' own page, decoded the way a standing item's are
//! (sprite_main.zig's StandingItem_Tiles), so three different items can be
//! on the counter at once. Prices are the shop's own digit tiles.
//!
//! The clerk: a take-any cave's is an old man, VT's setShopkeeper('old_man')
//! (0xE2: merchant type 2, palette 7), which shopkeeper.asm draws as the
//! clerk's body under the old man's head (tile 0x84), swaying every 64
//! frames (drawOldMan). A Retro shop keeps the room's own clerk. Neither
//! says anything: z3randomizer's Sprite_ShopKeeper only draws the clerk and
//! sells the wares (sprite_main.zig's Shopkeeper_StandardClerk asks
//! custom()). A ware once bought is gone until Link comes back, as in the
//! game's shops; a take-any's are gone for good once one's taken
//! (shops.taken).
const std = @import("std");
const v = @import("../variables.zig");
const a = @import("../sprite_main_abi.zig");
const t = @import("../sprite_main_tables.zig");
const misc = @import("../misc.zig");
const sprite_main = @import("../sprite_main.zig");
const zenv = @import("../zelda_rtl_types.zig");
const receipt = @import("receipt.zig");
const retro = @import("retro.zig");
const shops = @import("shops.zig");

/// The 0xBB sprite's subtypes for the three slots (the game's own go up to
/// 13).
pub const kFirstSubtype = 14;
pub const kLastSubtype = kFirstSubtype + 2;

/// The shop being stood in, set when its clerk's prepared.
var g_here: ?shops.Here = null;

fn ix(k: c_int) usize {
    return @intCast(k);
}

fn sram() []u8 {
    return v.g_ram[0xf000..0xf500];
}

/// From SpritePrep_Shopkeeper, for clerk `k`: when this room's shop is one
/// of Retro's, puts its wares out and says so; false leaves the game's own.
pub fn prep(k: c_int) bool {
    g_here = retro.shopHere(v.dungeon_room_index.*, retro.previousDoor());
    const here = g_here orelse return false;
    const i = ix(k);
    if (here.take_any) |n| {
        // No "buy something" from an old man's cave.
        v.sprite_ai_state[i] = 1;
        if (shops.taken(sram(), n)) return true;
    }
    var count: usize = 0;
    for (here.stock) |s| count += @intFromBool(s != null);
    const xs: []const i16 = switch (count) {
        1 => &.{8},
        2 => &.{ -20, 36 },
        else => &.{ -44, 8, 60 },
    };
    var col: usize = 0;
    for (here.stock, 0..) |s, slot| {
        if (s == null) continue;
        var info: a.SpriteSpawnInfo = undefined;
        const j = a.Sprite_SpawnDynamicallyEx(k, 0xbb, &info, 12);
        if (j < 0) break;
        const ju = ix(j);
        v.sprite_subtype2[ju] = @intCast(kFirstSubtype + slot);
        v.sprite_ignore_projectile[ju] = v.sprite_subtype2[ju];
        a.Sprite_SetX(j, info.r0_x +% @as(u16, @bitCast(xs[col])));
        a.Sprite_SetY(j, info.r2_y +% if (here.take_any != null) @as(u16, 0x2b) else 0x27);
        // The palette is each tile's own; the page and priority stay.
        v.sprite_oam_flags[ju] &= 0x31;
        v.sprite_flags2[ju] = (v.sprite_flags2[ju] & 0xe0) | 6;
        col += 1;
    }
    return true;
}

/// Whether the shop being stood in is one of Retro's or a take-any cave,
/// whose clerk only stands there.
pub fn custom() bool {
    return g_here != null;
}

/// Whether it's a take-any cave, whose clerk is an old man.
pub fn takeAny() bool {
    const here = g_here orelse return false;
    return here.take_any != null;
}

/// Draws clerk `k` as shopkeeper.asm's merchant type 2, the old man: his
/// head over the clerk's body, the body turning every 64 frames, all in
/// palette 7.
pub fn drawOldMan(k: c_int) void {
    const i = ix(k);
    // The palette is the parts' own; the page and priority stay.
    v.sprite_oam_flags[i] &= 0x31;
    const flip: u16 = if (v.frame_counter.* & 0x40 != 0) 0 else 0x4000;
    const dmd = [2]a.DrawMultipleData{
        .{ .x = 0, .y = -8, .char_flags = 0x0e84, .ext = 2 },
        .{ .x = 0, .y = 0, .char_flags = 0x0e10 | flip, .ext = 2 },
    };
    var info: a.PrepOamCoordsRet = undefined;
    a.Sprite_DrawMultiplePlayerDeferred(k, &dmd, 2, &info);
    a.SpriteDraw_Shadow(k, &info);
}

/// The receipt number `item` is handed over as, within the game's tables.
fn receiptOf(w: shops.Ware) u8 {
    // The shop's key is Retro's key for any door, which lands on the one
    // counter they share (dungeon_items.zig), and its arrows a single one,
    // the rupee bow's quiver.
    const j = receipt.byteFor(switch (w.item) {
        .shop_key => .key_gk,
        .shop_arrow => .arrow,
        else => w.item,
    });
    return if (j < misc.kReceiveItemGfx.len) j else receipt.kFallback;
}

/// The digits' tiles, 0 to 9, in the shops' own graphics.
const kDigits = [10]u8{ 0x30, 0x31, 0x02, 0x03, 0x12, 0x13, 0x22, 0x23, 0x32, 0x33 };

/// Ware sprite `k`, slot `slot` of the shop's stock.
pub fn ware(k: c_int) void {
    const i = ix(k);
    const slot: usize = v.sprite_subtype2[i] - kFirstSubtype;
    const here = g_here orelse {
        v.sprite_state[i] = 0;
        return;
    };
    const w = here.stock[slot] orelse {
        v.sprite_state[i] = 0;
        return;
    };
    const j = receiptOf(w);
    draw(k, slot, j, if (here.take_any != null) 0 else w.price);
    if (a.Sprite_ReturnIfInactive(k)) return;
    a.Sprite_BehaveAsBarrier(k);
    if (!a.ShopItem_CheckForAPress(k)) return;

    const bottled = j == 0x0e or (j >= 0x2e and j <= 0x30);
    if (bottled and a.Sprite_Find_EmptyBottle() < 0) {
        a.Sprite_ShowMessageUnconditional(0x16d);
        a.ShopItem_PlayBeep(k);
        return;
    }
    if (here.take_any == null and !a.ShopItem_HandleCost(w.price)) {
        a.Sprite_ShowMessageUnconditional(0x17c);
        a.ShopItem_PlayBeep(k);
        return;
    }
    v.item_receipt_method.* = 0;
    a.Link_ReceiveItem(j, 0);
    if (here.take_any) |n| {
        // One thing, and the rest are gone with it.
        shops.markTaken(sram(), n);
        for (0..16) |s| {
            if (v.sprite_state[s] != 0 and v.sprite_type[s] == 0xbb and
                v.sprite_subtype2[s] >= kFirstSubtype and v.sprite_subtype2[s] <= kLastSubtype)
                v.sprite_state[s] = 0;
        }
    } else {
        v.sprite_state[i] = 0;
    }
}

/// Draws ware sprite `k` as receipt `j` in slot `slot`'s tiles, with its
/// price under it unless it's free.
fn draw(k: c_int, slot: usize, j: u8, price: u16) void {
    const i = ix(k);
    const page: u32 = v.sprite_oam_flags[i] & 1;
    const tile: u8 = @intCast(0xc6 + 2 * slot);
    // The item's graphic into the slot's tiles: the top two, then the two
    // under them, a row of sixteen further on.
    const gfx = sprite_main.StandingItem_Tiles(misc.kReceiveItemGfx[j]);
    const vram: [*]u8 = @ptrCast(zenv.g_zenv.vram.?);
    const base = (0x4000 + page * 0x1000 + @as(u32, tile) * 16) * 2;
    @memcpy(vram[base..][0..0x40], gfx[0..0x40]);
    @memcpy(vram[base + 0x200 ..][0..0x40], gfx[0x40..0x80]);

    var pal = if (j < t.kWishPond2_OamFlags.len) t.kWishPond2_OamFlags[j] else misc.kReceiveItemOamFlagsExtra[j - t.kWishPond2_OamFlags.len];
    if (pal & 0x80 != 0) pal = 5;
    const flags: u16 = @as(u16, pal << 1 & 0x0e) << 8;

    var dmd: [7]a.DrawMultipleData = undefined;
    var n: usize = 0;
    if (price != 0) {
        var digits: [4]u8 = undefined;
        var len: usize = 0;
        var p = price;
        while (p != 0 or len == 0) : (p /= 10) {
            digits[len] = @intCast(p % 10);
            len += 1;
        }
        // Centered under the item, eight pixels a digit.
        const x0: i8 = 4 - @as(i8, @intCast(len - 1)) * 4;
        for (0..len) |d| {
            dmd[n] = .{ .x = x0 + @as(i8, @intCast(d)) * 8, .y = 16, .char_flags = 0x0200 | @as(u16, kDigits[digits[len - 1 - d]]), .ext = 0 };
            n += 1;
        }
    }
    if (misc.kReceiveItem_Tab1[j] != 0) {
        dmd[n] = .{ .x = 0, .y = 0, .char_flags = flags | tile, .ext = 2 };
        n += 1;
    } else {
        dmd[n] = .{ .x = 4, .y = 0, .char_flags = flags | tile, .ext = 0 };
        dmd[n + 1] = .{ .x = 4, .y = 8, .char_flags = flags | (tile + 0x10), .ext = 0 };
        n += 2;
    }
    // The small shadow the game's wares stand on.
    dmd[n] = .{ .x = 4, .y = 12, .char_flags = 0x0338, .ext = 0 };
    n += 1;
    a.Sprite_DrawMultiplePlayerDeferred(k, &dmd, @intCast(n), null);
}
