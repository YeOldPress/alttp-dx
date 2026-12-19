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
