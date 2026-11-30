//! How the game's items and weapons behave in a randomized file: swordless
//! mode, and the hard and expert item functionality. The game's code asks
//! here at each place z3randomizer patches for them, and gets the game's own
//! answer back whenever the file isn't randomized or the setting is normal,
//! so a normal seed plays exactly as the game does.
//!
//! Swordless is VT's app/Rom.php setSwordlessMode, and its InitialSram:
//!   - 0x18003F HammerableGanon: the hammer hits Ganon (swordswap.asm's
//!     CheckGanonHammerDamage), so he can be stunned for the silver arrows.
//!   - 0x180041 AllowSwordlessMedallionUse = 1, the medallion pads: with no
//!     sword a medallion works only on Misery Mire's and Turtle Rock's
//!     entrances (holding the one they want) and on the three Bombos pads in
//!     the Ice Palace, the two Freezor rooms and Kholdstare's
//!     (CheckMedallionSword). roomloading.asm draws the pads.
//!   - 0x180044 AllowHammerTablets: the hammer, held up with the Book of
//!     Mudora, opens the Ether and Bombos tablets (CheckTabletSword).
//!   - 0x18005D AllowHammerEvilBarrierWithFighterSword stays off. The barrier
//!     at Agahnim's Tower lets the hammer through because a swordless file's
//!     sword is 0xff (VT's InitialSram), which the barrier takes for a
//!     sword better than the Fighter's.
//!   - The curtains in Agahnim's Tower (room 0x30) and Skull Woods (room
//!     0x49) start cut (InitialSram setSwordlessCurtains).
//!
//! Item functionality is VT's app/World.php item.functionality switch, the
//! rom.* settings it gives z3randomizer's tables.asm and hardmode.asm. Hard
//! and expert set the same switches but the potions:
//!   - CapeMagicUsage (0x3ADA7): the cape uses magic twice as fast, 2, 4 and 8
//!     frames a point for normal, half and quarter magic, but in the spike
//!     rooms (HardModeExclusionCapeUsage, 0x18016E, 4, 8 and 16).
//!   - CaneOfByrnaInvulnerability (0x18004F) off: Byrna's sparks no longer
//!     keep Link from harm, but in the spike rooms (ActivateInvulnerability).
//!   - PowderedSpriteFairyPrize (0x36DD0): powder turns what would be a fairy
//!     into a heart (0xd8).
//!   - BottleFill (0x180084): a red potion fills 7 hearts (hard) or 4
//!     (expert), a green potion half (hard) or a quarter (expert) of the
//!     meter, a blue one both, but in the Spike Cave (potions.asm).
//!   - CatchableFairies (0x34FD6) off: the bug net can't bottle a fairy.
//!     CatchableBees stays on, as it is in the game.
//!   - StunItems (0x180180): only the hookshot stuns (hard), or nothing
//!     (expert); the boomerangs don't (hardmode.asm's GetItemDamageValue).
//!   - SilversOnlyAtGanon (0x180181): the silver arrows never go on by
//!     themselves, and only in Ganon's room can Y in the item menu switch the
//!     bow to them; anywhere else they come off.
//!   - NoFarieDrops: enemies drop a heart for a fairy and a small magic jar
//!     for a big one (World.php's writePrizePacksToRom).
//! Byrna's magic use and the Spike Cave's floor damage, which VT also writes
//! (setCaneOfByrnaSpikeCaveUsage, setByrnaCaveSpikeDamage), are the game's
//! own values, the same for every setting.
const std = @import("std");
const game = @import("game.zig");
const items = @import("items.zig");
const locs = @import("locations.zig");

const Config = game.Config;

/// The game's ram, as variables.zig declares it. Only the functions that run
/// in the game reach it, so the randomizer's own tests build without it.
extern var g_ram: [131072]u8;
/// The game's Ancilla_CheckForEntranceTrigger: 2 is Misery Mire's, 3 Turtle
/// Rock's.
extern fn Ancilla_CheckForEntranceTrigger(what: c_int) callconv(.c) bool;

/// Every switch z3randomizer reads for these settings, as a seed's settings
/// make them. The defaults are the game's own behavior.
pub const Switches = struct {
    // Swordless.
    hammerable_ganon: bool = false,
    swordless_medallions: bool = false,
    hammer_tablets: bool = false,
    swordless_file: bool = false,

    // Item functionality. Null cape usage is the game's own table.
    cape_magic: ?[3]u8 = null,
    byrna_invulnerability: bool = true,
    powdered_fairy_prize: u8 = 0xe3,
    potion_health: u8 = 0xa0,
    potion_magic: u8 = 0x80,
    catchable_fairies: bool = true,
    catchable_bees: bool = true,
    /// ------hb: h the hookshot stuns, b the boomerangs do.
    stun_items: u8 = 0x03,
    silvers_only_at_ganon: bool = false,
    no_fairy_drops: bool = false,

    /// The spike rooms' exceptions apply: only when the cape's been made
    /// hungrier, since they only give back what the game already does.
    pub fn hardMode(s: Switches) bool {
        return s.cape_magic != null;
    }
};

/// The switches for a seed made with `cfg`.
pub fn switchesFor(cfg: Config) Switches {
    var s: Switches = .{};
    if (cfg.swordless()) {
        s.hammerable_ganon = true;
        s.swordless_medallions = true;
        s.hammer_tablets = true;
        s.swordless_file = true;
    }
    switch (cfg.item_functionality) {
        .normal => {},
        .hard, .expert => |f| {
            s.cape_magic = .{ 0x02, 0x04, 0x08 };
            s.byrna_invulnerability = false;
            s.powdered_fairy_prize = 0xd8;
            s.potion_health = if (f == .hard) 0x38 else 0x20;
            s.potion_magic = if (f == .hard) 0x40 else 0x20;
            s.catchable_fairies = false;
            s.catchable_bees = true;
            s.stun_items = if (f == .hard) 0x02 else 0x00;
            s.silvers_only_at_ganon = true;
            s.no_fairy_drops = true;
        },
    }
    return s;
}

/// The switches for the file being played; the game's own when it isn't a
/// randomized one.
pub fn switches() Switches {
    if (!game.active()) return .{};
    return switchesFor(game.config());
}

// ------------------------------------------------------------ the new file

pub const kSword = 0x359;
/// The save block's room flags (two bytes a room), and the byte holding
/// each curtain's door bit.
const kCurtainBytes = [_]u16{ 0x30 * 2 + 1, 0x49 * 2 + 1 };

/// Called with a new randomized file's save block (new_file.zig), for a
/// seed made with `cfg`: a swordless file has no sword to get (0xff, VT's
/// InitialSram) and its curtains already cut.
pub fn applyNewFile(block: []u8, cfg: Config) void {
    applyNewFileFor(switchesFor(cfg), block);
}

fn applyNewFileFor(s: Switches, block: []u8) void {
    if (!s.swordless_file) return;
    block[kSword] = 0xff;
    for (kCurtainBytes) |b| block[b] |= 0x80;
}

// ------------------------------------------------------------- swordless

const kHudBombos = 15;
const kHudEther = 16;
const kHudQuake = 17;

fn hudItemFor(item: ?items.Item, vanilla: u8) u8 {
    return switch (item orelse return vanilla) {
        .bombos => kHudBombos,
        .ether => kHudEther,
        .quake => kHudQuake,
        else => vanilla,
    };
}

/// A pad Link can stand on in a dungeon room to cast a medallion with no
/// sword: x and y are his coordinates within the room (& 0x1ff), from
/// CheckMedallionSword.
const Pad = struct { room: u16, x: u16, y: u16 };
const kIcePads = [_]Pad{
    .{ .room = 0x0e, .x = 368, .y = 400 }, // Freezor
    .{ .room = 0x7e, .x = 112, .y = 400 }, // Freezor
    .{ .room = 0xde, .x = 368, .y = 144 }, // Kholdstare
};

fn onIcePad(room: u16, x: u16, y: u16) bool {
    for (kIcePads) |p| {
        if (p.room != room) continue;
        const px = x & 0x1ff;
        const py = y & 0x1ff;
        return px >= p.x - 8 and px < p.x + 32 - 8 and py >= p.y - 22 and py < p.y + 32 - 22;
    }
    return false;
}

/// The sword the medallions check for (they want one that isn't 0 or
/// 0xff): the Master Sword's 2 when a swordless file stands on a pad.
pub fn medallionSword(sword: u8) u8 {
    if (!switches().swordless_medallions) return sword;
    const r = &g_ram;
    const indoors = r[0x1b] != 0;
    if (indoors) {
        const room = std.mem.readInt(u16, r[0xa0..0xa2], .little);
        const x = std.mem.readInt(u16, r[0x22..0x24], .little);
        const y = std.mem.readInt(u16, r[0x20..0x22], .little);
        return if (onIcePad(room, x, y)) 2 else sword;
    }
    const screen = r[0x8a];
    const y_item = r[0x303];
    const opened = r[0xf280 + @as(usize, screen)] & 0x20 != 0;
    if (screen == 0x70) {
        const want = hudItemFor(game.itemAt(.misery_mire_medallion), kHudEther);
        if (y_item == want and !opened and Ancilla_CheckForEntranceTrigger(2)) return 2;
    } else if (screen == 0x47) {
        const want = hudItemFor(game.itemAt(.turtle_rock_medallion), kHudQuake);
        if (y_item == want and !opened and Ancilla_CheckForEntranceTrigger(3)) return 2;
    }
    return sword;
}

/// The sword the tablets check for: 2 for the hammer, in swordless.
pub fn tabletSword(sword: u8) u8 {
    if (switches().hammer_tablets and g_ram[0xf34b] != 0) return 2;
    return sword;
}

/// The first sprite type the hammer passes through (Ganon's 0xd6 and 0xd7,
/// and everything from 0xd8, the things Link picks up): from 0xd8 when the
/// hammer hits Ganon.
pub fn hammerIgnoresFrom() u8 {
    return if (switches().hammerable_ganon) 0xd8 else 0xd6;
}

/// The Bombos pads' tiles: a border round the medallion's four tiles (the
/// Ice Palace's floor graphics put the medallion where its bridge was).
const kPadBorder = 0x08d0;
const kPadIcon = [4]u16{ 0x0cca, 0x0ccb, 0x0cda, 0x0cdb };
/// Which quadrant of each pad's room it's in.
const kPadQuadrant = [_]struct { room: u16, qx: u16, qy: u16 }{
    .{ .room = 0x0e, .qx = 1, .qy = 1 },
    .{ .room = 0x7e, .qx = 0, .qy = 1 },
    .{ .room = 0xde, .qx = 1, .qy = 0 },
};

/// The tilemap word offset of tile (x, y) of quadrant (qx, qy), as
/// roomloading.asm's setTilePointer has it.
fn padTile(qx: u16, qy: u16, x: u16, y: u16) usize {
    return qy * 4096 + y * 128 + qx * 64 + x * 2;
}

/// Draws room `room`'s Bombos pad, if it has one, into `bg2` (the dungeon's
/// tilemap, $7E2000 on), as roomloading.asm's DrawBombosPlatform does.
fn drawPad(room: u16, bg2: []u8) void {
    for (kPadQuadrant) |p| {
        if (p.room != room) continue;
        for (0..4) |row| {
            for (0..4) |col| {
                const inner = row >= 1 and row <= 2 and col >= 1 and col <= 2;
                const tile = if (inner) kPadIcon[(row - 1) * 2 + (col - 1)] else kPadBorder;
                const at = padTile(p.qx, p.qy, 14 + @as(u16, @intCast(col)), 18 + @as(u16, @intCast(row)));
                std.mem.writeInt(u16, bg2[at..][0..2], tile, .little);
            }
        }
    }
}

/// z3randomizer's Ice Palace floor graphics (data/ice_palace_floor.bin, MIT,
/// Equilateral IT): the floor file, 0x0a, with the Bombos Medallion drawn
/// over the bridge tiles the palace doesn't use, as 64 tiles of VRAM words.
const kIcePalaceFloor = @embedFile("ice_palace_floor.bin");

/// The graphics to load for background file `file` in place of the game's,
/// already 4bpp: the Ice Palace's floor with the pads' medallion, in
/// swordless (icepalacegraphics.asm, which loads it for every seed; here a
/// normal one keeps the game's).
pub fn bgGraphics(file: c_int) ?*const [0x800]u8 {
    if (file != 0x0a or !switches().swordless_medallions) return null;
    // cur_palace_index_x2: the Ice Palace.
    if (std.mem.readInt(u16, g_ram[0x40c..0x40e], .little) != 0x12) return null;
    return kIcePalaceFloor;
}

/// After a dungeon room's drawn into the tilemap (Dungeon_LoadRoom): the
/// Ice Palace's Bombos pads, in swordless.
pub fn afterRoomLoad() void {
    if (!switches().swordless_medallions) return;
    const room = std.mem.readInt(u16, g_ram[0xa0..0xa2], .little);
    drawPad(room, g_ram[0x2000..0x4000]);
}

// --------------------------------------------------- item functionality

/// The rooms where hardmode.asm gives the cape and Byrna back what the
/// game gives them: the Ice Palace's spike room, Misery Mire's, Turtle
/// Rock's laser bridge and the Spike Cave.
const kSpikeRooms = [_]u16{ 95, 179, 213, 279 };

fn inSpikeRoom() bool {
    if (g_ram[0x1b] == 0) return false;
    const room = std.mem.readInt(u16, g_ram[0xa0..0xa2], .little);
    return std.mem.indexOfScalar(u16, &kSpikeRooms, room) != null;
}

/// Frames the cape takes to use a point of magic, for magic use
/// `consumption` (0 normal, 1 half, 2 quarter) and the game's own `table`.
/// `reload` for its countdown starting over while it's on, where the spike
/// rooms keep the old rate (CalculateCapeUsage).
pub fn capeTimer(table: []const u8, consumption: u8, reload: bool) u8 {
    const usage = switches().cape_magic orelse return table[consumption];
    if (reload and inSpikeRoom()) return ([3]u8{ 0x04, 0x08, 0x10 })[consumption];
    return usage[consumption];
}

/// Whether Byrna's sparks keep Link from harm right now.
pub fn byrnaInvulnerable() bool {
    if (switches().byrna_invulnerability) return true;
    return inSpikeRoom();
}

/// What powder makes of a sprite that would be a fairy.
pub fn powderedFairyPrize() u8 {
    return switches().powdered_fairy_prize;
}

/// Whether the bug net can bottle a fairy.
pub fn catchableFairies() bool {
    return switches().catchable_fairies;
}

/// kEnemyDamages' entry `idx` (damage type * 8 | the enemy's class), as an
/// item hitting it does. The boomerangs' stuns are type 0's classes 3 to 5
/// and the hookshot's type 7's 1 and 3 to 5 (GetItemDamageValue).
pub fn itemDamage(idx: usize, dmg: u8) u8 {
    return itemDamageFor(switches().stun_items, idx, dmg);
}

fn itemDamageFor(stun: u8, idx: usize, dmg: u8) u8 {
    return switch (idx) {
        0x03, 0x04, 0x05 => if (stun & 0x01 != 0) dmg else 0,
        0x39, 0x3b, 0x3c, 0x3d => if (stun & 0x02 != 0) dmg else 0,
        else => dmg,
    };
}

/// What an enemy's prize pack drops instead of sprite `item`.
pub fn prizeDrop(item: u8) u8 {
    if (!switches().no_fairy_drops) return item;
    return switch (item) {
        0xe0 => 0xdf, // big magic -> small
        0xe3 => 0xd8, // fairy -> heart
        else => item,
    };
}

/// A potion part way to its fill: where it stops. 0 for none going.
var g_potion_health: u8 = 0;
var g_potion_magic: u8 = 0;

/// A red (or blue) potion's health, a frame of it: true once it's done,
/// as Hud_RefillHealth. Null for a full one, the game's own.
pub fn potionHealth() ?bool {
    const fill = switches().potion_health;
    if (fill >= 0xa0 or spikeCave()) return null;
    const r = &g_ram;
    const cur = &r[0xf36d];
    const max = r[0xf36c];
    if (g_potion_health == 0) g_potion_health = @min(cur.* +| fill, max);
    if (cur.* >= g_potion_health) {
        r[0xf372] = 0;
        if (r[0x20a] != 0) return false;
        g_potion_health = 0;
        return true;
    }
    r[0xf372] = 8;
    return false;
}

/// A green (or blue) potion's magic, a frame of it, as Hud_RefillMagicPower.
/// Null for a full one.
pub fn potionMagic() ?bool {
    const fill = switches().potion_magic;
    if (fill >= 0x80 or spikeCave()) return null;
    const r = &g_ram;
    const cur = r[0xf36e];
    if (g_potion_magic == 0) g_potion_magic = @min(cur +| fill, 0x80);
    if (cur >= g_potion_magic) {
        g_potion_magic = 0;
        return true;
    }
    r[0xf373] = 1;
    return false;
}

/// The Spike Cave, where potions fill all the way (potions.asm checks the
/// room alone).
fn spikeCave() bool {
    return std.mem.readInt(u16, g_ram[0xa0..0xa2], .little) == 279;
}

// ------------------------------------------------------- silver arrows

const kBow = 0x340;
const kBowTracking = 0x38e;

fn inGanonsRoom() bool {
    return g_ram[0x1b] != 0 and std.mem.readInt(u16, g_ram[0xa0..0xa2], .little) == 0;
}

/// After an item's been given (receipt `j`): with the silver arrows kept
/// for Ganon, the bow they came with or on stays an ordinary one.
pub fn afterReceive(j: u8, block: []u8) void {
    if (!switches().silvers_only_at_ganon) return;
    if (j == 0x3b or j == 0x58) unsilver(block);
}

/// The silver bow (3, or 4 with arrows) back to the plain one (1 or 2).
fn unsilver(block: []u8) void {
    if (block[kBow] >= 3) block[kBow] -= 2;
}

/// Every frame Link's about: the silver arrows come off outside Ganon's
/// room (z3randomizer's SetSilverBowMode, which takes them off on dying,
/// leaving a dungeon and loading the file, the only ways out of his room).
/// True when they did, so the HUD can show it.
pub fn checkSilvers() bool {
    if (!switches().silvers_only_at_ganon or inGanonsRoom()) return false;
    const block = g_ram[0xf000..0xf500];
    if (block[kBow] < 3) return false;
    unsilver(block);
    return true;
}

pub const BowSwap = enum { none, swapped, refused };

/// Y on the bow in the item menu, with the silver arrows kept for Ganon
/// (inventory.asm): in his room it switches between the arrows if both
/// have been found and none is in the air; anywhere else it's refused (and
/// takes the silver ones off). `none` when the setting's off, for the
/// game's own way.
pub fn swapBow(arrow_in_air: bool) BowSwap {
    if (!switches().silvers_only_at_ganon) return .none;
    const block = g_ram[0xf000..0xf500];
    return swapBowIn(block, inGanonsRoom(), arrow_in_air);
}

fn swapBowIn(block: []u8, at_ganon: bool, arrow_in_air: bool) BowSwap {
    if (block[kBowTracking] & 0xc0 != 0xc0 or block[kBow] == 0 or arrow_in_air) return .refused;
    if (!at_ganon) {
        unsilver(block);
        return .refused;
    }
    block[kBow] = ((block[kBow] - 1) ^ 2) + 1;
    return .swapped;
}

const testing = std.testing;

test "normal settings are the game's own" {
    const s = switchesFor(.{});
    try testing.expectEqual(Switches{}, s);
    try testing.expect(!s.hardMode());
    for (0..0x80) |i| try testing.expectEqual(@as(u8, @truncate(i * 3)), itemDamageFor(s.stun_items, i, @truncate(i * 3)));
}

test "hard and expert set what VT's World does" {
    const hard = switchesFor(.{ .item_functionality = .hard });
    try testing.expectEqual([3]u8{ 2, 4, 8 }, hard.cape_magic.?);
    try testing.expect(!hard.byrna_invulnerability);
    try testing.expectEqual(@as(u8, 0xd8), hard.powdered_fairy_prize);
    try testing.expectEqual(@as(u8, 0x38), hard.potion_health);
    try testing.expectEqual(@as(u8, 0x40), hard.potion_magic);
    try testing.expect(!hard.catchable_fairies and hard.catchable_bees);
    try testing.expectEqual(@as(u8, 2), hard.stun_items);
    try testing.expect(hard.silvers_only_at_ganon and hard.no_fairy_drops);
    try testing.expect(!hard.swordless_file);

    const expert = switchesFor(.{ .item_functionality = .expert });
    try testing.expectEqual(@as(u8, 0x20), expert.potion_health);
    try testing.expectEqual(@as(u8, 0x20), expert.potion_magic);
    try testing.expectEqual(@as(u8, 0), expert.stun_items);
}

test "stun items: hard keeps the hookshot's stun, expert neither" {
    // The boomerang's stun (255) and the hookshot's.
    try testing.expectEqual(@as(u8, 0), itemDamageFor(2, 0x03, 255));
    try testing.expectEqual(@as(u8, 255), itemDamageFor(2, 0x39, 255));
    try testing.expectEqual(@as(u8, 0), itemDamageFor(0, 0x3c, 252));
    // A sword's damage is untouched.
    try testing.expectEqual(@as(u8, 4), itemDamageFor(0, 0x0b, 4));
}

test "a swordless file: no sword, curtains cut" {
    var block: [0x500]u8 = @splat(0);
    applyNewFileFor(switchesFor(.{}), &block);
    for (block) |b| try testing.expectEqual(@as(u8, 0), b);
    applyNewFileFor(switchesFor(.{ .weapons = .swordless }), &block);
    try testing.expectEqual(@as(u8, 0xff), block[0x359]);
    try testing.expectEqual(@as(u8, 0x80), block[0x61]);
    try testing.expectEqual(@as(u8, 0x80), block[0x93]);
}

test "the Ice Palace pads, where CheckMedallionSword has them" {
    try testing.expect(onIcePad(0x0e, 368, 400));
    try testing.expect(onIcePad(0x0e, 0x200 + 360, 378));
    try testing.expect(!onIcePad(0x0e, 359, 400));
    try testing.expect(!onIcePad(0x0e, 392, 400));
    try testing.expect(onIcePad(0x7e, 104, 409));
    try testing.expect(!onIcePad(0x7e, 104, 410));
    try testing.expect(onIcePad(0xde, 380, 130));
    try testing.expect(!onIcePad(0x0f, 368, 400));
}

test "the pad's tiles land where roomloading.asm puts them" {
    var bg2: [0x2000]u8 = @splat(0);
    drawPad(0x0e, &bg2);
    // Quadrant (1, 1), tile (14, 18): the border's top-left corner.
    const corner = 4096 + 18 * 128 + 64 + 14 * 2;
    try testing.expectEqual(@as(u16, kPadBorder), std.mem.readInt(u16, bg2[corner..][0..2], .little));
    try testing.expectEqual(@as(u16, 0x0cca), std.mem.readInt(u16, bg2[corner + 128 + 2 ..][0..2], .little));
    try testing.expectEqual(@as(u16, 0x0cdb), std.mem.readInt(u16, bg2[corner + 256 + 4 ..][0..2], .little));
    var n: usize = 0;
    var i: usize = 0;
    while (i < bg2.len) : (i += 2) {
        if (std.mem.readInt(u16, bg2[i..][0..2], .little) != 0) n += 1;
    }
    try testing.expectEqual(@as(usize, 16), n);
}

test "the bow's swap at Ganon" {
    var block: [0x500]u8 = @splat(0);
    block[kBowTracking] = 0xc0;
    block[kBow] = 2;
    try testing.expectEqual(BowSwap.swapped, swapBowIn(&block, true, false));
    try testing.expectEqual(@as(u8, 4), block[kBow]);
    try testing.expectEqual(BowSwap.refused, swapBowIn(&block, true, true));
    try testing.expectEqual(BowSwap.swapped, swapBowIn(&block, true, false));
    try testing.expectEqual(@as(u8, 2), block[kBow]);
    block[kBow] = 3;
    try testing.expectEqual(BowSwap.refused, swapBowIn(&block, false, false));
    try testing.expectEqual(@as(u8, 1), block[kBow]);
    block[kBowTracking] = 0x80;
    try testing.expectEqual(BowSwap.refused, swapBowIn(&block, true, false));
}
