//! Retro mode in the running game: Open mode's world (its new file is Open
//! mode's, as VT's Rom.setGameState has it), plus z3randomizer's (MIT)
//! retro.asm and shopkeeper.asm:
//!
//!   - The rupee bow (VT's rom.rupeeBow, z3randomizer's ArrowMode). Arrows
//!     cost rupees: 10 a shot, 50 with the silvers (ArrowModeWoodArrowCost
//!     and ArrowModeSilverArrowCost), and the bow only shoots once Link has
//!     the quiver, which is what the arrow count means now: any arrow at
//!     all, bought (shops.zig's ShopArrow) or found. Shooting never uses it
//!     up, the HUD leaves its digits blank (z3randomizer draws its goal
//!     counter there), and thieves and Pikits find no arrows to take
//!     (setRupeeArrow's patches to both). In the archery game (room 0x111)
//!     its own arrows are free and nothing else flies, as DecrementArrows
//!     and ArrowGame have it. player.zig's LinkItem_Bow asks payForArrow,
//!     hud.zig asks rupeeBow, sprite_main.zig's thief and Pikit too.
//!   - The game's own arrows are rupees (setRupeeArrow): a secret's arrow
//!     refill, the bottle merchant's arrows for a fish and the Chest Game's
//!     arrows (arrowDrop, which sprite.zig's Sprite_SpawnSecret,
//!     sprite_main.zig's BottleMerchant_BuyFish and dungeon.zig's
//!     OpenMiniGameChest ask).
//!   - Generic keys are dungeon-items' (VT's rom.genericKeys); the shops
//!     sell them (shops.zig).
//!   - The take-any caves and Retro's shops: shops.zig says what's where,
//!     overworld.zig's door lookup asks doorEntrance, which also remembers
//!     the door for the shop room (previousDoor), and
//!     rando/shop_sprite.zig puts the stock on the counter.
const std = @import("std");
const game = @import("game.zig");
const shops = @import("shops.zig");
const world_mod = @import("world.zig");

/// The game's ram, as variables.zig declares it. Only the functions that run
/// in the game reach it, so the randomizer's own tests build without it.
extern var g_ram: [131072]u8;

const kRupeesGoal = 0xf360;
const kBow = 0xf340;
const kArrows = 0xf377;

pub const kWoodArrowCost = 10;
pub const kSilverArrowCost = 50;

/// Whether the bow shoots rupees in the file being played.
pub fn rupeeBow() bool {
    return game.active() and game.config().rupeeBow();
}

/// Whether the capacity upgrade fairy's pond (VT's "Capacity Upgrade"
/// shop) sells `what` in the file being played: not under the hard and
/// expert pools (shops.HardMode clears it), and under the rupee bow only
/// bombs (setShops leaves it BombUpgrade5 alone). What it doesn't sell, it
/// gives the rupees back for, as for an upgrade there's no more of.
pub fn pondSells(what: enum { bombs, arrows }) bool {
    if (!game.active()) return true;
    return pondSellsFor(game.config(), what == .arrows);
}

fn pondSellsFor(cfg: world_mod.Config, arrows: bool) bool {
    if (cfg.hardModeShops()) return false;
    return !(arrows and cfg.rupeeBow());
}

/// The game's own drops of arrows, which under the rupee bow are rupees, as
/// VT's setRupeeArrow patches them: a secret's arrow refill (pots, bushes
/// and the like: sprite 0xE1, the ninth of the secret items at 0x301FC) a
/// blue rupee, the bottle merchant's ten arrows for a fish (the fourth of
/// his rewards at 0x30052, sprite 0xE2) a red rupee, and the Chest Game's
/// arrow and ten arrows (its prizes 4 and 5 at 0xEDA5) five and fifty
/// rupees. Each takes the table's index and its own entry.
pub const ArrowDrop = enum { secret, fish, chest_game };

pub fn arrowDrop(what: ArrowDrop, i: usize, own: u8) u8 {
    return if (rupeeBow()) arrowDropFor(what, i, own) else own;
}

fn arrowDropFor(what: ArrowDrop, i: usize, own: u8) u8 {
    return switch (what) {
        .secret => if (i == 8) 0xda else own,
        .fish => if (i == 3) 0xdb else own,
        .chest_game => switch (i) {
            4 => 0x35,
            5 => 0x41,
            else => own,
        },
    };
}

/// What a shot costs with bow `bow` (link_item_bow: 1 and 2 the bow, 3 and 4
/// the silver bow).
pub fn arrowCost(bow: u8) u16 {
    return if ((bow -% 1) & 2 != 0) kSilverArrowCost else kWoodArrowCost;
}

/// An arrow's about to fly under the rupee bow: whether it may, and if so
/// it's paid for. `archery` in the archery game's room, `game_on` while its
/// game has arrows to shoot, `free` when this one is one of them.
pub fn payForArrow(archery: bool, game_on: bool, free: bool) bool {
    return pay(g_ram[0xf000..0xf500], archery, game_on, free);
}

fn pay(block: []u8, archery: bool, game_on: bool, free: bool) bool {
    if (archery) {
        if (!game_on) return false;
        if (free) return true;
    } else if (block[kArrows - 0xf000] == 0) {
        return false;
    }
    const at = kRupeesGoal - 0xf000;
    const rupees = std.mem.readInt(u16, block[at..][0..2], .little);
    const cost = arrowCost(block[kBow - 0xf000]);
    if (rupees < cost) return false;
    std.mem.writeInt(u16, block[at..][0..2], rupees - cost, .little);
    return true;
}

/// The overworld door Link last went in through, its index plus one
/// (z3randomizer's PreviousOverworldDoor), or 0 before any.
var g_door: u8 = 0;

pub fn previousDoor() u8 {
    return g_door;
}

/// Overworld door `index` is being gone in through, to entrance `entrance`:
/// where it leads instead, for a take-any cave.
pub fn doorEntrance(index: u8, entrance: u8) u8 {
    g_door = index +% 1;
    if (!game.active()) return entrance;
    // With entrance shuffle, a door's known by the room it leads to: as the
    // door that led there unshuffled (rando/er/engine.zig).
    g_door = @import("er/engine.zig").vanillaDoorFor(g_door);
    return shops.doorEntrance(game.config(), plan(), g_door, entrance);
}

var g_plan: shops.Plan = .{};
var g_plan_seed: ?u64 = null;
var g_plan_cfg: world_mod.Config = .{};

/// The file's take-anys, made again from the seed when it changes.
pub fn plan() *const shops.Plan {
    const s = game.seed();
    const cfg = game.config();
    if (g_plan_seed != s or !std.meta.eql(g_plan_cfg, cfg)) {
        g_plan = shops.plan(s, cfg);
        g_plan_seed = s;
        g_plan_cfg = cfg;
    }
    return &g_plan;
}

/// The custom shop in room `room`, entered by door `door`, while Retro's
/// being played; null for the game's own.
pub fn shopHere(room: u16, door: u8) ?shops.Here {
    if (!game.active()) return null;
    return shops.here(game.world(), plan(), room, door);
}

const testing = std.testing;

test "the rupee bow: ten rupees a shot, fifty with silvers, and only with a quiver" {
    var block: [0x500]u8 = @splat(0);
    const at = kRupeesGoal - 0xf000;
    std.mem.writeInt(u16, block[at..][0..2], 65, .little);
    block[kBow - 0xf000] = 2;
    // No quiver yet.
    try testing.expect(!pay(&block, false, false, false));
    block[kArrows - 0xf000] = 1;
    try testing.expect(pay(&block, false, false, false));
    try testing.expectEqual(@as(u16, 55), std.mem.readInt(u16, block[at..][0..2], .little));
    try testing.expectEqual(@as(u8, 1), block[kArrows - 0xf000]);
    block[kBow - 0xf000] = 4;
    try testing.expect(pay(&block, false, false, false));
    try testing.expectEqual(@as(u16, 5), std.mem.readInt(u16, block[at..][0..2], .little));
    try testing.expect(!pay(&block, false, false, false));
    // The archery game's own arrows are free; nothing else flies there.
    block[kArrows - 0xf000] = 0;
    try testing.expect(pay(&block, true, true, true));
    try testing.expect(!pay(&block, true, false, true));
    try testing.expectEqual(@as(u16, 5), std.mem.readInt(u16, block[at..][0..2], .little));
}

test "the game's arrow drops are rupees under the rupee bow, as setRupeeArrow has them" {
    const secrets = @import("../sprite_tables.zig").kSpawnSecretItems;
    const fish = @import("../sprite_main_tables.zig").kBottleVendor_FishRewardType;
    const chest = @import("../dungeon_tables.zig").kDungeon_MinigameChestPrizes1;
    // The entries swapped are the arrows, and only they are.
    try testing.expectEqual(@as(u8, 0xe1), secrets[8]);
    try testing.expectEqual(@as(u8, 0xe2), fish[3]);
    try testing.expectEqual(@as(u8, 0x43), chest[4]);
    try testing.expectEqual(@as(u8, 0x44), chest[5]);
    try testing.expectEqual(@as(u8, 0xda), arrowDropFor(.secret, 8, secrets[8]));
    try testing.expectEqual(@as(u8, 0xdb), arrowDropFor(.fish, 3, fish[3]));
    try testing.expectEqual(@as(u8, 0x35), arrowDropFor(.chest_game, 4, chest[4]));
    try testing.expectEqual(@as(u8, 0x41), arrowDropFor(.chest_game, 5, chest[5]));
    for (secrets, 0..) |s, i| if (i != 8) try testing.expectEqual(s, arrowDropFor(.secret, i, s));
    for (fish, 0..) |s, i| if (i != 3) try testing.expectEqual(s, arrowDropFor(.fish, i, s));
    for (chest, 0..) |s, i| if (i != 4 and i != 5) try testing.expectEqual(s, arrowDropFor(.chest_game, i, s));
}

test "the capacity pond: everything normally, bombs under the rupee bow, nothing under the hard pools" {
    try testing.expect(pondSellsFor(.{}, true) and pondSellsFor(.{}, false));
    try testing.expect(pondSellsFor(.{ .mode = .retro }, false));
    try testing.expect(!pondSellsFor(.{ .mode = .retro }, true));
    try testing.expect(!pondSellsFor(.{ .item_pool = .hard }, false));
    try testing.expect(!pondSellsFor(.{ .item_pool = .expert }, true));
}
