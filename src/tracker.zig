//! The item tracker for randomizer runs. What the player has is read from
//! the game's own save data in work ram every frame, so it keeps itself up
//! to date; everything it draws comes out of the seed ROM (or, for the
//! built-in randomizer, the asset file: tracker_native.zig), so it looks
//! like the game and ships no art.
//!
//! Two layouts, drawn at any scale. Large puts the items and the dungeons'
//! tiles on the left and both world maps stacked on the right; compact is
//! the narrow one, with a row a dungeon and the maps side by side. Nearly
//! every part can be switched off or changed in [Randomizer]. The separate
//! window, the overlay and the built-in randomizer's full-screen view all
//! draw it (the overlay leaves the maps out, since it sits on top of the
//! game).
//!
//! When the seed's logic is known (the built-in randomizer's), the markers
//! and dungeons are colored by it: green when everything left is in logic,
//! amber when some is, red when none is, grey when nothing's left. The
//! built-in randomizer's tracker can be pointed at, too: a marker or a
//! dungeon lists its checks, a click marks a marker done, and the prizes
//! and medallions take guesses until they're known (Marks, Hits).
const std = @import("std");
const data = @import("tracker_data.zig");
const hud = @import("hud_tables.zig");
const seed_info = @import("seed_info.zig");

/// Where the tracker goes: over the game, in a window of its own, or
/// nowhere. (It went beside the game once; the ini's "panel" from then is
/// over it now.)
pub const Mode = enum {
    off,
    overlay,
    window,

    pub fn next(self: Mode) Mode {
        return switch (self) {
            .off => .overlay,
            .overlay => .window,
            .window => .off,
        };
    }

    pub fn label(self: Mode) []const u8 {
        return switch (self) {
            .off => "TRACKER OFF",
            .overlay => "TRACKER: OVERLAY",
            .window => "TRACKER: WINDOW",
        };
    }

    pub fn fromName(name: []const u8) ?Mode {
        if (std.ascii.eqlIgnoreCase(name, "panel")) return .overlay;
        const info = @typeInfo(Mode).@"enum";
        inline for (info.field_names, info.field_values) |field_name, value| {
            if (std.ascii.eqlIgnoreCase(name, field_name)) return @fromBackingInt(@intCast(value));
        }
        return null;
    }
};

// ------------------------------------------------------------ graphics

/// What the tracker draws with, decoded once.
pub const Gfx = struct {
    /// The inventory's 2bpp tiles as pixels 0..3, 64 to a tile; 384 tiles in
    /// the order the game loads them to vram.
    tiles: [384 * 64]u8 = @splat(0),
    /// The HUD's eight four-color palettes, as 0xRRGGBB.
    hud: [8][4]u32 = @splat(@splat(0)),
    have_icons: bool = false,
    /// Both world maps, 256x256: the middle of the mode 7 plane, where the
    /// world is (the rest is clouds).
    map: [2][256 * 256]u32 = @splat(@splat(0)),
    have_maps: bool = false,
    /// The maps shrunk to the size they were last drawn at.
    scaled: [2][256 * 256]u32 = @splat(@splat(0)),
    scaled_n: usize = 0,
};

/// Box-filters both maps to n x n (n <= 256), once per size.
fn scaleMaps(gfx: *Gfx, n: usize) void {
    if (gfx.scaled_n == n) return;
    for (0..2) |w| {
        for (0..n) |py| {
            for (0..n) |px| {
                const sx0 = px * 256 / n;
                const sy0 = py * 256 / n;
                const sx1 = @max(sx0 + 1, (px + 1) * 256 / n);
                const sy1 = @max(sy0 + 1, (py + 1) * 256 / n);
                var r: u32 = 0;
                var g: u32 = 0;
                var b: u32 = 0;
                var cnt: u32 = 0;
                for (sy0..sy1) |sy| {
                    for (sx0..sx1) |sx| {
                        const c = gfx.map[w][sy * 256 + sx];
                        r += c >> 16;
                        g += (c >> 8) & 0xff;
                        b += c & 0xff;
                        cnt += 1;
                    }
                }
                // A little darker, so the markers stand out.
                gfx.scaled[w][py * n + px] = blend((r / cnt) << 16 | (g / cnt) << 8 | (b / cnt), 0, 60);
            }
        }
    }
    gfx.scaled_n = n;
}

fn snesColor(c: u16) u32 {
    const r: u32 = c & 31;
    const g: u32 = (c >> 5) & 31;
    const b: u32 = (c >> 10) & 31;
    return (r << 3 | r >> 2) << 16 | (g << 3 | g >> 2) << 8 | (b << 3 | b >> 2);
}

/// What the tracker draws with, out of the asset file: the same pictures a
/// seed ROM has.
pub const Parts = struct {
    /// The inventory's 2bpp tiles: 384 of them, 16 bytes each, in the order
    /// the game loads them to vram. Null draws plain boxes instead.
    hud_chr: ?*const [384 * 16]u8,
    /// The HUD's first 32 colors (eight four-color palettes), as the SNES
    /// has them.
    hud_pal: [32]u16,
    /// The world map: its 256 mode 7 tiles of 64 bytes, the light world's
    /// 64x64 tilemap in four 32x32 quarters, the dark world's 32x32 middle,
    /// and 128 colors for each world. Null draws plain squares instead.
    map: ?struct {
        chr: *const [256 * 64]u8,
        light: *const [4 * 1024]u8,
        dark: *const [1024]u8,
        pal: [2][128]u16,
    },
};

/// Decodes the icons and maps from `parts`.
pub fn loadGfxFrom(gfx: *Gfx, parts: Parts) void {
    gfx.* = .{};
    if (parts.hud_chr) |chr| {
        for (0..384) |t| {
            for (0..8) |y| {
                const d0 = chr[t * 16 + y * 2];
                const d1 = chr[t * 16 + y * 2 + 1];
                for (0..8) |x| {
                    const sh: u3 = @intCast(7 - x);
                    gfx.tiles[t * 64 + y * 8 + x] = ((d0 >> sh) & 1) | ((d1 >> sh) & 1) << 1;
                }
            }
        }
        for (0..8) |p| {
            for (1..4) |j| gfx.hud[p][j] = snesColor(parts.hud_pal[p * 4 + j]);
        }
        gfx.have_icons = true;
    }

    const m = parts.map orelse return;
    var tilemap: [2][64 * 64]u8 = undefined;
    for (0..4) |q| {
        const x0 = (q & 1) * 32;
        const y0 = (q >> 1) * 32;
        for (0..32) |row| {
            for (0..32) |col| tilemap[0][(y0 + row) * 64 + x0 + col] = m.light[q * 1024 + row * 32 + col];
        }
    }
    tilemap[1] = tilemap[0];
    for (0..32) |row| {
        for (0..32) |col| tilemap[1][(16 + row) * 64 + 16 + col] = m.dark[row * 32 + col];
    }
    for (0..2) |w| {
        var pal: [128]u32 = undefined;
        for (&pal, 0..) |*p, i| p.* = snesColor(m.pal[w][i]);
        for (0..256) |yy| {
            for (0..256) |xx| {
                const x = xx + 128;
                const y = yy + 128;
                const tile: usize = tilemap[w][(y / 8) * 64 + x / 8];
                const idx = m.chr[tile * 64 + (y % 8) * 8 + x % 8];
                gfx.map[w][yy * 256 + xx] = pal[idx & 0x7f];
            }
        }
    }
    gfx.have_maps = true;
}

// --------------------------------------------------------------- state

/// What the player has, read from the save data ($7EF000 on).
pub const State = struct {
    save: *const [0x500]u8,

    fn at(self: State, off: u16) u8 {
        return self.save[off];
    }

    pub fn has(self: State, c: data.Check) bool {
        return self.save[c.off] & c.mask != 0;
    }

    fn done(self: State, checks: []const data.Check) usize {
        var n: usize = 0;
        for (checks) |c| {
            if (self.has(c)) n += 1;
        }
        return n;
    }

    fn inWorldDark(self: State) bool {
        return self.at(0x3ca) & 0x40 != 0;
    }
};

pub fn stateFrom(work_ram: *const [0x20000]u8) State {
    return .{ .save = work_ram[0xf000..][0..0x500] };
}

// ------------------------------------------------------------- drawing

/// Where the tracker draws: 0x00RRGGBB pixels, `pitch` pixels a row, and a
/// whole-number scale from layout units to pixels.
pub const Canvas = struct {
    px: [*]u32,
    pitch: usize,
    w: usize,
    h: usize,
    scale: usize,
    /// 0..256: how much of the tracker shows over what's already there.
    alpha: u32 = 256,

    /// A pixel in layout units.
    pub fn put2(self: Canvas, x: usize, y: usize, rgb: u32) void {
        self.rect(x, y, 1, 1, rgb);
    }

    pub fn put(self: Canvas, x: usize, y: usize, rgb: u32) void {
        if (x >= self.w or y >= self.h) return;
        const p = &self.px[y * self.pitch + x];
        if (self.alpha >= 256) {
            p.* = rgb;
        } else {
            p.* = blend(p.*, rgb, self.alpha);
        }
    }

    /// Fills a rectangle given in layout units.
    fn rect(self: Canvas, x: usize, y: usize, w: usize, h: usize, rgb: u32) void {
        for (y * self.scale..(y + h) * self.scale) |py| {
            for (x * self.scale..(x + w) * self.scale) |px| self.put(px, py, rgb);
        }
    }
};

fn blend(a: u32, b: u32, t: u32) u32 {
    var out: u32 = 0;
    inline for (.{ 16, 8, 0 }) |sh| {
        const ca = (a >> sh) & 0xff;
        const cb = (b >> sh) & 0xff;
        out |= ((ca * (256 - t) + cb * t) >> 8) << sh;
    }
    return out;
}

fn dim(rgb: u32) u32 {
    return blend(rgb, 0x101010, kDimmed);
}

/// How far toward the dark a picture is taken: missing items all the way,
/// guesses part of it.
const kDimmed: u32 = 190;
const kGhost: u32 = 100;

// ------------------------------------------------------------- options

/// Everything about the tracker a player can choose, from [Randomizer] in
/// zelda3.ini. The defaults are what a first-time player sees.
pub const Options = struct {
    size: Size = .large,
    items: bool = true,
    dungeons: bool = true,
    maps: Maps = .both,
    names: Names = .full,
    keys: bool = true,
    /// Big key, map and compass.
    dungeon_items: bool = true,
    bosses: bool = true,
    prizes: Prizes = .map,
    /// Which medallion Misery Mire and Turtle Rock want: a spoiler, so off.
    medallions: bool = false,
    counter: bool = true,
    missing: Missing = .dim,
    cleared: Cleared = .grey,
    markers: Markers = .large,
    background: Background = .dark,
    /// The overlay's opacity, in percent.
    opacity: u8 = 80,
    corner: Corner = .bottom_right,
    /// Small draws the overlay a pixel a unit, large two to a unit.
    overlay_size: OverlaySize = .small,
    legend: bool = true,
    /// Colors for what's in logic, when the tracker knows the seed's logic
    /// (the built-in randomizer's); off, or for a seed it doesn't know, the
    /// colors only say what's been looked at.
    logic: bool = true,
    /// The layout in a window of its own, which can be as tall as it likes.
    window_size: Size = .big,
    /// The controller trigger that brings the built-in randomizer's
    /// tracker up over the whole picture, pausing the game, and puts it
    /// away again. The SNES pad has no triggers, so the game never misses it.
    button: Button = .r2,

    /// Big: the items and the dungeons side by side, and the two maps under
    /// them at almost twice the large layout's size: the game's own shape,
    /// for a window or the whole picture.
    pub const Size = enum { large, compact, big };
    pub const Maps = enum { both, current, off };
    pub const Names = enum { full, short };
    pub const Prizes = enum { map, always, off };
    pub const Missing = enum { dim, hide };
    pub const Cleared = enum { grey, hide };
    pub const Markers = enum { large, small };
    pub const Background = enum { dark, black, green, magenta };
    pub const Corner = enum { bottom_right, bottom_left, top_right, top_left };
    pub const OverlaySize = enum { small, large };
    pub const Button = enum { r2, l2, off };

    /// Sets one option from its zelda3.ini key (TrackerSize and so on) and
    /// value. False when either isn't one of ours.
    pub fn set(self: *Options, key: []const u8, value: []const u8) bool {
        const kPrefix = "Tracker";
        if (key.len <= kPrefix.len or !std.ascii.startsWithIgnoreCase(key, kPrefix)) return false;
        const name = key[kPrefix.len..];
        // Which side of the game the panel went on, when there was one.
        if (std.ascii.eqlIgnoreCase(name, "Side")) return true;
        inline for (.{
            .{ "Size", "size" },
            .{ "Items", "items" },              .{ "Dungeons", "dungeons" },
            .{ "Maps", "maps" },                .{ "Names", "names" },
            .{ "Keys", "keys" },                .{ "DungeonItems", "dungeon_items" },
            .{ "Bosses", "bosses" },            .{ "Prizes", "prizes" },
            .{ "Medallions", "medallions" },    .{ "Counter", "counter" },
            .{ "Missing", "missing" },          .{ "Cleared", "cleared" },
            .{ "Markers", "markers" },          .{ "Background", "background" },
            .{ "Opacity", "opacity" },          .{ "Corner", "corner" },
            .{ "OverlaySize", "overlay_size" }, .{ "Legend", "legend" },
            .{ "Logic", "logic" },              .{ "WindowSize", "window_size" },
            .{ "Button", "button" },
        }) |entry| {
            if (std.ascii.eqlIgnoreCase(name, entry[0])) {
                const field = &@field(self, entry[1]);
                const T = @TypeOf(field.*);
                const v = std.mem.trim(u8, value, " \t%");
                switch (@typeInfo(T)) {
                    .bool => field.* = parseBool(v) orelse return false,
                    .int => field.* = @intCast(std.math.clamp(std.fmt.parseInt(i32, v, 10) catch return false, 0, 100)),
                    .@"enum" => field.* = enumByName(T, v) orelse return false,
                    else => unreachable,
                }
                return true;
            }
        }
        return false;
    }

    /// These options brought up over the whole picture: the big layout,
    /// which is the game's shape.
    pub fn forFullScreen(self: Options) Options {
        var o = self;
        o.size = .big;
        return o;
    }

    /// These options in a window of its own.
    pub fn forWindow(self: Options) Options {
        var o = self;
        o.size = self.window_size;
        return o;
    }
};

fn parseBool(v: []const u8) ?bool {
    for ([_][]const u8{ "1", "true", "on", "yes" }) |s| if (std.ascii.eqlIgnoreCase(v, s)) return true;
    for ([_][]const u8{ "0", "false", "off", "no" }) |s| if (std.ascii.eqlIgnoreCase(v, s)) return false;
    return null;
}

/// An enum value by name, with - standing in for _ the way the ini writes it.
fn enumByName(comptime T: type, v: []const u8) ?T {
    const info = @typeInfo(T).@"enum";
    inline for (info.field_names, info.field_values) |name, value| {
        if (name.len == v.len) {
            var same = true;
            for (name, v) |a, b| {
                const bb = if (b == '-') '_' else std.ascii.toLower(b);
                if (a != bb) same = false;
            }
            if (same) return @fromBackingInt(@intCast(value));
        }
    }
    return null;
}

// --------------------------------------------------------------- logic

/// Which of each marker's checks are in logic: bit i for its check i, by
/// data.kLocations and data.kDungeons. The built-in randomizer fills it in
/// (tracker_native.zig).
pub const Logic = struct {
    loc: [data.kLocations.len]u32 = @splat(0),
    dungeon: [data.kDungeons.len]u32 = @splat(0),
    /// Whether each dungeon's prize (its boss, or Agahnim) can be had in
    /// logic, null where it has none.
    prize: [data.kDungeons.len]?bool = @splat(null),
};

/// How a marker or a dungeon stands, which is its color.
pub const Status = enum {
    /// Nothing left: every check done, or the lot marked by hand.
    done,
    /// Everything left is in logic.
    all,
    /// Some of what's left is.
    some,
    /// None of it is yet.
    none,
    /// Without logic: nothing looked at yet.
    todo,
    /// Without logic: some of it looked at.
    partial,
};

/// The status of `total` checks with `done` of them done and `in_logic` of
/// the rest in logic, with logic `known` or not.
pub fn status(total: usize, done: usize, in_logic: usize, known: bool) Status {
    if (done >= total) return .done;
    if (!known) return if (done == 0) .todo else .partial;
    if (in_logic >= total - done) return .all;
    return if (in_logic == 0) .none else .some;
}

/// One check, as a tooltip lists it.
pub const CheckState = enum { done, marked, in_logic, out, unknown };

/// The checks a marker or dungeon has, and how many are done and in logic.
pub const Tally = struct {
    total: usize = 0,
    done: usize = 0,
    /// Of those not done.
    logic: usize = 0,

    pub fn left(self: Tally) usize {
        return self.total - self.done;
    }

    fn add(self: *Tally, other: Tally) void {
        self.total += other.total;
        self.done += other.done;
        self.logic += other.logic;
    }
};

fn tallyOf(st: State, checks: []const data.Check, bits: u32, marked: bool) Tally {
    var t = Tally{ .total = checks.len };
    for (checks, 0..) |ck, i| {
        if (marked or st.has(ck)) {
            t.done += 1;
        } else if (i < 32 and (bits >> @intCast(i)) & 1 != 0) {
            t.logic += 1;
        }
    }
    return t;
}

fn stateOf(st: State, ck: data.Check, bits: u32, i: usize, marked: bool, known: bool) CheckState {
    if (st.has(ck)) return .done;
    if (marked) return .marked;
    if (!known) return .unknown;
    return if (i < 32 and (bits >> @intCast(i)) & 1 != 0) .in_logic else .out;
}

// --------------------------------------------------------------- marks

/// A guess at a dungeon's prize, which a click on its prize goes through
/// until the real one's known.
pub const PrizeGuess = enum(u8) {
    unknown,
    green_pendant,
    /// The blue or the red: either does the same.
    pendant,
    crystal,
    /// Crystal 5 or 6, the two the Pyramid Fairy wants.
    red_crystal,

    pub fn next(self: PrizeGuess) PrizeGuess {
        return switch (self) {
            .unknown => .green_pendant,
            .green_pendant => .pendant,
            .pendant => .crystal,
            .crystal => .red_crystal,
            .red_crystal => .unknown,
        };
    }
};

/// The next guess at a medallion.
pub fn nextMedallion(m: seed_info.Medallion) seed_info.Medallion {
    return switch (m) {
        .unknown => .bombos,
        .bombos => .ether,
        .ether => .quake,
        .quake => .unknown,
    };
}

/// What the player's marked by hand: map markers checked, and guesses at
/// the prizes and the two medallions. They belong to the file being played
/// (tracker_native.zig keeps them beside its save).
pub const Marks = struct {
    loc: [data.kLocations.len]bool = @splat(false),
    dungeon: [data.kDungeons.len]bool = @splat(false),
    prize: [seed_info.kPrizeDungeons.len]PrizeGuess = @splat(.unknown),
    /// Misery Mire's and Turtle Rock's.
    medallion: [2]seed_info.Medallion = @splat(.unknown),

    /// The marks as a few lines of text, for seed `seed`, in `out`.
    pub fn write(self: *const Marks, seed: u64, out: []u8) []const u8 {
        var w = std.Io.Writer.fixed(out);
        w.print("# The tracker's marks for this file: map checks marked by hand, and\n# guesses at prizes and medallions. Safe to delete.\nseed={d}\n", .{seed}) catch return w.buffered();
        for (data.kLocations, self.loc) |l, on| {
            if (on) w.print("checked={s}\n", .{l.name}) catch break;
        }
        for (data.kDungeons, self.dungeon) |d, on| {
            if (on) w.print("checked={s}\n", .{d.name}) catch break;
        }
        for (self.prize, 0..) |p, i| {
            if (p != .unknown) w.print("prize={s}:{s}\n", .{ data.kDungeons[i].name, enumText(p) }) catch break;
        }
        for (self.medallion, [2]usize{ kMireIndex, kTurtleIndex }) |m, di| {
            if (m != .unknown) w.print("medallion={s}:{s}\n", .{ data.kDungeons[di].name, @tagName(m) }) catch break;
        }
        return w.buffered();
    }

    /// Marks read back from what write wrote, and the seed they're for.
    /// Lines it doesn't know are left out; null when there's no seed line.
    pub fn parse(text_in: []const u8) ?struct { seed: u64, marks: Marks } {
        var m = Marks{};
        var seed: ?u64 = null;
        var lines = std.mem.tokenizeAny(u8, text_in, "\r\n");
        while (lines.next()) |raw| {
            const line = std.mem.trim(u8, raw, " \t");
            if (line.len == 0 or line[0] == '#') continue;
            const eq = std.mem.indexOfScalar(u8, line, '=') orelse continue;
            const key = line[0..eq];
            const value = line[eq + 1 ..];
            if (std.mem.eql(u8, key, "seed")) {
                seed = std.fmt.parseInt(u64, value, 10) catch continue;
            } else if (std.mem.eql(u8, key, "checked")) {
                for (data.kLocations, 0..) |l, i| {
                    if (std.mem.eql(u8, l.name, value)) m.loc[i] = true;
                }
                for (data.kDungeons, 0..) |d, i| {
                    if (std.mem.eql(u8, d.name, value)) m.dungeon[i] = true;
                }
            } else if (std.mem.eql(u8, key, "prize") or std.mem.eql(u8, key, "medallion")) {
                const colon = std.mem.lastIndexOfScalar(u8, value, ':') orelse continue;
                const di = dungeonNamed(value[0..colon]) orelse continue;
                const what = value[colon + 1 ..];
                if (key[0] == 'p') {
                    if (di < m.prize.len) m.prize[di] = enumByName(PrizeGuess, what) orelse continue;
                } else {
                    const mi = medallionIndex(di) orelse continue;
                    m.medallion[mi] = enumByName(seed_info.Medallion, what) orelse continue;
                }
            }
        }
        return .{ .seed = seed orelse return null, .marks = m };
    }
};

/// An enum's name the way the ini writes them, - for _.
fn enumText(v: anytype) []const u8 {
    return switch (v) {
        inline else => |t| comptime blk: {
            const name = @tagName(t);
            var out: [name.len]u8 = undefined;
            for (name, 0..) |ch, i| out[i] = if (ch == '_') '-' else ch;
            const final = out;
            break :blk &final;
        },
    };
}

fn dungeonNamed(name: []const u8) ?usize {
    for (data.kDungeons, 0..) |d, i| {
        if (std.mem.eql(u8, d.name, name)) return i;
    }
    return null;
}

const kMireIndex = 8;
const kTurtleIndex = 9;
const kTowerIndex = 10;

/// Which of the two medallion dungeons data.kDungeons' `di` is.
fn medallionIndex(di: usize) ?usize {
    return switch (di) {
        kMireIndex => 0,
        kTurtleIndex => 1,
        else => null,
    };
}

// --------------------------------------------------------------- mouse

/// A part of the tracker that a pointer can be over.
pub const Hit = union(enum) {
    /// A check's marker on a map, by data.kLocations.
    loc: u8,
    /// A dungeon's marker on a map, by data.kDungeons.
    dungeon_marker: u8,
    /// A dungeon's row, by data.kDungeons.
    dungeon: u8,
    /// A dungeon's prize, by data.kDungeons.
    prize: u8,
    /// Misery Mire's (0) or Turtle Rock's (1) medallion.
    medallion: u8,
    /// A line of the full-screen tracker's settings page.
    setting: u8,

    /// The dungeon it's about, if it's about one.
    pub fn dungeonOf(self: Hit) ?usize {
        return switch (self) {
            .dungeon_marker, .dungeon, .prize => |d| d,
            .medallion => |m| if (m == 0) kMireIndex else kTurtleIndex,
            .loc, .setting => null,
        };
    }
};

/// Where a part was drawn, in layout units.
pub const Region = struct { x: u16 = 0, y: u16 = 0, w: u16 = 0, h: u16 = 0, hit: Hit };

/// The parts drawn last time, so a pointer can be matched to them.
pub const Hits = struct {
    pub const kMax = 192;
    list: [kMax]Region = undefined,
    n: usize = 0,

    pub fn clear(self: *Hits) void {
        self.n = 0;
    }

    pub fn add(self: *Hits, x: usize, y: usize, w: usize, h: usize, hit: Hit) void {
        if (self.n == kMax) return;
        self.list[self.n] = .{ .x = @intCast(x), .y = @intCast(y), .w = @intCast(w), .h = @intCast(h), .hit = hit };
        self.n += 1;
    }

    /// What's at `x`, `y` (layout units): of the parts there, the one drawn
    /// last, which is the one on top.
    pub fn at(self: *const Hits, x: f32, y: f32) ?Region {
        var i = self.n;
        while (i > 0) {
            i -= 1;
            const r = self.list[i];
            const rx: f32 = @floatFromInt(r.x);
            const ry: f32 = @floatFromInt(r.y);
            if (x >= rx and y >= ry and x < rx + @as(f32, @floatFromInt(r.w)) and y < ry + @as(f32, @floatFromInt(r.h))) return r;
        }
        return null;
    }
};

/// What a tooltip says: a title, and a line a check with how it stands.
pub const Tooltip = struct {
    pub const kMaxLines = 28;
    pub const kMaxText = 44;
    pub const Line = struct { buf: [kMaxText]u8 = undefined, len: usize = 0, state: ?CheckState = null };

    title_buf: [kMaxText]u8 = undefined,
    title_len: usize = 0,
    lines: [kMaxLines]Line = undefined,
    n: usize = 0,

    pub fn setTitle(self: *Tooltip, s: []const u8) void {
        self.title_len = @min(s.len, kMaxText);
        @memcpy(self.title_buf[0..self.title_len], s[0..self.title_len]);
    }

    /// A line, with a check's state for its color, or none for a note.
    pub fn add(self: *Tooltip, s: []const u8, state: ?CheckState) void {
        if (self.n == kMaxLines) return;
        const n = @min(s.len, kMaxText);
        self.lines[self.n] = .{ .len = n, .state = state };
        @memcpy(self.lines[self.n].buf[0..n], s[0..n]);
        self.n += 1;
    }

    pub fn title(self: *const Tooltip) []const u8 {
        return self.title_buf[0..self.title_len];
    }
};

// ------------------------------------------------------------- context

/// What the tracker draws from: the graphics, the save data, the options
/// and, when the seed could be read, what it says about itself.
pub const Context = struct {
    gfx: *Gfx,
    st: State,
    opts: Options = .{},
    info: ?*const seed_info.Info = null,
    /// Where the map's markers are when they've moved from where
    /// tracker_data.zig has them: the built-in randomizer's entrance
    /// shuffle puts a cave's or dungeon's marker at the door that leads to
    /// it now (tracker_native.zig).
    places: ?*const Places = null,
    /// Which checks are in logic, when that's known.
    logic: ?*const Logic = null,
    /// What the player's marked by hand.
    marks: ?*const Marks = null,
    /// Filled in with where the parts a pointer can pick were drawn.
    hits: ?*Hits = null,
    /// The part under the pointer, which is lit up, and what to say about
    /// it beside it.
    hover: ?Region = null,
    tooltip: ?*const Tooltip = null,

    /// The logic, when it's known and the options want its colors.
    fn reach(self: Context) ?*const Logic {
        return if (self.opts.logic) self.logic else null;
    }

    fn addHit(self: Context, x: usize, y: usize, w: usize, h: usize, hit: Hit) void {
        if (self.hits) |hs| hs.add(x, y, w, h, hit);
    }

    fn lit(self: Context, hit: Hit) bool {
        const h = self.hover orelse return false;
        return std.meta.eql(h.hit, hit);
    }

    /// The dungeon whose row or marker the pointer's over, which both light.
    fn litDungeon(self: Context) ?usize {
        const h = self.hover orelse return null;
        return h.hit.dungeonOf();
    }

    pub fn locTally(self: Context, li: usize) Tally {
        const bits = if (self.reach()) |l| l.loc[li] else 0;
        const marked = if (self.marks) |m| m.loc[li] else false;
        return tallyOf(self.st, data.kLocations[li].checks, bits, marked);
    }

    pub fn dungeonTally(self: Context, di: usize) Tally {
        const bits = if (self.reach()) |l| l.dungeon[di] else 0;
        const marked = if (self.marks) |m| m.dungeon[di] else false;
        return tallyOf(self.st, data.kDungeons[di].checks, bits, marked);
    }

    /// How check `i` of marker `li` stands, for its tooltip.
    pub fn locCheck(self: Context, li: usize, i: usize) CheckState {
        const bits = if (self.reach()) |l| l.loc[li] else 0;
        const marked = if (self.marks) |m| m.loc[li] else false;
        return stateOf(self.st, data.kLocations[li].checks[i], bits, i, marked, self.reach() != null);
    }

    pub fn dungeonCheck(self: Context, di: usize, i: usize) CheckState {
        const bits = if (self.reach()) |l| l.dungeon[di] else 0;
        const marked = if (self.marks) |m| m.dungeon[di] else false;
        return stateOf(self.st, data.kDungeons[di].checks[i], bits, i, marked, self.reach() != null);
    }

    /// Every check left, and how many of them are in logic.
    pub fn totals(self: Context) Tally {
        var t = Tally{};
        for (0..data.kLocations.len) |i| t.add(self.locTally(i));
        for (0..data.kDungeons.len) |i| t.add(self.dungeonTally(i));
        return t;
    }
};

/// A marker's spot: which map, and where on it in percent.
pub const Place = struct { world: data.World, x: f32, y: f32 };

/// Each marker's spot, by data.kLocations and data.kDungeons, or null for
/// where tracker_data.zig has it.
pub const Places = struct {
    loc: [data.kLocations.len]?Place = @splat(null),
    dungeon: [data.kDungeons.len]?Place = @splat(null),
};

// ------------------------------------------------------------- layout

/// The large and compact layouts are as tall as the game.
pub const kHeight = 224;
pub const kCompactWidth = 192;
/// The large layout: items and dungeons on the left, the maps on the right.
pub const kLeftWidth = 180;
pub const kMapsWidth = 110;
pub const kMaxWidth = kLeftWidth + kMapsWidth;
/// The big layout: the large layout's left column and its dungeons side by
/// side on top, both maps under them.
pub const kBigWidth = 2 * kLeftWidth + 2;
const kBigTop = 128;
const kBigMap = 178;
const kBigMapsH = 8 + kBigMap + 3;
pub const kBigHeight = kBigTop + kBigMapsH;

const Size2 = struct { w: usize, h: usize };

/// The dungeons in two columns of seven, the Light World's down the left
/// and the Dark World's down the right, by data.kDungeons; the spare spot
/// holds the totals.
const kDungeonOrder = [14]?u8{ 11, 0, 1, 2, 12, 10, null, 3, 4, 5, 6, 7, 8, 9 };
const kRows = 7;

/// The large layout's dungeon tiles, and how far apart they are.
const kTileW = 89;
const kTileH = 17;
/// The compact layout's dungeon rows.
const kRowW = 95;
const kRowH = 7;

/// The large layout's names, when they're wanted in full: short enough
/// for a tile.
const kMidNames = [data.kDungeons.len][]const u8{
    "EASTERN", "DESERT", "HERA",   "DARKNESS", "SWAMP",  "SKULL",   "THIEVES",
    "ICE",     "MIRE",   "TURTLE", "GANON'S",  "CASTLE", "AGAHNIM",
};

/// How big the tracker is drawn with these options, in layout units:
/// the window and the full-screen view with maps, the overlay without.
pub fn size(o: Options, with_maps: bool) Size2 {
    const maps = with_maps and o.maps != .off;
    switch (o.size) {
        .compact => return .{ .w = kCompactWidth, .h = if (maps) kHeight else @max(compactHeight(o), 20) },
        .large => {
            const left = o.items or o.dungeons or o.counter or !maps;
            const w: usize = (if (left) @as(usize, kLeftWidth) else 0) + (if (maps) @as(usize, kMapsWidth) else 0);
            return .{ .w = w, .h = if (maps) kHeight else @max(leftHeight(o), 20) };
        },
        .big => {
            const top: usize = if (o.items or o.dungeons or o.counter) kBigTop else 0;
            return .{ .w = kBigWidth, .h = @max(top + (if (maps) @as(usize, kBigMapsH) else 0), 20) };
        },
    }
}

/// How far down the large layout's left column goes.
fn leftHeight(o: Options) usize {
    var y: usize = 1;
    if (o.counter) y += 10;
    if (o.items) y += 82;
    if (o.dungeons) y += kRows * (kTileH + 1);
    return y;
}

/// How far down the compact layout goes above its maps.
fn compactHeight(o: Options) usize {
    var y: usize = 1;
    if (o.items) y += 4 * 19 + 1;
    if (o.dungeons) {
        y += kRows * (kRowH + 1) + 1;
    } else if (o.counter) {
        y += kRowH + 2;
    }
    return y;
}

// ------------------------------------------------------------- drawing

const Palette = struct { bg: u32, cell: u32, cell_on: u32, cell_lit: u32 };

fn palette(b: Options.Background) Palette {
    return switch (b) {
        .dark => .{ .bg = 0x10141c, .cell = 0x1c2230, .cell_on = 0x2c3850, .cell_lit = 0x3c4c6c },
        .black => .{ .bg = 0x000000, .cell = 0x141418, .cell_on = 0x262a34, .cell_lit = 0x383e4c },
        // Keyed out by streaming software; the cells stay, as dark boxes.
        .green => .{ .bg = 0x00ff00, .cell = 0x1c2230, .cell_on = 0x2c3850, .cell_lit = 0x3c4c6c },
        .magenta => .{ .bg = 0xff00ff, .cell = 0x1c2230, .cell_on = 0x2c3850, .cell_lit = 0x3c4c6c },
    };
}

/// The color behind everything, for filling the rest of a window or a
/// picture bigger than the tracker.
pub fn background(o: Options) u32 {
    return palette(o.background).bg;
}

const kText: u32 = 0xf0f0f4;
const kDim: u32 = 0x78808e;
const kFaint: u32 = 0x3a4252;
/// A dungeon's key, big key, map or compass not found yet: grey, but
/// plain to see.
const kMissing: u32 = 0x707a90;
const kGood: u32 = 0x58e058;
const kAmber: u32 = 0xf8b830;
const kGold: u32 = 0xf0c840;
const kBad: u32 = 0xf05050;
const kDone: u32 = 0x5c6470;
const kTodo: u32 = 0x60e0ff;
const kHeading: u32 = 0x9ad0ff;
const kMapColor: u32 = 0x78a8f0;
const kCompassColor: u32 = 0xf09050;

fn statusColor(s: Status) u32 {
    return switch (s) {
        .done => kDone,
        .all => kGood,
        .some => kAmber,
        .none => kBad,
        .todo => kTodo,
        .partial => kGold,
    };
}

fn stateColor(s: CheckState) u32 {
    return switch (s) {
        .done, .marked => kDim,
        .in_logic => kGood,
        .out => kBad,
        .unknown => kText,
    };
}

/// Draws a 16x16 inventory icon (four tile words, as the game's tables have
/// them) with its top left at x, y in layout units. Only the columns from
/// `from_col` on, so two can share a square.
fn iconFrom(cv: Canvas, gfx: *const Gfx, words: [4]u16, x: usize, y: usize, shade: u32, from_col: usize) void {
    if (!gfx.have_icons) {
        cv.rect(x + 2, y + 2, 12, 12, if (shade == 0) kText else kFaint);
        return;
    }
    for (words, 0..) |w, k| {
        const tile: usize = w & 0x3ff;
        if (tile >= 384) continue;
        const pal: usize = (w >> 10) & 7;
        const hflip = w & 0x4000 != 0;
        const vflip = w & 0x8000 != 0;
        const tx = x + (k & 1) * 8;
        const ty = y + (k >> 1) * 8;
        for (0..8) |py| {
            for (0..8) |px| {
                if ((k & 1) * 8 + px < from_col) continue;
                const sx = if (hflip) 7 - px else px;
                const sy = if (vflip) 7 - py else py;
                const v = gfx.tiles[tile * 64 + sy * 8 + sx];
                if (v == 0) continue;
                var rgb = gfx.hud[pal][v];
                if (shade != 0) rgb = blend(rgb, 0x101010, shade);
                for (0..cv.scale) |dy| {
                    for (0..cv.scale) |dx| cv.put((tx + px) * cv.scale + dx, (ty + py) * cv.scale + dy, rgb);
                }
            }
        }
    }
}

fn icon(cv: Canvas, gfx: *const Gfx, words: [4]u16, x: usize, y: usize, owned: bool) void {
    iconFrom(cv, gfx, words, x, y, if (owned) 0 else kDimmed, 0);
}

fn item(table: anytype, i: usize) [4]u16 {
    return table[@min(i, table.len - 1)].v;
}

/// A number in the HUD's own digits (the rupee counter's), right-aligned
/// at `right`, in `rgb` with their dark edge.
fn bigNumber(cv: Canvas, gfx: *const Gfx, right: usize, y: usize, n: usize, rgb: u32) void {
    var buf: [8]u8 = undefined;
    const s = fmt(&buf, "{d}", .{n});
    if (!gfx.have_icons) {
        outlineText(cv, right - s.len * 4, y + 2, s, rgb);
        return;
    }
    for (s, 0..) |ch, i| {
        const tile: usize = 0x90 + @as(usize, ch - '0');
        const x = right - (s.len - i) * 8;
        for (0..8) |py| {
            for (0..8) |px| {
                const v = gfx.tiles[tile * 64 + py * 8 + px];
                if (v == 0) continue;
                const base = gfx.hud[1][v];
                cv.rect(x + px, y + py, 1, 1, if (luma(base) > 128) rgb else 0x000000);
            }
        }
    }
}

fn luma(rgb: u32) u32 {
    return ((rgb >> 16) * 3 + ((rgb >> 8) & 0xff) * 6 + (rgb & 0xff)) / 10;
}

// A 3x5 font for the labels: each glyph is five rows of three bits.
const kGlyphs = " 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ/+-:.?',()!%<>";
const kFont = [_]u15{
    0o00000, // space
    0o75557, 0o26227, 0o71747, 0o71717, 0o55711, 0o74717, 0o74757, 0o71111, 0o75757, 0o75717, // 0-9
    0o25755, 0o65656, 0o34443, 0o65556, 0o74647, 0o74644, 0o34553, 0o55755, 0o72227, 0o11153, // A-J
    0o55655, 0o44447, 0o57755, 0o65555, 0o25552, 0o65644, 0o25563, 0o65655, 0o34216, 0o72222, // K-T
    0o55557, 0o55552, 0o55775, 0o55255, 0o55222, 0o71247, // U-Z
    0o11244, 0o02720, 0o00700, 0o02020, 0o00002, 0o61202, 0o22000, // / + - : . ? '
    0o00024, 0o24442, 0o21112, 0o22202, // , ( ) !
    0o51245, 0o12421, 0o42124, // % < >
};

/// Text in layout units at the canvas scale (glyphs are 4 units apart).
pub fn text(cv: Canvas, x: usize, y: usize, s: []const u8, rgb: u32) void {
    for (s, 0..) |ch, i| {
        const g = std.mem.indexOfScalar(u8, kGlyphs, std.ascii.toUpper(ch)) orelse continue;
        const bits = kFont[g];
        for (0..5) |row| {
            for (0..3) |col| {
                const shift: u4 = @intCast((4 - row) * 3 + (2 - col));
                if (bits >> shift & 1 != 0) cv.rect(x + i * 4 + col, y + row, 1, 1, rgb);
            }
        }
    }
}

/// Text right-aligned at `right`.
fn textRight(cv: Canvas, right: usize, y: usize, s: []const u8, rgb: u32) void {
    text(cv, right -| (s.len * 4 - 1), y, s, rgb);
}

/// Text with a black edge all round, for putting over icons and maps.
fn outlineText(cv: Canvas, x: usize, y: usize, s: []const u8, rgb: u32) void {
    for ([_][2]i8{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 }, .{ 1, 1 }, .{ -1, 1 }, .{ 1, -1 }, .{ -1, -1 } }) |d| {
        const xx = @as(isize, @intCast(x)) + d[0];
        const yy = @as(isize, @intCast(y)) + d[1];
        if (xx < 0 or yy < 0) continue;
        text(cv, @intCast(xx), @intCast(yy), s, 0x000000);
    }
    text(cv, x, y, s, rgb);
}

fn fmt(buf: []u8, comptime f: []const u8, args: anytype) []const u8 {
    return std.fmt.bufPrint(buf, f, args) catch "?";
}

// Small pictures for the dungeons, 7x7, a bit a pixel (bit 6 leftmost).
const Glyph = [7]u7;
const kKeyGlyph = Glyph{ 0b0011100, 0b0010100, 0b0011100, 0b0001000, 0b0001100, 0b0001000, 0b0001100 };
const kBigKeyGlyph = Glyph{ 0b0111110, 0b0100010, 0b0111110, 0b0001000, 0b0001110, 0b0001000, 0b0001110 };
const kMapGlyph = Glyph{ 0b1111111, 0b1000001, 0b1011101, 0b1000001, 0b1011001, 0b1000001, 0b1111111 };
const kCompassGlyph = Glyph{ 0b0011100, 0b0100010, 0b1001001, 0b1011101, 0b1001001, 0b0100010, 0b0011100 };
const kSkullGlyph = Glyph{ 0b0111110, 0b1111111, 0b1001001, 0b1111111, 0b0110110, 0b0101010, 0b0000000 };
const kCrystalGlyph = Glyph{ 0b0001000, 0b0011100, 0b0111110, 0b1111111, 0b0111110, 0b0011100, 0b0001000 };
const kPendantGlyph = Glyph{ 0b0011100, 0b0100010, 0b0011100, 0b0111110, 0b0111110, 0b0011100, 0b0001000 };
const kMedallionGlyph = Glyph{ 0b0011100, 0b0111110, 0b1101011, 0b1110111, 0b1101011, 0b0111110, 0b0011100 };
const kQuestionGlyph = Glyph{ 0b0011100, 0b0100010, 0b0000010, 0b0001100, 0b0001000, 0b0000000, 0b0001000 };

/// A glyph's columns from `from` on, so two can share a spot.
fn glyphFrom(cv: Canvas, x: usize, y: usize, g: Glyph, rgb: u32, from: usize) void {
    for (g, 0..) |row, ry| {
        for (from..7) |rx| {
            if (row >> @intCast(6 - rx) & 1 != 0) cv.rect(x + rx, y + ry, 1, 1, rgb);
        }
    }
}

fn glyph(cv: Canvas, x: usize, y: usize, g: Glyph, rgb: u32) void {
    glyphFrom(cv, x, y, g, rgb, 0);
}

// ------------------------------------------------------------- prizes

/// A prize as the tracker draws it.
const PrizeKind = enum { green_pendant, blue_pendant, red_pendant, crystal, red_crystal, pendant };

fn prizeKind(p: seed_info.Prize) ?PrizeKind {
    return switch (p) {
        .unknown => null,
        .green_pendant => .green_pendant,
        .blue_pendant => .blue_pendant,
        .red_pendant => .red_pendant,
        .crystal5, .crystal6 => .red_crystal,
        else => .crystal,
    };
}

fn guessKind(g: PrizeGuess) ?PrizeKind {
    return switch (g) {
        .unknown => null,
        .green_pendant => .green_pendant,
        .pendant => .pendant,
        .crystal => .crystal,
        .red_crystal => .red_crystal,
    };
}

/// A dungeon's prize, when the options and what the player has found allow
/// it to be known.
fn knownPrize(ctx: Context, di: usize) ?PrizeKind {
    if (ctx.opts.prizes == .off or di >= seed_info.kPrizeDungeons.len) return null;
    const info = ctx.info orelse return null;
    if (ctx.opts.prizes == .map and !ctx.st.has(data.kDungeons[di].map)) return null;
    return prizeKind(info.prizes[di]);
}

/// The prize the player's guessed for a dungeon whose prize isn't known.
fn guessedPrize(ctx: Context, di: usize) ?PrizeKind {
    if (di >= seed_info.kPrizeDungeons.len) return null;
    const m = ctx.marks orelse return null;
    return guessKind(m.prize[di]);
}

fn prizeColor(k: PrizeKind) u32 {
    return switch (k) {
        .green_pendant => 0x50d050,
        .blue_pendant => 0x5890ff,
        .red_pendant => 0xf05050,
        .red_crystal => 0xff6070,
        .crystal => 0x80c8ff,
        .pendant => 0x5890ff,
    };
}

/// The pause menu's crystal: a quarter of it in one 8x8 tile, mirrored
/// across and down.
const kCrystalTile: usize = 0x44;
const kCrystalPal: usize = 3;

/// A crystal filling a 16x16 square; red, for the two the Pyramid Fairy
/// wants, with its blue turned to red.
fn crystalIcon(cv: Canvas, gfx: *const Gfx, x: usize, y: usize, shade: u32, red: bool) void {
    if (!gfx.have_icons) {
        glyph(cv, x + 4, y + 4, kCrystalGlyph, if (red) 0xff6070 else 0x80c8ff);
        return;
    }
    for (0..16) |py| {
        for (0..16) |px| {
            const sx = if (px < 8) px else 15 - px;
            const sy = if (py < 8) py else 15 - py;
            const v = gfx.tiles[kCrystalTile * 64 + sy * 8 + sx];
            if (v == 0) continue;
            var rgb = gfx.hud[kCrystalPal][v];
            if (red) {
                const g = (rgb >> 8) & 0xff;
                rgb = (rgb & 0xff) << 16 | (g / 2) << 8 | g / 2;
            }
            // The menu draws it flat; here it's cut into four facets, lit
            // from the top left.
            if (luma(rgb) > 40) rgb = switch (@as(u2, @intFromBool(px >= 8)) | @as(u2, @intFromBool(py >= 8)) << 1) {
                0 => blend(rgb, 0xffffff, 120),
                1 => blend(rgb, 0xffffff, 40),
                2 => rgb,
                3 => blend(rgb, 0x000000, 90),
            };
            if (shade != 0) rgb = blend(rgb, 0x101010, shade);
            cv.rect(x + px, y + py, 1, 1, rgb);
        }
    }
}

/// A prize at 16x16: bright when it's known, a ghost of itself when it's a
/// guess (`shade` of kGhost).
fn prizeIcon(cv: Canvas, gfx: *const Gfx, k: PrizeKind, x: usize, y: usize, shade: u32) void {
    switch (k) {
        .green_pendant => iconFrom(cv, gfx, item(hud.kHudPendants0, 1), x, y, shade, 0),
        .blue_pendant => iconFrom(cv, gfx, item(hud.kHudPendants1, 1), x, y, shade, 0),
        .red_pendant => iconFrom(cv, gfx, item(hud.kHudPendants2, 1), x, y, shade, 0),
        // Blue or red: half of each.
        .pendant => {
            iconFrom(cv, gfx, item(hud.kHudPendants1, 1), x, y, shade, 0);
            iconFrom(cv, gfx, item(hud.kHudPendants2, 1), x, y, shade, 8);
        },
        .crystal => crystalIcon(cv, gfx, x, y, shade, false),
        .red_crystal => crystalIcon(cv, gfx, x, y, shade, true),
    }
}

/// The same as a 7x7 glyph, for the compact layout.
fn prizeGlyph(cv: Canvas, k: PrizeKind, x: usize, y: usize, bright: bool) void {
    const c = prizeColor(k);
    const col = if (bright) c else blend(c, 0x101010, kGhost);
    switch (k) {
        .green_pendant, .blue_pendant, .red_pendant => glyph(cv, x, y, kPendantGlyph, col),
        .pendant => {
            glyph(cv, x, y, kPendantGlyph, col);
            const red = prizeColor(.red_pendant);
            glyphFrom(cv, x, y, kPendantGlyph, if (bright) red else blend(red, 0x101010, kGhost), 4);
        },
        .crystal, .red_crystal => glyph(cv, x, y, kCrystalGlyph, col),
    }
}

fn medallionWords(m: seed_info.Medallion) [4]u16 {
    return switch (m) {
        .bombos => item(hud.kHudItemBombos, 1),
        .ether => item(hud.kHudItemEther, 1),
        .quake => item(hud.kHudItemQuake, 1),
        .unknown => .{ 0xffff, 0xffff, 0xffff, 0xffff },
    };
}

fn medallionColor(m: seed_info.Medallion) u32 {
    return switch (m) {
        .bombos => 0xf09040,
        .ether => 0x70b0ff,
        .quake => 0x60d070,
        .unknown => kFaint,
    };
}

/// Which medallion Misery Mire (0) or Turtle Rock (1) wants, as far as the
/// tracker's to show it, and whether that's the player's guess.
fn medallionLook(ctx: Context, mi: usize) struct { m: seed_info.Medallion, guess: bool } {
    if (ctx.opts.medallions) if (ctx.info) |info| {
        const m = if (mi == 0) info.misery_mire else info.turtle_rock;
        if (m != .unknown) return .{ .m = m, .guess = false };
    };
    const g = if (ctx.marks) |mk| mk.medallion[mi] else .unknown;
    return .{ .m = g, .guess = true };
}

/// A slot that's unknown: a dark box with a question mark, or the guess,
/// dim, with one in its corner.
fn questionBox(cv: Canvas, x: usize, y: usize, w: usize, h: usize) void {
    cv.rect(x, y, w, h, 0x141820);
    text(cv, x + (w - 3) / 2, y + (h - 5) / 2, "?", kMissing);
}

fn drawPrizeSlot(cv: Canvas, ctx: Context, di: usize, x: usize, y: usize) void {
    if (knownPrize(ctx, di)) |k| {
        prizeIcon(cv, ctx.gfx, k, x, y, 0);
    } else if (guessedPrize(ctx, di)) |k| {
        prizeIcon(cv, ctx.gfx, k, x, y, kGhost);
        outlineText(cv, x + 13, y + 10, "?", kGold);
    } else {
        questionBox(cv, x + 1, y + 1, 14, 14);
    }
}

fn drawMedallionSlot(cv: Canvas, ctx: Context, mi: usize, x: usize, y: usize) void {
    const look = medallionLook(ctx, mi);
    if (look.m == .unknown) {
        questionBox(cv, x + 1, y + 1, 14, 14);
        return;
    }
    iconFrom(cv, ctx.gfx, medallionWords(look.m), x, y, if (look.guess) kGhost else 0, 0);
    if (look.guess) outlineText(cv, x + 13, y + 10, "?", kGold);
}

// ------------------------------------------------------------- the whole

/// Draws the whole tracker, or the overlay's part of it (no maps), onto
/// `cv`, whose size should be size(ctx.opts, with_maps) times its scale.
/// With ctx.hits, notes where each part a pointer can pick went.
pub fn draw(cv: Canvas, ctx: Context, with_maps: bool) void {
    const o = ctx.opts;
    const pal = palette(o.background);
    const sz = size(o, with_maps);
    if (ctx.hits) |h| h.clear();
    cv.rect(0, 0, sz.w, sz.h, pal.bg);
    const maps = with_maps and o.maps != .off;
    switch (o.size) {
        .compact => {
            var y: usize = 1;
            if (o.items) {
                drawItems(cv, ctx, pal, 1, y, 24, 19);
                y += 4 * 19 + 1;
            }
            if (o.dungeons) {
                drawDungeonRows(cv, ctx, pal, 1, y);
                y += kRows * (kRowH + 1) + 1;
            } else if (o.counter) {
                drawCompactCounter(cv, ctx, pal, 1, y, kCompactWidth - 2);
                y += kRowH + 2;
            }
            if (maps) drawCompactMaps(cv, ctx, pal, @max(y + 2, 137));
        },
        .large => {
            const left = o.items or o.dungeons or o.counter or !maps;
            if (left) {
                var y: usize = 1;
                if (o.counter) {
                    drawCounter(cv, ctx, pal, 1, y);
                    y += 10;
                }
                if (o.items) {
                    drawItems(cv, ctx, pal, 3, y, 22, 20);
                    y += 82;
                }
                if (o.dungeons) drawDungeonTiles(cv, ctx, pal, 1, y);
            }
            if (maps) drawLargeMaps(cv, ctx, pal, if (left) kLeftWidth else 0);
        },
        .big => {
            var top: usize = 0;
            if (o.items or o.dungeons or o.counter) {
                var y: usize = 1;
                if (o.counter) {
                    drawCounter(cv, ctx, pal, 1, y);
                    y += 10;
                }
                if (o.items) {
                    drawItems(cv, ctx, pal, 3, y, 22, 20);
                    y += 82;
                }
                drawWorlds(cv, ctx, pal, 1, y, kBigTop - 1 - y, maps);
                if (o.dungeons) drawDungeonTiles(cv, ctx, pal, kLeftWidth + 1, 1);
                top = kBigTop;
            }
            if (maps) drawBigMaps(cv, ctx, pal, top);
        },
    }
    if (ctx.tooltip) |tip| if (ctx.hover) |at| drawTooltip(cv, tip, at, sz);
}

/// A line of the settings page: what it is, and what it's set to.
pub const SettingLine = struct { label: []const u8, value: []const u8 };

/// The full-screen tracker's settings page, drawn in its place on `cv`
/// (`w` by `h` units, the footer's line under that): a title, each of
/// `lines` with its value on the right, the `picked` one lit with arrows
/// either side of its value, and under them `about` it, wrapped. Notes in
/// `hits` where each line went, as Hit.setting.
pub fn drawSettings(cv: Canvas, o: Options, w: usize, h: usize, lines: []const SettingLine, picked: usize, about: []const u8, hits: ?*Hits) void {
    const pal = palette(o.background);
    if (hits) |hs| hs.clear();
    cv.rect(0, 0, w, h, pal.bg);
    const title = "TRACKER SETTINGS";
    text(cv, (w - title.len * 4) / 2, 4, title, kHeading);
    const kTop = 14;
    const kLineH = 10;
    const x0 = 16;
    const x1 = w - 16;
    for (lines, 0..) |l, i| {
        const y = kTop + i * kLineH;
        const lit = i == picked;
        cv.rect(x0, y, x1 - x0, kLineH - 1, if (lit) pal.cell_lit else pal.cell);
        if (lit) cv.rect(x0, y, 2, kLineH - 1, kGold);
        text(cv, x0 + 6, y + 2, l.label, if (lit) kGold else kText);
        const vx = x1 - 10;
        textRight(cv, vx, y + 2, l.value, if (lit) kText else kTodo);
        if (lit) {
            text(cv, vx + 3, y + 2, ">", kGold);
            text(cv, vx - l.value.len * 4 - 6, y + 2, "<", kGold);
        }
        if (hits) |hs| hs.add(x0, y, x1 - x0, kLineH - 1, .{ .setting = @intCast(i) });
    }
    // What the picked one does, wrapped to the width.
    var y = kTop + lines.len * kLineH + 4;
    const per = (x1 - x0) / 4;
    var rest = about;
    while (rest.len != 0 and y + 6 <= h) : (y += 8) {
        var n = @min(rest.len, per);
        if (n < rest.len) {
            if (std.mem.lastIndexOfScalar(u8, rest[0..n], ' ')) |sp| n = sp;
        }
        text(cv, x0, y, std.mem.trim(u8, rest[0..n], " "), kDim);
        rest = std.mem.trimStart(u8, rest[n..], " ");
    }
}

/// How tall footer() is, in units.
pub const kFooterH = 9;

/// A line across the bottom of the tracker, `w` units wide from y down,
/// saying what the buttons do: the full-screen tracker's.
pub fn footer(cv: Canvas, o: Options, y: usize, w: usize, s: []const u8) void {
    const pal = palette(o.background);
    cv.rect(0, y, w, kFooterH, pal.cell);
    text(cv, (w -| s.len * 4) / 2, y + 2, s, kHeading);
}

/// Items found out of the seed's total, hearts, and crystals against what
/// Ganon's Tower and Ganon want, on a bar across the top.
fn drawCounter(cv: Canvas, ctx: Context, pal: Palette, x: usize, y: usize) void {
    const st = ctx.st;
    var buf: [32]u8 = undefined;
    cv.rect(x, y, kLeftWidth - 2, 9, pal.cell);
    const found = @as(u16, st.at(0x423)) | @as(u16, st.at(0x424)) << 8;
    const total: u16 = if (ctx.info) |i| i.total_items else 0;
    var cx = x + 3;
    text(cv, cx, y + 2, "ITEMS", kHeading);
    cx += 22;
    const items_s = if (total != 0) fmt(&buf, "{d}/{d}", .{ found, total }) else fmt(&buf, "{d}", .{found});
    text(cv, cx, y + 2, items_s, kText);
    cx = x + 66;
    text(cv, cx, y + 2, "HEARTS", kHeading);
    text(cv, cx + 26, y + 2, fmt(&buf, "{d}", .{st.at(0x36c) / 8}), kText);
    const crystals = @popCount(st.at(0x37a) & 0x7f);
    if (ctx.info) |i| {
        text(cv, x + 106, y + 2, "GT", kHeading);
        text(cv, x + 116, y + 2, fmt(&buf, "{d}/{d}", .{ crystals, i.tower_crystals }), if (crystals >= i.tower_crystals) kGood else kText);
        text(cv, x + 138, y + 2, "GANON", kHeading);
        text(cv, x + 160, y + 2, fmt(&buf, "{d}/{d}", .{ crystals, i.ganon_crystals }), if (crystals >= i.ganon_crystals) kGood else kText);
    }
}

/// The inventory, 8 across and 4 down, `px` by `py` units apart, with the
/// level of each item that has levels and the count of those that come in
/// numbers in its corner.
fn drawItems(cv: Canvas, ctx: Context, pal: Palette, x0: usize, y0: usize, px: usize, py: usize) void {
    const st = ctx.st;
    const inv = st.at(0x38c); // what's been found of the items that share a slot
    const bows = st.at(0x38e);
    var bottles: usize = 0;
    for (0..4) |i| {
        if (st.at(0x35c + @as(u16, @intCast(i))) != 0) bottles += 1;
    }
    const sword = st.at(0x359);
    const has_sword = sword >= 1 and sword <= 4;
    const gloves = st.at(0x354);
    const shield = st.at(0x35a);
    const armor = st.at(0x35b);
    const pendants = @popCount(st.at(0x374) & 0x07);
    const crystals = @popCount(st.at(0x37a) & 0x7f);
    const Entry = struct { words: [4]u16, owned: bool, badge: usize = 0, crystal: bool = false };
    const any_bow = bows & 0x80 != 0 or st.at(0x340) != 0;
    const silver = bows & 0x40 != 0 or st.at(0x340) >= 3;
    const entries = [_]Entry{
        .{ .words = item(hud.kHudItemBow, if (silver) 3 else 1), .owned = any_bow },
        .{ .words = item(hud.kHudItemBoomerang, 1), .owned = inv & 0x80 != 0 },
        .{ .words = item(hud.kHudItemBoomerang, 2), .owned = inv & 0x40 != 0 },
        .{ .words = item(hud.kHudItemHookshot, 1), .owned = st.at(0x342) != 0 },
        .{ .words = item(hud.kHudItemBombs, 1), .owned = st.at(0x38d) & 0x02 != 0 or st.at(0x343) != 0 },
        .{ .words = item(hud.kHudItemMushroom, 1), .owned = inv & 0x28 != 0 },
        .{ .words = item(hud.kHudItemMushroom, 2), .owned = inv & 0x10 != 0 },
        .{ .words = item(hud.kHudItemFireRod, 1), .owned = st.at(0x345) != 0 },

        .{ .words = item(hud.kHudItemIceRod, 1), .owned = st.at(0x346) != 0 },
        .{ .words = item(hud.kHudItemBombos, 1), .owned = st.at(0x347) != 0 },
        .{ .words = item(hud.kHudItemEther, 1), .owned = st.at(0x348) != 0 },
        .{ .words = item(hud.kHudItemQuake, 1), .owned = st.at(0x349) != 0 },
        .{ .words = item(hud.kHudItemTorch, 1), .owned = st.at(0x34a) != 0 },
        .{ .words = item(hud.kHudItemHammer, 1), .owned = st.at(0x34b) != 0 },
        .{ .words = item(hud.kHudItemFlute, 1), .owned = inv & 0x04 != 0 },
        .{ .words = item(hud.kHudItemFlute, 2), .owned = inv & 0x03 != 0 },

        .{ .words = item(hud.kHudItemBugNet, 1), .owned = st.at(0x34d) != 0 },
        .{ .words = item(hud.kHudItemBookMudora, 1), .owned = st.at(0x34e) != 0 },
        .{ .words = item(hud.kHudItemBottles, 2), .owned = bottles != 0, .badge = bottles },
        .{ .words = item(hud.kHudItemCaneSomaria, 1), .owned = st.at(0x350) != 0 },
        .{ .words = item(hud.kHudItemCaneByrna, 1), .owned = st.at(0x351) != 0 },
        .{ .words = item(hud.kHudItemCape, 1), .owned = st.at(0x352) != 0 },
        .{ .words = item(hud.kHudItemMirror, 2), .owned = st.at(0x353) >= 2 },
        .{ .words = item(hud.kHudItemBoots, 1), .owned = st.at(0x355) != 0 },

        .{ .words = item(hud.kHudItemGloves, @max(gloves, 1)), .owned = gloves != 0, .badge = gloves },
        .{ .words = item(hud.kHudItemFlippers, 1), .owned = st.at(0x356) != 0 },
        .{ .words = item(hud.kHudItemMoonPearl, 1), .owned = st.at(0x357) != 0 },
        .{ .words = item(hud.kHudItemSword, if (has_sword) sword else 1), .owned = has_sword, .badge = if (has_sword) sword else 0 },
        .{ .words = item(hud.kHudItemShield, @max(shield, 1)), .owned = shield != 0, .badge = shield },
        .{ .words = item(hud.kHudItemArmor, armor), .owned = true, .badge = if (armor >= 1) @as(usize, armor) + 1 else 0 },
        .{ .words = item(hud.kHudPendants0, 1), .owned = pendants != 0, .badge = pendants },
        .{ .words = .{ 0xffff, 0xffff, 0xffff, 0xffff }, .owned = crystals != 0, .badge = crystals, .crystal = true },
    };
    const w = px - 2;
    const h = py - 1;
    var buf: [4]u8 = undefined;
    for (entries, 0..) |e, i| {
        const x = x0 + (i % 8) * px;
        const y = y0 + (i / 8) * py;
        cv.rect(x, y, w, h, if (e.owned) pal.cell_on else pal.cell);
        // A lighter top edge on what's been found.
        if (e.owned) cv.rect(x, y, w, 1, pal.cell_lit);
        const ix = x + (w - 16) / 2;
        const iy = y + (h - 16) / 2;
        if (e.owned or ctx.opts.missing == .dim) {
            if (e.crystal) crystalIcon(cv, ctx.gfx, ix, iy, if (e.owned) 0 else kDimmed, false) else icon(cv, ctx.gfx, e.words, ix, iy, e.owned);
        }
        if (e.badge != 0) outlineText(cv, x + w - 4, y + h - 6, fmt(&buf, "{d}", .{e.badge}), kText);
    }
    // Half or quarter magic, in the armor's other corner.
    const magic = st.at(0x37b);
    if (magic != 0) outlineText(cv, x0 + 5 * px + 2, y0 + 3 * py + h - 6, if (magic == 1) "1/2" else "1/4", kGold);

    // Which medallion each of the two medallion dungeons wants, under it.
    if (ctx.opts.medallions) if (ctx.info) |info| {
        for ([_]seed_info.Medallion{ .bombos, .ether, .quake }, 0..) |m, k| {
            const mm = info.misery_mire == m;
            const tr = info.turtle_rock == m;
            if (!mm and !tr) continue;
            const label: []const u8 = if (mm and tr) "BOTH" else if (mm) "MM" else "TR";
            outlineText(cv, x0 + (1 + k) * px + 2, y0 + py + h - 6, label, kGold);
        }
    };
}

// ------------------------------------------------------------ file card

/// The file card's size, in units: a save file laid out as alttpr.com's
/// file select shows it, for the start menu's list of seeds.
pub const kCardW: usize = 208;
pub const kCardH: usize = 124;

fn digits(n: usize) usize {
    var k: usize = 1;
    var v = n;
    while (v >= 10) : (v /= 10) k += 1;
    return k;
}

/// A rupee, 7 by 12, and a heart, 7 by 6: rows of bits, high bit leftmost.
const kRupee = [12]u8{ 0x10, 0x38, 0x6c, 0x6c, 0xd6, 0xd6, 0xd6, 0xd6, 0x6c, 0x6c, 0x38, 0x10 };
const kHeart = [6]u8{ 0x6c, 0xfe, 0xfe, 0x7c, 0x38, 0x10 };

fn bitmap(cv: Canvas, rows: []const u8, x: usize, y: usize, rgb: u32, edge: u32) void {
    for (rows, 0..) |row, yy| {
        for (0..8) |xx| {
            if (row >> @intCast(7 - xx) & 1 == 0) continue;
            const left = xx == 0 or row >> @intCast(8 - xx) & 1 == 0;
            const right = xx == 7 or row >> @intCast(6 - xx) & 1 == 0;
            const top = yy == 0 or rows[yy - 1] >> @intCast(7 - xx) & 1 == 0;
            const bottom = yy + 1 == rows.len or rows[yy + 1] >> @intCast(7 - xx) & 1 == 0;
            cv.rect(x + xx, y + yy, 1, 1, if (left or right or top or bottom) edge else rgb);
        }
    }
}

/// Save file `st` as a card: rupees, bombs, arrows and hearts along the
/// top, the inventory under them five across with the bottles beside it
/// and then the equipment, and the pendants and crystals along the foot.
/// What isn't found yet is there, dimmed, so the gaps show. `bg` is behind
/// it all.
pub fn drawFileCard(cv: Canvas, gfx: *const Gfx, st: State, bg: u32) void {
    const pal = palette(.dark);
    cv.rect(0, 0, kCardW, kCardH, bg);
    const inv = st.at(0x38c);

    // The counts.
    const rupees = @as(usize, st.at(0x360)) | @as(usize, st.at(0x361)) << 8;
    bitmap(cv, &kRupee, 4, 2, 0x40d060, 0x105020);
    bigNumber(cv, gfx, 46, 4, rupees, kText);
    // Each count just after its icon, as the HUD has them.
    icon(cv, gfx, item(hud.kHudItemBombs, 1), 50, 0, true);
    bigNumber(cv, gfx, 68 + digits(st.at(0x343)) * 8, 4, st.at(0x343), kText);
    icon(cv, gfx, item(hud.kHudItemBow, 2), 88, 0, true);
    bigNumber(cv, gfx, 106 + digits(st.at(0x377)) * 8, 4, st.at(0x377), kText);
    // The heart containers, ten to a row.
    const hearts: usize = @min(st.at(0x36c) / 8, 20);
    for (0..hearts) |i| bitmap(cv, &kHeart, 126 + (i % 10) * 7, 1 + (i / 10) * 8, 0xe83838, 0x500000);

    const Slot = struct { words: [4]u16, owned: bool };
    const bow = st.at(0x340);
    const silver = st.at(0x38e) & 0x40 != 0 or bow >= 3;
    const boomerang = st.at(0x341);
    const shroom = st.at(0x344);
    const sword = st.at(0x359);
    const has_sword = sword >= 1 and sword <= 4;
    const shield = st.at(0x35a);
    const gloves = st.at(0x354);
    const grid = [20]Slot{
        .{ .words = item(hud.kHudItemBow, if (silver) 3 else 1), .owned = bow != 0 or st.at(0x38e) & 0x80 != 0 },
        .{ .words = item(hud.kHudItemBoomerang, if (boomerang != 0) boomerang else if (inv & 0x40 != 0 and inv & 0x80 == 0) 2 else 1), .owned = boomerang != 0 or inv & 0xc0 != 0 },
        .{ .words = item(hud.kHudItemHookshot, 1), .owned = st.at(0x342) != 0 },
        .{ .words = item(hud.kHudItemBombs, 1), .owned = st.at(0x343) != 0 or st.at(0x38d) & 0x02 != 0 },
        .{ .words = item(hud.kHudItemMushroom, if (shroom != 0) shroom else if (inv & 0x10 != 0 and inv & 0x28 == 0) 2 else 1), .owned = shroom != 0 or inv & 0x38 != 0 },

        .{ .words = item(hud.kHudItemFireRod, 1), .owned = st.at(0x345) != 0 },
        .{ .words = item(hud.kHudItemIceRod, 1), .owned = st.at(0x346) != 0 },
        .{ .words = item(hud.kHudItemBombos, 1), .owned = st.at(0x347) != 0 },
        .{ .words = item(hud.kHudItemEther, 1), .owned = st.at(0x348) != 0 },
        .{ .words = item(hud.kHudItemQuake, 1), .owned = st.at(0x349) != 0 },

        .{ .words = item(hud.kHudItemTorch, 1), .owned = st.at(0x34a) != 0 },
        .{ .words = item(hud.kHudItemHammer, 1), .owned = st.at(0x34b) != 0 },
        .{ .words = item(hud.kHudItemFlute, 2), .owned = inv & 0x03 != 0 or st.at(0x34c) >= 2 },
        .{ .words = item(hud.kHudItemBugNet, 1), .owned = st.at(0x34d) != 0 },
        .{ .words = item(hud.kHudItemBookMudora, 1), .owned = st.at(0x34e) != 0 },

        .{ .words = item(hud.kHudItemFlute, 1), .owned = inv & 0x04 != 0 or st.at(0x34c) == 1 },
        .{ .words = item(hud.kHudItemCaneSomaria, 1), .owned = st.at(0x350) != 0 },
        .{ .words = item(hud.kHudItemCaneByrna, 1), .owned = st.at(0x351) != 0 },
        .{ .words = item(hud.kHudItemCape, 1), .owned = st.at(0x352) != 0 },
        .{ .words = item(hud.kHudItemMirror, 2), .owned = st.at(0x353) >= 2 },
    };
    const kPitch = 20;
    const kTop = 20;
    const cell = struct {
        fn at(c: Canvas, p: Palette, x: usize, y: usize, owned: bool) void {
            c.rect(x, y, kPitch - 2, kPitch - 2, if (owned) p.cell_on else p.cell);
            if (owned) c.rect(x, y, kPitch - 2, 1, p.cell_lit);
        }
    }.at;
    for (grid, 0..) |sl, i| {
        const x = (i % 5) * kPitch;
        const y = kTop + (i / 5) * kPitch;
        cell(cv, pal, x, y, sl.owned);
        icon(cv, gfx, sl.words, x + 1, y + 1, sl.owned);
    }
    // The bottles, each with what's in it.
    for (0..4) |i| {
        const v = st.at(0x35c + @as(u16, @intCast(i)));
        const y = kTop + i * kPitch;
        cell(cv, pal, 106, y, v != 0);
        icon(cv, gfx, item(hud.kHudItemBottles, if (v != 0) v else 2), 107, y + 1, v != 0);
    }
    // The equipment, two across.
    const equip = [8]Slot{
        .{ .words = item(hud.kHudItemSword, if (has_sword) sword else 1), .owned = has_sword },
        .{ .words = item(hud.kHudItemBoots, 1), .owned = st.at(0x355) != 0 },
        .{ .words = item(hud.kHudItemShield, @max(shield, 1)), .owned = shield != 0 },
        .{ .words = item(hud.kHudItemGloves, @max(gloves, 1)), .owned = gloves != 0 },
        .{ .words = item(hud.kHudItemArmor, st.at(0x35b)), .owned = true },
        .{ .words = item(hud.kHudItemFlippers, 1), .owned = st.at(0x356) != 0 },
        .{ .words = item(hud.kHudItemHeartPieces, st.at(0x36b) & 3), .owned = true },
        .{ .words = item(hud.kHudItemMoonPearl, 1), .owned = st.at(0x357) != 0 },
    };
    for (equip, 0..) |sl, i| {
        const x = 132 + (i % 2) * kPitch;
        const y = kTop + (i / 2) * kPitch;
        cell(cv, pal, x, y, sl.owned);
        icon(cv, gfx, sl.words, x + 1, y + 1, sl.owned);
    }
    // Half or quarter magic, by the armor.
    const magic = st.at(0x37b);
    if (magic != 0) outlineText(cv, 132 + 2 * kPitch + 2, kTop + 2 * kPitch + 6, if (magic == 1) "1/2" else "1/4", kGold);

    // The pendants, as the item menu has them (bit n is its pendant n),
    // and the crystals in their numbers' order.
    const kFoot = kTop + 4 * kPitch + 4;
    const pendants = st.at(0x374);
    const pend_tables = .{ hud.kHudPendants0, hud.kHudPendants1, hud.kHudPendants2 };
    inline for (0..3) |k| {
        const have = pendants >> k & 1 != 0;
        cell(cv, pal, k * kPitch, kFoot, have);
        iconFrom(cv, gfx, item(pend_tables[k], 1), k * kPitch + 1, kFoot + 1, if (have) 0 else kDimmed, 0);
    }
    const crystals = st.at(0x37a);
    const kCrystalOrder = [7]u8{ 0x02, 0x10, 0x40, 0x20, 0x04, 0x01, 0x08 };
    for (kCrystalOrder, 0..) |bit, k| {
        const have = crystals & bit != 0;
        const x = 3 * kPitch + 8 + k * kPitch;
        cell(cv, pal, x, kFoot, have);
        crystalIcon(cv, gfx, x + 1, kFoot + 1, if (have) 0 else kDimmed, k == 4 or k == 5);
    }
}

/// A seed's code (rando/hash_code.zig), in hash_code.kNames's order; the
/// last, the crystal, is drawn as the tracker's crystals are.
const kCodeIcons = [31][4]u16{
    item(hud.kHudItemBow, 1),            item(hud.kHudItemBoomerang, 1),   item(hud.kHudItemHookshot, 1),     item(hud.kHudItemBombs, 1),
    item(hud.kHudItemMushroom, 1),       item(hud.kHudItemMushroom, 2),    item(hud.kHudItemIceRod, 1),       item(hud.kHudPendants0, 1),
    item(hud.kHudItemBombos, 1),         item(hud.kHudItemEther, 1),       item(hud.kHudItemQuake, 1),        item(hud.kHudItemTorch, 1),
    item(hud.kHudItemHammer, 1),         item(hud.kHudItemFlute, 1),       item(hud.kHudItemFlute, 2),        item(hud.kHudItemBugNet, 1),
    item(hud.kHudItemBookMudora, 1),     item(hud.kHudItemBottles, 2),     item(hud.kHudItemBottles, 4),      item(hud.kHudItemCaneSomaria, 1),
    item(hud.kHudItemCape, 1),           item(hud.kHudItemMirror, 2),      item(hud.kHudItemBoots, 1),        item(hud.kHudItemGloves, 1),
    item(hud.kHudItemFlippers, 1),       item(hud.kHudItemSword, 1),       item(hud.kHudItemShield, 2),       item(hud.kHudItemArmor, 0),
    item(hud.kHudItemHeartPieces, 3),    item(hud.kHudItemDungeonMap, 0),  item(hud.kHudItemDungeonCompass, 0),
};

/// The size of a code's five pictures, in tracker units.
pub const kCodeW: usize = 5 * 20 - 2;
pub const kCodeH: usize = 18;

/// Draws a seed's code: its five pictures, each in a lit cell, on `bg`.
pub fn drawCode(cv: Canvas, gfx: *const Gfx, code: [5]u8, bg: u32) void {
    const pal = palette(.dark);
    cv.rect(0, 0, kCodeW, kCodeH, bg);
    for (code, 0..) |k, i| {
        const x = i * 20;
        cv.rect(x, 0, 18, 18, pal.cell_on);
        cv.rect(x, 0, 18, 1, pal.cell_lit);
        if (k < kCodeIcons.len) icon(cv, gfx, kCodeIcons[k], x + 1, 1, true) else crystalIcon(cv, gfx, x + 1, 1, 0, false);
    }
}

/// How a dungeon stands: its color, and its checks.
const Look = struct { color: u32, tally: Tally, status: ?Status };

fn dungeonLook(ctx: Context, di: usize) Look {
    const t = ctx.dungeonTally(di);
    if (ctx.reach() != null) {
        const s = status(t.total, t.done, t.logic, true);
        return .{ .color = statusColor(s), .tally = t, .status = s };
    }
    // Without logic, the boss: red while it lives, green once it's beaten
    // with checks left, grey when there's nothing left at all.
    const marked = if (ctx.marks) |m| m.dungeon[di] else false;
    const beaten = marked or bossBeaten(ctx.st, di) orelse (t.left() == 0);
    const color = if (t.left() == 0 and beaten) kDone else if (beaten) kGood else kBad;
    return .{ .color = color, .tally = t, .status = null };
}

const kCastleTowerIndex = 12;

/// Whether a dungeon's boss is beaten, or null for Hyrule Castle, which
/// has none. Agahnim's two have no flag of their own: the first is beaten
/// once the game's moved on to the Dark World (sram_progress_indicator 3),
/// the second once the pyramid's open ($7EF2DB's 0x20, which Fast Ganon
/// starts with).
pub fn bossBeaten(st: State, di: usize) ?bool {
    if (data.kDungeons[di].boss) |b| return st.has(b);
    return switch (di) {
        kCastleTowerIndex => st.at(0x3c5) >= 3,
        kTowerIndex => st.at(0x2db) & 0x20 != 0,
        else => null,
    };
}

/// A boss's skull, which says whether the dungeon's prize can be had: with
/// logic, green when its boss can be beaten in logic, red when not yet,
/// grey once it's beaten; without logic, red until it's beaten, then green.
fn bossColor(ctx: Context, di: usize, beaten: bool) u32 {
    const l = ctx.reach() orelse return if (beaten) kGood else kBad;
    if (beaten) return kDone;
    const ok = l.prize[di] orelse return kText;
    return if (ok) kGood else kBad;
}

/// The checks left as the dungeons show them: green when they're all in
/// logic, amber when some are, red when none are, grey when there are
/// none left; without logic, gold until there are none.
fn countColor(look: Look) u32 {
    if (look.status) |s| return statusColor(s);
    return if (look.tally.left() == 0) kDone else kGold;
}

/// The dungeons in two columns of tiles, for the large layout: each with
/// its prize (or a guess at it), its name, small keys, big key, map and
/// compass, Misery Mire's and Turtle Rock's medallion, the checks left in
/// the HUD's digits with how many of those are in logic under them, and
/// the boss.
fn drawDungeonTiles(cv: Canvas, ctx: Context, pal: Palette, x0: usize, y0: usize) void {
    for (kDungeonOrder, 0..) |maybe, k| {
        const x = x0 + (k / kRows) * (kTileW + 1);
        const y = y0 + (k % kRows) * (kTileH + 1);
        if (maybe) |di| drawDungeonTile(cv, ctx, pal, di, x, y) else drawTotals(cv, ctx, pal, x, y);
    }
}

fn drawDungeonTile(cv: Canvas, ctx: Context, pal: Palette, di: usize, x: usize, y: usize) void {
    const o = ctx.opts;
    const st = ctx.st;
    const d = data.kDungeons[di];
    const look = dungeonLook(ctx, di);
    const lit = ctx.litDungeon() == di;
    cv.rect(x, y, kTileW, kTileH, if (lit) pal.cell_on else pal.cell);
    cv.rect(x, y, 2, kTileH, look.color);
    ctx.addHit(x, y, kTileW, kTileH, .{ .dungeon = @intCast(di) });
    const done = look.tally.left() == 0;

    if (o.prizes != .off and di < seed_info.kPrizeDungeons.len) {
        if (ctx.lit(.{ .prize = @intCast(di) })) cv.rect(x + 2, y, 18, kTileH, pal.cell_lit);
        drawPrizeSlot(cv, ctx, di, x + 3, y + 1);
        ctx.addHit(x + 2, y, 18, kTileH, .{ .prize = @intCast(di) });
    }
    // Ganon's Tower has no prize, but wants crystals: how many, bright
    // once Link has them.
    if (di == kTowerIndex) if (ctx.info) |info| {
        const have = @popCount(st.at(0x37a) & 0x7f) >= info.tower_crystals;
        crystalIcon(cv, ctx.gfx, x + 3, y + 1, if (have) 0 else kDimmed, false);
        var nb: [4]u8 = undefined;
        outlineText(cv, x + 13, y + 10, fmt(&nb, "{d}", .{info.tower_crystals}), if (have) kGood else kText);
    };
    text(cv, x + 21, y + 2, if (o.names == .full) kMidNames[di] else d.short, if (done) kDim else kText);

    var buf: [8]u8 = undefined;
    const gy = y + 9;
    if (o.keys) {
        const keys = st.at(d.keys_found);
        glyph(cv, x + 21, gy, kKeyGlyph, if (keys == 0) kMissing else kText);
        if (keys != 0) text(cv, x + 28, gy + 1, fmt(&buf, "{d}", .{keys}), kText);
    }
    if (o.dungeon_items) {
        glyph(cv, x + 34, gy, kBigKeyGlyph, if (st.has(d.big_key)) kGold else kMissing);
        glyph(cv, x + 41, gy, kMapGlyph, if (st.has(d.map)) kMapColor else kMissing);
        glyph(cv, x + 48, gy, kCompassGlyph, if (st.has(d.compass)) kCompassColor else kMissing);
    }
    if (medallionIndex(di)) |mi| {
        if (ctx.lit(.{ .medallion = @intCast(mi) })) cv.rect(x + 55, y, 18, kTileH, pal.cell_lit);
        drawMedallionSlot(cv, ctx, mi, x + 56, y + 1);
        ctx.addHit(x + 55, y, 18, kTileH, .{ .medallion = @intCast(mi) });
    }

    const left = look.tally.left();
    bigNumber(cv, ctx.gfx, x + kTileW - 1, y + 1, left, countColor(look));
    if (look.status == .some) textRight(cv, x + kTileW - 2, y + 11, fmt(&buf, "{d}", .{look.tally.logic}), kGood);
    if (o.bosses) if (bossBeaten(st, di)) |b| glyph(cv, x + 72, gy, kSkullGlyph, bossColor(ctx, di, b));
}

/// The spare tile: checks left everywhere, and how many are in logic, or
/// without logic how many items have been found.
fn drawTotals(cv: Canvas, ctx: Context, pal: Palette, x: usize, y: usize) void {
    cv.rect(x, y, kTileW, kTileH, pal.cell);
    var buf: [16]u8 = undefined;
    const t = ctx.totals();
    text(cv, x + 4, y + 2, "CHECKS LEFT", kHeading);
    textRight(cv, x + kTileW - 3, y + 2, fmt(&buf, "{d}", .{t.left()}), kText);
    if (ctx.reach() != null) {
        text(cv, x + 4, y + 10, "IN LOGIC", kHeading);
        textRight(cv, x + kTileW - 3, y + 10, fmt(&buf, "{d}", .{t.logic}), kGood);
    } else {
        text(cv, x + 4, y + 10, "LOOKED AT", kHeading);
        textRight(cv, x + kTileW - 3, y + 10, fmt(&buf, "{d}/{d}", .{ t.done, t.total }), kText);
    }
}

/// The dungeons in two columns of rows, for the compact layout: the same
/// as the tiles, in small pictures.
fn drawDungeonRows(cv: Canvas, ctx: Context, pal: Palette, x0: usize, y0: usize) void {
    for (kDungeonOrder, 0..) |maybe, k| {
        const x = x0 + (k / kRows) * (kRowW + 1);
        const y = y0 + (k % kRows) * (kRowH + 1);
        if (maybe) |di| {
            drawDungeonRow(cv, ctx, pal, di, x, y);
        } else if (ctx.opts.counter) {
            drawCompactCounter(cv, ctx, pal, x, y, kRowW);
        } else {
            cv.rect(x, y, kRowW, kRowH, pal.cell);
            var buf: [24]u8 = undefined;
            const t = ctx.totals();
            text(cv, x + 3, y + 1, "LEFT", kHeading);
            text(cv, x + 21, y + 1, fmt(&buf, "{d}", .{t.left()}), kText);
            if (ctx.reach() != null) {
                text(cv, x + 39, y + 1, "IN LOGIC", kHeading);
                text(cv, x + 73, y + 1, fmt(&buf, "{d}", .{t.logic}), kGood);
            }
        }
    }
}

fn drawDungeonRow(cv: Canvas, ctx: Context, pal: Palette, di: usize, x: usize, y: usize) void {
    const o = ctx.opts;
    const st = ctx.st;
    const d = data.kDungeons[di];
    const look = dungeonLook(ctx, di);
    const lit = ctx.litDungeon() == di;
    cv.rect(x, y, kRowW, kRowH, if (lit) pal.cell_on else pal.cell);
    cv.rect(x, y, 2, kRowH, look.color);
    ctx.addHit(x, y, kRowW, kRowH, .{ .dungeon = @intCast(di) });
    if (o.prizes != .off and di < seed_info.kPrizeDungeons.len) {
        if (ctx.lit(.{ .prize = @intCast(di) })) cv.rect(x + 2, y, 9, kRowH, pal.cell_lit);
        if (knownPrize(ctx, di)) |k| {
            prizeGlyph(cv, k, x + 3, y, true);
        } else if (guessedPrize(ctx, di)) |k| {
            prizeGlyph(cv, k, x + 3, y, false);
        } else glyph(cv, x + 3, y, kQuestionGlyph, kMissing);
        ctx.addHit(x + 2, y, 9, kRowH, .{ .prize = @intCast(di) });
    }
    const left = look.tally.left();
    text(cv, x + 11, y + 1, d.short, if (left == 0) kDim else kText);
    if (medallionIndex(di)) |mi| {
        if (ctx.lit(.{ .medallion = @intCast(mi) })) cv.rect(x + 23, y, 9, kRowH, pal.cell_lit);
        const m = medallionLook(ctx, mi);
        if (m.m == .unknown) {
            glyph(cv, x + 24, y, kQuestionGlyph, kMissing);
        } else {
            glyph(cv, x + 24, y, kMedallionGlyph, if (m.guess) blend(medallionColor(m.m), 0x101010, kGhost) else medallionColor(m.m));
        }
        ctx.addHit(x + 23, y, 9, kRowH, .{ .medallion = @intCast(mi) });
    }

    // Checks left; when only some are in logic, how many first, in green.
    var buf: [12]u8 = undefined;
    const right = x + 51;
    const n = fmt(&buf, "{d}", .{left});
    textRight(cv, right, y + 1, n, countColor(look));
    if (look.status == .some) {
        var lb: [8]u8 = undefined;
        const l = fmt(&lb, "{d}/", .{look.tally.logic});
        textRight(cv, right - n.len * 4, y + 1, l, kGood);
    }
    if (o.keys) {
        const keys = st.at(d.keys_found);
        glyph(cv, x + 53, y, kKeyGlyph, if (keys == 0) kMissing else kText);
        if (keys != 0) text(cv, x + 60, y + 1, fmt(&buf, "{d}", .{keys}), kText);
    }
    if (o.dungeon_items) {
        glyph(cv, x + 66, y, kBigKeyGlyph, if (st.has(d.big_key)) kGold else kMissing);
        glyph(cv, x + 73, y, kMapGlyph, if (st.has(d.map)) kMapColor else kMissing);
        glyph(cv, x + 80, y, kCompassGlyph, if (st.has(d.compass)) kCompassColor else kMissing);
    }
    if (o.bosses) if (bossBeaten(st, di)) |b| glyph(cv, x + 88, y, kSkullGlyph, bossColor(ctx, di, b));
}

/// The compact layout's counter: items found and hearts.
fn drawCompactCounter(cv: Canvas, ctx: Context, pal: Palette, x: usize, y: usize, w: usize) void {
    const st = ctx.st;
    var buf: [16]u8 = undefined;
    cv.rect(x, y, w, kRowH, pal.cell);
    const found = @as(u16, st.at(0x423)) | @as(u16, st.at(0x424)) << 8;
    const total: u16 = if (ctx.info) |i| i.total_items else 0;
    text(cv, x + 3, y + 1, "ITEMS", kHeading);
    text(cv, x + 25, y + 1, if (total != 0) fmt(&buf, "{d}/{d}", .{ found, total }) else fmt(&buf, "{d}", .{found}), kText);
    text(cv, x + 58, y + 1, "HEARTS", kHeading);
    text(cv, x + 84, y + 1, fmt(&buf, "{d}", .{st.at(0x36c) / 8}), kText);
}

fn drawCompactMaps(cv: Canvas, ctx: Context, pal: Palette, top: usize) void {
    const kSize = 84;
    if (ctx.opts.maps == .current) {
        const world: data.World = if (ctx.st.inWorldDark()) .dark else .light;
        drawMap(cv, ctx, pal, world, (kCompactWidth - kSize) / 2, top, kSize, false);
        return;
    }
    drawMap(cv, ctx, pal, .light, 8, top, kSize, true);
    drawMap(cv, ctx, pal, .dark, 8 + kSize + 8, top, kSize, true);
}

fn drawLargeMaps(cv: Canvas, ctx: Context, pal: Palette, x0: usize) void {
    const o = ctx.opts;
    if (o.maps == .current) {
        const world: data.World = if (ctx.st.inWorldDark()) .dark else .light;
        const s = 104;
        text(cv, x0 + 3, 2, if (world == .light) "LIGHT WORLD" else "DARK WORLD", kHeading);
        drawMap(cv, ctx, pal, world, x0 + 3, 9, s, false);
        if (o.legend) drawLegend(cv, ctx, x0 + 3, 9 + s + 4);
        return;
    }
    const s: usize = if (o.legend) 98 else 101;
    text(cv, x0 + 6, 1, "LIGHT WORLD", kHeading);
    drawMap(cv, ctx, pal, .light, x0 + 6, 8, s, true);
    text(cv, x0 + 6, 8 + s + 3, "DARK WORLD", kHeading);
    drawMap(cv, ctx, pal, .dark, x0 + 6, 8 + s + 10, s, true);
    if (o.legend) drawLegend(cv, ctx, x0 + 6, 8 + s + 10 + s + 3);
}

/// The big layout's maps, side by side under everything else, or the one
/// Link's in, in the middle.
fn drawBigMaps(cv: Canvas, ctx: Context, pal: Palette, top: usize) void {
    if (ctx.opts.maps == .current) {
        const world: data.World = if (ctx.st.inWorldDark()) .dark else .light;
        const x = (kBigWidth - kBigMap) / 2;
        text(cv, x, top + 1, if (world == .light) "LIGHT WORLD" else "DARK WORLD", kHeading);
        drawMap(cv, ctx, pal, world, x, top + 8, kBigMap, false);
        return;
    }
    const right = kBigWidth / 2 + 1;
    text(cv, 2, top + 1, "LIGHT WORLD", kHeading);
    drawMap(cv, ctx, pal, .light, 2, top + 8, kBigMap, true);
    text(cv, right, top + 1, "DARK WORLD", kHeading);
    drawMap(cv, ctx, pal, .dark, right, top + 8, kBigMap, true);
}

/// Where a marker is now: where the entrance shuffle moved it, or where
/// tracker_data.zig has it.
fn locPlace(ctx: Context, i: usize) Place {
    const loc = data.kLocations[i];
    const home = Place{ .world = loc.world, .x = loc.x, .y = loc.y };
    return if (ctx.places) |p| p.loc[i] orelse home else home;
}

fn dungeonPlace(ctx: Context, i: usize) Place {
    const d = data.kDungeons[i];
    const home = Place{ .world = d.world, .x = d.x, .y = d.y };
    return if (ctx.places) |p| p.dungeon[i] orelse home else home;
}

/// Every check left on one world's map, its dungeons' too, and how many
/// of them are in logic.
pub fn worldTally(ctx: Context, world: data.World) Tally {
    var t = Tally{};
    for (0..data.kLocations.len) |i| {
        if (locPlace(ctx, i).world == world) t.add(ctx.locTally(i));
    }
    for (0..data.kDungeons.len) |i| {
        if (dungeonPlace(ctx, i).world == world) t.add(ctx.dungeonTally(i));
    }
    return t;
}

/// The big layout's box under the items: what's left in each world and
/// how much of it is in logic, and the legend for the maps under it.
fn drawWorlds(cv: Canvas, ctx: Context, pal: Palette, x: usize, y: usize, h: usize, legend: bool) void {
    if (h < 10) return;
    cv.rect(x, y, kLeftWidth - 2, h, pal.cell);
    var buf: [24]u8 = undefined;
    const known = ctx.reach() != null;
    for ([_]data.World{ .light, .dark }, 0..) |world, k| {
        const ry = y + 2 + k * 9;
        if (ry + 7 > y + h) break;
        const t = worldTally(ctx, world);
        text(cv, x + 4, ry, if (world == .light) "LIGHT WORLD" else "DARK WORLD", kHeading);
        if (known) {
            textRight(cv, x + 116, ry, fmt(&buf, "{d} LEFT", .{t.left()}), if (t.left() == 0) kDim else kText);
            textRight(cv, x + kLeftWidth - 6, ry, fmt(&buf, "{d} IN LOGIC", .{t.logic}), if (t.logic == 0) kDim else kGood);
        } else {
            textRight(cv, x + kLeftWidth - 6, ry, fmt(&buf, "{d} LEFT OF {d}", .{ t.left(), t.total }), kText);
        }
    }
    if (legend and ctx.opts.legend and h >= 27) drawLegend(cv, ctx, x + 4, y + h - 7);
}

/// What the marker colors mean: with logic, all, some or none of what's
/// left in logic; without, not looked at, partly done, or a boss alive.
fn drawLegend(cv: Canvas, ctx: Context, x0: usize, y: usize) void {
    const Entry = struct { color: u32, word: []const u8 };
    const with_logic = [_]Entry{ .{ .color = kGood, .word = "IN" }, .{ .color = kAmber, .word = "SOME" }, .{ .color = kBad, .word = "OUT" }, .{ .color = kDone, .word = "DONE" } };
    const without = [_]Entry{ .{ .color = kTodo, .word = "NEW" }, .{ .color = kGold, .word = "SOME" }, .{ .color = kBad, .word = "BOSS" }, .{ .color = kDone, .word = "DONE" } };
    const entries: []const Entry = if (ctx.reach() != null) &with_logic else &without;
    var x = x0;
    for (entries) |e| {
        if (e.color == kDone and ctx.opts.cleared == .hide) continue;
        cv.rect(x, y, 5, 5, 0x000000);
        cv.rect(x, y, 4, 4, e.color);
        text(cv, x + 6, y, e.word, kDim);
        x += 6 + e.word.len * 4 + 4;
    }
}

fn drawMap(cv: Canvas, ctx: Context, pal: Palette, world: data.World, x0: usize, top: usize, size_u: usize, show_here: bool) void {
    const gfx = ctx.gfx;
    const st = ctx.st;
    const o = ctx.opts;
    const wi: usize = @backingInt(world);
    const want = size_u * cv.scale;
    const n = @min(want, 256);
    if (gfx.have_maps and want <= 256) scaleMaps(gfx, n);
    const here = st.inWorldDark() == (world == .dark);
    cv.rect(x0 - 1, top - 1, size_u + 2, size_u + 2, if (here and show_here) kGold else pal.cell);
    const px0 = x0 * cv.scale;
    const py0 = top * cv.scale;
    if (gfx.have_maps and want > 256) {
        // Bigger than the map is: each of its pixels drawn as a block,
        // darkened as the shrunk one is.
        for (0..want) |py| {
            const row = gfx.map[wi][(py * 256 / want) * 256 ..][0..256];
            for (0..want) |px| cv.put(px0 + px, py0 + py, blend(row[px * 256 / want], 0, 60));
        }
    } else if (gfx.have_maps) {
        // Drawn at the size it was shrunk to, centered in its box.
        const off = (want - n) / 2;
        for (0..n) |py| {
            for (0..n) |px| cv.put(px0 + off + px, py0 + off + py, gfx.scaled[wi][py * n + px]);
        }
    } else {
        cv.rect(x0, top, size_u, size_u, if (world == .light) 0x305830 else 0x403050);
    }
    // A size up on the big maps.
    const small: usize = (if (o.markers == .large) @as(usize, 4) else 3) + (if (size_u >= 150) @as(usize, 1) else 0);
    const known = ctx.reach() != null;
    // Checks: by logic, or without it bright until found, gold when some
    // are, grey once all are.
    for (0..data.kLocations.len) |i| {
        const at = locPlace(ctx, i);
        if (at.world != world) continue;
        const t = ctx.locTally(i);
        if (t.left() == 0 and o.cleared == .hide) continue;
        const color = statusColor(status(t.total, t.done, t.logic, known));
        const hit = Hit{ .loc = @intCast(i) };
        const r = marker(cv, x0, top, size_u, at.x, at.y, small, color, ctx.lit(hit), false);
        ctx.addHit(r.x -| 1, r.y -| 1, small + 3, small + 3, hit);
    }
    for (0..data.kDungeons.len) |i| {
        const at = dungeonPlace(ctx, i);
        if (at.world != world) continue;
        const look = dungeonLook(ctx, i);
        if (look.color == kDone and o.cleared == .hide) continue;
        const r = marker(cv, x0, top, size_u, at.x, at.y, small + 2, look.color, ctx.litDungeon() == i, true);
        ctx.addHit(r.x -| 1, r.y -| 1, small + 5, small + 5, .{ .dungeon_marker = @intCast(i) });
    }
}

/// A square marker centered on a map position given in percent, with a
/// dark edge (a white one when it's under the pointer); a dungeon's has a
/// dark middle, so it reads as a different thing. Where it went.
fn marker(cv: Canvas, x0: usize, y0: usize, size_u: usize, px: f32, py: f32, r: usize, color: u32, lit: bool, dungeon: bool) struct { x: usize, y: usize } {
    const cx: usize = @intFromFloat(@as(f32, @floatFromInt(size_u)) * px / 100.0);
    const cy: usize = @intFromFloat(@as(f32, @floatFromInt(size_u)) * py / 100.0);
    const x = x0 + @min(cx, size_u - 1);
    const y = y0 + @min(cy, size_u - 1);
    const lx = x -| r / 2;
    const ly = y -| r / 2;
    const edge: u32 = if (lit) 0xffffff else 0x000000;
    if (lit) cv.rect(lx -| 1, ly -| 1, r + 2, r + 2, edge) else cv.rect(lx, ly, r + 1, r + 1, edge);
    cv.rect(lx, ly, r, r, color);
    if (dungeon) cv.rect(lx + r / 2 - 1, ly + r / 2 - 1, 2, 2, blend(color, 0x000000, 150));
    return .{ .x = lx, .y = ly };
}

/// Where a `w` by `h` tooltip goes by part `at` in a tracker `sz` big: to
/// its right if there's room, else its left, else under it, else over it,
/// and failing all of those under it as far as it fits.
fn tooltipPlace(at: Region, w: usize, h: usize, sz: Size2) [2]usize {
    const ax: usize = at.x;
    const ay: usize = at.y;
    const aw: usize = at.w;
    const ah: usize = at.h;
    const beside_y = @min(ay, sz.h -| h);
    const across_x = @min(ax, sz.w -| w);
    if (ax + aw + 2 + w <= sz.w) return .{ ax + aw + 2, beside_y };
    if (ax >= w + 2) return .{ ax - w - 2, beside_y };
    if (ay + ah + 1 + h <= sz.h) return .{ across_x, ay + ah + 1 };
    if (ay >= h + 1) return .{ across_x, ay - h - 1 };
    return .{ across_x, sz.h -| h };
}

/// A box by the part under the pointer, listing its checks.
fn drawTooltip(cv: Canvas, tip: *const Tooltip, at: Region, sz: Size2) void {
    var widest = tip.title_len;
    for (tip.lines[0..tip.n]) |l| widest = @max(widest, l.len + (if (l.state != null) @as(usize, 2) else 0));
    const w = @min(widest * 4 + 7, sz.w);
    const room_lines = (sz.h -| 14) / 7;
    const lines = @min(tip.n, room_lines);
    const h = 12 + lines * 7;
    const p = tooltipPlace(at, w, h, sz);
    const x = p[0];
    const y = p[1];
    cv.rect(x, y, w, h, 0x9ad0ff);
    cv.rect(x + 1, y + 1, w - 2, h - 2, 0x0a0e16);
    text(cv, x + 4, y + 3, tip.title(), kHeading);
    for (tip.lines[0..lines], 0..) |l, i| {
        const ly = y + 11 + i * 7;
        const s = l.buf[0..l.len];
        if (l.state) |state| {
            const c = stateColor(state);
            cv.rect(x + 4, ly + 1, 3, 3, c);
            text(cv, x + 10, ly, s, if (state == .done or state == .marked) kDim else kText);
        } else {
            text(cv, x + 4, ly, s, kDim);
        }
    }
}

// --------------------------------------------------------------- tests

test "modes cycle through all three and back" {
    var m = Mode.off;
    for (0..3) |_| m = m.next();
    try std.testing.expectEqual(Mode.off, m);
    try std.testing.expectEqual(Mode.overlay, Mode.fromName("Overlay").?);
    // The panel beside the game is gone: an ini that still asks for it
    // gets the tracker over the game.
    try std.testing.expectEqual(Mode.overlay, Mode.fromName("panel").?);
}

test "the font has a glyph for every character it claims" {
    try std.testing.expectEqual(kGlyphs.len, kFont.len);
}

test "options read the way zelda3.ini writes them" {
    var o = Options{};
    try std.testing.expect(o.set("TrackerSize", "compact"));
    try std.testing.expect(o.set("TrackerCorner", "top-left"));
    try std.testing.expect(o.set("TrackerOpacity", "60%"));
    try std.testing.expect(o.set("TrackerLegend", "0"));
    try std.testing.expect(o.logic);
    try std.testing.expect(o.set("TrackerLogic", "0"));
    try std.testing.expect(!o.set("TrackerSize", "enormous"));
    try std.testing.expect(!o.set("Tracker", "panel"));
    try std.testing.expectEqual(Options.Size.compact, o.size);
    try std.testing.expectEqual(Options.Corner.top_left, o.corner);
    try std.testing.expectEqual(@as(u8, 60), o.opacity);
    try std.testing.expect(!o.legend);
    try std.testing.expect(!o.logic);
}

test "every layout fits the game's height" {
    inline for (.{ Options.Size.large, Options.Size.compact }) |sz| {
        for ([_]bool{ false, true }) |legend| {
            const o = Options{ .size = sz, .legend = legend };
            const s = size(o, true);
            try std.testing.expect(s.w <= kMaxWidth and s.h <= kHeight);
            try std.testing.expect(size(o, false).h <= kHeight);
        }
    }
    // The large left column, everything on, fits the game's height, and
    // so does the compact layout with its maps under it.
    try std.testing.expect(leftHeight(.{}) <= kHeight);
    try std.testing.expect(@max(compactHeight(.{}) + 2, 137) + 84 + 1 <= kHeight);
}

test "the big layout puts the large one's halves side by side over its maps" {
    const o = Options{ .size = .big };
    try std.testing.expectEqual(Size2{ .w = kBigWidth, .h = kBigHeight }, size(o, true));
    // Its top is as tall as the dungeon tiles; without maps, that's all.
    try std.testing.expect(1 + kRows * (kTileH + 1) <= kBigTop);
    try std.testing.expectEqual(@as(usize, kBigTop), size(o, false).h);
    // The two maps fit across it.
    try std.testing.expect(kBigWidth / 2 + 1 + kBigMap + 1 <= kBigWidth);
    // A window has its own layout.
    try std.testing.expectEqual(Options.Size.big, (Options{}).forWindow().size);
    var w = Options{};
    try std.testing.expect(w.set("TrackerWindowSize", "compact"));
    try std.testing.expectEqual(Options.Size.compact, w.forWindow().size);
}

test "a marker's color: done, then all, some or none of the rest in logic" {
    try std.testing.expectEqual(Status.done, status(3, 3, 0, true));
    try std.testing.expectEqual(Status.done, status(3, 3, 0, false));
    try std.testing.expectEqual(Status.all, status(3, 1, 2, true));
    try std.testing.expectEqual(Status.some, status(3, 1, 1, true));
    try std.testing.expectEqual(Status.none, status(3, 1, 0, true));
    try std.testing.expectEqual(Status.all, status(1, 0, 1, true));
    // Without logic, only whether it's been looked at.
    try std.testing.expectEqual(Status.todo, status(3, 0, 3, false));
    try std.testing.expectEqual(Status.partial, status(3, 1, 0, false));
}

test "a tally counts what's done, marked and in logic" {
    var save: [0x500]u8 = @splat(0);
    const st = State{ .save = &save };
    const checks = data.kDungeons[0].checks; // Eastern Palace, six
    var t = tallyOf(st, checks, 0b000101, false);
    try std.testing.expectEqual(Tally{ .total = 6, .done = 0, .logic = 2 }, t);
    save[checks[0].off] |= checks[0].mask;
    t = tallyOf(st, checks, 0b000101, false);
    // The one found no longer counts as in logic: it's done.
    try std.testing.expectEqual(Tally{ .total = 6, .done = 1, .logic = 1 }, t);
    try std.testing.expectEqual(Status.some, status(t.total, t.done, t.logic, true));
    t = tallyOf(st, checks, 0, true);
    try std.testing.expectEqual(@as(usize, 0), t.left());
    try std.testing.expectEqual(CheckState.done, stateOf(st, checks[0], 0, 0, false, true));
    try std.testing.expectEqual(CheckState.in_logic, stateOf(st, checks[2], 0b100, 2, false, true));
    try std.testing.expectEqual(CheckState.out, stateOf(st, checks[1], 0b100, 1, false, true));
    try std.testing.expectEqual(CheckState.marked, stateOf(st, checks[1], 0, 1, true, true));
    try std.testing.expectEqual(CheckState.unknown, stateOf(st, checks[1], 0, 1, false, false));
}

test "a prize guess goes round all five, a medallion's all four" {
    var g = PrizeGuess.unknown;
    const want = [_]PrizeGuess{ .green_pendant, .pendant, .crystal, .red_crystal, .unknown };
    for (want) |w| {
        g = g.next();
        try std.testing.expectEqual(w, g);
    }
    var m = seed_info.Medallion.unknown;
    for ([_]seed_info.Medallion{ .bombos, .ether, .quake, .unknown }) |w| {
        m = nextMedallion(m);
        try std.testing.expectEqual(w, m);
    }
}

test "marks read back as they were written" {
    var m = Marks{};
    m.loc[0] = true; // King's Tomb
    m.loc[data.kLocations.len - 1] = true;
    m.dungeon[3] = true;
    m.prize[1] = .red_crystal;
    m.prize[9] = .pendant;
    m.medallion[0] = .ether;
    m.medallion[1] = .quake;
    var buf: [4096]u8 = undefined;
    const s = m.write(1234567890123, &buf);
    try std.testing.expect(std.mem.indexOf(u8, s, "checked=King's Tomb\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "prize=Desert Palace:red-crystal\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "medallion=Turtle Rock:quake\n") != null);
    const back = Marks.parse(s).?;
    try std.testing.expectEqual(@as(u64, 1234567890123), back.seed);
    try std.testing.expect(std.meta.eql(m, back.marks));
    // Nothing marked is a seed line and no more; junk is skipped, and no
    // seed is no marks.
    const empty = Marks{};
    const e = Marks.parse(empty.write(7, &buf)).?;
    try std.testing.expect(std.meta.eql(empty, e.marks));
    const junk = Marks.parse("seed=5\r\nchecked=Nowhere\nprize=Eastern Palace:banana\nmedallion=Eastern Palace:ether\nbogus\n").?;
    try std.testing.expect(std.meta.eql(Marks{}, junk.marks));
    try std.testing.expect(Marks.parse("checked=King's Tomb\n") == null);
}

test "a tooltip goes beside what it's about, or under or over it when there's no room" {
    const sz = Size2{ .w = 192, .h = 224 };
    // A marker on the left: to its right.
    try std.testing.expectEqual([2]usize{ 18, 40 }, tooltipPlace(.{ .x = 10, .y = 40, .w = 6, .h = 6, .hit = .{ .loc = 0 } }, 80, 30, sz));
    // On the right: to its left.
    try std.testing.expectEqual([2]usize{ 98, 40 }, tooltipPlace(.{ .x = 180, .y = 40, .w = 6, .h = 6, .hit = .{ .loc = 0 } }, 80, 30, sz));
    // A row as wide as it all: under it, or over it near the bottom.
    try std.testing.expectEqual([2]usize{ 1, 86 }, tooltipPlace(.{ .x = 1, .y = 78, .w = 190, .h = 7, .hit = .{ .dungeon = 0 } }, 150, 60, sz));
    try std.testing.expectEqual([2]usize{ 1, 139 }, tooltipPlace(.{ .x = 1, .y = 200, .w = 190, .h = 7, .hit = .{ .dungeon = 0 } }, 150, 60, sz));
    // Too tall for either: as far down as it fits.
    try std.testing.expectEqual([2]usize{ 1, 4 }, tooltipPlace(.{ .x = 1, .y = 100, .w = 190, .h = 7, .hit = .{ .dungeon = 0 } }, 150, 220, sz));
}

test "the pointer finds the part drawn last where it is" {
    var hits = Hits{};
    hits.add(0, 0, 90, 18, .{ .dungeon = 3 });
    hits.add(2, 0, 18, 18, .{ .prize = 3 });
    try std.testing.expectEqual(Hit{ .prize = 3 }, hits.at(10, 5).?.hit);
    try std.testing.expectEqual(Hit{ .dungeon = 3 }, hits.at(40, 5).?.hit);
    try std.testing.expectEqual(Hit{ .dungeon = 3 }, hits.at(0.5, 17.9).?.hit);
    try std.testing.expect(hits.at(90, 5) == null);
    try std.testing.expect(hits.at(40, 18) == null);
    try std.testing.expectEqual(@as(?usize, 3), (Hit{ .prize = 3 }).dungeonOf());
    try std.testing.expectEqual(@as(?usize, kTurtleIndex), (Hit{ .medallion = 1 }).dungeonOf());
    try std.testing.expectEqual(@as(?usize, null), (Hit{ .loc = 3 }).dungeonOf());
}

var g_test_gfx: Gfx = .{};

test "drawing notes where every marker, dungeon, prize and medallion went" {
    const gfx = &g_test_gfx;
    var save: [0x500]u8 = @splat(0);
    var hits = Hits{};
    inline for (.{ Options.Size.large, Options.Size.compact, Options.Size.big }) |sz| {
        const o = Options{ .size = sz };
        const s = size(o, true);
        const px = try std.testing.allocator.alloc(u32, s.w * s.h);
        defer std.testing.allocator.free(px);
        const cv = Canvas{ .px = px.ptr, .pitch = s.w, .w = s.w, .h = s.h, .scale = 1 };
        draw(cv, .{ .gfx = gfx, .st = .{ .save = &save }, .opts = o, .hits = &hits }, true);
        var locs_seen: [data.kLocations.len]bool = @splat(false);
        var kinds: [@typeInfo(std.meta.Tag(Hit)).@"enum".field_names.len]usize = @splat(0);
        for (hits.list[0..hits.n]) |r| {
            kinds[@backingInt(std.meta.activeTag(r.hit))] += 1;
            if (r.hit == .loc) locs_seen[r.hit.loc] = true;
            // Every one is inside what was drawn.
            try std.testing.expect(@as(usize, r.x) + r.w <= s.w + 1 and @as(usize, r.y) + r.h <= s.h + 1);
        }
        for (locs_seen) |seen| try std.testing.expect(seen);
        try std.testing.expectEqual(@as(usize, data.kLocations.len), kinds[0]);
        try std.testing.expectEqual(@as(usize, data.kDungeons.len), kinds[1]);
        try std.testing.expectEqual(@as(usize, data.kDungeons.len), kinds[2]);
        try std.testing.expectEqual(@as(usize, seed_info.kPrizeDungeons.len), kinds[3]);
        try std.testing.expectEqual(@as(usize, 2), kinds[4]);
        // Every dungeon's prize is found where it was drawn.
        for (hits.list[0..hits.n]) |r| {
            if (r.hit != .prize) continue;
            const found = hits.at(@as(f32, @floatFromInt(r.x)) + 1, @as(f32, @floatFromInt(r.y)) + 1).?;
            try std.testing.expectEqual(r.hit, found.hit);
        }
    }
}
