//! The seed's goal in the running game, while a randomized file is played:
//! how many crystals open Ganon's Tower and make Ganon beatable, what else
//! the goal asks of him, the Triforce pieces counted on the HUD, and what
//! wins. VT's World::writeToRom and Rom.php set z3randomizer's switches for
//! these (setTowerCrystalRequirement, setGanonCrystalRequirement,
//! setGanonInvincible, setGoalRequiredCount, enableTriforceTurnIn, and
//! InitialSram's preOpenPyramid and preOpenGanonsTower), and z3randomizer
//! (goalitem.asm, newitems.asm, newhud.asm, dialog.asm) acts on them; this
//! is the same, from the seed's settings:
//!
//!   Ganon's Tower opens once Link has crystals_tower crystals (CheckTowerOpen
//!   with GanonsTowerOpenMode 1: CrystalCounter against the target), and
//!   with none asked for it's open from the start. The seal's cutscene
//!   draws as many crystals as it took (GetRequiredCrystalsForTower).
//!
//!   Ganon takes the sword's blows once he's in the dark of his last phases
//!   only if the goal's been met (GoalItemGanonCheck, CheckGanonVulnerability):
//!     ganon, fast_ganon  crystals_ganon crystals (VT's 'crystals_only')
//!     dungeons           every pendant and crystal, Agahnim beaten twice and
//!                        the world past the castle ('dungeons')
//!     ganonhunt          the Triforce pieces it takes ('triforce_pieces')
//!     completionist      every item found, and the dungeons' as above
//!     pedestal, triforce_hunt  never: the goal's elsewhere ('yes')
//!   Without it the sword passes through him, so he can't be stunned for the
//!   silver arrows, and he says so instead of his own lines.
//!
//!   Fast Ganon and Ganonhunt open the pyramid's hole from the start.
//!
//!   The Triforce (receipt 0x6a) wins on the spot (ActivateGoal: off to the
//!   Triforce's room and the ending), which is how the pedestal goal ends:
//!   VT places it on the pedestal. Beating Ganon wins as the game does.
//!
//!   A Triforce piece (0x6c, or a power star, 0x6b) adds one to the goal
//!   counter (z3randomizer's GoalCounter, $7EF418 in the save) when the goal
//!   counts them, and the HUD shows it against what's required, in place of
//!   the LIFE label (NewHUD_DrawGoal). Triforce Hunt doesn't win when the
//!   last one needed is picked up: VT turns them in (enableTriforceTurnIn),
//!   to Murahdahla, the third brother, who stands in the castle's courtyard
//!   once Zelda's out (alttpr.com's sprite list for area 0x1b has him, an
//!   Elder), says how many it takes, and reassembles them once Link has
//!   them all (z3randomizer's elder.asm, NewElderCode). Ganonhunt's are
//!   for Ganon, and he isn't there for it.
//!
//!   The signs by Ganon's Tower and the pyramid say what each wants, and
//!   Ganon's lines change while he can't be beaten (VT's Randomizer
//!   writeToRom texts: sign_ganons_tower, sign_ganon, ganon_fall_in_alt,
//!   ganon_phase_3_alt).
//!
//! The game's hooks call in here: ancilla.zig's AncillaAdd_GTCutscene and
//! the seal's cutscene, sprite.zig's Sprite_CheckDamageFromLink, misc.zig's
//! AncillaAdd_ItemReceipt, hud.zig's Hud_Rebuild, messaging.zig's text,
//! sprite.zig's Overworld_LoadSprites and sprite_main.zig's Elder for
//! Murahdahla, and rando/save.zig for a new file. Without a randomized file each answers as
//! the game does.
const std = @import("std");
const game = @import("game.zig");
const world = @import("world.zig");
const texts = @import("texts.zig");
const receipt = @import("receipt.zig");

const Config = world.Config;

/// The game's ram, as variables.zig declares it. Only the functions that
/// run in the game reach it, so the randomizer's tests build without it.
extern var g_ram: [131072]u8;

fn sram() []u8 {
    return g_ram[0xf000..0xf500];
}

// Offsets into the save block.
const kPendants = 0x374;
const kCrystals = 0x37a;
const kProgressIndicator = 0x3c5;
const kOverworldEvents = 0x280;
/// z3randomizer's GoalCounter: the goal items found, a word.
pub const kGoalCounter = 0x418;
/// z3randomizer's TotalItemCounter, a word: the items found, which the
/// tracker (tracker_native.zig's fillCounters) keeps up to date each frame.
pub const kItemsFound = 0x423;

/// The overworld areas with the goal's signs and their event bits.
pub const kGanonsTowerArea = 0x43;
pub const kPyramidArea = 0x5b;
/// The event bit of an area that's had its overlay put on: Ganon's Tower's
/// steps out, the pyramid's hole broken open.
const kOpened = 0x20;

/// How many item locations a seed has (z3randomizer's TotalItemCount, as
/// VT leaves it), which Completionist wants every one of.
pub const kItemLocations = 216;

// The goal items' receipt numbers, z3randomizer's.
pub const kTriforce = receipt.kTriforce;
pub const kPowerStar = receipt.kPowerStar;
pub const kTriforcePiece = receipt.kTriforcePiece;

/// Ganon's sprite.
const kGanon = 0xd6;
/// Ganon's states from his last fall on, when he can be stunned for the
/// silver arrows: those are where z3randomizer keeps the sword off him.
const kGanonDarkPhases = 17;

/// How many crystals the save block `block` holds.
pub fn crystals(block: []const u8) u8 {
    return @popCount(block[kCrystals] & 0x7f);
}

/// The crystals that open Ganon's Tower with settings `cfg`.
pub fn towerCrystals(cfg: Config) u8 {
    return @min(cfg.crystals_tower, 7);
}

/// Whether Ganon's Tower opens for save block `block` with settings `cfg`.
pub fn towerOpensIn(block: []const u8, cfg: Config) bool {
    return crystals(block) >= towerCrystals(cfg);
}

/// Whether Ganon's Tower's seal breaks for Link now: the seed's crystals
/// while randomized, all seven in the game. For anything that opens the
/// tower (the steps here, the castle's door in Inverted).
pub fn towerOpens() bool {
    if (!game.active()) return g_ram[0xf000 + kCrystals] & 0x7f == 0x7f;
    return towerOpensIn(sram(), game.config());
}

/// The goal items the goal counts, 0 when it counts none (z3randomizer's
/// GoalItemRequirement).
pub fn goalRequired(cfg: Config) u16 {
    return cfg.triforcePieces().required;
}

/// The goal items found, in save block `block`.
pub fn goalCount(block: []const u8) u16 {
    return std.mem.readInt(u16, block[kGoalCounter..][0..2], .little);
}

/// z3randomizer's all-dungeons check: Agahnim beaten (the world past the
/// castle), every pendant and crystal, and the pyramid broken open, which
/// is Agahnim's second defeat.
fn allDungeons(block: []const u8) bool {
    return block[kProgressIndicator] >= 3 and
        block[kPendants] & 7 == 7 and
        block[kCrystals] & 0x7f == 0x7f and
        block[kOverworldEvents + kPyramidArea] & kOpened != 0;
}

/// Whether Ganon can be beaten for save block `block` with settings `cfg`
/// (CheckGanonVulnerability, with the mode VT's goal sets).
pub fn ganonVulnerableIn(block: []const u8, cfg: Config) bool {
    return switch (cfg.goal) {
        .ganon, .fast_ganon => crystals(block) >= @min(cfg.crystals_ganon, 7),
        .pedestal, .triforce_hunt => false,
        .dungeons => allDungeons(block),
        .ganonhunt => goalCount(block) >= goalRequired(cfg),
        .completionist => std.mem.readInt(u16, block[kItemsFound..][0..2], .little) >= kItemLocations and
            allDungeons(block),
    };
}

/// Whether Ganon can be beaten now; always in the game.
pub fn ganonVulnerable() bool {
    if (!game.active()) return true;
    return ganonVulnerableIn(sram(), game.config());
}

/// Whether the sword should pass through sprite `sprite_type` in state
/// `ai_state` (GoalItemGanonCheck): Ganon in his dark phases while he can't
/// be beaten.
pub fn ganonShielded(sprite_type: u8, ai_state: u8) bool {
    if (!game.active() or sprite_type != kGanon or ai_state < kGanonDarkPhases) return false;
    return !ganonVulnerable();
}

/// Called with a new randomized file's save block, after Open mode's: the
/// pyramid's hole already open for Fast Ganon and Ganonhunt, and Ganon's
/// Tower for no crystals (InitialSram's preOpenPyramid and
/// preOpenGanonsTower, as VT's writeToRom asks for them).
pub fn applyNewFile(block: []u8, cfg: Config) void {
    if (cfg.goal == .fast_ganon or cfg.goal == .ganonhunt)
        block[kOverworldEvents + kPyramidArea] |= kOpened;
    if (cfg.crystals_tower == 0)
        block[kOverworldEvents + kGanonsTowerArea] |= kOpened;
}

/// What a goal item does once received, for save block `block`: counts
/// it, and says whether it's won.
pub fn receive(j: u8, block: []u8, cfg: Config) bool {
    switch (j) {
        kTriforce => return true,
        kTriforcePiece, kPowerStar => {
            const need = goalRequired(cfg);
            if (need == 0) return false;
            const n = goalCount(block) +| 1;
            std.mem.writeInt(u16, block[kGoalCounter..][0..2], n, .little);
            // None wins on its own: Triforce Hunt's are turned in to
            // Murahdahla, and Ganonhunt's are for Ganon.
            return false;
        },
        else => return false,
    }
}

/// After the item receipt for receipt number `j` (misc.zig's
/// AncillaAdd_ItemReceipt): a goal item counts, and the Triforce wins.
/// True when the HUD's counter changed.
pub fn afterReceipt(j: u8) bool {
    if (!game.active()) return false;
    const before = goalCount(sram());
    if (receive(j, sram(), game.config())) activate();
    return goalCount(sram()) != before;
}

/// The goal's met: off to the Triforce's room, and the ending
/// (z3randomizer's ActivateGoal), from wherever Link is.
pub fn activate() void {
    g_ram[0x10] = 0x19; // main_module_index
    g_ram[0x11] = 0; // submodule_index
    g_ram[0xb0] = 0; // subsubmodule_index
}

// ---------------------------------------------------------------------------
// Murahdahla
// ---------------------------------------------------------------------------

/// Murahdahla's overworld area, the castle's courtyard.
pub const kMurahdahlaArea = 0x1b;
/// His entry in the area's sprite list, as alttpr.com's has it: y and x in
/// 16-pixel squares, and the sprite, an Elder (Sahasrahla's kind).
pub const kMurahdahlaSprite = [3]u8{ 0x12, 0x19, 0x16 };

/// Whether goal items are turned in to Murahdahla with settings `cfg`
/// (VT's enableTriforceTurnIn, for Triforce Hunt), and there are some.
pub fn turnInIn(cfg: Config) bool {
    return cfg.goal == .triforce_hunt and goalRequired(cfg) != 0;
}

/// Whether Murahdahla is in the courtyard for save block `block`: when
/// they're turned in, and in the sprite lists of the world past Zelda's
/// rescue (progress 2 and on), where alttpr.com puts him.
pub fn murahdahlaIn(block: []const u8, cfg: Config) bool {
    return turnInIn(cfg) and block[kProgressIndicator] >= 2;
}

/// Murahdahla's entry for the sprite list of overworld area `area`, or
/// null where he isn't.
pub fn murahdahlaSprite(area: u16) ?[3]u8 {
    if (!game.active() or area != kMurahdahlaArea) return null;
    if (!murahdahlaIn(sram(), game.config())) return null;
    return kMurahdahlaSprite;
}

/// The sprite sheet with Murahdahla's graphics, which z3randomizer puts in
/// the last of the courtyard's four sprite sheets (sprite graphics sets 1
/// and 0x1c, past Zelda's rescue and past Agahnim) in place of sheet 29:
/// Trinexx's, with his tiles and the Evil Barrier's added (its graphics
/// sheet 178, "ExpandedTrinexx").
pub const kMurahdahlaSheet = 63;

/// z3randomizer's expanded sprite sheet 63 (data/sheet178.gfx, MIT,
/// Equilateral IT), compressed as the game's sheets are.
const kSheet63 = @embedFile("murahdahla_sheet63.gfx");

/// Sprite sheet `sheet` as it's loaded while Murahdahla's about, or null
/// for the game's own.
pub fn spriteSheet(sheet: c_int) ?[*]const u8 {
    if (sheet != kMurahdahlaSheet or !game.active() or !turnInIn(game.config())) return null;
    return kSheet63;
}

/// The last sprite sheet for sprite graphics set `set` while he's about,
/// or null for the game's.
pub fn spriteSheet3(set: u8) ?u8 {
    if (set != 0x01 and set != 0x1c) return null;
    if (!game.active() or !turnInIn(game.config())) return null;
    return kMurahdahlaSheet;
}

/// Whether the Evil Barrier is drawn from Murahdahla's sheet, which has its
/// tiles elsewhere (z3randomizer's new draw table for it).
pub fn barrierOnMurahdahlaSheet() bool {
    return g_ram[0xc2ff] == kMurahdahlaSheet and spriteSheet3(0x01) != null; // sprite_gfx_subset_3
}

/// The Evil Barrier's tile `char` as it is in Murahdahla's sheet.
pub fn barrierTile(char: u8) u8 {
    return switch (char) {
        0xe8 => 0xcc,
        0xcc => 0xec,
        0xca => 0xea,
        0xcb => 0xeb,
        0xda => 0xfa,
        0xdb => 0xfb,
        0xe6 => 0xce,
        else => char,
    };
}

/// Whether the Elder sprite being run is Murahdahla: one out in the
/// courtyard while the goal's items are turned in.
pub fn isMurahdahla() bool {
    if (!game.active() or !turnInIn(game.config())) return false;
    const area = std.mem.readInt(u16, g_ram[0x8a..0x8c], .little); // overworld_area_index
    return g_ram[0x1b] == 0 and area == kMurahdahlaArea; // player_is_indoors
}

/// Whether Murahdahla takes the pieces in save block `block`: all it takes.
pub fn turnInReadyIn(block: []const u8, cfg: Config) bool {
    return turnInIn(cfg) and goalCount(block) >= goalRequired(cfg);
}

/// Link's talked to Murahdahla: with all the pieces it takes, he
/// reassembles them, and that's the goal (elder.asm's Elder_Code).
pub fn turnIn() void {
    if (game.active() and turnInReadyIn(sram(), game.config())) activate();
}

/// The HUD's goal counter: found and required.
pub const Counter = struct { have: u16, need: u16 };

/// The goal counter to show on the HUD, or null for none.
pub fn hudCounter() ?Counter {
    if (!game.active()) return null;
    const need = goalRequired(game.config());
    if (need == 0) return null;
    return .{ .have = goalCount(sram()), .need = need };
}

/// The HUD's tiles for the counter, in its row of the HUD's tilemap from
/// the column the LIFE label starts in, with `digit` the tile word of digit
/// 0 (the others follow it), `icon` and `slash` the words for those, and
/// `blank` the blank tile: the icon, what's found and what's required.
pub fn counterTiles(c: Counter, digit: u16, icon: u16, slash: u16, blank: u16) [8]u16 {
    var out: [8]u16 = @splat(blank);
    out[0] = icon;
    var n: usize = 1;
    var buf: [8]u8 = undefined;
    const have = std.fmt.bufPrint(&buf, "{d}", .{@min(c.have, 999)}) catch unreachable;
    for (have) |ch| {
        out[n] = digit + (ch - '0');
        n += 1;
    }
    out[n] = slash;
    n += 1;
    const need = std.fmt.bufPrint(&buf, "{d}", .{@min(c.need, 999)}) catch unreachable;
    for (need) |ch| {
        if (n == out.len) break;
        out[n] = digit + (ch - '0');
        n += 1;
    }
    return out;
}

/// The two HUD tiles the counter needs that the game hasn't got, as BG3's
/// 2bpp tiles (each row a word, the low bit plane in the low byte): a
/// Triforce, in the key's gold, and a slash in the digits' white. They go in
/// place of the LIFE label's (kLifeTiles), which the counter replaces.
pub const kHudIcon = rows2bpp(.{
    "...33...",
    "..3113..",
    "..3113..",
    ".311113.",
    ".333333.",
    "3113.113",
    "31133113",
    "33333333",
});
pub const kHudSlash = rows2bpp(.{
    "......33",
    ".....323",
    "....323.",
    "...323..",
    "..323...",
    ".323....",
    "323.....",
    "33......",
});

/// The LIFE label's two tiles (kHudTilemapRightPart's 0x0ab and 0x0ac,
/// nothing else of the HUD's), which the counter's icon and slash take.
pub const kLifeTiles = [2]u16{ 0xab, 0xac };

fn rows2bpp(comptime rows: [8]*const [8]u8) [8]u16 {
    var out: [8]u16 = undefined;
    for (rows, 0..) |row, y| {
        var lo: u8 = 0;
        var hi: u8 = 0;
        for (row, 0..) |ch, x| {
            const v: u8 = if (ch == '.') 0 else ch - '0';
            const bit: u8 = @as(u8, 0x80) >> @intCast(x);
            if (v & 1 != 0) lo |= bit;
            if (v & 2 != 0) hi |= bit;
        }
        out[y] = @as(u16, hi) << 8 | lo;
    }
    return out;
}

// The goal items' own graphic, from z3randomizer's customitems.4bpp (MIT):
// its Triforce piece and power star, each the 4bpp tiles the item receipt
// draws, the top row's two then the bottom row's.
const kPieceTiles = [0x80]u8{
    0x00, 0x00, 0x01, 0x00, 0x02, 0x01, 0x02, 0x01, 0x04, 0x03, 0x04, 0x03, 0x08, 0x07, 0x08, 0x07,
    0x00, 0x00, 0x01, 0x01, 0x03, 0x03, 0x03, 0x03, 0x07, 0x07, 0x07, 0x07, 0x0f, 0x0f, 0x0f, 0x0f,
    0x00, 0x00, 0x00, 0x00, 0x80, 0x00, 0x80, 0x00, 0x40, 0x80, 0x40, 0x80, 0x20, 0xc0, 0x20, 0xc0,
    0x00, 0x00, 0x00, 0x00, 0x80, 0x80, 0x80, 0x80, 0xc0, 0xc0, 0xc0, 0xc0, 0xe0, 0xe0, 0xe0, 0xe0,
    0x10, 0x0f, 0x10, 0x0f, 0x20, 0x1f, 0x20, 0x1f, 0x40, 0x3f, 0x40, 0x3f, 0x80, 0x7f, 0xff, 0x00,
    0x1f, 0x1f, 0x1f, 0x1f, 0x3f, 0x3f, 0x3f, 0x3f, 0x7f, 0x7f, 0x7f, 0x7f, 0xff, 0xff, 0xff, 0xff,
    0x10, 0xe0, 0x10, 0xe0, 0x08, 0xf0, 0x08, 0xf0, 0x04, 0xf8, 0x04, 0xf8, 0x02, 0xfc, 0xfe, 0x00,
    0xf0, 0xf0, 0xf0, 0xf0, 0xf8, 0xf8, 0xf8, 0xf8, 0xfc, 0xfc, 0xfc, 0xfc, 0xfe, 0xfe, 0xfe, 0xfe,
};
const kStarTiles = [0x80]u8{
    0x00, 0x00, 0x01, 0x00, 0x03, 0x00, 0x07, 0x00, 0x06, 0x01, 0x1c, 0x03, 0xfa, 0x05, 0xf2, 0x0d,
    0x00, 0x00, 0x01, 0x01, 0x02, 0x03, 0x04, 0x07, 0x05, 0x07, 0x1b, 0x1f, 0xe5, 0xff, 0x8f, 0xff,
    0x00, 0x00, 0x00, 0x00, 0x80, 0x00, 0x40, 0x80, 0x40, 0x80, 0x30, 0xc0, 0x8e, 0x70, 0x86, 0x7c,
    0x00, 0x00, 0x00, 0x00, 0x80, 0x80, 0xc0, 0xc0, 0xc0, 0xc0, 0xf0, 0xf0, 0x7e, 0xfe, 0xfe, 0xfe,
    0x42, 0x3d, 0x20, 0x1f, 0x10, 0x0f, 0x10, 0x0f, 0x23, 0x1f, 0x2f, 0x1c, 0x7c, 0x38, 0x78, 0x00,
    0x7f, 0x7f, 0x3f, 0x3f, 0x1f, 0x1f, 0x1f, 0x1f, 0x3f, 0x3f, 0x3f, 0x3f, 0x7c, 0x7c, 0x78, 0x78,
    0x8c, 0x78, 0x38, 0xf0, 0x70, 0xe0, 0x30, 0xe0, 0x38, 0xf0, 0x98, 0x70, 0x7c, 0x38, 0x3c, 0x00,
    0xfc, 0xfc, 0xf8, 0xf8, 0xf0, 0xf0, 0xf0, 0xf0, 0xf8, 0xf8, 0xf8, 0xf8, 0x7c, 0x7c, 0x3c, 0x3c,
};

/// The tiles to show for receipt `j` in place of the game's graphic, for
/// the goal items, which the game has none for.
pub fn receiptTiles(j: u8) ?*const [0x80]u8 {
    return switch (j) {
        kTriforce, kTriforcePiece => &kPieceTiles,
        kPowerStar => &kStarTiles,
        else => null,
    };
}

/// The last of the seal cutscene's circling crystals to draw, counting down
/// to 0 (the game's 6): one fewer than the tower takes, the one that rose
/// from Link making up the rest (GetRequiredCrystalsForTower). -1 for none.
pub fn sealCrystalsTop() i32 {
    if (!game.active()) return 6;
    const need = towerCrystals(game.config());
    if (need >= 7) return 6;
    return @as(i32, need) - 2;
}

/// Which crystal sparkle `k` (0 to 0x17) comes off: 7 is the one that rose
/// from Link, the others those circling (GetRequiredCrystalsInX). The game
/// has k & 7, for its seven.
pub fn sealSparkleCrystal(k: u8) u8 {
    if (!game.active()) return k & 7;
    const need = towerCrystals(game.config());
    if (need >= 7) return k & 7;
    if (need == 0) return 0;
    const b = k % need;
    return if (b + 1 == need) 7 else b;
}

// ---------------------------------------------------------------------------
// The goal's texts.
// ---------------------------------------------------------------------------

/// The game's message numbers (one less than dialogue.txt's line): the
/// sign by Ganon's Tower and the pyramid (the game's "If you have enough
/// time to read this sign..." on both), and Ganon's two lines, as he lands
/// and as he falls into the dark.
pub const kMsgSign = 167;
pub const kMsgGanonIntro = 0x16f;
pub const kMsgGanonDark = 0x170;
/// Murahdahla's, z3randomizer's message 0x196 (VT's 'murahdahla'), past
/// the end of the game's own.
pub const kMsgMurahdahla = 0x196;

/// What Murahdahla says (VT's 'murahdahla' for Triforce Hunt), with the
/// pieces it takes.
pub fn murahdahlaLine(cfg: Config, buf: []u8) []const u8 {
    return std.fmt.bufPrint(buf, "Hello [Name].  I am Murahdahla, brother of Sahasrahla and Aginah.  Behold the power of invisibility.\n[...] [...] [...]\nWait!  You can see me?  I knew I should have hidden in a hollow tree.  If you bring {d} Triforce pieces, I can reassemble it.", .{goalRequired(cfg)}) catch unreachable;
}

/// Which sign is being read, with Link outdoors in `area`.
fn signIn(area: u16) ?enum { tower, pyramid } {
    return switch (area) {
        kGanonsTowerArea => .tower,
        kPyramidArea => .pyramid,
        else => null,
    };
}

/// The sign by Ganon's Tower (VT's sign_ganons_tower).
pub fn towerSign(cfg: Config, buf: []u8) []const u8 {
    const n = towerCrystals(cfg);
    if (n == 7) return "You need all 7 crystals to enter.";
    return std.fmt.bufPrint(buf, "You need {d} crystal{s} to enter.", .{ n, plural(n) }) catch unreachable;
}

/// The sign by the pyramid (VT's sign_ganon).
pub fn ganonSign(cfg: Config, buf: []u8) []const u8 {
    const n = @min(cfg.crystals_ganon, 7);
    return switch (cfg.goal) {
        .ganon => std.fmt.bufPrint(buf, "To beat Ganon you must collect {d} Crystal{s} and defeat his minion at the top of his tower.", .{ n, plural(n) }) catch unreachable,
        .fast_ganon => std.fmt.bufPrint(buf, "You need {d} Crystal{s} to beat Ganon.", .{ n, plural(n) }) catch unreachable,
        .ganonhunt => std.fmt.bufPrint(buf, "To beat Ganon you must collect {d} Triforce Pieces.", .{goalRequired(cfg)}) catch unreachable,
        .pedestal => "You need to get to the pedestal[...] Dingus!",
        .triforce_hunt => "Go find the Triforce pieces[...] Dingus!",
        .dungeons => "You need to defeat all of Ganon's bosses.",
        .completionist => "You need to collect EVERY item and defeat EVERY boss.",
    };
}

fn plural(n: u8) []const u8 {
    return if (n == 1) "" else "s";
}

/// Ganon's line as he lands, while he can't be beaten (VT's
/// ganon_fall_in_alt for the goal).
pub fn ganonIntro(cfg: Config) []const u8 {
    return switch (cfg.goal) {
        .pedestal => "You cannot kill me.  You should go for your real goal.  It's on the pedestal.\nYou dingus!",
        .triforce_hunt => "So you thought you could come here and beat me?  I have hidden the Triforce pieces well.  Without them, you can't win!",
        else => "You think you are ready to face me?\nI will not die unless you complete your goals.  Dingus!",
    };
}

/// Ganon's line as he falls into the dark, while he can't be beaten (VT's
/// ganon_phase_3_alt).
pub const kGanonDarkLine = "Got wax in your ears?  I cannot die!";

var g_prose: [320]u8 = undefined;
var g_out: [768]u8 = undefined;

/// The prose message `msg` says for the goal now, or null for the game's.
fn prose(msg: u16) ?[]const u8 {
    const cfg = game.config();
    switch (msg) {
        kMsgSign => {
            if (g_ram[0x1b] != 0) return null; // player_is_indoors
            const area = std.mem.readInt(u16, g_ram[0x8a..0x8c], .little);
            return switch (signIn(area) orelse return null) {
                .tower => towerSign(cfg, &g_prose),
                .pyramid => ganonSign(cfg, &g_prose),
            };
        },
        kMsgGanonIntro => return if (ganonVulnerable()) null else ganonIntro(cfg),
        kMsgGanonDark => return if (ganonVulnerable()) null else kGanonDarkLine,
        kMsgMurahdahla => return if (turnInIn(cfg)) murahdahlaLine(cfg, &g_prose) else null,
        else => return null,
    }
}

/// While randomized, message `msg` as the goal has it, encoded as the US
/// dialogue asset holds a message and laid out with the font's `widths`;
/// null for the game's own. The caller asks only when the game's text is
/// the US one.
pub fn text(msg: u16, widths: []const u8) ?[]const u8 {
    if (!game.active()) return null;
    const p = prose(msg) orelse return null;
    return texts.layout(p, "", null, widths, &g_out);
}

const testing = std.testing;

fn blockWith(pokes: []const [2]u16) [0x500]u8 {
    var block: [0x500]u8 = @splat(0);
    for (pokes) |p| block[p[0]] = @intCast(p[1]);
    return block;
}

test "the tower opens with the seed's crystals, and with none asked it's open from the start" {
    const four = blockWith(&.{.{ kCrystals, 0x2d }}); // four crystals
    try testing.expect(towerOpensIn(&four, .{ .crystals_tower = 4 }));
    try testing.expect(!towerOpensIn(&four, .{ .crystals_tower = 5 }));
    try testing.expect(!towerOpensIn(&four, .{}));
    const none: [0x500]u8 = @splat(0);
    try testing.expect(towerOpensIn(&none, .{ .crystals_tower = 0 }));

    var block: [0x500]u8 = @splat(0);
    applyNewFile(&block, .{ .crystals_tower = 0 });
    try testing.expectEqual(@as(u8, 0x20), block[0x280 + 0x43]);
    try testing.expectEqual(@as(u8, 0), block[0x280 + 0x5b]);
    block = @splat(0);
    applyNewFile(&block, .{});
    for (block) |b| try testing.expectEqual(@as(u8, 0), b);
}

test "Fast Ganon and Ganonhunt start with the pyramid open" {
    for ([_]Config.Goal{ .fast_ganon, .ganonhunt }) |g| {
        var block: [0x500]u8 = @splat(0);
        applyNewFile(&block, .{ .goal = g });
        try testing.expectEqual(@as(u8, 0x20), block[0x280 + 0x5b]);
    }
    var block: [0x500]u8 = @splat(0);
    applyNewFile(&block, .{ .goal = .dungeons });
    try testing.expectEqual(@as(u8, 0), block[0x280 + 0x5b]);
}

test "Ganon wants what the goal says" {
    const all = blockWith(&.{ .{ kCrystals, 0x7f }, .{ kPendants, 7 }, .{ kProgressIndicator, 3 }, .{ 0x280 + 0x5b, 0x20 } });
    const three = blockWith(&.{.{ kCrystals, 0x07 }});
    // Crystals: the seed's number.
    try testing.expect(ganonVulnerableIn(&all, .{}));
    try testing.expect(!ganonVulnerableIn(&three, .{}));
    try testing.expect(ganonVulnerableIn(&three, .{ .crystals_ganon = 3 }));
    try testing.expect(ganonVulnerableIn(&three, .{ .goal = .fast_ganon, .crystals_ganon = 2 }));
    // The pedestal and the hunt: never.
    try testing.expect(!ganonVulnerableIn(&all, .{ .goal = .pedestal }));
    try testing.expect(!ganonVulnerableIn(&all, .{ .goal = .triforce_hunt }));
    // All dungeons: everything, Agahnim twice.
    try testing.expect(ganonVulnerableIn(&all, .{ .goal = .dungeons }));
    var no_aga2 = all;
    no_aga2[0x280 + 0x5b] = 0;
    try testing.expect(!ganonVulnerableIn(&no_aga2, .{ .goal = .dungeons }));
    var one_short = all;
    one_short[kPendants] = 3;
    try testing.expect(!ganonVulnerableIn(&one_short, .{ .goal = .dungeons }));
    // Ganonhunt: the pieces.
    var pieces = three;
    std.mem.writeInt(u16, pieces[kGoalCounter..][0..2], 19, .little);
    const hunt = Config{ .goal = .ganonhunt, .triforce_pieces_required = 20 };
    try testing.expect(!ganonVulnerableIn(&pieces, hunt));
    pieces[kGoalCounter] = 20;
    try testing.expect(ganonVulnerableIn(&pieces, hunt));
    // Completionist: every item too.
    var done = all;
    std.mem.writeInt(u16, done[kItemsFound..][0..2], 215, .little);
    try testing.expect(!ganonVulnerableIn(&done, .{ .goal = .completionist }));
    done[kItemsFound] = 216;
    try testing.expect(ganonVulnerableIn(&done, .{ .goal = .completionist }));
}

test "the pieces count up, and the hunt's won by turning them in to Murahdahla" {
    var block: [0x500]u8 = @splat(0);
    const hunt = Config{ .goal = .triforce_hunt, .triforce_pieces_required = 3 };
    try testing.expect(!receive(kTriforcePiece, &block, hunt));
    try testing.expect(!receive(kPowerStar, &block, hunt));
    try testing.expectEqual(@as(u16, 2), goalCount(&block));
    try testing.expect(!turnInReadyIn(&block, hunt));
    // The last one needed doesn't win on its own; Murahdahla takes them.
    try testing.expect(!receive(kTriforcePiece, &block, hunt));
    try testing.expect(turnInReadyIn(&block, hunt));
    try testing.expect(!receive(kTriforcePiece, &block, hunt));
    try testing.expectEqual(@as(u16, 4), goalCount(&block));
    try testing.expect(turnInReadyIn(&block, hunt));
    // He's in the courtyard once Zelda's out, and only for the hunt.
    try testing.expect(!murahdahlaIn(&block, hunt));
    block[kProgressIndicator] = 2;
    try testing.expect(murahdahlaIn(&block, hunt));
    for ([_]Config.Goal{ .ganon, .fast_ganon, .dungeons, .pedestal, .ganonhunt, .completionist }) |g| {
        const cfg = Config{ .goal = g, .triforce_pieces_required = 3 };
        try testing.expect(!murahdahlaIn(&block, cfg));
        try testing.expect(!turnInReadyIn(&block, cfg));
    }
    // Ganonhunt counts them, for Ganon; neither wins on its own.
    block = @splat(0);
    const ganonhunt = Config{ .goal = .ganonhunt, .triforce_pieces_required = 1 };
    try testing.expect(!receive(kTriforcePiece, &block, ganonhunt));
    try testing.expectEqual(@as(u16, 1), goalCount(&block));
    // A goal without them doesn't count them; the Triforce always wins.
    block = @splat(0);
    try testing.expect(!receive(kTriforcePiece, &block, .{}));
    try testing.expectEqual(@as(u16, 0), goalCount(&block));
    try testing.expect(receive(kTriforce, &block, .{ .goal = .pedestal }));
    try testing.expect(!receive(0x34, &block, .{ .goal = .pedestal }));
}

test "the HUD counter: icon, found, slash, required" {
    const t = counterTiles(.{ .have = 7, .need = 20 }, 0x2490, 0x28ab, 0x24ac, 0x207f);
    try testing.expectEqualSlices(u16, &.{ 0x28ab, 0x2497, 0x24ac, 0x2492, 0x2490, 0x207f, 0x207f, 0x207f }, &t);
    const big = counterTiles(.{ .have = 123, .need = 456 }, 0x2490, 1, 2, 0);
    try testing.expectEqualSlices(u16, &.{ 1, 0x2491, 0x2492, 0x2493, 2, 0x2494, 0x2495, 0x2496 }, &big);
    // A Triforce's top: one pixel pair in the middle, color 3.
    try testing.expectEqual(@as(u16, 0x1818), kHudIcon[0]);
}

test "the seal's cutscene draws the crystals the tower took" {
    // Not randomized: the game's seven.
    try testing.expectEqual(@as(i32, 6), sealCrystalsTop());
    try testing.expectEqual(@as(u8, 5), sealSparkleCrystal(13));
    // Three: two circling and the one that rose, which every third sparkle
    // comes off.
    try testing.expect(game.start(3, .{ .crystals_tower = 3 }));
    defer game.stop();
    try testing.expectEqual(@as(i32, 1), sealCrystalsTop());
    try testing.expectEqual(@as(u8, 0), sealSparkleCrystal(0));
    try testing.expectEqual(@as(u8, 1), sealSparkleCrystal(4));
    try testing.expectEqual(@as(u8, 7), sealSparkleCrystal(5));
    // One: only the one that rose.
    try testing.expect(game.start(3, .{ .crystals_tower = 1 }));
    try testing.expectEqual(@as(i32, -1), sealCrystalsTop());
    try testing.expectEqual(@as(u8, 7), sealSparkleCrystal(9));
}

test "the signs and Ganon say what the goal wants, and fit the text box" {
    // The US font's widths, as texts.zig's tests have them.
    const widths = [99]u8{
        6, 6, 6, 6, 6, 6, 6, 6, 3, 6, 6, 6, 7, 6, 6, 6, 6, 6, 6, 7, 6, 7, 7, 7, 7,
        6, 6, 6, 6, 6, 6, 6, 6, 6, 3, 5, 6, 3, 7, 6, 6, 6, 6, 5, 6, 6, 6, 7, 7, 7,
        7, 6, 6, 4, 6, 6, 6, 6, 6, 6, 6, 6, 3, 7, 6, 4, 4, 6, 8, 6, 6, 6, 6, 6, 8,
        8, 8, 7, 7, 7, 7, 4, 8, 8, 8, 8, 8, 8, 8, 4, 8, 8, 8, 8, 8, 8, 8, 8, 4,
    };
    var buf: [160]u8 = undefined;
    try testing.expectEqualStrings("You need all 7 crystals to enter.", towerSign(.{}, &buf));
    try testing.expectEqualStrings("You need 1 crystal to enter.", towerSign(.{ .crystals_tower = 1 }, &buf));
    try testing.expectEqualStrings("You need 0 crystals to enter.", towerSign(.{ .crystals_tower = 0 }, &buf));
    for (std.enums.values(Config.Goal)) |g| {
        for ([_]u8{ 1, 7 }) |n| {
            const cfg = Config{ .goal = g, .crystals_ganon = n, .crystals_tower = n };
            var out: [768]u8 = undefined;
            try testing.expect(texts.layout(ganonSign(cfg, &buf), "", null, &widths, &out) != null);
            try testing.expect(texts.layout(towerSign(cfg, &buf), "", null, &widths, &out) != null);
            try testing.expect(texts.layout(ganonIntro(cfg), "", null, &widths, &out) != null);
        }
    }
    var out: [768]u8 = undefined;
    try testing.expect(texts.layout(kGanonDarkLine, "", null, &widths, &out) != null);
    var long: [320]u8 = undefined;
    for ([_]u8{ 1, 20, 255 }) |n| {
        const line = murahdahlaLine(.{ .goal = .triforce_hunt, .triforce_pieces_required = n }, &long);
        try testing.expect(std.mem.indexOf(u8, line, "bring") != null);
        try testing.expect(texts.layout(line, "", null, &widths, &out) != null);
    }
}
