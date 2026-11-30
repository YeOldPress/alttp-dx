//! The randomizer's items, as the VT randomizer (github.com/sporchia/
//! alttp_vt_randomizer, MIT) names and counts them, and what the logic asks
//! of a set of them: VT's app/Item.php and app/Support/ItemCollection.php.
//!
//! An item's `byte` is the game's own item receipt number, where it has
//! one: what a chest or an NPC hands over. VT's dungeon items (KeyD1 and so
//! on) say which dungeon they belong to; receipt.zig works out what the
//! game hands over for each.
const std = @import("std");

pub const Item = enum(u8) {
    nothing,
    // Swords. The uncle's is a progressive sword the logic counts apart.
    l1_sword,
    l1_sword_and_shield,
    l2_sword,
    master_sword,
    l3_sword,
    l4_sword,
    progressive_sword,
    uncle_sword,
    // Shields and mail.
    blue_shield,
    red_shield,
    mirror_shield,
    progressive_shield,
    blue_mail,
    red_mail,
    progressive_armor,
    // Equipment.
    fire_rod,
    ice_rod,
    hammer,
    hookshot,
    bow,
    bow_and_arrows,
    bow_and_silver_arrows,
    progressive_bow,
    silver_arrow_upgrade,
    boomerang,
    red_boomerang,
    powder,
    mushroom,
    bombos,
    ether,
    quake,
    lamp,
    shovel,
    ocarina_inactive,
    ocarina_active,
    cane_of_somaria,
    cane_of_byrna,
    cape,
    magic_mirror,
    power_glove,
    titans_mitt,
    progressive_glove,
    book_of_mudora,
    flippers,
    moon_pearl,
    bug_catching_net,
    pegasus_boots,
    half_magic,
    quarter_magic,
    // Bottles.
    bottle,
    bottle_with_red_potion,
    bottle_with_green_potion,
    bottle_with_blue_potion,
    bottle_with_bee,
    bottle_with_gold_bee,
    bottle_with_fairy,
    // Health.
    piece_of_heart,
    boss_heart_container,
    heart_container,
    // Junk.
    bomb,
    three_bombs,
    ten_bombs,
    arrow,
    ten_arrows,
    one_rupee,
    five_rupees,
    twenty_rupees,
    twenty_rupees2,
    fifty_rupees,
    one_hundred_rupees,
    three_hundred_rupees,
    heart,
    small_magic,
    bomb_upgrade5,
    bomb_upgrade10,
    arrow_upgrade5,
    arrow_upgrade10,
    // Prizes.
    pendant_of_courage,
    pendant_of_power,
    pendant_of_wisdom,
    crystal1,
    crystal2,
    crystal3,
    crystal4,
    crystal5,
    crystal6,
    crystal7,
    triforce,
    // Dungeon items. H2 is Hyrule Castle and the escape, A1 Agahnim's
    // tower, P1 to P3 the pendant dungeons, D1 to D7 the crystal ones in
    // VT's numbering, A2 Ganon's Tower.
    key_h2,
    key_p2,
    key_p3,
    key_a1,
    key_d1,
    key_d2,
    key_d3,
    key_d4,
    key_d5,
    key_d6,
    key_d7,
    key_a2,
    big_key_p1,
    big_key_p2,
    big_key_p3,
    big_key_d1,
    big_key_d2,
    big_key_d3,
    big_key_d4,
    big_key_d5,
    big_key_d6,
    big_key_d7,
    big_key_a2,
    map_h2,
    map_p1,
    map_p2,
    map_p3,
    map_d1,
    map_d2,
    map_d3,
    map_d4,
    map_d5,
    map_d6,
    map_d7,
    map_a2,
    compass_p1,
    compass_p2,
    compass_p3,
    compass_d1,
    compass_d2,
    compass_d3,
    compass_d4,
    compass_d5,
    compass_d6,
    compass_d7,
    compass_a2,
    // Events: things done, which the logic counts as items.
    rescue_zelda,
    defeat_agahnim,
    defeat_agahnim2,
    defeat_ganon,
    big_red_bomb,
    // The rest of VT's items, which only some settings put in the pool:
    // hard and expert pools, Retro, the Triforce Hunt goals.
    bee,
    red_potion,
    green_potion,
    blue_potion,
    bomb_upgrade50,
    arrow_upgrade70,
    rupoor,
    red_clock,
    blue_clock,
    green_clock,
    triforce_piece,
    power_star,
    /// Retro's key that opens any dungeon's door (KeyGK).
    key_gk,
    progressive_bow_alternate,
    heart_container_no_animation,
    // Retro's shop wares, as the logic counts them: VT's ShopKey and
    // ShopArrow, had once a shop selling them can be reached. Never placed.
    shop_key,
    shop_arrow,
};

pub const kCount = std.enums.values(Item).len;

pub const Kind = enum { other, sword, shield, armor, bow, bottle, health, key, big_key, map, compass, pendant, crystal, event, medallion };

pub fn kind(it: Item) Kind {
    return switch (it) {
        .l1_sword, .l1_sword_and_shield, .l2_sword, .master_sword, .l3_sword, .l4_sword, .progressive_sword, .uncle_sword => .sword,
        .blue_shield, .red_shield, .mirror_shield, .progressive_shield => .shield,
        .blue_mail, .red_mail, .progressive_armor => .armor,
        .bow, .bow_and_arrows, .bow_and_silver_arrows, .progressive_bow, .progressive_bow_alternate => .bow,
        .bottle, .bottle_with_red_potion, .bottle_with_green_potion, .bottle_with_blue_potion, .bottle_with_bee, .bottle_with_gold_bee, .bottle_with_fairy => .bottle,
        .piece_of_heart, .boss_heart_container, .heart_container, .heart_container_no_animation => .health,
        .key_h2, .key_p2, .key_p3, .key_a1, .key_d1, .key_d2, .key_d3, .key_d4, .key_d5, .key_d6, .key_d7, .key_a2, .key_gk => .key,
        .big_key_p1, .big_key_p2, .big_key_p3, .big_key_d1, .big_key_d2, .big_key_d3, .big_key_d4, .big_key_d5, .big_key_d6, .big_key_d7, .big_key_a2 => .big_key,
        .map_h2, .map_p1, .map_p2, .map_p3, .map_d1, .map_d2, .map_d3, .map_d4, .map_d5, .map_d6, .map_d7, .map_a2 => .map,
        .compass_p1, .compass_p2, .compass_p3, .compass_d1, .compass_d2, .compass_d3, .compass_d4, .compass_d5, .compass_d6, .compass_d7, .compass_a2 => .compass,
        .pendant_of_courage, .pendant_of_power, .pendant_of_wisdom => .pendant,
        .crystal1, .crystal2, .crystal3, .crystal4, .crystal5, .crystal6, .crystal7 => .crystal,
        .rescue_zelda, .defeat_agahnim, .defeat_agahnim2, .defeat_ganon, .big_red_bomb, .triforce, .shop_key, .shop_arrow => .event,
        .bombos, .ether, .quake => .medallion,
        else => .other,
    };
}

/// Whether it's a dungeon's own key, big key, map or compass.
pub fn isDungeonItem(it: Item) bool {
    return switch (kind(it)) {
        .key, .big_key, .map, .compass => true,
        else => false,
    };
}

/// The game's item receipt number for it: what the chest or NPC gives.
/// Progressive items and the uncle's sword are worked out when they're
/// picked up, from what Link has; their numbers here are the first level.
pub fn byte(it: Item) u8 {
    return switch (it) {
        .nothing => 0x5a,
        .l1_sword, .progressive_sword, .uncle_sword => 0x49,
        .l1_sword_and_shield => 0x00,
        .l2_sword, .master_sword => 0x50,
        .l3_sword => 0x02,
        .l4_sword => 0x03,
        .blue_shield, .progressive_shield => 0x04,
        .red_shield => 0x05,
        .mirror_shield => 0x06,
        .blue_mail, .progressive_armor => 0x22,
        .red_mail => 0x23,
        .fire_rod => 0x07,
        .ice_rod => 0x08,
        .hammer => 0x09,
        .hookshot => 0x0a,
        .bow, .progressive_bow => 0x0b,
        .bow_and_arrows => 0x3a,
        .bow_and_silver_arrows => 0x3b,
        .silver_arrow_upgrade => 0x58,
        .boomerang => 0x0c,
        .red_boomerang => 0x2a,
        .powder => 0x0d,
        .mushroom => 0x29,
        .bombos => 0x0f,
        .ether => 0x10,
        .quake => 0x11,
        .lamp => 0x12,
        .shovel => 0x13,
        .ocarina_inactive => 0x14,
        .ocarina_active => 0x4a,
        .cane_of_somaria => 0x15,
        .cane_of_byrna => 0x18,
        .cape => 0x19,
        .magic_mirror => 0x1a,
        .power_glove, .progressive_glove => 0x1b,
        .titans_mitt => 0x1c,
        .book_of_mudora => 0x1d,
        .flippers => 0x1e,
        .moon_pearl => 0x1f,
        .bug_catching_net => 0x21,
        .pegasus_boots => 0x4b,
        .half_magic => 0x4e,
        .quarter_magic => 0x4f,
        .bottle => 0x16,
        .bottle_with_red_potion => 0x2b,
        .bottle_with_green_potion => 0x2c,
        .bottle_with_blue_potion => 0x2d,
        .bottle_with_bee => 0x3c,
        .bottle_with_gold_bee => 0x48,
        .bottle_with_fairy => 0x3d,
        .piece_of_heart => 0x17,
        .boss_heart_container => 0x3e,
        .heart_container => 0x3f,
        .bomb => 0x27,
        .three_bombs => 0x28,
        .ten_bombs => 0x31,
        .arrow => 0x43,
        .ten_arrows => 0x44,
        .one_rupee => 0x34,
        .five_rupees => 0x35,
        .twenty_rupees => 0x36,
        .twenty_rupees2 => 0x47,
        .fifty_rupees => 0x41,
        .one_hundred_rupees => 0x40,
        .three_hundred_rupees => 0x46,
        .heart => 0x42,
        .small_magic => 0x45,
        .bomb_upgrade5 => 0x51,
        .bomb_upgrade10 => 0x52,
        .arrow_upgrade5 => 0x53,
        .arrow_upgrade10 => 0x54,
        .pendant_of_courage => 0x37,
        .pendant_of_wisdom => 0x38,
        .pendant_of_power => 0x39,
        .crystal1, .crystal2, .crystal3, .crystal4, .crystal5, .crystal6, .crystal7 => 0x20,
        .triforce => 0x6a,
        .key_h2, .key_p2, .key_p3, .key_a1, .key_d1, .key_d2, .key_d3, .key_d4, .key_d5, .key_d6, .key_d7, .key_a2 => 0x24,
        .big_key_p1, .big_key_p2, .big_key_p3, .big_key_d1, .big_key_d2, .big_key_d3, .big_key_d4, .big_key_d5, .big_key_d6, .big_key_d7, .big_key_a2 => 0x32,
        .map_h2, .map_p1, .map_p2, .map_p3, .map_d1, .map_d2, .map_d3, .map_d4, .map_d5, .map_d6, .map_d7, .map_a2 => 0x33,
        .compass_p1, .compass_p2, .compass_p3, .compass_d1, .compass_d2, .compass_d3, .compass_d4, .compass_d5, .compass_d6, .compass_d7, .compass_a2 => 0x25,
        .rescue_zelda, .defeat_agahnim, .defeat_agahnim2, .defeat_ganon, .big_red_bomb => 0x5a,
        .bee => 0x0e,
        .red_potion => 0x2e,
        .green_potion => 0x2f,
        .blue_potion => 0x30,
        .bomb_upgrade50 => 0x4c,
        .arrow_upgrade70 => 0x4d,
        .rupoor => 0x59,
        .red_clock => 0x5b,
        .blue_clock => 0x5c,
        .green_clock => 0x5d,
        .triforce_piece => 0x6c,
        .power_star => 0x6b,
        .key_gk => 0xaf,
        .progressive_bow_alternate => 0x65,
        .heart_container_no_animation => 0x26,
        .shop_key => 0xaf,
        .shop_arrow => 0x43,
    };
}

/// What the seed's settings change about what a set of items adds up to:
/// the `$world->config(...)` VT's ItemCollection helpers read. World sets
/// `logic` from its Config before it asks any rule (world.zig's useLogic),
/// so the helpers below answer for the seed being asked about without
/// every rule passing its settings along.
pub const Logic = struct {
    /// mode.weapons swordless: Bombos melts ice without a sword.
    swordless: bool = false,
    /// Retro's rom.rupeeBow: the bow shoots rupees, so it wants arrows
    /// bought (ShopArrow) or the silvers.
    rupee_bow: bool = false,
    /// The Inverted world: the flute only plays once its bird's been
    /// woken in the Light World (canActivateOcarina).
    inverted: bool = false,
    /// rom.BottleFill.Magic over a full refill, at most 1: how much of a
    /// magic bar a bottle gives back under each item functionality.
    bottle_magic: f32 = 1,
    /// enemizer.enemyHealth left at default: only then do bombs and the
    /// Cane of Byrna count for killing things (canKillEscapeThings and
    /// canKillMostThings), since Enemizer's health can outlast them.
    enemy_health_default: bool = true,
};

/// The settings the helpers below answer for. See Logic. Asked outside a
/// World's rules, they answer for the world last asked.
pub var logic: Logic = .{};

/// How many of each item there are: what's been found, or what the logic
/// assumes will be.
pub const Items = struct {
    n: [kCount]u8 = @splat(0),

    pub fn add(self: *Items, it: Item) void {
        self.n[@backingInt(it)] +|= 1;
    }

    pub fn remove(self: *Items, it: Item) void {
        self.n[@backingInt(it)] -|= 1;
    }

    pub fn merge(self: *Items, other: *const Items) void {
        for (&self.n, other.n) |*a, b| a.* +|= b;
    }

    pub fn has(self: *const Items, it: Item) bool {
        return self.hasN(it, 1);
    }

    /// At least `at_least` of it. Once Retro's keys can be bought, every
    /// small key is had as many times as asked (VT's has() takes any item
    /// named Key* as held when there's a ShopKey).
    pub fn hasN(self: *const Items, it: Item, at_least: u8) bool {
        if (self.n[@backingInt(Item.shop_key)] != 0 and kind(it) == .key) return true;
        return self.n[@backingInt(it)] >= at_least;
    }

    pub fn count(self: *const Items, it: Item) u8 {
        return self.n[@backingInt(it)];
    }

    // ------------------------------------------------- what they add up to

    pub fn canLiftRocks(self: *const Items) bool {
        return self.has(.power_glove) or self.has(.progressive_glove) or self.has(.titans_mitt);
    }

    pub fn canLiftDarkRocks(self: *const Items) bool {
        return self.has(.titans_mitt) or self.hasN(.progressive_glove, 2);
    }

    pub fn canLightTorches(self: *const Items) bool {
        return self.has(.fire_rod) or self.has(.lamp);
    }

    /// Swordless lets Bombos melt things with no sword to raise.
    pub fn canMeltThings(self: *const Items) bool {
        return self.has(.fire_rod) or (self.has(.bombos) and (logic.swordless or self.hasSword(1)));
    }

    /// The flute: it plays wherever it's found, except in the Inverted
    /// world, where its bird has to be woken in the Light World first
    /// (canActivateOcarina).
    pub fn canFly(self: *const Items) bool {
        if (self.has(.ocarina_active)) return true;
        if (!self.has(.ocarina_inactive)) return false;
        return !logic.inverted or (self.has(.moon_pearl) and
            (self.has(.defeat_agahnim) or (self.has(.hammer) and self.canLiftRocks()) or self.canLiftDarkRocks()));
    }

    pub fn canSpinSpeed(self: *const Items) bool {
        return self.has(.pegasus_boots) and (self.hasSword(1) or self.has(.hookshot));
    }

    /// A bow and something to shoot: under Retro's rupee bow, arrows from a
    /// shop or the silvers. The alternate progressive bow (the one whose
    /// text says where the other is) isn't asked about: VT's canShootArrows
    /// (app/Support/ItemCollection.php line 476) names ProgressiveBow alone,
    /// and its tests count on that, taking AnyBow out and leaving the
    /// alternate in (tests/NoGlitches/EasternPalaceTest.php line 113). No
    /// pool has the alternate, so no seed's logic ever sees it.
    pub fn canShootArrows(self: *const Items, min_level: u8) bool {
        const prog = self.count(.progressive_bow);
        const arrows = !logic.rupee_bow or self.has(.shop_arrow);
        if (min_level >= 2) {
            return self.has(.bow_and_silver_arrows) or
                (prog >= 2 and arrows) or
                (self.has(.silver_arrow_upgrade) and (self.has(.bow) or self.has(.bow_and_arrows) or prog >= 1));
        }
        return ((self.has(.bow) or prog >= 1) and (arrows or self.has(.silver_arrow_upgrade))) or
            self.has(.bow_and_arrows) or self.has(.bow_and_silver_arrows);
    }

    pub fn canBlockLasers(self: *const Items) bool {
        return self.has(.mirror_shield) or self.hasN(.progressive_shield, 3);
    }

    /// Enough magic, counting each bottle as a refill (a part of one under
    /// the hard and expert functionalities), for `bars` bars.
    pub fn canExtendMagic(self: *const Items, bars: f32) bool {
        const base: f32 = if (self.has(.quarter_magic)) 4 else if (self.has(.half_magic)) 2 else 1;
        const bottles: f32 = @floatFromInt(self.bottleCount());
        return base + base * bottles * logic.bottle_magic >= bars;
    }

    /// Whether the hearts found add up to `minimum`, a quarter for a piece
    /// and one for a container, as VT's ItemCollection.hasHealth sums each
    /// health item's power: the three Link starts with don't count. Only
    /// basic item placement asks.
    pub fn hasHealth(self: *const Items, minimum: f32) bool {
        return self.heartCount(0) >= minimum;
    }

    /// Hearts: `initial`, a whole one for each container and a quarter for
    /// each piece.
    pub fn heartCount(self: *const Items, initial: f32) f32 {
        const pieces: f32 = @floatFromInt(self.count(.piece_of_heart));
        const whole: f32 = @floatFromInt(@as(u16, self.count(.boss_heart_container)) + self.count(.heart_container));
        return initial + whole + pieces * 0.25;
    }

    /// VT's ItemCollection::canKillEscapeThings: bombs and Byrna only with
    /// enemies' health left as it is.
    pub fn canKillEscapeThings(self: *const Items) bool {
        const weak_ok = logic.enemy_health_default;
        return self.has(.uncle_sword) or self.has(.cane_of_somaria) or (self.has(.ten_bombs) and weak_ok) or
            (self.has(.cane_of_byrna) and weak_ok) or self.canShootArrows(1) or self.has(.hammer) or self.has(.fire_rod);
    }

    /// VT's ItemCollection::canKillMostThings, the same.
    pub fn canKillMostThings(self: *const Items, enemies: u8) bool {
        const weak_ok = logic.enemy_health_default;
        return self.hasSword(1) or self.has(.cane_of_somaria) or
            (self.canBombThings() and enemies < 6 and weak_ok) or
            (self.has(.cane_of_byrna) and (enemies < 6 or self.canExtendMagic(2)) and weak_ok) or
            self.canShootArrows(1) or self.has(.hammer) or self.has(.fire_rod);
    }

    pub fn canBombThings(self: *const Items) bool {
        _ = self;
        return true;
    }

    pub fn canGetGoodBee(self: *const Items) bool {
        return self.has(.bug_catching_net) and self.hasABottle() and
            (self.has(.pegasus_boots) or (self.hasSword(1) and self.has(.quake)));
    }

    pub fn hasSword(self: *const Items, min_level: u8) bool {
        const prog = self.count(.progressive_sword);
        const uncle: u8 = @intFromBool(self.has(.uncle_sword));
        // The uncle's counts as one more progressive sword.
        const levels = prog + uncle;
        return switch (min_level) {
            0, 1 => levels >= 1 or self.has(.l1_sword) or self.has(.l1_sword_and_shield) or self.has(.l2_sword) or
                self.has(.master_sword) or self.has(.l3_sword) or self.has(.l4_sword),
            2 => levels >= 2 or self.has(.l2_sword) or self.has(.master_sword) or self.has(.l3_sword) or self.has(.l4_sword),
            3 => levels >= 3 or self.has(.l3_sword) or self.has(.l4_sword),
            else => levels >= 4 or self.has(.l4_sword),
        };
    }

    pub fn hasArmor(self: *const Items, min_level: u8) bool {
        if (min_level >= 2) return self.hasN(.progressive_armor, 2) or self.has(.red_mail);
        return self.has(.progressive_armor) or self.has(.blue_mail) or self.has(.red_mail);
    }

    pub fn bottleCount(self: *const Items) u16 {
        var n: u16 = 0;
        inline for (.{ .bottle, .bottle_with_red_potion, .bottle_with_green_potion, .bottle_with_blue_potion, .bottle_with_bee, .bottle_with_gold_bee, .bottle_with_fairy }) |b| n += self.count(b);
        return n;
    }

    pub fn hasABottle(self: *const Items) bool {
        return self.bottleCount() >= 1;
    }

    pub fn hasBottle(self: *const Items, at_least: u16) bool {
        return self.bottleCount() >= at_least;
    }

    pub fn crystalCount(self: *const Items) u8 {
        var n: u8 = 0;
        inline for (.{ .crystal1, .crystal2, .crystal3, .crystal4, .crystal5, .crystal6, .crystal7 }) |c| n += @intFromBool(self.has(c));
        return n;
    }

    // --------------------------------------------- Glitched logic helpers
    //
    // VT's ItemCollection helpers the glitched logics ask of, alongside
    // canSpinSpeed above. Those that take VT's world take the seed's
    // world.Config here (`cfg`, anything with its item_functionality).

    /// VT's canAcquireFairy: whether a fairy can be caught in a bottle. The
    /// hard and expert item functionalities turn rom.CatchableFairies off
    /// (World.php's constructor).
    pub fn canAcquireFairy(self: *const Items, cfg: anytype) bool {
        _ = self;
        return cfg.item_functionality == .normal;
    }

    /// VT's canBunnyRevive: a fairy caught in a bottle, to die as a bunny
    /// and come back as Link.
    pub fn canBunnyRevive(self: *const Items, cfg: anytype) bool {
        return self.hasABottle() and self.has(.bug_catching_net) and self.canAcquireFairy(cfg);
    }

    /// VT's `$world->config('canBunnyRevive', false) &&
    /// $items->canBunnyRevive($world)`, as its region files write it. No
    /// logic in config/logic.php turns canBunnyRevive on, so this holds only
    /// if the Config ever grows a canBunnyRevive switch; it's kept so the
    /// rules read as VT's do.
    pub fn canBunnyReviveGlitch(self: *const Items, cfg: anytype) bool {
        const allowed = if (@hasDecl(@TypeOf(cfg), "canBunnyRevive")) cfg.canBunnyRevive() else false;
        return allowed and self.canBunnyRevive(cfg);
    }

    /// VT's glitchedLinkInDarkWorld: staying Link in the Dark World under
    /// Major Glitches, by the pearl or a bottle for the overworld bottle
    /// glitch (YBA).
    pub fn glitchedLinkInDarkWorld(self: *const Items) bool {
        return self.has(.moon_pearl) or self.hasABottle();
    }

    /// Link, not a bunny, in the Dark World, the way most of VT's region
    /// files write it: `has('MoonPearl') || (config('canOWYBA') &&
    /// hasABottle()) || (config('canBunnyRevive') &&
    /// canBunnyRevive($world))`. `cfg` is the seed's world.Config.
    pub fn pearlOrOWYBA(self: *const Items, cfg: anytype) bool {
        return self.has(.moon_pearl) or
            (cfg.canOWYBA() and self.hasABottle()) or
            self.canBunnyReviveGlitch(cfg);
    }
};

test "the sword levels count the uncle's as a progressive one" {
    var it = Items{};
    try std.testing.expect(!it.hasSword(1));
    it.add(.uncle_sword);
    try std.testing.expect(it.hasSword(1));
    try std.testing.expect(!it.hasSword(2));
    it.add(.progressive_sword);
    try std.testing.expect(it.hasSword(2));
    it.add(.progressive_sword);
    it.add(.progressive_sword);
    try std.testing.expect(it.hasSword(4));
}

test "magic and bottles add up as VT's do" {
    logic = .{};
    var it = Items{};
    try std.testing.expect(!it.canExtendMagic(2));
    it.add(.bottle);
    try std.testing.expect(it.canExtendMagic(2));
    try std.testing.expect(!it.canExtendMagic(3));
    it.add(.half_magic);
    try std.testing.expect(it.canExtendMagic(4));
    it.add(.piece_of_heart);
    it.add(.piece_of_heart);
    it.add(.boss_heart_container);
    try std.testing.expectEqual(@as(f32, 4.5), it.heartCount(3));
}

test "the settings change what the helpers say" {
    defer logic = .{};
    var it = Items{};
    it.add(.bottle);
    logic = .{ .bottle_magic = 0.25 };
    try std.testing.expect(!it.canExtendMagic(2));
    try std.testing.expect(it.canExtendMagic(1.25));
    it.add(.bombos);
    logic = .{};
    try std.testing.expect(!it.canMeltThings());
    logic = .{ .swordless = true };
    try std.testing.expect(it.canMeltThings());
    it.add(.progressive_bow);
    logic = .{ .rupee_bow = true };
    try std.testing.expect(!it.canShootArrows(1));
    it.add(.shop_arrow);
    try std.testing.expect(it.canShootArrows(1));
    try std.testing.expect(!it.hasN(.key_d1, 6));
    it.add(.shop_key);
    try std.testing.expect(it.hasN(.key_d1, 6));
    try std.testing.expect(!it.has(.big_key_d1));
}

test "bombs and Byrna only count for killing things with enemies' health as it is (VT's canKillEscapeThings)" {
    const saved = logic;
    defer logic = saved;
    var it = Items{};
    it.add(.ten_bombs);
    logic = .{};
    try std.testing.expect(it.canKillEscapeThings() and it.canKillMostThings(5));
    logic = .{ .enemy_health_default = false };
    try std.testing.expect(!it.canKillEscapeThings() and !it.canKillMostThings(5));
    it.add(.cane_of_somaria);
    try std.testing.expect(it.canKillEscapeThings() and it.canKillMostThings(5));
}
