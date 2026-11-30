//! The settings by alttpr.com's names: what its randomizer page calls each
//! one and each of its choices (VT's resources/lang/en/randomizer.php), in
//! the order its page lists them (config/alttp.php's 'randomizer.item'),
//! and its presets. The start menu's Randomizer screen shows these, and the
//! spoiler log and the file select say them.
const std = @import("std");
const world = @import("world.zig");

const Config = world.Config;

/// The settings there are to choose, in the start menu's order. Each is
/// named for its Config field.
pub const Setting = enum {
    mode,
    glitches,
    item_placement,
    dungeon_items,
    accessibility,
    goal,
    crystals_tower,
    crystals_ganon,
    weapons,
    item_pool,
    item_functionality,
    hints,
    boss_shuffle,
    entrance_shuffle,
    enemy_shuffle,
    pot_shuffle,
    enemy_damage,
    enemy_health,
};

/// alttpr.com's name for a setting.
pub fn title(s: Setting) []const u8 {
    return switch (s) {
        .mode => "World State",
        .glitches => "Glitches Required",
        .item_placement => "Item Placement",
        .dungeon_items => "Dungeon Item Shuffle",
        .accessibility => "Accessibility",
        .goal => "Goal",
        .crystals_tower => "Open Tower",
        .crystals_ganon => "Ganon Vulnerable",
        .weapons => "Swords",
        .item_pool => "Item Pool",
        .item_functionality => "Item Functionality",
        .hints => "Hints",
        .boss_shuffle => "Boss Shuffle",
        .entrance_shuffle => "Entrance Shuffle",
        .enemy_shuffle => "Enemy Shuffle",
        .pot_shuffle => "Pot Shuffle",
        .enemy_damage => "Enemy Damage",
        .enemy_health => "Enemy Health",
    };
}

/// A setting's name where there's less room.
pub fn shortTitle(s: Setting) []const u8 {
    return switch (s) {
        .dungeon_items => "Dungeon Items",
        else => title(s),
    };
}

pub const Choice = struct {
    /// The value as Config has it: an enum's tag, "on" or "off", or a count.
    tag: []const u8,
    /// alttpr.com's name for it.
    name: []const u8,
    /// A shorter one, for where that doesn't fit.
    short: ?[]const u8 = null,

    pub fn shortName(self: Choice) []const u8 {
        return self.short orelse self.name;
    }
};

const kCrystals = [_]Choice{
    .{ .tag = "0", .name = "0 Crystals" },
    .{ .tag = "1", .name = "1 Crystal" },
    .{ .tag = "2", .name = "2 Crystals" },
    .{ .tag = "3", .name = "3 Crystals" },
    .{ .tag = "4", .name = "4 Crystals" },
    .{ .tag = "5", .name = "5 Crystals" },
    .{ .tag = "6", .name = "6 Crystals" },
    .{ .tag = "7", .name = "7 Crystals" },
};

const kDifficulty = [_]Choice{
    .{ .tag = "normal", .name = "Normal" },
    .{ .tag = "hard", .name = "Hard" },
    .{ .tag = "expert", .name = "Expert" },
};

/// A setting's choices, in the order alttpr.com lists them.
pub fn choices(s: Setting) []const Choice {
    return switch (s) {
        .mode => &.{
            .{ .tag = "standard", .name = "Standard" },
            .{ .tag = "open", .name = "Open" },
            .{ .tag = "inverted", .name = "Inverted" },
            .{ .tag = "retro", .name = "Retro" },
        },
        .glitches => &.{
            .{ .tag = "none", .name = "None" },
            .{ .tag = "overworld", .name = "Overworld Glitches", .short = "Overworld" },
            .{ .tag = "hybrid_major", .name = "Hybrid Major Glitches", .short = "Hybrid Major" },
            .{ .tag = "major", .name = "Major Glitches" },
            .{ .tag = "no_logic", .name = "No Logic" },
        },
        .item_placement => &.{
            .{ .tag = "basic", .name = "Basic" },
            .{ .tag = "advanced", .name = "Advanced" },
        },
        .dungeon_items => &.{
            .{ .tag = "standard", .name = "Standard" },
            .{ .tag = "mc", .name = "Maps/Compasses" },
            .{ .tag = "mcs", .name = "Maps/Compasses/Small Keys", .short = "MC + Small Keys" },
            .{ .tag = "full", .name = "Keysanity" },
        },
        .accessibility => &.{
            .{ .tag = "items", .name = "100% Inventory" },
            .{ .tag = "locations", .name = "100% Locations" },
            .{ .tag = "none", .name = "Beatable Only" },
        },
        .goal => &.{
            .{ .tag = "ganon", .name = "Defeat Ganon" },
            .{ .tag = "fast_ganon", .name = "Fast Ganon" },
            .{ .tag = "dungeons", .name = "All Dungeons" },
            .{ .tag = "pedestal", .name = "Master Sword Pedestal", .short = "Pedestal" },
            .{ .tag = "triforce_hunt", .name = "Triforce Pieces" },
            .{ .tag = "ganonhunt", .name = "Ganonhunt" },
            .{ .tag = "completionist", .name = "Completionist" },
        },
        .crystals_tower, .crystals_ganon => &kCrystals,
        .weapons => &.{
            .{ .tag = "randomized", .name = "Randomized" },
            .{ .tag = "assured", .name = "Assured" },
            .{ .tag = "vanilla", .name = "Vanilla" },
            .{ .tag = "swordless", .name = "Swordless" },
        },
        .item_pool, .item_functionality => &kDifficulty,
        .hints => &.{
            .{ .tag = "on", .name = "On" },
            .{ .tag = "off", .name = "Off" },
        },
        .boss_shuffle => &.{
            .{ .tag = "none", .name = "None" },
            .{ .tag = "simple", .name = "Simple" },
            .{ .tag = "full", .name = "Full" },
            .{ .tag = "random", .name = "Random" },
        },
        .entrance_shuffle => &.{
            .{ .tag = "none", .name = "None" },
            .{ .tag = "simple", .name = "Simple" },
            .{ .tag = "restricted", .name = "Restricted" },
            .{ .tag = "full", .name = "Full" },
            .{ .tag = "crossed", .name = "Crossed" },
            .{ .tag = "insanity", .name = "Insanity" },
        },
        .enemy_shuffle => &.{
            .{ .tag = "none", .name = "None" },
            .{ .tag = "shuffled", .name = "Shuffled" },
            .{ .tag = "random", .name = "Random" },
        },
        .pot_shuffle => &.{
            .{ .tag = "off", .name = "Off" },
            .{ .tag = "on", .name = "On" },
        },
        .enemy_damage => &.{
            .{ .tag = "default", .name = "Default" },
            .{ .tag = "shuffled", .name = "Shuffled" },
            .{ .tag = "random", .name = "Random" },
        },
        .enemy_health => &.{
            .{ .tag = "default", .name = "Default" },
            .{ .tag = "easy", .name = "Easy" },
            .{ .tag = "hard", .name = "Hard" },
            .{ .tag = "expert", .name = "Expert" },
        },
    };
}

const kDigits = [_][]const u8{ "0", "1", "2", "3", "4", "5", "6", "7", "8", "9" };

/// A Config value as its choice's tag.
fn tagOf(v: anytype) []const u8 {
    return switch (@typeInfo(@TypeOf(v))) {
        .@"enum" => @tagName(v),
        .bool => if (v) "on" else "off",
        .int => kDigits[@min(v, kDigits.len - 1)],
        else => @compileError("a setting with no choices"),
    };
}

/// Which of `s`'s choices `cfg` has, as an index into choices(s).
pub fn index(cfg: Config, s: Setting) usize {
    switch (s) {
        inline else => |t| {
            const tag = tagOf(@field(cfg, @tagName(t)));
            for (choices(t), 0..) |ch, i| {
                if (std.mem.eql(u8, ch.tag, tag)) return i;
            }
            return 0;
        },
    }
}

/// Gives `cfg` choice `i` of `s`'s.
pub fn setIndex(cfg: *Config, s: Setting, i: usize) void {
    switch (s) {
        inline else => |t| {
            const name = @tagName(t);
            const T = @FieldType(Config, name);
            const tag = choices(t)[i].tag;
            @field(cfg, name) = switch (@typeInfo(T)) {
                .@"enum" => std.meta.stringToEnum(T, tag) orelse return,
                .bool => std.mem.eql(u8, tag, "on"),
                .int => std.fmt.parseInt(T, tag, 10) catch return,
                else => unreachable,
            };
        },
    }
}

/// What `cfg` has for `s`, by alttpr.com's name.
pub fn valueName(cfg: Config, s: Setting) []const u8 {
    return choices(s)[index(cfg, s)].name;
}

pub fn shortValueName(cfg: Config, s: Setting) []const u8 {
    return choices(s)[index(cfg, s)].shortName();
}

/// Whether `a` and `b` make the same choices (what's worked out from them
/// aside).
pub fn sameChoices(a: Config, b: Config) bool {
    inline for (comptime std.enums.values(Setting)) |s| {
        if (!std.meta.eql(@field(a, @tagName(s)), @field(b, @tagName(s)))) return false;
    }
    return true;
}

// ---------------------------------------------------------------- presets

/// alttpr.com's presets (config/alttp.php), in the start menu's order.
pub const Preset = enum {
    default,
    beginner,
    veetorp,
    crosskeys,
    quick,
    nightmare,

    pub fn config(p: Preset) Config {
        return switch (p) {
            .default => .{},
            .beginner => .{ .mode = .standard, .item_placement = .basic, .accessibility = .locations, .hints = false, .weapons = .assured },
            .veetorp => .{ .glitches = .overworld, .item_placement = .basic, .accessibility = .locations, .goal = .fast_ganon },
            .crosskeys => .{ .dungeon_items = .full, .accessibility = .locations, .goal = .fast_ganon, .entrance_shuffle = .crossed },
            .quick => .{ .item_placement = .basic, .accessibility = .none, .goal = .fast_ganon, .crystals_tower = 0, .crystals_ganon = 0, .hints = false, .weapons = .assured },
            .nightmare => .{ .entrance_shuffle = .insanity, .mode = .inverted, .dungeon_items = .full, .accessibility = .none, .boss_shuffle = .random, .hints = false, .weapons = .swordless, .item_pool = .expert, .item_functionality = .expert, .enemy_shuffle = .random, .enemy_damage = .random, .enemy_health = .expert },
        };
    }

    /// alttpr.com's name for it.
    pub fn name(p: Preset) []const u8 {
        return switch (p) {
            .default => "Default",
            .beginner => "Beginner",
            .veetorp => "OWG (Veetorp's Favorite)",
            .crosskeys => "Crosskeys",
            .quick => "Super Quick",
            .nightmare => "Nightmare",
        };
    }

    /// A shorter one, in plain ASCII, for the retro menu and the file
    /// select.
    pub fn shortName(p: Preset) []const u8 {
        return switch (p) {
            .veetorp => "OWG (Veetorp)",
            else => name(p),
        };
    }

};

/// The preset `cfg` is, or null when it's none of them (alttpr.com's
/// Custom).
pub fn presetOf(cfg: Config) ?Preset {
    for (std.enums.values(Preset)) |p| {
        if (sameChoices(cfg, p.config())) return p;
    }
    return null;
}

/// The preset's name, or Custom.
pub fn presetName(cfg: Config) []const u8 {
    return if (presetOf(cfg)) |p| p.name() else "Custom";
}

pub fn presetShortName(cfg: Config) []const u8 {
    return if (presetOf(cfg)) |p| p.shortName() else "Custom";
}

/// A short tag for `cfg`, for a file name: a preset's ("beginner"), or
/// "custom-" and six hex digits that tell one set of choices from another.
pub fn fileTag(buf: []u8, cfg: Config) ![]const u8 {
    if (presetOf(cfg)) |p| return std.fmt.bufPrint(buf, "{s}", .{@tagName(p)});
    var bytes: [std.enums.values(Setting).len]u8 = undefined;
    for (std.enums.values(Setting), 0..) |s, i| bytes[i] = @intCast(index(cfg, s));
    const h = std.hash.Crc32.hash(&bytes) & 0xffffff;
    return std.fmt.bufPrint(buf, "custom-{x:0>6}", .{h});
}

// ------------------------------------------------------------------ tests

const testing = std.testing;

test "every value a setting can have is one of its choices, and back" {
    inline for (comptime std.enums.values(Setting)) |s| {
        const T = @FieldType(Config, @tagName(s));
        switch (@typeInfo(T)) {
            .@"enum" => {
                try testing.expectEqual(std.enums.values(T).len, choices(s).len);
                for (std.enums.values(T)) |v| {
                    var cfg = Config{};
                    @field(cfg, @tagName(s)) = v;
                    var back = Config{};
                    setIndex(&back, s, index(cfg, s));
                    try testing.expectEqual(v, @field(back, @tagName(s)));
                }
            },
            else => for (0..choices(s).len) |i| {
                var cfg = Config{};
                setIndex(&cfg, s, i);
                try testing.expectEqual(i, index(cfg, s));
            },
        }
    }
}

test "the presets are alttpr.com's, and anything else is custom" {
    try testing.expectEqual(@as(?Preset, .default), presetOf(.{}));
    try testing.expectEqualStrings("Default", presetName(.{}));
    for (std.enums.values(Preset)) |p| try testing.expectEqual(@as(?Preset, p), presetOf(p.config()));
    try testing.expectEqual(@as(?Preset, null), presetOf(.{ .hints = false }));
    try testing.expectEqualStrings("Custom", presetName(.{ .hints = false }));
    // What's worked out from the choices doesn't count.
    try testing.expectEqual(@as(?Preset, .default), presetOf(.{ .legacy_v1 = true }));
    try testing.expectEqualStrings("Fast Ganon", valueName(Preset.quick.config(), .goal));
    try testing.expectEqualStrings("0 Crystals", valueName(Preset.quick.config(), .crystals_tower));
    try testing.expectEqualStrings("Keysanity", valueName(Preset.nightmare.config(), .dungeon_items));
}

test "file tags are short, and tell custom settings apart" {
    var a: [32]u8 = undefined;
    var b: [32]u8 = undefined;
    try testing.expectEqualStrings("beginner", try fileTag(&a, Preset.beginner.config()));
    const x = try fileTag(&a, .{ .hints = false });
    const y = try fileTag(&b, .{ .boss_shuffle = .full });
    try testing.expect(std.mem.startsWith(u8, x, "custom-") and x.len == 13);
    try testing.expect(!std.mem.eql(u8, x, y));
}
