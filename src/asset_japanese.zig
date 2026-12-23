//! The Japanese game's dialogue and font, as an extra language.
//!
//! It shares nothing with the US text but the numbers of its commands. A
//! letter is one of 512 glyphs in two pages, kana and symbols in the first
//! and kanji in the second, each eleven pixels by sixteen, fourteen to a
//! line; a line that's full runs on to the next by itself. There's no
//! dictionary. In the ROM, and in the assets, a byte is:
//!
//!     00-F5, FF  a glyph of the first page (FF is a space)
//!     F6         scroll a line        F7-F9  go to line 1, 2 or 3
//!     FA         wait for a button    FB     the message starts (or ends)
//!     FC n       the text's speed     FD n   glyph n of the second page
//!     FE n (v)   the US game's command n, and its number if it takes one
//!
//! Nothing here is the game's own text or art; those are read from the ROM.

const std = @import("std");
const rom_mod = @import("rom.zig");
const us = @import("asset_text_tables.zig");
const build_mod = @import("asset_build.zig");
const player_name = @import("player_name.zig");

const Rom = rom_mod.Rom;

/// Set in a language's flags in kDialogueMap (and g_zenv.dialogue_flags)
/// when its text is encoded this way.
pub const kFlag: u8 = 4;

pub const kScroll: u8 = 0xf6;
pub const kLine1: u8 = 0xf7;
pub const kWaitkey: u8 = 0xfa;
pub const kEnd: u8 = 0xfb;
pub const kSpeed: u8 = 0xfc;
pub const kPage2: u8 = 0xfd;
pub const kCommand: u8 = 0xfe;
pub const kSpace: u8 = 0xff;
/// The glyph for the digit 0; the rest follow it.
pub const kDigit0: u8 = 0xa0;
const kLetterA: u8 = 0xaa;

/// The US game's first command, which FE's second byte counts from too.
pub const kFirstCommand: u8 = 0x67;
const kCommandCount = us.kCommandNames.len;

// ------------------------------------------------------------ the alphabet

const kPage1Text =
    "あいうえおやゆよかきくけこわをんさしすせそがぎぐたちつてとげござ" ++
    "なにぬねのじずぜはひふへほぞだぢまみむめもづでどらりるれろばびぶ" ++
    "べぼぱぴぷぺぽゃゅょっぁぃぅぇぉアイウエオヤユヨカキクケコワヲン" ++
    "サシスセソガギグタチツテトゲゴザナニヌネノジズゼハヒフヘホゾダヂ" ++
    "マミムメモヅデドラリルレロバビブベボパピプペポャュョッァィゥェォ" ++
    "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ『』?!、ー◀▶…。～";

/// The glyphs after those, from CF. The second, smaller alphabet is spelled
/// in brackets, so it isn't taken for the first. F6 to FE are commands, so
/// the glyphs there can't be written.
const kPage1Rest = [_][]const u8{
    "[A]",       "[B]",       "[C]",       "[LinkL]",   "[LinkR]",   "[D]",
    "[E]",       "[F]",       "[G]",       "'",
    "’",
    "_",         ".",
    "・",
    "[Snake]",   "[Ankh]",    "[Waves]",   "[Up]",      "[Down]",    "[Right]",
    "[Left]",    ">",         "[1HeartL]", "[2HeartL]", "[1HeartR]", "[3HeartL]",
    "[3HeartR]", "[4HeartL]", "[4HeartR]", "[H]",       "[I]",       "[J]",
    "[K]",       "[L]",       "[M]",       "[N]",       "[O]",       "[P]",
    "[Q]",
};

const kPage2Text =
    "娘城行教会神父訪頼通願平和司書戻様子湖達彼女言祭早雨剣盾解抜者味" ++
    "方無事出本当私他救倒度国退魔伝説必要良地図印思気人間兵病法屋手住" ++
    "連恵表金王信裏取引入口開見正幸運呼物付紋章所家闇読左側札穴道男大" ++
    "声下犯花深森水若美探今士店好代名迷立上光点目的押前夜十字北急昔果" ++
    "奥選続結定悪向歩時使古何村長配匹殿守精知山誰足冷黄力宝求先消封捕" ++
    "勇年姿話色々真紅場炎空面音吹中祈起右念再生庭路部川血完矢現在全体" ++
    "文秘密感賢陣残百近朝助術粉火注意走敵玉復活塔来帰忘東青持込逃銀勝" ++
    "集始攻撃命老心新世界箱木対特賊洞支盗族能力多聖両民予小強投服月姫";

/// The font has 力 twice. The game writes the first; this is the other.
const kSecondPower = 0x1f4;

/// What each glyph is written as in the dialogue file; empty for the ones
/// whose bytes are commands.
const kAlphabet: [512][]const u8 = blk: {
    @setEvalBranchQuota(20000);
    var t: [512][]const u8 = @splat("");
    var n: usize = 0;
    var it = std.unicode.Utf8View.initComptime(kPage1Text).iterator();
    while (it.nextCodepointSlice()) |ch| : (n += 1) t[n] = ch;
    for (kPage1Rest) |name| {
        t[n] = name;
        n += 1;
    }
    if (n != kScroll) @compileError("the first page's glyphs don't end where its commands start");
    t[kSpace] = "　";
    n = 256;
    it = std.unicode.Utf8View.initComptime(kPage2Text).iterator();
    while (it.nextCodepointSlice()) |ch| : (n += 1) t[n] = ch;
    if (n != 512) @compileError("the second page has 256 glyphs");
    t[kSecondPower] = "[力2]";
    break :blk t;
};

fn glyphNamed(token: []const u8) ?u16 {
    if (std.mem.eql(u8, token, " ")) return kSpace;
    for (kAlphabet, 0..) |name, i| {
        if (name.len != 0 and std.mem.eql(u8, name, token)) return @intCast(i);
    }
    return null;
}

/// The glyph for a character of the player's name, which the port's name
/// screen writes in the US alphabet (its place there). This font has no
/// small letters, so they're written as capitals.
pub fn fromUsLetter(c: u8) u8 {
    if (c < 26) return kLetterA + c;
    if (c < 52) return kLetterA + (c - 26);
    if (c < 62) return kDigit0 + (c - 52);
    if (c >= us.kAlphabet.len) return kSpace;
    const name = us.kAlphabet[c];
    const g: ?u16 = if (std.mem.eql(u8, name, "-"))
        glyphNamed("ー")
    else if (std.mem.eql(u8, name, ","))
        glyphNamed("、")
    else if (std.mem.eql(u8, name, "[...]"))
        glyphNamed("…")
    else if (std.mem.eql(u8, name, "("))
        glyphNamed("『")
    else if (std.mem.eql(u8, name, ")"))
        glyphNamed("』")
    else if (std.mem.eql(u8, name, "<"))
        glyphNamed("◀")
    else if (std.mem.eql(u8, name, ">"))
        glyphNamed("▶")
    else
        glyphNamed(name);
    return if (g) |x| (if (x < 256) @intCast(x) else kSpace) else kSpace;
}

// ------------------------------------------------------------ the dialogue

const kTextAddr: u32 = 0x9c8000;
/// The messages the Japanese game has, numbered from 1.
const kRomMessages = 394;
/// The messages the port opens, the US game's, numbered from 0.
pub const kMessages = 397;

/// The Japanese message that is the US game's `n`. The US game put two in
/// after its tenth, the cursors of a choice no Japanese message has, which
/// get the cursors of the choice before. The US game's 0 isn't there.
fn romMessage(n: usize) ?usize {
    if (n == 0) return null;
    return if (n <= 10) n else n - 2;
}

/// The US game's number for a message a table in `rom` names, which is the
/// number the port opens it by.
pub fn usMessage(rom: Rom, n: u16) u16 {
    return if (rom.language == .ja and n > 10 and n <= kRomMessages) n + 2 else n;
}

/// The messages in the ROM as readable text, in the US game's order.
pub fn decodeStrings(alloc: std.mem.Allocator, rom: Rom) ![][]u8 {
    var found: [kRomMessages][]u8 = undefined;
    var n: usize = 0;
    defer for (found[0..n]) |s| alloc.free(s);

    var s: std.ArrayList(u8) = .empty;
    defer s.deinit(alloc);
    var r = Reader{ .rom = rom };
    if (try r.next() != kEnd) return error.BadDialogue;
    while (n < kRomMessages) {
        const c = try r.next();
        switch (c) {
            kEnd => {
                found[n] = try s.toOwnedSlice(alloc);
                n += 1;
            },
            kScroll => try s.appendSlice(alloc, "[Scroll]"),
            kLine1...kLine1 + 2 => try s.print(alloc, "[{d}]", .{c - kLine1 + 1}),
            kWaitkey => try s.appendSlice(alloc, "[Waitkey]"),
            kSpeed => try s.print(alloc, "[Speed {d:0>2}]", .{try r.next()}),
            kPage2 => try s.appendSlice(alloc, kAlphabet[@as(usize, 256) + try r.next()]),
            kCommand => {
                const i = (try r.next()) -% kFirstCommand;
                if (i >= kCommandCount) return error.BadDialogue;
                if (us.kCommandLengths[i] == 2) {
                    try s.print(alloc, "[{s} {d:0>2}]", .{ us.kCommandNames[i], try r.next() });
                } else try s.print(alloc, "[{s}]", .{us.kCommandNames[i]});
            },
            else => try s.appendSlice(alloc, kAlphabet[c]),
        }
    }

    const out = try alloc.alloc([]u8, kMessages);
    var done: usize = 0;
    errdefer {
        for (out[0..done]) |x| alloc.free(x);
        alloc.free(out);
    }
    for (out, 0..) |*o, i| {
        o.* = try alloc.dupe(u8, if (romMessage(i)) |m| found[m - 1] else kAlphabet[kSpace]);
        done += 1;
    }
    return out;
}

const Reader = struct {
    rom: Rom,
    p: u32 = kTextAddr,

    /// The text is all in one bank, so running off its end means this isn't
    /// the Japanese game.
    fn next(self: *Reader) error{BadDialogue}!u8 {
        if (self.p > 0x9cffff) return error.BadDialogue;
        defer self.p += 1;
        return self.rom.getByte(self.p);
    }
};

/// One message back in the game's encoding. `diag` (asset_dialogue.zig's
/// Diag) is told what's wrong with one that can't be.
pub fn encode(alloc: std.mem.Allocator, s: []const u8, diag: anytype) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(alloc);
    var i: usize = 0;
    while (i < s.len) {
        const rest = s[i..];
        const token = if (rest[0] == '[') blk: {
            const close = std.mem.indexOfScalar(u8, rest, ']') orelse return diag.set("a '[' with no ']' after it", .{});
            break :blk rest[0 .. close + 1];
        } else rest[0..@min(rest.len, std.unicode.utf8ByteSequenceLength(rest[0]) catch 1)];
        i += token.len;

        if (glyphNamed(token)) |g| {
            if (g >= 256) try out.append(alloc, kPage2);
            try out.append(alloc, @truncate(g));
        } else if (rest[0] == '[') {
            try encodeCommand(alloc, &out, token[1 .. token.len - 1], diag);
        } else return diag.set("'{s}' isn't in this language's font", .{token});
    }
    return out.toOwnedSlice(alloc);
}

fn encodeCommand(alloc: std.mem.Allocator, out: *std.ArrayList(u8), inner: []const u8, diag: anytype) !void {
    var name = inner;
    var param: ?u8 = null;
    if (std.mem.indexOfScalar(u8, inner, ' ')) |sp| {
        name = inner[0..sp];
        const digits = std.mem.trim(u8, inner[sp + 1 ..], " ");
        param = std.fmt.parseInt(u8, digits, 10) catch return diag.set("[{s}]: '{s}' isn't a number from 0 to 255", .{ inner, digits });
    }
    const i = for (us.kCommandNames, 0..) |n, i| {
        if (std.mem.eql(u8, n, name)) break i;
    } else return diag.set("unknown command [{s}]", .{name});
    if ((us.kCommandLengths[i] == 2) != (param != null))
        return diag.set("[{s}] {s}", .{ name, if (param == null) "needs a number" else "doesn't take a number" });

    // The everyday ones have a byte of their own.
    const short = [_]struct { []const u8, u8 }{
        .{ "Scroll", kScroll }, .{ "1", kLine1 },         .{ "2", kLine1 + 1 },
        .{ "3", kLine1 + 2 },   .{ "Waitkey", kWaitkey }, .{ "Speed", kSpeed },
    };
    for (short) |x| {
        if (std.mem.eql(u8, x[0], name)) {
            try out.append(alloc, x[1]);
            break;
        }
    } else try out.appendSlice(alloc, &.{ kCommand, @intCast(i + kFirstCommand) });
    if (param) |v| try out.append(alloc, v);
}

// ------------------------------------------------------------ the overworld

/// The port names the overworld's 16 by 16 tiles by the US game's numbers,
/// for the ones it puts down itself. The Japanese game has all but seven of
/// them, in the same order, and one of its own. Where each run of them
/// starts, in both games' numbers; the ones between are the US game's only.
const kTileRuns = [_]struct { ja: u16, us: u16, n: u16 }{
    .{ .ja = 0, .us = 0, .n = 0x23f },
    .{ .ja = 0x23f, .us = 0x240, .n = 0x153 },
    .{ .ja = 0x392, .us = 0x394, .n = 4 },
    .{ .ja = 0x396, .us = 0x399, .n = 0x4ec },
    .{ .ja = 0x882, .us = 0x886, .n = 12 },
    .{ .ja = 0x88e, .us = 0x893, .n = 1 },
    .{ .ja = 0x88f, .us = 0x895, .n = 0x167 },
    // The Japanese game's own, in the place of one of the US game's.
    .{ .ja = 0x9f6, .us = 0x9fe, .n = 1 },
    .{ .ja = 0x9f7, .us = 0x9fc, .n = 2 },
    .{ .ja = 0x9f9, .us = 0x9ff, .n = kTiles - 0x9ff },
};
pub const kTiles = 3752;

/// The US number of the Japanese game's tile `t`.
pub fn usTile(t: u16) u16 {
    for (kTileRuns) |r| {
        if (t >= r.ja and t - r.ja < r.n) return r.us + (t - r.ja);
    }
    return 0;
}

/// The Japanese number of the US game's tile `t`, or null for one it hasn't
/// got.
pub fn jaTile(t: u16) ?u16 {
    for (kTileRuns) |r| {
        if (t >= r.us and t - r.us < r.n) return r.ja + (t - r.us);
    }
    return null;
}

/// What plays in an area: the track, and the ambient sound over it in the
/// high nibble. The Japanese game works this out as it goes; the port wants
/// the table the US game has, which these rules are. `stage` counts the light
/// world's four: before Zelda's rescue, the sword, Agahnim, and after him.
pub fn areaMusic(area: u32, stage: usize) u8 {
    if (area >= 128) return switch (area) {
        128 => 0x05,
        128 + 31 => 0x12,
        else => 0x02,
    };
    const x = area & 7;
    const y = area >> 3 & 7;
    const mountain = y < 2 and x != 2 and (x != 7 or y != 1);
    if (area >= 64) return if (mountain) 0x9d else 0x09;

    const woods = x < 2 and y < 2;
    const castle = x >= 2 and x <= 4 and y >= 2 and y <= 5;
    const village = (x < 2 and y >= 3 and y <= 5) or (x == 2 and y == 4);
    const desert = x < 2 and y >= 6;
    return switch (stage) {
        0 => if (woods) 0x05 else if (castle) 0x13 else 0x03,
        1 => if (woods) 0x55 else if (mountain) 0x52 else if (village) 0x07 else 0x02,
        2 => if (mountain) 0x52 else if (village) 0x07 else 0x02,
        else => if (mountain or desert) 0x52 else 0x02,
    };
}

// ------------------------------------------------------------ the font

pub const kGlyphs = 512;
pub const kGlyphW = 11;
pub const kGlyphH = 16;
/// Where the next letter won't fit, in pixels: the game's line is twenty
/// tiles wide, less the last ten pixels.
pub const kLineFull = 150;
/// A glyph's bytes: for its top half and then its bottom, the left eight
/// columns as a tile, then the three columns beside it, two bytes each, top
/// row in the high bit.
pub const kGlyphBytes = 44;
pub const kFontFile = "font_ja.png";

const kGlyphAddr: u32 = 0x8e8000;
/// Five bytes a glyph, a bit for each of its bytes from the fifth on: the
/// ones that aren't zero, which are the only ones the ROM has.
const kMaskAddr: u32 = 0x8eb844;

pub fn romFont(alloc: std.mem.Allocator, rom: Rom) ![]u8 {
    const out = try alloc.alloc(u8, kGlyphs * kGlyphBytes);
    errdefer alloc.free(out);
    @memset(out, 0);
    var p = kGlyphAddr;
    for (0..kGlyphs) |g| {
        for (0..40) |k| {
            const mask = rom.getByte(kMaskAddr + @as(u32, @intCast(g * 5 + k / 8)));
            if (mask & (@as(u8, 0x80) >> @intCast(k % 8)) == 0) continue;
            if (p >= kMaskAddr) return error.BadFont;
            out[g * kGlyphBytes + 4 + k] = rom.getByte(p);
            p += 1;
        }
    }
    // The glyphs end right where the masks start.
    if (p != kMaskAddr) return error.BadFont;
    return out;
}

/// Where pixel x, y of a glyph is: the byte its low bit is in (its high bit
/// is in the next one), and the bit.
fn place(x: usize, y: usize) struct { usize, u3 } {
    const half: usize = if (y >= 8) kGlyphBytes / 2 else 0;
    const row = y & 7;
    if (x < 8) return .{ half + row * 2, @intCast(7 - x) };
    return .{ half + 16 + (x - 8) * 2, @intCast(7 - row) };
}

/// Pixel x, y of glyph `g`, 0 to 3. A glyph the font hasn't got is blank.
pub fn pixel(font: []const u8, g: usize, x: usize, y: usize) u2 {
    const at, const bit = place(x, y);
    const i = g * kGlyphBytes + at;
    if (i + 1 >= font.len) return 0;
    return @intCast((font[i] >> bit & 1) | (font[i + 1] >> bit & 1) << 1);
}

// ------------------------------------------------------------ playing from the Japanese ROM
//
// The port's menus, its own text and the randomizer's are written for the US
// font: 128 letters in the US alphabet's order, eight pixels wide. When the
// assets are built from the Japanese ROM there isn't one, so kDialogueFont
// gets one after the game's own (kMenuFont), with the US letters' places
// taken by the Japanese font's.

/// Which of kDialogueFont's entries that is. It holds the tiles, their
/// widths, and the item menu's words (ItemText).
pub const kMenuFont = 1;

/// The glyph in the place of the US font's `c`.
fn menuGlyph(c: u8) u8 {
    return switch (c) {
        // The name screen has another I, i and ! and ten digits, for looks.
        0x5f, 0x60 => fromUsLetter('I' - 'A'),
        0x61 => fromUsLetter(62),
        // Its full stop is drawn in a color of its own, red in the menus.
        65 => @intCast(glyphNamed("。").?),
        0x76...0x7f => kDigit0 + (c - 0x76),
        else => fromUsLetter(c),
    };
}

/// The glyph for a letter of a file's name on the game's own screens
/// (fontSheet).
pub fn nameGlyph(l: player_name.Letter) u8 {
    const g = switch (l) {
        .us => |c| menuGlyph(c),
        .kana => |k| k,
    };
    return if (g == kSpace) kSheetBlank else g;
}

/// How many letters have a width, as in the US font.
const kMenuWidths = 99;
const kMenuTiles = 256;

/// The left eight columns of half a glyph, which are a tile as they are.
fn halfTile(font: []const u8, g: usize, half: usize) *const [16]u8 {
    return font[g * kGlyphBytes + half * (kGlyphBytes / 2) ..][0..16];
}

/// kDialogueFont's kMenuFont entry, from the game's own `font`.
pub fn menuFont(alloc: std.mem.Allocator, rom: Rom, font: []const u8) ![]u8 {
    var tiles: [kMenuTiles * 16]u8 = undefined;
    for (0..kMenuTiles) |t| {
        const c: u8 = @intCast((t >> 5) * 16 + (t & 15));
        tiles[t * 16 ..][0..16].* = halfTile(font, menuGlyph(c), t >> 4 & 1).*;
    }
    var widths: [kMenuWidths]u8 = undefined;
    for (&widths, 0..) |*w, c| {
        const g = menuGlyph(@intCast(c));
        w.* = if (g == kSpace) 4 else 1;
        for (0..8) |x| for (0..kGlyphH) |y| {
            if (pixel(font, g, x, y) != 0) w.* = @intCast(x + 1);
        };
    }
    const item_text = itemText(rom);
    return build_mod.packArrays(alloc, &.{ &tiles, &widths, std.mem.asBytes(&item_text) });
}

/// The whole first page as the Japanese game has it in video memory, which
/// its credits and its file select are written in: sixteen letters across,
/// each over its bottom half. A tile is eight wide and a letter eleven, so it
/// has the eight after the first, which is only ever outline or empty.
pub fn fontSheet(font: []const u8, out: *[512 * 16]u8) void {
    @memset(out, 0);
    for (0..512) |t| {
        const g = (t >> 5) * 16 + (t & 15);
        if (g == kSheetBlank) continue;
        for (0..8) |y| for (0..8) |x| {
            const v = pixel(font, g, x + 1, y + (t >> 4 & 1) * 8);
            const bit = @as(u8, 0x80) >> @intCast(x);
            if (v & 1 != 0) out[t * 16 + y * 2] |= bit;
            if (v & 2 != 0) out[t * 16 + y * 2 + 1] |= bit;
        };
    }
}

/// The glyph the sheet leaves empty, which the game's screens have where
/// there's no letter.
pub const kSheetBlank: u8 = 0xcc;

/// The glyphs of some words, for the port's own screens. They have to be in
/// the font's first page.
pub inline fn words(comptime s: []const u8) [std.unicode.utf8CountCodepoints(s) catch unreachable]u8 {
    return comptime blk: {
        @setEvalBranchQuota(200000);
        var out: [std.unicode.utf8CountCodepoints(s) catch unreachable]u8 = undefined;
        var it = std.unicode.Utf8View.initComptime(s).iterator();
        for (&out) |*g| {
            const ch = it.nextCodepointSlice().?;
            g.* = if (std.mem.eql(u8, ch, " ")) kSheetBlank else @intCast(glyphNamed(ch).?);
        }
        break :blk out;
    };
}

/// The item menu's words: tiles, 8 across and 2 down for a name, and 5 by 2
/// for what Link can do. In the order they're stored in.
pub const ItemText = extern struct {
    items: [20 * 16]u16,
    bottles: [8 * 16]u16,
    mushroom: [16]u16,
    flute: [2 * 16]u16,
    mirror: [16]u16,
    bow: [3 * 16]u16,
    gloves: [2 * 10]u16,
    ability: [8 * 10]u16,
    not_assigned: [16]u16,
};

fn itemText(rom: Rom) ItemText {
    var t: ItemText = undefined;
    const read = struct {
        fn f(r: Rom, at: u32, out: []u16) void {
            for (out, 0..) |*w, i| w.* = r.getWord(at + @as(u32, @intCast(i)) * 2);
        }
    }.f;
    const kNames = 0x8df1c9;
    read(rom, kNames, &t.items);
    read(rom, kNames + 20 * 32, &t.bottles);
    read(rom, kNames + 28 * 32, &t.mushroom);
    read(rom, kNames + 29 * 32, &t.flute);
    read(rom, kNames + 31 * 32, &t.mirror);
    // Between the mirror and the bows is the Triforce, which the US game
    // hasn't got and the port has no use for.
    read(rom, kNames + 33 * 32, &t.bow);
    read(rom, 0x8df951, &t.gloves);
    read(rom, 0x8df979, &t.ability);
    // A button with no item says なし, with the letters of two names.
    t.not_assigned = @splat(t.items[0]);
    t.not_assigned[10] = t.mushroom[14];
    t.not_assigned[12] = t.items[13 * 16 + 10];
    return t;
}

/// Writes one of the port's menu screens the way the ROM stores them: runs
/// of tiles, each with where it goes in video memory.
const Screen = struct {
    alloc: std.mem.Allocator,
    out: std.ArrayList(u8) = .empty,

    const Run = enum(u8) { across = 0, fill = 0x40, down = 0x80, fill_down = 0xc0 };

    fn header(self: *Screen, at: u16, run: Run, tiles: usize) !void {
        const n: u16 = @intCast(tiles * 2 - 1);
        try self.out.appendSlice(self.alloc, &.{ @intCast(at >> 8), @truncate(at), @backingInt(run) | @as(u8, @intCast(n >> 8)), @truncate(n) });
    }

    fn word(self: *Screen, w: u16) !void {
        try self.out.appendSlice(self.alloc, &.{ @truncate(w), @intCast(w >> 8) });
    }

    fn fill(self: *Screen, at: u16, run: Run, w: u16, tiles: usize) !void {
        try self.header(at, run, tiles);
        try self.word(w);
    }

    /// `first`, then `pair` over and over, then `last`: `tiles` in all.
    fn border(self: *Screen, at: u16, run: Run, tiles: usize, first: []const u16, pair: [2]u16, last: []const u16) !void {
        try self.header(at, run, tiles);
        for (first) |w| try self.word(w);
        for (0..tiles - first.len - last.len) |i| try self.word(pair[i & 1]);
        for (last) |w| try self.word(w);
    }

    /// A line of text, its top halves and then its bottoms, with an empty
    /// place between letters if `apart`.
    fn text(self: *Screen, at: u16, line: []const u8, apart: bool) !void {
        const step: usize = if (apart) 2 else 1;
        const tiles = (line.len - 1) * step + 1;
        for ([2]u16{ 0, 16 }) |half| {
            try self.header(at + half * 2, .across, tiles);
            for (0..tiles) |i| {
                const g = if (i % step == 0) line[i / step] else kSheetBlank;
                try self.word(kTextColor | player_name.tile(g) + half);
            }
        }
    }
};

/// The colors the file select's words are in.
pub const kTextColor: u16 = 0x1800;

/// The Japanese game's own name screen, which goes to video memory the way
/// the US one does.
const kNameScreen: u32 = 0x8ce415;

/// kBgTilemap_1 to kBgTilemap_4: the screens the file select is drawn on. The
/// name screen is the Japanese game's. The other three are arranged as the US
/// ones are, whose code draws on them, with the Japanese game's words.
pub fn menuScreen(alloc: std.mem.Allocator, rom: Rom, index: usize) ![]u8 {
    var s = Screen{ .alloc = alloc };
    errdefer s.out.deinit(alloc);
    switch (index) {
        1 => try nameScreen(&s, rom),
        2 => {
            try s.text(0x6065, &words("PLAYER SELECT"), false);
            try s.text(0x62c6, &words("コピーモード"), true);
            try s.text(0x6306, &words("KILLモード"), true);
        },
        3 => {
            try s.text(0x6065, &words("コピーモード"), true);
            try s.text(0x6306, &words("やっぱり やめる"), true);
        },
        4 => {
            try s.text(0x6065, &words("KILLモード"), true);
            try s.text(0x6103, &words("どのデータを けしますか?"), true);
            try s.text(0x6306, &words("やっぱり やめる"), true);
        },
        else => unreachable,
    }
    try s.out.append(alloc, 0xff);
    return s.out.toOwnedSlice(alloc);
}

/// The name screen out of the ROM: its words as they are, and its frames with
/// their pieces where menuSheet puts them.
fn nameScreen(s: *Screen, rom: Rom) !void {
    // The Japanese game has cleared the letters' box before it gets here,
    // where the port has papered the whole screen.
    for (0..20) |i| try s.fill(@intCast(0x10e3 + i * 32), .fill, 0x147f, 26);
    var p = kNameScreen;
    while (rom.getByte(p) & 0x80 == 0) {
        const frame = rom.getByte(p) < 0x60;
        const same = rom.getByte(p + 2) & 0x40 != 0;
        const len = ((@as(u32, rom.getByte(p + 2)) & 0x3f) << 8 | rom.getByte(p + 3)) + 1;
        for (0..4) |_| {
            try s.out.append(s.alloc, rom.getByte(p));
            p += 1;
        }
        for (0..if (same) 1 else len / 2) |_| {
            const w = rom.getWord(p);
            try s.word(if (frame) framePiece(w) orelse return error.BadScreen else kTextColor | (w & 0x3ff));
            p += 2;
        }
        if (p > kNameScreen + 0x2000) return error.BadScreen;
    }
}

/// A tile of the Japanese game's frames where the port has it: in the colors
/// and the half of video memory the US ones are in.
fn framePiece(w: u16) ?u16 {
    const t = w & 0x3ff;
    if (t == 0x7f) return 0x147f;
    if (t < 0x80 or t >= 0xc0) return null;
    for (kMenuPieces) |m| {
        if (m.from != @as(u8, @intCast(t - 0x80))) continue;
        const flips = @as(u16, @intFromBool(m.flip_x)) << 14 | @as(u16, @intFromBool(m.flip_y)) << 15;
        return 0x1580 | (w & 0xc000 ^ flips) | m.at;
    }
    return null;
}

/// The background sheet the file select's frames are in.
pub const kMenuSheet = 57;
const kSheetTile = 24;

/// Where the menus' code wants each piece of their frames, by its place in
/// the US game's sheet, and which of the Japanese game's pieces goes there:
/// the ones around its own name screen. Null is an empty one.
const kMenuPieces = blk: {
    const Piece = struct { at: u8, from: ?u8, flip_x: bool = false, flip_y: bool = false };
    // The name screen's title, which is where some of those go, in places
    // the US pieces leave free. The last row is no good, as animated tiles
    // are loaded over it.
    const spare = [16]u8{ 0x07, 0x08, 0x0e, 0x0f, 0x10, 0x17, 0x18, 0x1e, 0x1f, 0x20, 0x21, 0x22, 0x23, 0x27, 0x28, 0x2e };
    var title: [16]Piece = undefined;
    for (&title, spare, 0..) |*t, at, i| t.* = .{ .at = at, .from = (if (i < 8) 0x06 else 0x16 - 8) + i };
    break :blk [_]Piece{
        // The wall behind them.
        .{ .at = 0x01, .from = 0x10 },
        .{ .at = 0x02, .from = 0x10 },
        .{ .at = 0x11, .from = 0x10 },
        .{ .at = 0x12, .from = 0x10 },
        // The box.
        .{ .at = 0x03, .from = 0x05, .flip_x = true },
        .{ .at = 0x05, .from = 0x04 },
        .{ .at = 0x04, .from = 0x05 },
        .{ .at = 0x06, .from = 0x13, .flip_x = true },
        .{ .at = 0x16, .from = 0x13 },
        .{ .at = 0x13, .from = 0x05, .flip_x = true, .flip_y = true },
        .{ .at = 0x15, .from = 0x04, .flip_y = true },
        .{ .at = 0x14, .from = 0x05, .flip_y = true },
        // The bar down the name screen.
        .{ .at = 0x0d, .from = 0x15 },
        // The sign at the top, its left half; the right is its mirror image.
        // Its US shadow is the wall.
        .{ .at = 0x09, .from = 0x02, .flip_x = true },
        .{ .at = 0x0a, .from = 0x01 },
        .{ .at = 0x0b, .from = 0x01 },
        .{ .at = 0x0c, .from = 0x01 },
        .{ .at = 0x19, .from = 0x03, .flip_x = true },
        .{ .at = 0x29, .from = 0x03, .flip_x = true },
        .{ .at = 0x1a, .from = null },
        .{ .at = 0x2a, .from = null },
        .{ .at = 0x1d, .from = 0x02, .flip_x = true, .flip_y = true },
        .{ .at = 0x2d, .from = 0x01, .flip_y = true },
        .{ .at = 0x1b, .from = 0x01, .flip_y = true },
        .{ .at = 0x1c, .from = 0x01, .flip_y = true },
        .{ .at = 0x2b, .from = 0x10 },
        .{ .at = 0x2c, .from = 0x10 },
    } ++ title;
};

/// The naming screen's letters, ten rows of thirty two, which go by under the
/// line down its middle two tiles at a time. ◀ and ▶ move along the name and
/// 。 is the end of it.
pub const kNameGrid: [10][32]u8 = blk: {
    const rows = [10][]const u8{
        "あいうえお  がぎぐげご アイウエオ  ガギグゲゴ ABCD  ",
        "かきくけこ  ざじずぜぞ カキクケコ  ザジズゼゾ EFGH  ",
        "さしすせそ  だぢづでど サシスセソ  ダヂヅデド IJKL  ",
        "たちつてと  ばびぶべぼ タチツテト  バビブベボ MNOP  ",
        "なにぬねの  ぱぴぷぺぽ ナニヌネノ  パピプペポ QRST  ",
        "はひふへほ  ぁぃぅぇぉ ハヒフヘホ  ァィゥェォ UVWX  ",
        "まみむめも  ゃゅょ っ マミムメモ  ャュョ ッ YZー～  ",
        "や ゆ よ        ヤ ユ ヨ              ",
        "らりるれろ  ◀▶。。  ラリルレロ        ◀▶。。  ",
        "わをん ー        ワヲン ー              ",
    };
    var grid: [10][32]u8 = undefined;
    for (&grid, rows) |*g, r| g.* = words(r);
    break :blk grid;
};

/// kMenuSheet with its pieces where the menus look for them, stored the way
/// the game's decompressor takes it. `sheet` is the ROM's, decompressed.
pub fn menuSheet(alloc: std.mem.Allocator, sheet: []const u8) ![]u8 {
    if (sheet.len != 64 * kSheetTile) return error.BadSheet;
    var out: [64 * kSheetTile]u8 = sheet[0 .. 64 * kSheetTile].*;
    for (kMenuPieces) |p| {
        const to = out[@as(usize, p.at) * kSheetTile ..][0..kSheetTile];
        const from = sheet[@as(usize, p.from orelse {
            @memset(to, 0);
            continue;
        }) * kSheetTile ..][0..kSheetTile];
        // A row is two bytes of the first sixteen and one of the last eight.
        for (0..8) |y| {
            const r = if (p.flip_y) 7 - y else y;
            for ([3][2]usize{ .{ y * 2, r * 2 }, .{ y * 2 + 1, r * 2 + 1 }, .{ 16 + y, 16 + r } }) |b|
                to[b[0]] = if (p.flip_x) @bitReverse(from[b[1]]) else from[b[1]];
        }
    }
    // Runs of bytes to copy as they are, up to 1024 to a run.
    var packed_: std.ArrayList(u8) = .empty;
    errdefer packed_.deinit(alloc);
    var i: usize = 0;
    while (i < out.len) {
        const n = @min(out.len - i, 1024);
        try packed_.appendSlice(alloc, &.{ 0xe0 | @as(u8, @intCast(n - 1 >> 8)), @truncate(n - 1) });
        try packed_.appendSlice(alloc, out[i..][0..n]);
        i += n;
    }
    try packed_.append(alloc, 0xff);
    return packed_.toOwnedSlice(alloc);
}

// font_ja.png: the two pages one over the other, 32 glyphs across, each in
// a box with a line between them.
const kAcross = 32;
pub const kPngW = kAcross * (kGlyphW + 1) + 1;
pub const kPngH = kGlyphs / kAcross * (kGlyphH + 1) + 1;

fn pngAt(g: usize, x: usize, y: usize) usize {
    return (g / kAcross * (kGlyphH + 1) + 1 + y) * kPngW + g % kAcross * (kGlyphW + 1) + 1 + x;
}

/// The font's picture, in the palette asset_graphics.zig's fonts use.
pub fn fontToPixels(alloc: std.mem.Allocator, font: []const u8) ![]u8 {
    const px = try alloc.alloc(u8, kPngW * kPngH);
    @memset(px, 0);
    for (0..kGlyphs) |g| for (0..kGlyphH) |y| for (0..kGlyphW) |x| {
        px[pngAt(g, x, y)] = 96 + @as(u8, pixel(font, g, x, y));
    };
    return px;
}

pub fn fontFromPixels(alloc: std.mem.Allocator, px: []const u8) ![]u8 {
    const font = try alloc.alloc(u8, kGlyphs * kGlyphBytes);
    @memset(font, 0);
    for (0..kGlyphs) |g| for (0..kGlyphH) |y| for (0..kGlyphW) |x| {
        const v = px[pngAt(g, x, y)];
        const at, const bit = place(x, y);
        font[g * kGlyphBytes + at] |= (v & 1) << bit;
        font[g * kGlyphBytes + at + 1] |= (v >> 1 & 1) << bit;
    };
    return font;
}

// ------------------------------------------------------------ tests

const testing = std.testing;

const TestDiag = struct {
    buf: [160]u8 = undefined,
    len: usize = 0,

    fn set(self: *TestDiag, comptime fmt: []const u8, args: anytype) error{BadDialogue} {
        const written: []const u8 = std.fmt.bufPrint(&self.buf, fmt, args) catch &self.buf;
        self.len = written.len;
        return error.BadDialogue;
    }
};

test "every glyph that can be written has a name of its own" {
    for (kAlphabet, 0..) |name, i| {
        if (i >= kScroll and i < kSpace) {
            try testing.expectEqual(0, name.len);
        } else try testing.expectEqual(i, glyphNamed(name).?);
    }
}

test "letters and commands encode as the Japanese game has them" {
    var diag = TestDiag{};
    const got = try encode(testing.allocator, "[Speed 00][2]あ娘　[Window 02][Choose][Waitkey][Scroll]", &diag);
    defer testing.allocator.free(got);
    try testing.expectEqualSlices(u8, &.{ 0xfc, 0, 0xf8, 0x00, 0xfd, 0x00, 0xff, 0xfe, 0x6b, 2, 0xfe, 0x68, 0xfa, 0xf6 }, got);
    try testing.expectError(error.BadDialogue, encode(testing.allocator, "[Window]", &diag));
    try testing.expectEqualStrings("[Window] needs a number", diag.buf[0..diag.len]);
    try testing.expectError(error.BadDialogue, encode(testing.allocator, "é", &diag));
}

test "a player's name is written in the Japanese font" {
    try testing.expectEqual(0xaa, fromUsLetter(0)); // A
    try testing.expectEqual(0xaa, fromUsLetter(26)); // a
    try testing.expectEqual(0xc3, fromUsLetter(51)); // z
    try testing.expectEqual(0xa9, fromUsLetter(61)); // 9
    try testing.expectEqual(0xc7, fromUsLetter(62)); // !
    try testing.expectEqual(kSpace, fromUsLetter(0x59));
    for (0..256) |c| {
        const g = fromUsLetter(@intCast(c));
        try testing.expect(g < kScroll or g == kSpace);
    }
}

test "a font survives its picture" {
    const alloc = testing.allocator;
    const font = try alloc.alloc(u8, kGlyphs * kGlyphBytes);
    defer alloc.free(font);
    var rng = std.Random.DefaultPrng.init(1);
    rng.random().bytes(font);
    const px = try fontToPixels(alloc, font);
    defer alloc.free(px);
    const back = try fontFromPixels(alloc, px);
    defer alloc.free(back);
    try testing.expectEqualSlices(u8, font, back);
}

test "the Japanese ROM's dialogue encodes back to what the ROM holds" {
    const alloc = testing.allocator;
    var rom = Rom.load(alloc, "Zelda no Densetsu - Kamigami no Triforce (Japan).sfc") catch return error.SkipZigTest;
    defer rom.deinit();
    try testing.expectEqual(rom_mod.Language.ja, rom.language.?);
    const texts = try decodeStrings(alloc, rom);
    defer {
        for (texts) |t| alloc.free(t);
        alloc.free(texts);
    }
    try testing.expectEqual(kMessages, texts.len);
    var diag = TestDiag{};
    var p = kTextAddr;
    for (texts, 0..) |t, n| {
        // 11 and 12 are 9 and 10 again.
        if (n == 0 or n == 11 or n == 12) continue;
        const bytes = try encode(alloc, t, &diag);
        defer alloc.free(bytes);
        try testing.expectEqual(kEnd, rom.getByte(p));
        for (bytes, 1..) |b, i| try testing.expectEqual(rom.getByte(p + @as(u32, @intCast(i))), b);
        p += @intCast(1 + bytes.len);
    }
    try testing.expectEqual(kEnd, rom.getByte(p));
    alloc.free(try romFont(alloc, rom));
}

/// What a screen in the file select's format (Screen) leaves in video memory.
fn drawnScreen(stripes: []const u8) [0x2000]u16 {
    var vram: [0x2000]u16 = @splat(0);
    var p: usize = 0;
    while (stripes[p] & 0x80 == 0) {
        var at: usize = @as(usize, stripes[p]) << 8 | stripes[p + 1];
        const down = stripes[p + 2] & 0x80 != 0;
        const same = stripes[p + 2] & 0x40 != 0;
        const n = ((@as(usize, stripes[p + 2] & 0x3f) << 8 | stripes[p + 3]) + 1) / 2;
        p += 4;
        for (0..n) |i| {
            vram[at & 0x1fff] = std.mem.readInt(u16, stripes[p + (if (same) 0 else i * 2) ..][0..2], .little);
            at += if (down) 32 else 1;
        }
        p += if (same) 2 else n * 2;
    }
    return vram;
}

test "the file select's frames are where the US game has them" {
    const alloc = testing.allocator;
    const fileio = @import("fileio.zig");
    if (!fileio.exists("zelda3.sfc")) return error.SkipZigTest;
    var rom = try Rom.load(alloc, "zelda3.sfc");
    defer rom.deinit();
    if (rom.language != .us) return error.SkipZigTest;
    // Not the name screen, whose frame is another kind in each game.
    for (2..5) |i| {
        const theirs = try build_mod.buildBgTilemap(alloc, rom, i);
        defer alloc.free(theirs);
        const ours = try menuScreen(alloc, rom, i);
        defer alloc.free(ours);
        for (drawnScreen(theirs), drawnScreen(ours), 0..) |t, o, at| {
            // The frames are on a layer of their own, the words on another.
            const frame = at >= 0x1000 and at < 0x1800;
            if (frame) testing.expectEqual(t, o) catch |e| {
                std.debug.print("screen {d}, 0x{x}\n", .{ i, at });
                return e;
            };
        }
    }
    // And the music is what its rules say, in every area and stage.
    for (0..64) |area| for (0..4) |stage|
        try testing.expectEqual(rom.getByte(0x82c303 + @as(u32, @intCast(area + stage * 64))), areaMusic(@intCast(area), stage));
    for (64..160) |area|
        try testing.expectEqual(rom.getByte(0x82c403 + @as(u32, @intCast(area - 64))), areaMusic(@intCast(area), 0));
}

test "the overworld's tiles keep their US numbers" {
    for (0..kTiles) |t| {
        const us_number = usTile(@intCast(t));
        if (jaTile(us_number)) |back| if (us_number != 0) try testing.expectEqual(t, back);
    }
    // The US game's own.
    for ([_]u16{ 0x23f, 0x393, 0x398, 0x885, 0x892, 0x894 }) |t| try testing.expectEqual(null, jaTile(t));
}

test "the menus' frames unpack to the sheet they were made from" {
    const alloc = testing.allocator;
    var sheet: [64 * kSheetTile]u8 = undefined;
    for (&sheet, 0..) |*b, i| b.* = @truncate(i * 7 + (i >> 5));
    const packed_sheet = try menuSheet(alloc, &sheet);
    defer alloc.free(packed_sheet);
    var bank: [0x8000]u8 = @splat(0);
    @memcpy(bank[0..packed_sheet.len], packed_sheet);
    const back = try rom_mod.decomp(alloc, .{ .bytes = &bank, .language = null, .alloc = alloc }, 0x808000, false);
    defer alloc.free(back.data);
    try testing.expectEqual(sheet.len, back.data.len);
    // A piece no menu asks for is as it was, and the wall is the wall's.
    try testing.expectEqualSlices(u8, sheet[0x30 * kSheetTile ..][0..kSheetTile], back.data[0x30 * kSheetTile ..][0..kSheetTile]);
    try testing.expectEqualSlices(u8, sheet[0x10 * kSheetTile ..][0..kSheetTile], back.data[0x01 * kSheetTile ..][0..kSheetTile]);
}

test "the naming screen's letters are the ones the Japanese game has there" {
    const alloc = testing.allocator;
    const fileio = @import("fileio.zig");
    const path = "Zelda no Densetsu - Kamigami no Triforce (Japan).sfc";
    if (!fileio.exists(path)) return error.SkipZigTest;
    var rom = try Rom.load(alloc, path);
    defer rom.deinit();
    for (kNameGrid, 0..) |row, y| for (row, 0..) |g, x|
        try testing.expectEqual(rom.getByte(0x8cd7df + @as(u32, @intCast(y * 32 + x))), g);
    // And each is drawn where the cursor finds it.
    const screen = try menuScreen(alloc, rom, 1);
    defer alloc.free(screen);
    const vram = drawnScreen(screen);
    for (kNameGrid, 0..) |row, y| for (row, 0..) |g, x| {
        if (g == kSheetBlank or g == kSheetBlank + 1) continue;
        const col = (3 + x * 2) & 63;
        const at = (7 + y * 2) * 32 + (col & 31) + (col >> 5) * 0x400;
        try testing.expectEqual(player_name.tile(g), vram[at] & 0x3ff);
        try testing.expectEqual(player_name.tile(g) + 16, vram[at + 32] & 0x3ff);
    };
}
