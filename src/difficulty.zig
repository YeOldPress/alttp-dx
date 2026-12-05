//! Difficulty, kept with each save file.
//!
//! A file's difficulty is two bytes of its own save data, so it's chosen
//! when the file is made, changed from the menu, and copied, erased, loaded
//! and saved along with everything else in the file. They sit at 0x49e in
//! the save block, in the stretch z3randomizer's sram.asm leaves unused
//! (rando/save.zig and rando/shops.zig have the start of it). Every field
//! reads 0 as the original game, so a file made before any of this plays
//! exactly as it always did.
//!
//! The game asks this module at the few places where it decides how much
//! Link gets hurt, how long he blinks afterwards, how hard he hits, what
//! drops, and what items cost. At Normal every answer is the original's.
//! Randomizer seeds are always Normal, whatever the file says: they come
//! with settings of their own.
const std = @import("std");
const vars = @import("variables.zig");
const hud_tables = @import("hud_tables.zig");

/// Where in the save block the two bytes live.
pub const kSaveOffset = 0x49e;

pub const DamageTaken = enum(u3) {
    normal = 0,
    three_quarters = 1,
    half = 2,
    quarter = 3,
    one_and_a_half = 4,
    double = 5,
    quadruple = 6,
    one_hit = 7,

    /// Percent of the original, or null for a one-hit knockout.
    pub fn percent(self: DamageTaken) ?u16 {
        return switch (self) {
            .normal => 100,
            .three_quarters => 75,
            .half => 50,
            .quarter => 25,
            .one_and_a_half => 150,
            .double => 200,
            .quadruple => 400,
            .one_hit => null,
        };
    }
};

pub const DamageDealt = enum(u3) {
    normal = 0,
    one_and_a_half = 1,
    double = 2,
    three_quarters = 3,
    half = 4,

    pub fn percent(self: DamageDealt) u16 {
        return switch (self) {
            .normal => 100,
            .one_and_a_half => 150,
            .double => 200,
            .three_quarters => 75,
            .half => 50,
        };
    }
};

/// How long Link blinks, untouchable, after a hit.
pub const Invincibility = enum(u2) {
    normal = 0,
    one_and_a_half = 1,
    double = 2,
    triple = 3,

    pub fn percent(self: Invincibility) u16 {
        return switch (self) {
            .normal => 100,
            .one_and_a_half => 150,
            .double => 200,
            .triple => 300,
        };
    }
};

pub const Hearts = enum(u2) {
    normal = 0,
    /// A kill that could have dropped something and didn't drops a heart
    /// instead, while Link is low enough for the warning beep.
    more_when_low = 1,
    /// No hearts from enemies, grass, bushes or pots.
    none = 2,
};

pub const Magic = enum(u2) {
    normal = 0,
    /// Items cost half the magic they would (on top of any upgrade).
    half = 1,
    /// No magic, arrows or bombs used up.
    free = 2,
};

pub const Death = enum(u1) {
    game_over = 0,
    /// Game over offers to start the room again.
    retry_room = 1,
};

/// A file's difficulty, packed into its two save bytes.
pub const Rules = packed struct(u16) {
    damage_taken: DamageTaken = .normal,
    damage_dealt: DamageDealt = .normal,
    invincibility: Invincibility = .normal,
    hearts: Hearts = .normal,
    /// Falling into a pit that hurts doesn't.
    safe_falls: bool = false,
    magic: Magic = .normal,
    death: Death = .game_over,
    _unused: u1 = 0,
    /// Set for good once the file has played on anything easier than the
    /// original, and achievements stay off for it after that.
    assisted: bool = false,

    pub const normal: Rules = .{};

    /// Whether any setting makes the game easier than the original.
    pub fn easier(r: Rules) bool {
        if (r.damage_taken.percent()) |p| {
            if (p < 100) return true;
        }
        return r.damage_dealt.percent() > 100 or
            r.invincibility != .normal or
            r.hearts == .more_when_low or
            r.safe_falls or
            r.magic != .normal or
            r.death == .retry_room;
    }

    /// The settings alone, without the sticky assisted flag.
    pub fn settings(r: Rules) Rules {
        var s = r;
        s.assisted = false;
        return s;
    }

    pub fn eql(a: Rules, b: Rules) bool {
        return @as(u16, @bitCast(a.settings())) == @as(u16, @bitCast(b.settings()));
    }
};

pub const Preset = enum {
    easy,
    normal,
    hard,
    custom,

    pub fn label(self: Preset) []const u8 {
        return switch (self) {
            .easy => "Easy",
            .normal => "Normal",
            .hard => "Hard",
            .custom => "Custom",
        };
    }

    /// The settings a preset stands for. Custom has none of its own.
    pub fn rules(self: Preset) ?Rules {
        return switch (self) {
            .easy => .{
                .damage_taken = .half,
                .invincibility = .double,
                .hearts = .more_when_low,
                .safe_falls = true,
                .death = .retry_room,
            },
            .normal => .normal,
            .hard => .{
                .damage_taken = .double,
                .hearts = .none,
            },
            .custom => null,
        };
    }

    /// The preset a file's settings match, or Custom.
    pub fn of(r: Rules) Preset {
        for ([_]Preset{ .easy, .normal, .hard }) |p| {
            if (p.rules().?.eql(r)) return p;
        }
        return .custom;
    }
};

// ------------------------------------------------------- the file's rules

fn saveBytes() *align(1) u16 {
    return @ptrCast(&vars.g_ram[0xF000 + kSaveOffset]);
}

/// The difficulty of the file being played, as stored in it.
pub fn stored() Rules {
    return @bitCast(std.mem.littleToNative(u16, saveBytes().*));
}

/// Stores a difficulty in the file being played. It reaches the cartridge
/// with the file's next save, the same as everything else in it. The
/// assisted mark is kept as it was: trying settings in the menu doesn't set
/// it, playing on them does (blocksAchievements).
pub fn store(r: Rules) void {
    var s = r;
    s.assisted = stored().assisted;
    saveBytes().* = std.mem.nativeToLittle(u16, @bitCast(s));
}

fn markAssisted() void {
    var s = stored();
    s.assisted = true;
    saveBytes().* = std.mem.nativeToLittle(u16, @bitCast(s));
}

/// Writes a difficulty into a save slot's own block, as when a file is made.
/// The caller fixes the checksum and writes the cartridge.
pub fn storeInBlock(block: []u8, r: Rules) void {
    var s = r;
    if (s.easier()) s.assisted = true;
    std.mem.writeInt(u16, block[kSaveOffset..][0..2], @bitCast(s), .little);
}

/// A save slot's difficulty, for the file select screen.
pub fn inBlock(block: []const u8) Rules {
    return @bitCast(std.mem.readInt(u16, block[kSaveOffset..][0..2], .little));
}

/// The rules in force: the file's own, except in a randomizer seed.
pub fn rules() Rules {
    if (@import("rando/game.zig").active()) return .normal;
    return stored();
}

/// Whether the file being played can have a difficulty at all.
pub fn available() bool {
    return !@import("rando/game.zig").active();
}

// ------------------------------------------------------------- the answers

fn scale(x: u16, percent: u16) u16 {
    // Rounded up, so a hit that did something still does something.
    return @intCast((@as(u32, x) * percent + 99) / 100);
}

/// How much a hit of `dmg` takes off Link, who has `health` left. The game
/// spots death by the subtraction wrapping past 0xa8, which a hit of more
/// than 0x58 could miss, so nothing short of a knockout goes past that.
pub fn damageTaken(dmg: u8, health: u8) u8 {
    if (dmg == 0) return 0;
    const r = rules();
    const p = r.damage_taken.percent() orelse return health;
    if (p == 100) return dmg;
    return @intCast(@max(1, @min(0x58, scale(dmg, p))));
}

/// The damage from falling into a pit that hurts, 8 in the original.
pub fn pitDamage(health: u8) u8 {
    if (rules().safe_falls) return 0;
    return damageTaken(8, health);
}

/// The blink after a hit, `frames` long in the original.
pub fn blinkFrames(frames: u8) u8 {
    const p = rules().invincibility.percent();
    if (p == 100) return frames;
    return @intCast(@min(255, scale(frames, p)));
}

/// Damage Link's attack does to an enemy, before its health is reduced.
pub fn damageDealt(dmg: u8) u8 {
    if (dmg == 0) return 0;
    const p = rules().damage_dealt.percent();
    if (p == 100) return dmg;
    return @intCast(@max(1, @min(255, scale(dmg, p))));
}

/// Whether Link is low enough for the warning beep: the same line it uses.
fn lowOnHealth() bool {
    const cap: usize = vars.link_health_capacity.* >> 3;
    return vars.link_health_current.* < hud_tables.kMaxHealthForLevel[@min(cap, hud_tables.kMaxHealthForLevel.len - 1)];
}

/// A kill that could have dropped a prize and didn't: drop a heart instead?
/// It takes no extra random number, so the rest of the game's luck is the
/// same either way.
pub fn heartInsteadOfNothing() bool {
    return rules().hearts == .more_when_low and lowOnHealth();
}

/// Whether hearts are kept from dropping at all.
pub fn noHearts() bool {
    return rules().hearts == .none;
}

pub const kHeartSprite: u8 = 0xd8;

/// What an item's magic cost becomes.
pub fn magicCost(cost: u8) u8 {
    return switch (rules().magic) {
        .normal => cost,
        .half => (cost + 1) / 2,
        .free => 0,
    };
}

/// Whether arrows and bombs are left alone when used.
pub fn freeAmmo() bool {
    return rules().magic == .free;
}

/// Whether magic is never used up: the Cape and Byrna don't drain the
/// meter, and work with it empty.
pub fn freeMagic() bool {
    return rules().magic == .free;
}

/// The Cape and Byrna take one bit of magic every so many frames, `frames`
/// in the original. Half magic waits twice as long between them.
pub fn drainFrames(frames: u8) u8 {
    return switch (rules().magic) {
        .half => @intCast(@min(255, @as(u16, frames) * 2)),
        else => frames,
    };
}

/// Whether game over offers to start the room again.
pub fn retryRoom() bool {
    return rules().death == .retry_room;
}

/// Whether achievements are off for the file being played: it's on easier
/// settings now, or has been. Marks the file the first time.
pub fn blocksAchievements() bool {
    const r = rules();
    // Module 14 is the menu, where settings are only being looked through.
    if (r.easier() and !r.assisted and vars.main_module_index.* != 14) markAssisted();
    return r.easier() or stored().assisted;
}

// ------------------------------------------------------------------- tests

const testing = std.testing;

fn setRules(r: Rules) void {
    saveBytes().* = std.mem.nativeToLittle(u16, @bitCast(r));
}

test "a file made before difficulty existed is Normal" {
    @memset(vars.g_ram[0..0x20000], 0);
    try testing.expectEqual(Preset.normal, Preset.of(stored()));
    try testing.expectEqual(@as(u8, 8), damageTaken(8, 24));
    try testing.expectEqual(@as(u8, 58), blinkFrames(58));
    try testing.expectEqual(@as(u8, 4), damageDealt(4));
    try testing.expectEqual(@as(u8, 8), pitDamage(24));
    try testing.expectEqual(@as(u8, 16), magicCost(16));
    try testing.expect(!freeAmmo() and !noHearts() and !retryRoom());
    try testing.expect(!blocksAchievements());
}

test "the settings fit the two save bytes and read back" {
    const r: Rules = .{ .damage_taken = .one_hit, .damage_dealt = .half, .invincibility = .triple, .hearts = .none, .safe_falls = true, .magic = .free, .death = .retry_room };
    var block: [0x500]u8 = @splat(0);
    storeInBlock(&block, r);
    const back = inBlock(&block);
    try testing.expect(back.eql(r));
    try testing.expect(back.assisted); // easier somewhere, so marked
}

test "damage scales, rounds up, and never misses a death" {
    @memset(vars.g_ram[0..0x20000], 0);
    setRules(.{ .damage_taken = .half });
    try testing.expectEqual(@as(u8, 4), damageTaken(8, 24));
    try testing.expectEqual(@as(u8, 1), damageTaken(1, 24)); // half of 1 is still 1
    setRules(.{ .damage_taken = .quadruple });
    try testing.expectEqual(@as(u8, 0x58), damageTaken(64, 0xa0)); // capped
    // Capped, a hit bigger than what's left still wraps past 0xa8.
    try testing.expect(@as(u8, 8) -% damageTaken(64, 8) >= 0xa8);
    setRules(.{ .damage_taken = .one_hit });
    try testing.expectEqual(@as(u8, 0xa0), damageTaken(1, 0xa0));
    try testing.expectEqual(@as(u8, 0), @as(u8, 37) -% damageTaken(2, 37));
}

test "the presets are told apart, and Custom is anything else" {
    try testing.expectEqual(Preset.easy, Preset.of(Preset.easy.rules().?));
    try testing.expectEqual(Preset.hard, Preset.of(Preset.hard.rules().?));
    try testing.expectEqual(Preset.custom, Preset.of(.{ .magic = .half }));
    try testing.expect(Preset.easy.rules().?.easier());
    try testing.expect(!Preset.hard.rules().?.easier());
}

test "easier settings stop achievements for the file, for good" {
    @memset(vars.g_ram[0..0x20000], 0);
    vars.main_module_index.* = 7; // playing, in a dungeon
    setRules(.{ .safe_falls = true });
    try testing.expect(blocksAchievements());
    setRules(.{ .assisted = stored().assisted }); // back to Normal
    try testing.expect(blocksAchievements());
    @memset(vars.g_ram[0..0x20000], 0);
    setRules(Preset.hard.rules().?);
    try testing.expect(!blocksAchievements());
}

test "looking through easier settings in the menu doesn't mark the file" {
    @memset(vars.g_ram[0..0x20000], 0);
    vars.main_module_index.* = 14; // the menu
    store(Preset.easy.rules().?);
    _ = blocksAchievements();
    store(.normal);
    try testing.expect(!stored().assisted);
    try testing.expect(!blocksAchievements());
}

test "the Cape and Byrna drain at half the rate on half magic, and not at all on free" {
    @memset(vars.g_ram[0..0x20000], 0);
    try testing.expectEqual(@as(u8, 8), drainFrames(8));
    try testing.expect(!freeMagic());
    setRules(.{ .magic = .half });
    try testing.expectEqual(@as(u8, 16), drainFrames(8));
    try testing.expectEqual(@as(u8, 48), drainFrames(24));
    try testing.expectEqual(@as(u8, 255), drainFrames(200));
    try testing.expect(!freeMagic());
    setRules(.{ .magic = .free });
    try testing.expect(freeMagic());
}

test "more hearts only when low, and no extra luck used" {
    @memset(vars.g_ram[0..0x20000], 0);
    setRules(.{ .hearts = .more_when_low });
    vars.link_health_capacity.* = 24; // three hearts
    vars.link_health_current.* = 24;
    try testing.expect(!heartInsteadOfNothing());
    vars.link_health_current.* = 8;
    try testing.expect(heartInsteadOfNothing());
}
