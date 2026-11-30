//! alttpr.com's Enemizer settings in the running game: Enemy Shuffle, Pot
//! Shuffle, Enemy Damage and Enemy Health, as Enemizer (github.com/
//! cassidoxa/Enimizer, 6.1.0.180) leaves the ROM for them. The tables come
//! from rando/enemizer.zig and rando/enemy_shuffle.zig, made again from the
//! seed whenever a file's loaded; the game's own code asks here where it
//! reads the tables Enemizer writes:
//!
//! - SpritePrep_LoadProperties takes a sprite's health and damage class
//!   from here, and Link's damage per class and mail too.
//! - The rooms' and areas' sprite lists, their headers' sprite sets, the
//!   overworld's sprite set tables and the sprite sets themselves
//!   (kSpriteTilesets) are the shuffle's.
//! - The base patch's runtime parts that go with enemy shuffle: the enemy
//!   under a bush is the area's (bushes.asm), with Random more bushes hide
//!   one (RandomizeHiddenEnemyChancePool); sprite 0xB8, unused in the game,
//!   is a Mimic (mimic_fixes.asm); a killable Thief takes damage as a green
//!   Eyegore does (SetKillableThief); the Mimic Cave's barrier goes; a
//!   walled-in Kodongo gives up (kodongo_fixes.asm); a Terrorpin picks its
//!   own way (terrorpin.asm); the cannon soldier (0x6B), which the game
//!   never places, has the ROM's code behind it; and with Random the
//!   tile rooms throw their tiles in one of Enemizer's patterns.
//! - A room's pots hold what Pot Shuffle put in them.
//! - What Enemizer does to every seed it runs on (boss shuffle included):
//!   Moldorm's eye count (BootlegMagic, moldorm.asm) and Trinexx's ice
//!   breath leaving the floor alone.
//!
//! All of it only while a randomized file with the setting on is played;
//! otherwise the game is as it comes.
const std = @import("std");
const game = @import("game.zig");
const world = @import("world.zig");
const enemizer = @import("enemizer.zig");
const shuffle = @import("enemy_shuffle.zig");
const tables = @import("enemy_tables.zig");
const boss_arenas = @import("boss_arenas.zig");
const vars = @import("../variables.zig");
const sprite_tables = @import("../sprite_tables.zig");
const gfx_tables = @import("../load_gfx_tables.zig");

extern var g_asset_ptrs: [165]?[*]const u8;
extern var g_asset_sizes: [165]u32;

const Config = world.Config;

// Asset numbers (assets.h).
const kRoomHeaders = 6;
const kRoomHeaderOffs = 7;
const kRoomLayouts = 3;
const kRoomLayoutOffs = 4;
const kDungeonSecrets = 50;
const kDungeonSprites = 58;
const kDungeonSpriteOffs = 59;
const kSpExitSprGfx = 153;
const kOverworldSpriteOffs = 159;
const kOverworldSprites = 160;
const kOverworldSpriteGfx = 161;

fn asset(n: usize) ?[*]const u8 {
    return g_asset_ptrs[n];
}

fn assetWord(n: usize, i: usize) u16 {
    const p = asset(n).?;
    return @as(u16, p[i * 2]) | @as(u16, p[i * 2 + 1]) << 8;
}

// ---------------------------------------------------------------------------
// Which settings are on
// ---------------------------------------------------------------------------

fn cfg() Config {
    return game.config();
}

/// Enemy Shuffle, either kind, in a randomized file.
pub fn shuffleOn() bool {
    return game.active() and cfg().enemy_shuffle != .none;
}

fn potsOn() bool {
    return game.active() and cfg().pot_shuffle;
}

// ---------------------------------------------------------------------------
// Health and damage
// ---------------------------------------------------------------------------

var g_stats: enemizer.Stats = .{};
var g_stats_key: ?Key = null;
var g_killable_thief = false;

const Key = struct {
    seed: u64,
    cfg: Config,
    bosses: [world.kVanillaBosses.len]world.Boss,

    fn now() Key {
        return .{ .seed = game.seed(), .cfg = cfg(), .bosses = game.world().bosses };
    }

    fn eql(a: Key, b: Key) bool {
        return a.seed == b.seed and std.meta.eql(a.cfg, b.cfg) and std.mem.eql(world.Boss, &a.bosses, &b.bosses);
    }
};

// ---------------------------------------------------------------------------
// What Enemizer does to every seed it runs on
// ---------------------------------------------------------------------------

/// Whether the file is one alttpr.com would have run Enemizer on.
fn enemized() bool {
    return game.active() and enemizer.enemized(cfg());
}

/// How many eyes Moldorm has, less one (1 in the game; BootlegMagic).
pub fn moldormEyes() u8 {
    if (!enemized()) return 1;
    return enemizer.moldormEyes(game.seed());
}

/// Whether Trinexx's ice breath freezes the floor: Enemizer takes that out
/// ("Remove Trinexx Ice Floor").
pub fn trinexxIceFloor() bool {
    return !enemized();
}

fn statsOn() bool {
    if (!game.active()) return false;
    const c = cfg();
    return c.enemy_health != .default or c.enemy_damage != .default or c.enemy_shuffle != .none;
}

fn stats() ?*const enemizer.Stats {
    if (!statsOn()) return null;
    const k = Key.now();
    if (g_stats_key == null or !g_stats_key.?.eql(k)) {
        g_stats = enemizer.stats(k.seed, k.cfg);
        g_killable_thief = enemizer.killableThief(k.seed, k.cfg);
        g_stats_key = k;
    }
    return &g_stats;
}

/// A sprite type's starting health (kSpriteInit_Health).
pub fn health(stype: u8) u8 {
    const s = stats() orelse return sprite_tables.kSpriteInit_Health[stype];
    return s.health[stype];
}

/// A sprite type's damage class and flags (kSpriteInit_BumpDamage).
pub fn bumpDamage(stype: u8) u8 {
    const s = stats() orelse return sprite_tables.kSpriteInit_BumpDamage[stype];
    return s.bump_damage[stype];
}

/// What damage class `i` (times three, plus the mail) takes off Link
/// (kPlayerDamages).
pub fn playerDamage(i: usize) i8 {
    const s = stats() orelse return sprite_tables.kPlayerDamages[i];
    return s.player_damage[i];
}

/// The sprite whose row of the damage table `stype` is hit with
/// (notItemSprite_Mimic): a Mimic's and a killable Thief's are a green
/// Eyegore's, which a sword can hurt.
pub fn damageType(stype: u8) u8 {
    if (stype == 0xB8 and shuffleOn()) return 0x83;
    if (stype == enemizer.kThief and stats() != null and g_killable_thief) return 0x83;
    return stype;
}

// ---------------------------------------------------------------------------
// The Mimic
// ---------------------------------------------------------------------------

/// Whether sprite 0xB8 is the Mimic (EnableMimicOverride).
pub fn mimicOn() bool {
    return shuffleOn();
}

/// SpritePrep_EyegoreNew for a Mimic: a green Eyegore's properties, as a
/// Mimic (one that moves the way Link does), and still sprite 0xB8.
pub fn prepMimic(k: usize, loadProperties: *const fn (c_int) callconv(.c) void) void {
    vars.sprite_type[k] = 0x83;
    loadProperties(@intCast(k));
    vars.sprite_type[k] = 0xB8;
    vars.sprite_defl_bits[k] = (vars.sprite_defl_bits[k] & 0xFB) | 0x80;
    vars.sprite_B[k] +%= 1;
}

/// resetSprite_Mimic: a Mimic the sword hits is a green Eyegore (one
/// moving as a Mimic) from then on.
pub fn swordHit(k: usize) void {
    if (vars.sprite_type[k] == 0xB8 and mimicOn()) vars.sprite_type[k] = 0x83;
}

/// Whether FixTerrorpin (terrorpin.asm, hooked at 1EB2B1) takes its fixed
/// path: its flag, EnableTerrorpinAiFix, is set with enemy shuffle. On a
/// seed Enemizer runs on without it the hook still runs, but its other path
/// zeroes A, so the Terrorpin faces Link as the game's does.
pub fn terrorpinAiFix() bool {
    return shuffleOn();
}

/// newKodongoCollision (kodongo_fixes.asm): a Kodongo that's bumped a wall
/// 32 times turning round is gone, so one walled in can't hold the game in
/// its loop. True when it's gone.
pub fn kodongoGivesUp(k: usize) bool {
    if (!shuffleOn()) return false;
    vars.sprite_B[k] +%= 1;
    if (vars.sprite_B[k] < 0x20) return false;
    vars.sprite_state[k] = 0;
    return true;
}

// ---------------------------------------------------------------------------
// The shuffle's tables
// ---------------------------------------------------------------------------

var g_plan: shuffle.Plan = .{};
var g_plan_key: ?Key = null;
var g_plan_ok = false;
var g_in_rooms: [shuffle.kRoomCount][96]u8 = undefined;
var g_in_lens: [shuffle.kRoomCount]usize = undefined;

/// A Boss's own sprite (BossRandomizer's Boss classes' BossSpriteId).
fn bossSprite(b: world.Boss) ?u16 {
    return switch (b) {
        .armos_knights => 0x53,
        .lanmolas => 0x54,
        .moldorm => 0x09,
        .helmasaur_king => 0x92,
        .arrghus => 0x8C,
        .mothula => 0x88,
        .blind => 0xCE,
        .kholdstare => 0xA2,
        .vitreous => 0xBD,
        .trinexx => 0xCB,
        .agahnim, .agahnim2 => null,
    };
}

/// The game's data as the shuffle starts from it: the rooms' lists and sets
/// as boss shuffle leaves them, as Enemizer's enemy randomizer finds the ROM
/// after its boss randomizer.
fn buildInput(in: *shuffle.Input, bosses: *[13]shuffle.BossGroup) bool {
    inline for (.{ kRoomHeaders, kRoomHeaderOffs, kDungeonSprites, kDungeonSpriteOffs, kSpExitSprGfx, kOverworldSpriteOffs, kOverworldSprites, kOverworldSpriteGfx }) |n| {
        if (asset(n) == null) return false;
    }
    if (g_asset_sizes[kOverworldSpriteOffs] < shuffle.kOverworldOffsCount * 2) return false;
    if (g_asset_sizes[kOverworldSpriteGfx] < 256) return false;
    in.groups = gfx_tables.kSpriteTilesets;
    for (0..shuffle.kRoomCount) |room| {
        const r: u16 = @intCast(room);
        in.room_gfx[room] = boss_arenas.header(r, asset(kRoomHeaders).? + assetWord(kRoomHeaderOffs, room))[3];
        const list = boss_arenas.spriteList(r, asset(kDungeonSprites).? + assetWord(kDungeonSpriteOffs, room));
        var n: usize = 1;
        while (list[n] != 0xff) n += 3;
        n += 1;
        if (n > g_in_rooms[room].len) return false;
        @memcpy(g_in_rooms[room][0..n], list[0..n]);
        g_in_lens[room] = n;
        in.room_sprites[room] = g_in_rooms[room][0..n];
    }
    in.ow_sprites = asset(kOverworldSprites).?[0..g_asset_sizes[kOverworldSprites]];
    in.ow_offs = @as([*]align(1) const u16, @ptrCast(asset(kOverworldSpriteOffs).?))[0..shuffle.kOverworldOffsCount];
    in.ow_gfx = asset(kOverworldSpriteGfx).?[0..256].*;
    in.special_gfx = asset(kSpExitSprGfx).?[0..2].*;
    in.boss_groups = &.{};
    if (cfg().boss_shuffle != .none) {
        var n: usize = 0;
        for (std.enums.values(world.BossSlot)) |slot| {
            const b = game.bossIn(slot);
            const id = bossSprite(b) orelse continue;
            bosses[n] = .{ .group = boss_arenas.bossGraphics(b), .sprite = id };
            n += 1;
        }
        in.boss_groups = bosses[0..n];
    }
    return true;
}

var g_input: shuffle.Input = undefined;
var g_boss_groups: [13]shuffle.BossGroup = undefined;

/// The file's shuffle, made again when the file (or its bosses) change;
/// null when enemy shuffle's off.
fn plan() ?*const shuffle.Plan {
    if (!shuffleOn()) return null;
    const k = Key.now();
    if (g_plan_key == null or !g_plan_key.?.eql(k)) {
        g_plan_key = k;
        g_plan_ok = buildInput(&g_input, &g_boss_groups) and shuffle.make(k.seed, &g_input, &g_plan);
        if (!g_plan_ok) std.log.warn("enemy shuffle: seed {d} didn't come out; enemies stay as they are", .{k.seed});
    }
    return if (g_plan_ok) &g_plan else null;
}

/// The four sheets of sprite set `idx` (kSpriteTilesets).
pub fn spriteTileset(idx: usize, own: [4]u8) [4]u8 {
    const p = plan() orelse return own;
    if (idx >= p.groups.len) return own;
    return p.groups[idx];
}

var g_header: [14]u8 = undefined;

/// Room `room`'s header from `raw`, the game's: boss shuffle's
/// (boss_arenas.header), with the shuffle's sprite set.
pub fn header(room: u16, raw: [*]const u8) [*]const u8 {
    const p = plan();
    const h = boss_arenas.header(room, raw);
    const pl = p orelse return h;
    if (room >= shuffle.kRoomCount) return h;
    @memcpy(&g_header, h[0..14]);
    g_header[3] = pl.room_gfx[room];
    return &g_header;
}

/// Room `room`'s sprite list from `raw`, the game's: boss shuffle's
/// (boss_arenas.spriteList), with the shuffle's enemies.
pub fn spriteList(room: u16, raw: [*]const u8) [*]const u8 {
    const p = plan();
    const pl = p orelse return boss_arenas.spriteList(room, raw);
    if (room >= shuffle.kRoomCount) return boss_arenas.spriteList(room, raw);
    return pl.room_data[pl.room_offs[room]..].ptr;
}

/// Overworld list `i` (an index into kOverworldSpriteOffs) from `own`.
pub fn overworldSprites(i: usize, own: [*]const u8) [*]const u8 {
    const p = plan() orelse return own;
    if (i >= shuffle.kOverworldOffsCount) return own;
    return p.ow_data[assetWord(kOverworldSpriteOffs, i)..].ptr;
}

/// kOverworldSpriteGfx, the shuffle's or `own`.
pub fn overworldSpriteGfx(own: [*]const u8) [*]const u8 {
    const p = plan() orelse return own;
    return &p.ow_gfx;
}

/// kSpExit_SprGfx[i]: the special areas' sprite sets.
pub fn specialSpriteGfx(i: usize, own: u8) u8 {
    const p = plan() orelse return own;
    return if (i < p.special_gfx.len) p.special_gfx[i] else own;
}

// ---------------------------------------------------------------------------
// Bushes
// ---------------------------------------------------------------------------

/// sprite_bush_spawn's item table, by secret: the game's, one up.
const kBushItems = [22]u8{
    0x00, 0xD9, 0x3E, 0x79, 0xD9, 0xDC, 0xD8, 0xDA, 0xE4, 0xE1, 0xDC,
    0xD8, 0xDF, 0xE0, 0x0B, 0x42, 0xD3, 0x41, 0xD4, 0xD9, 0xE3, 0xD8,
};

/// Whether secrets spawn the way enemy shuffle has them (the base patch's
/// BUSHES_FLAG, RandomizeHiddenEnemies).
pub fn bushesOn() bool {
    return plan() != null;
}

/// What secret `b` (dung_secrets_unk1) spawns while bushesOn()
/// (sprite_bush_spawn): a random one is nothing, a heart or a fairy, and
/// the soldiers and the rock crab are the area's bush enemy (the second
/// part's in the Light World once Agahnim's beaten). `rnd` is the game's
/// next random number, for a random one.
pub fn bushItem(b: u8, rnd: u8) u8 {
    const p = plan() orelse return 0;
    if (b == 4) return ([4]u8{ 0x00, 0xD8, 0xE3, 0xD8 })[rnd & 3];
    if (b == 0x0F or b == 0x10 or b == 0x11) {
        var area: usize = @as(u8, @truncate(vars.overworld_area_index.*));
        if (vars.sram_progress_indicator.* >= 3 and area < 0x40) area += 0x90;
        return if (area < p.bush.len) p.bush[area] else 0;
    }
    return if (b < kBushItems.len) kBushItems[b] else 0;
}

/// The overworld's random bush secrets (kSecretSubst_Tab2), more of them
/// enemies with Random (RandomizeHiddenEnemyChancePool).
pub fn secretSubst(j: usize, own: u8) u8 {
    if (!shuffleOn() or cfg().enemy_shuffle != .random) return own;
    const pool = [16]u8{ 0x01, 0x0F, 0x0F, 0x0F, 0x0F, 0x0F, 0x0F, 0x12, 0x0F, 0x01, 0x0F, 0x0F, 0x11, 0x0F, 0x0F, 0x03 };
    return pool[j & 15];
}

// ---------------------------------------------------------------------------
// Tile rooms
// ---------------------------------------------------------------------------

fn tilePattern() ?u8 {
    if (!shuffleOn()) return null;
    return enemizer.tilePattern(game.seed(), cfg());
}

/// How many tiles a tile room throws (22 in the game).
pub fn tileCount(own: u8) u8 {
    const p = tilePattern() orelse return own;
    return @intCast(tables.kTilePatterns[p].tiles.len);
}

/// The delay between tiles (0xE0 in the game).
pub fn tileSpeed(own: u8) u8 {
    const p = tilePattern() orelse return own;
    return tables.kTilePatterns[p].speed;
}

/// Where tile `i` starts, x and y: the pattern's, or `own`.
pub fn tileSpot(i: usize, own: [2]u8) [2]u8 {
    const p = tilePattern() orelse return own;
    if (i >= tables.kTilePatterns[p].tiles.len) return own;
    return enemizer.tileSpot(p, i);
}

// ---------------------------------------------------------------------------
// The Mimic Cave
// ---------------------------------------------------------------------------

const kMimicCave = 0x10C;
var g_mimic_cave: [512]u8 = undefined;

/// A room's object data's length: two header bytes, then three layers of
/// three-byte objects each ended by FF FF, an F0 FF before a layer's
/// two-byte doors.
fn layoutLen(p: [*]const u8, max: usize) ?usize {
    var i: usize = 2;
    for (0..3) |_| {
        var door = false;
        while (true) {
            if (i + 2 > max) return null;
            if (p[i] == 0xf0 and p[i + 1] == 0xff) {
                door = true;
                i += 2;
                continue;
            }
            if (p[i] == 0xff and p[i + 1] == 0xff) {
                i += 2;
                break;
            }
            i += if (door) 2 else 3;
        }
    }
    return i;
}

/// The Mimic Cave's objects with its barrier taken out, as Enemizer patches
/// them with enemy shuffle (its Mimics may not be Mimics any more), or null
/// for the game's.
pub fn roomLayout(room: u16, own: [*]const u8) ?[*]const u8 {
    if (room != kMimicCave or !shuffleOn()) return null;
    const n = layoutLen(own, g_mimic_cave.len) orelse return null;
    if (n <= 144 or own[122] != 0x57 or own[123] != 0x9E or own[138] != 0xB4 or own[144] != 0xCC) return null;
    @memcpy(g_mimic_cave[0..n], own[0..n]);
    g_mimic_cave[122] = 0x54;
    g_mimic_cave[123] = 0x9C;
    g_mimic_cave[138] = 0xB0;
    g_mimic_cave[144] = 0xD0;
    return &g_mimic_cave;
}

// ---------------------------------------------------------------------------
// Pots
// ---------------------------------------------------------------------------

var g_secrets: [0x1000]u8 = undefined;
var g_secrets_key: ?Key = null;
var g_secrets_ok = false;

fn pots() ?[*]const u8 {
    if (!potsOn()) return null;
    const k = Key.now();
    if (g_secrets_key == null or !g_secrets_key.?.eql(k)) {
        g_secrets_key = k;
        g_secrets_ok = false;
        const src = asset(kDungeonSecrets) orelse return null;
        const n = g_asset_sizes[kDungeonSecrets];
        if (n <= g_secrets.len) {
            @memcpy(g_secrets[0..n], src[0..n]);
            const lists = enemizer.shufflePots(k.seed, k.cfg);
            enemizer.applyPots(g_secrets[0..n], &lists);
            g_secrets_ok = true;
        }
    }
    return if (g_secrets_ok) &g_secrets else null;
}

/// kDungeonSecrets: the pots' and the rest's secrets, Pot Shuffle's or
/// `own`.
pub fn dungeonSecrets(own: [*]const u8) [*]const u8 {
    return pots() orelse own;
}

const testing = std.testing;

test "a room's object data is measured as the game reads it" {
    // Turtle Rock's arena (boss_arenas.zig's test).
    const room = [_]u8{
        0xe1, 0x00, 0xfc, 0x08, 0x00, 0x13, 0x80, 0x01, 0xff, 0xff,
        0x2e, 0x98, 0xff, 0xff, 0xff, 0xf0, 0xff, 0x61, 0x18, 0xff,
        0xff,
    };
    try testing.expectEqual(@as(?usize, room.len), layoutLen(&room, room.len));
    try testing.expectEqual(@as(?usize, null), layoutLen(&room, room.len - 1));
}

test "nothing changes in a file that isn't randomized" {
    game.stop();
    try testing.expectEqual(sprite_tables.kSpriteInit_Health[0x41], health(0x41));
    try testing.expectEqual(sprite_tables.kSpriteInit_BumpDamage[0x41], bumpDamage(0x41));
    try testing.expectEqual(@as(u8, 0xB8), damageType(0xB8));
    try testing.expect(!bushesOn());
    try testing.expectEqual(@as(u8, 22), tileCount(22));
    try testing.expectEqual(@as(u8, 3), secretSubst(15, 3));
    try testing.expectEqual(@as(u8, 1), moldormEyes());
    try testing.expect(trinexxIceFloor());
    try testing.expect(!mimicOn());
}
