//! What everyone says while a randomized file is played: alttpr.com's
//! script, the one VT writes into every ROM it makes (rando/vt_text.zig,
//! generated from its app/Text.php), with the lines it writes per seed,
//! and the changes z3randomizer's dialog.asm makes to which line is said.
//!
//! VT's script is a rewrite of the whole game's: most lines are jokes or
//! one-liners, and many it blanks ({NOTEXT}) so they're never seen at all:
//! the escort's, the maidens', the item get texts, the uncle's and the old
//! man's handing over, every line of Sahasrahla's but his errand. A blanked
//! line doesn't open a text box (z3randomizer's "Text Removal": the game
//! carries on at once, with the first answer of any choice taken; sprite.zig
//! and misc.zig ask skips()). Per seed it writes the uncle's parting words,
//! Blind's, the tavern man's and Ganon's taunts from its lists of jokes,
//! Sahasrahla's errand and the bomb shop's pitch (hints.zig's prize lines),
//! the telepathic tiles' hints (hints.zig), the tablets' and pedestal's
//! clue to their item, Ganon's word on the silver arrows, the goal's signs
//! and Ganon's refusal to die (goals.zig's checks), and Inverted's signs.
//!
//! A message is encoded when it's opened (messaging.zig asks message()):
//! laid out as convertDialogCompressed lays it out, wrapped at 19
//! characters with VT's PHP wordwrap and three lines to a box, into VT's
//! bytes (the Japanese game's encoding, which alttpr.com's ROMs keep), then
//! into the US text's, its letters the places of alttpr.com's font
//! (alttpr_font.zig: z3randomizer's glyphs, eight pixels wide, so VT's
//! fixed-width lines, spaces and all, look as they do there; messaging.zig
//! draws the message in it). VT's two runs of Japanese are romanized: the
//! kana are the Japanese ROM's, which the port hasn't got.
//!
//! One thing is the port's own on purpose: King Zora and the bottle
//! merchant say what they're selling before they're paid (texts.zig), as a
//! shop would, where VT blanks their lines.
//!
//! The script is for files from save version 2 on; version 1's keep the
//! game's script with the port's lines, as they always had.
const std = @import("std");
const vt = @import("vt_text.zig");
const game = @import("game.zig");
const items = @import("items.zig");
const locs = @import("locations.zig");
const hints = @import("hints.zig");
const goals = @import("goals.zig");
const receipt = @import("receipt.zig");
const font = @import("alttpr_font.zig");

const Item = items.Item;
const Loc = locs.Loc;
const Config = game.Config;

/// The game's ram, as variables.zig declares it. Only the functions that
/// run in the game reach it, so the randomizer's tests build without it.
extern var g_ram: [131072]u8;

/// Whether alttpr.com's script is the one spoken: a randomized file from
/// save version 2 on.
pub fn on() bool {
    return game.active() and !game.config().legacy_v1;
}

// ---------------------------------------------------------------- numbers

/// Messages the port opens, by the US game's numbers (VT's in vt_text.zig).
pub const kMsgSahasrahlaHaveMasterSword: u16 = 0x31; // z3randomizer's 0x2f
pub const kMsgBombShop: u16 = 0x117;
pub const kMsgBombShopBigBomb: u16 = 0x118;
pub const kMsgThiefMoney: u16 = 0x176;
/// z3randomizer's own, past the US game's end: the sign by the east Death
/// Mountain bridge, the fish's line, and the signs by Ganon's Tower and the
/// pyramid (tables.asm), and Ganon's lines on the silver arrows.
pub const kMsgSignBridge: u16 = 0x18e;
pub const kMsgFishMoney: u16 = 0x18f;
pub const kMsgSignTower: u16 = 0x190;
pub const kMsgSignGanon: u16 = 0x191;

/// King Zora's and the bottle merchant's sale, which keep the port's lines
/// (texts.zig's templates and the game's own around them).
fn portsOwn(msg: u16) bool {
    return switch (msg) {
        0x142...0x146, 0xd1...0xd4 => true,
        else => false,
    };
}

/// Whether a randomizer message `msg` is laid out for and drawn in
/// alttpr.com's font (alttpr_font.zig): all of them while its script is
/// spoken, but King Zora's and the merchant's sale.
pub fn inAlttprFont(msg: u16) bool {
    return on() and !portsOwn(msg);
}

/// The entry for message `msg`.
pub fn entry(msg: u16) ?*const vt.Entry {
    for (&vt.kEntries) |*e| {
        if (e.msg == msg) return e;
    }
    return null;
}

/// The entry VT calls `name`.
pub fn named(comptime name: []const u8) *const vt.Entry {
    return comptime blk: {
        @setEvalBranchQuota(100000);
        for (&vt.kEntries) |*e| {
            if (std.mem.eql(u8, e.name, name)) break :blk e;
        }
        @compileError("no VT message " ++ name);
    };
}

// --------------------------------------------- convertDialogCompressed

/// What convertDialogCompressed cuts a message to.
const kMaxBytes = 2046;
/// The characters on a line.
const kWrap = 19;

/// The longest message, in bytes of either encoding.
pub const kMaxOut = 2100;

/// VT's two runs of Japanese, romanized: alttpr.com draws them from the
/// Japanese ROM's kana, which the port's font hasn't got (alttpr_font.zig).
const kRomaji = [_]struct { kana: []const u8, latin: []const u8 }{
    .{ .kana = "このメッセージはニホンゴでそのまま", .latin = "Kono messeeji wa nihongo de sono mama" },
    .{ .kana = "すごい", .latin = "Sugoi" },
};

/// The text with kRomaji's runs put in, into `buf`.
fn romanize(text: []const u8, buf: []u8) ?[]const u8 {
    var n: usize = 0;
    var i: usize = 0;
    outer: while (i < text.len) {
        for (kRomaji) |r| {
            if (std.mem.startsWith(u8, text[i..], r.kana)) {
                if (n + r.latin.len > buf.len) return null;
                @memcpy(buf[n..][0..r.latin.len], r.latin);
                n += r.latin.len;
                i += r.kana.len;
                continue :outer;
            }
        }
        if (n >= buf.len) return null;
        buf[n] = text[i];
        n += 1;
        i += 1;
    }
    return buf[0..n];
}

/// How many characters `s` is (mb_strlen).
fn charCount(s: []const u8) usize {
    return std.unicode.utf8CountCodepoints(s) catch s.len;
}

/// The bytes of `s`'s first `n` characters (mb_substr).
fn firstChars(s: []const u8, n: usize) []const u8 {
    var it = std.unicode.Utf8View.initUnchecked(s).iterator();
    var k: usize = 0;
    while (k < n) : (k += 1) {
        _ = it.nextCodepointSlice() orelse break;
    }
    return s[0..it.i];
}

const kTrim = " \t\n\r\x00\x0b";

/// A growing list of lines, kept in one buffer.
const Lines = struct {
    buf: [kMaxOut * 2]u8 = undefined,
    used: usize = 0,
    starts: [256]usize = undefined,
    ends: [256]usize = undefined,
    n: usize = 0,

    fn add(l: *Lines, s: []const u8) bool {
        if (l.n == l.starts.len or l.used + s.len > l.buf.len) return false;
        @memcpy(l.buf[l.used..][0..s.len], s);
        l.starts[l.n] = l.used;
        l.used += s.len;
        l.ends[l.n] = l.used;
        l.n += 1;
        return true;
    }

    fn get(l: *const Lines, i: usize) []const u8 {
        return l.buf[l.starts[i]..l.ends[i]];
    }
};

/// PHP's wordwrap($line, 19, "\n") for a line of one-byte characters: a
/// space turned into a break where the line's grown to 19, or where the
/// next word won't fit.
fn wordwrapAscii(line: []const u8, out: *Lines) bool {
    var t: [kMaxOut]u8 = undefined;
    if (line.len > t.len) return false;
    @memcpy(t[0..line.len], line);
    var laststart: usize = 0;
    var lastspace: usize = 0;
    for (0..line.len) |cur| {
        if (t[cur] == ' ') {
            if (cur - laststart >= kWrap) {
                t[cur] = '\n';
                laststart = cur + 1;
            }
            lastspace = cur;
        } else if (cur - laststart >= kWrap and laststart != lastspace) {
            t[lastspace] = '\n';
            laststart = lastspace + 1;
        }
    }
    var it = std.mem.splitScalar(u8, t[0..line.len], '\n');
    while (it.next()) |s| if (!out.add(s)) return false;
    return true;
}

/// VT's mb_wordwrap (app/Helpers/str.php) for a line with a character of
/// more than one byte: word by word, trimmed.
fn wordwrapWide(line_in: []const u8, out: *Lines) bool {
    const line = std.mem.trimEnd(u8, line_in, kTrim);
    if (charCount(line) <= kWrap) return out.add(line);
    var actual: [kMaxOut]u8 = undefined;
    var an: usize = 0;
    var words = std.mem.splitScalar(u8, line, ' ');
    while (words.next()) |w| {
        if (charCount(actual[0..an]) + charCount(w) <= kWrap) {
            if (an + w.len + 1 > actual.len) return false;
            @memcpy(actual[an..][0..w.len], w);
            an += w.len;
            actual[an] = ' ';
            an += 1;
        } else {
            if (an != 0) {
                if (!out.add(std.mem.trimEnd(u8, actual[0..an], kTrim))) return false;
            }
            if (w.len + 1 > actual.len) return false;
            @memcpy(actual[0..w.len], w);
            an = w.len;
            actual[an] = ' ';
            an += 1;
        }
    }
    return out.add(std.mem.trim(u8, actual[0..an], kTrim));
}

fn isAscii(s: []const u8) bool {
    for (s) |c| if (c >= 0x80) return false;
    return true;
}

/// A command line's bytes (convertDialogCompressed's switch); null for one
/// it doesn't know, which it drops.
fn command(t: []const u8) ?[]const u8 {
    const kCommands = [_]struct { name: []const u8, bytes: []const u8 }{
        .{ .name = "{SPEED0}", .bytes = &.{ 0xFC, 0x00 } },
        .{ .name = "{SPEED2}", .bytes = &.{ 0xFC, 0x02 } },
        .{ .name = "{SPEED6}", .bytes = &.{ 0xFC, 0x06 } },
        .{ .name = "{PAUSE1}", .bytes = &.{ 0xFE, 0x78, 0x01 } },
        .{ .name = "{PAUSE3}", .bytes = &.{ 0xFE, 0x78, 0x03 } },
        .{ .name = "{PAUSE5}", .bytes = &.{ 0xFE, 0x78, 0x05 } },
        .{ .name = "{PAUSE7}", .bytes = &.{ 0xFE, 0x78, 0x07 } },
        .{ .name = "{PAUSE9}", .bytes = &.{ 0xFE, 0x78, 0x09 } },
        .{ .name = "{INPUT}", .bytes = &.{0xFA} },
        .{ .name = "{CHOICE}", .bytes = &.{ 0xFE, 0x68 } },
        .{ .name = "{ITEMSELECT}", .bytes = &.{ 0xFE, 0x69 } },
        .{ .name = "{CHOICE2}", .bytes = &.{ 0xFE, 0x71 } },
        .{ .name = "{CHOICE3}", .bytes = &.{ 0xFE, 0x72 } },
        .{ .name = "{C:GREEN}", .bytes = &.{ 0xFE, 0x77, 0x07 } },
        .{ .name = "{C:YELLOW}", .bytes = &.{ 0xFE, 0x77, 0x02 } },
        .{ .name = "{HARP}", .bytes = &.{ 0xFE, 0x79, 0x2D } },
        .{ .name = "{MENU}", .bytes = &.{ 0xFE, 0x6D, 0x00 } },
        .{ .name = "{BOTTOM}", .bytes = &.{ 0xFE, 0x6D, 0x01 } },
        .{ .name = "{NOBORDER}", .bytes = &.{ 0xFE, 0x6B, 0x02 } },
        .{ .name = "{CHANGEPIC}", .bytes = &.{ 0xFE, 0x67, 0xFE, 0x67 } },
        .{ .name = "{CHANGEMUSIC}", .bytes = &.{ 0xFE, 0x67 } },
        .{ .name = "{INTRO}", .bytes = &.{ 0xFE, 0x6E, 0x00, 0xFE, 0x77, 0x07, 0xFC, 0x03, 0xFE, 0x6B, 0x02, 0xFE, 0x67 } },
        .{ .name = "{IBOX}", .bytes = &.{ 0xFE, 0x6B, 0x02, 0xFE, 0x77, 0x07, 0xFC, 0x03, 0xF7 } },
    };
    for (kCommands) |c| if (std.mem.eql(u8, c.name, t)) return c.bytes;
    return null;
}

/// {NOTEXT}, which convertDialogCompressed writes in place of all else.
const kNoTextVt = [_]u8{ 0xFB, 0xFE, 0x6E, 0x00, 0xFE, 0x6B, 0x04 };

/// Dialog::charToHex: one character's bytes, VT's encoding.
fn charBytes(cp: u21, out: *[3]u8) []const u8 {
    switch (cp) {
        '0'...'9' => out[0] = @intCast(cp - '0' + 0xA0),
        'A'...'Z' => out[0] = @intCast(cp - 'A' + 0xAA),
        'a'...'z' => out[0] = @intCast(cp + 0x6F),
        else => {
            const kChars = [_]struct { cp: u21, b: []const u8 }{
                .{ .cp = ' ', .b = &.{0xFF} }, .{ .cp = 0x2265, .b = &.{0x99} }, // ≥
                .{ .cp = 0x2026, .b = &.{0x9F} }, // …
                .{ .cp = '?', .b = &.{0xC6} },
                .{ .cp = '!', .b = &.{0xC7} },
                .{ .cp = ',', .b = &.{0xC8} },
                .{ .cp = '-', .b = &.{0xC9} },
                .{ .cp = '.', .b = &.{0xCD} },
                .{ .cp = '~', .b = &.{0xCE} },
                .{ .cp = 0xFF5E, .b = &.{0xCE} }, // ～
                .{ .cp = ':', .b = &.{0xEA} },
                .{ .cp = '\'', .b = &.{0x9D} },
                .{ .cp = 0x2019, .b = &.{0x9D} }, // ’
                .{ .cp = '@', .b = &.{ 0xFE, 0x6A } },
                .{ .cp = '>', .b = &.{ 0x9B, 0x9C } },
                .{ .cp = '%', .b = &.{ 0xFD, 0x10 } },
                .{ .cp = '^', .b = &.{ 0xFD, 0x11 } },
                .{ .cp = '=', .b = &.{ 0xFD, 0x12 } }, .{ .cp = 0x2191, .b = &.{ 0xFD, 0x13 } }, // ↑
                .{ .cp = 0x2193, .b = &.{ 0xFD, 0x14 } }, // ↓
                .{ .cp = 0x2192, .b = &.{ 0xFD, 0x15 } }, // →
                .{ .cp = 0x2190, .b = &.{ 0xFD, 0x16 } }, // ←
                .{ .cp = 0xBC, .b = &.{ 0xE5, 0xE7 } }, // ¼
                .{ .cp = 0xBD, .b = &.{ 0xE6, 0xE7 } }, // ½
                .{ .cp = 0xBE, .b = &.{ 0xE8, 0xE9 } }, // ¾
                .{ .cp = 0x2665, .b = &.{ 0xEA, 0xEB } }, // ♥
                .{ .cp = 0x168B, .b = &.{ 0xFE, 0x6C, 0x00 } }, // ᚋ, the numbers shown
                .{ .cp = 0x168C, .b = &.{ 0xFE, 0x6C, 0x01 } },
                .{ .cp = 0x168D, .b = &.{ 0xFE, 0x6C, 0x02 } },
                .{ .cp = 0x168E, .b = &.{ 0xFE, 0x6C, 0x03 } },
            };
            for (kChars) |c| if (c.cp == cp) return c.b;
            // The kana, which only kRomaji's runs use, and anything else
            // VT doesn't know: a space.
            out[0] = 0xFF;
        },
    }
    return out[0..1];
}

/// A byte list with a cap.
const Bytes = struct {
    buf: []u8,
    n: usize = 0,

    fn put(b: *Bytes, s: []const u8) void {
        for (s) |c| {
            if (b.n < b.buf.len) b.buf[b.n] = c;
            b.n += 1;
        }
    }
};

/// convertDialogCompressed($text, $pause): VT's bytes for a message, into
/// `out` (kMaxOut long); null when it doesn't fit.
pub fn vtBytes(text_in: []const u8, pause: bool, out: []u8) ?[]u8 {
    var rbuf: [kMaxOut]u8 = undefined;
    const text = romanize(text_in, &rbuf) orelse return null;
    var lines: Lines = .{};
    var paragraphs = std.mem.splitScalar(u8, text, '\n');
    while (paragraphs.next()) |p| {
        const ok = if (isAscii(p)) wordwrapAscii(p, &lines) else wordwrapWide(p, &lines);
        if (!ok) return null;
    }
    var b: Bytes = .{ .buf = out };
    b.put(&.{0xFB});
    var pad_out = false;
    var line_count: isize = @intCast(lines.n);
    if (lines.n != 0 and std.mem.startsWith(u8, lines.get(lines.n - 1), "{")) line_count -= 1;
    var i: usize = 0;
    for (0..lines.n) |li| {
        const line = lines.get(li);
        const chars = firstChars(line, kWrap);
        if (chars.len != 0 and chars[0] == '{') {
            const t = std.mem.trim(u8, line, kTrim);
            if (std.mem.eql(u8, t, "{NOTEXT}")) {
                @memcpy(out[0..kNoTextVt.len], &kNoTextVt);
                return out[0..kNoTextVt.len];
            }
            if (std.mem.eql(u8, t, "{INTRO}")) pad_out = true;
            if (command(t)) |c| b.put(c);
            line_count -= 1;
            continue;
        }
        switch (i) {
            0 => {},
            1 => b.put(&.{0xF8}),
            else => b.put(&.{if (i >= 3 and i < lines.n) 0xF6 else 0xF9}),
        }
        var it = std.unicode.Utf8View.initUnchecked(chars).iterator();
        var k: usize = 0;
        while (it.nextCodepoint()) |cp| : (k += 1) {
            var tmp: [3]u8 = undefined;
            b.put(charBytes(cp, &tmp));
        }
        // The first box of the intro filled to the edge with spaces.
        if (pad_out and i < 3) while (k < kWrap) : (k += 1) b.put(&.{0xFF});
        i += 1;
        if (pause and i % 3 == 0 and line_count > @as(isize, @intCast(i))) b.put(&.{0xFA});
    }
    if (b.n > b.buf.len) return null;
    return out[0..@min(b.n, kMaxBytes)];
}

// ------------------------------------------------------------- the US text

// The US text's commands (asset_languages.zig's kCommandNames0, 0x67 on)
// and letters (kAlphabet0).
const kUsSpeed = 0x7a;
const kUsScroll = 0x73;
const kUsLine1 = 0x74;
const kUsLine2 = 0x75;
const kUsLine3 = 0x76;
const kUsWaitkey = 0x7e;
const kUsSpace = 0x59;

/// The US commands that take a byte after them.
fn usTakesByte(cmd: u8) bool {
    return switch (cmd) {
        0x6b, 0x6c, 0x6d, 0x6e, 0x77, 0x78, 0x79, 0x7a => true,
        else => false,
    };
}

/// One of VT's letters, as its place in alttpr.com's font (alttpr_font.zig,
/// the US font with z3randomizer's glyphs in it): what z3randomizer's
/// FontProperties draws for it, a space for what it draws nothing for.
/// (VT's hearts are two of its letters each there, as on alttpr.com,
/// though VT only writes them in lines it blanks.)
fn usLetter(b: u8) u8 {
    return font.slotOf(b) orelse kUsSpace;
}

/// VT's extra glyphs (0xFD and one byte): the Hylian bird, ankh and waves
/// and the arrows, in alttpr.com's font.
fn usGlyph(b: u8) u8 {
    return font.wideSlotOf(b) orelse kUsSpace;
}

/// VT's bytes for a message (from vtBytes, or a raw entry) as the US
/// dialogue asset holds one, its letters alttpr.com's font's places, into
/// `out`. Every character's a cell eight pixels wide there, as on
/// alttpr.com, so VT's spaces line its lines up as they do there.
pub fn toUs(src: []const u8, out: []u8) ?[]u8 {
    var b: Bytes = .{ .buf = out };
    var i: usize = 0;
    while (i < src.len) : (i += 1) {
        const c = src[i];
        const next: ?u8 = if (i + 1 < src.len) src[i + 1] else null;
        switch (c) {
            0xFB => {},
            0xFC => {
                b.put(&.{ kUsSpeed, next orelse 0 });
                i += 1;
            },
            0xFE => {
                const cmd = next orelse break;
                i += 1;
                b.put(&.{cmd});
                if (usTakesByte(cmd)) {
                    if (i + 1 < src.len) b.put(&.{src[i + 1]});
                    i += 1;
                }
            },
            0xFD => {
                b.put(&.{usGlyph(next orelse 0)});
                i += 1;
            },
            0xF6 => b.put(&.{kUsScroll}),
            0xF7 => b.put(&.{kUsLine1}),
            0xF8 => b.put(&.{kUsLine2}),
            0xF9 => b.put(&.{kUsLine3}),
            0xFA => b.put(&.{kUsWaitkey}),
            else => b.put(&.{usLetter(c)}),
        }
    }
    if (b.n > out.len) return null;
    return out[0..b.n];
}

/// `text` laid out as convertDialogCompressed does, in the US text, into
/// `out`.
pub fn encode(text: []const u8, pause: bool, out: []u8) ?[]u8 {
    var tmp: [kMaxOut]u8 = undefined;
    return toUs(vtBytes(text, pause, &tmp) orelse return null, out);
}

/// {NOTEXT} in the US text: ScrollSpd 0, Window 4.
pub const kNoText = [_]u8{ 0x6e, 0x00, 0x6b, 0x04 };

/// Whether a message, in the US text, is {NOTEXT}: z3randomizer's Text
/// Removal looks for its six bytes at the start.
pub fn isNoText(msg: []const u8) bool {
    return std.mem.startsWith(u8, msg, &kNoText);
}

fn encodeEntry(e: *const vt.Entry, out: []u8) ?[]u8 {
    if (e.blanked) {
        @memcpy(out[0..kNoText.len], &kNoText);
        return out[0..kNoText.len];
    }
    if (e.raw) |r| return toUs(r, out);
    return encode(e.text.?, e.pause, out);
}

// ------------------------------------- the Entrance Randomizer's layout

// ER lays its strings out its own way (Text.py's MultiByteCoreTextMapper,
// then CompressedTextMapper into the same bytes VT writes): word by word,
// nineteen to a line, a word longer than a line split where the line ends,
// with its own commands, {PAGEBREAK} among them, and the line 3 command
// written again after each scroll. Its quirks are kept: a first word of
// exactly nineteen characters leaves the line's room as it was, a word too
// long for any line is split without the space before it, and {BOTTOM} is
// {MENU}'s bytes.

/// ER's special_commands, as CompressedTextMapper writes them.
fn erCommand(t: []const u8) ?[]const u8 {
    const kCommands = [_]struct { name: []const u8, bytes: []const u8 }{
        .{ .name = "{SPEED0}", .bytes = &.{ 0xFC, 0x00 } },
        .{ .name = "{SPEED1}", .bytes = &.{ 0xFC, 0x01 } },
        .{ .name = "{SPEED2}", .bytes = &.{ 0xFC, 0x02 } },
        .{ .name = "{SPEED6}", .bytes = &.{ 0xFC, 0x06 } },
        .{ .name = "{PAUSE1}", .bytes = &.{ 0xFE, 0x78, 0x01 } },
        .{ .name = "{PAUSE3}", .bytes = &.{ 0xFE, 0x78, 0x03 } },
        .{ .name = "{PAUSE5}", .bytes = &.{ 0xFE, 0x78, 0x05 } },
        .{ .name = "{PAUSE7}", .bytes = &.{ 0xFE, 0x78, 0x07 } },
        .{ .name = "{PAUSE9}", .bytes = &.{ 0xFE, 0x78, 0x09 } },
        .{ .name = "{INPUT}", .bytes = &.{0xFA} },
        .{ .name = "{CHOICE}", .bytes = &.{ 0xFE, 0x68 } },
        .{ .name = "{ITEMSELECT}", .bytes = &.{ 0xFE, 0x69 } },
        .{ .name = "{CHOICE2}", .bytes = &.{ 0xFE, 0x71 } },
        .{ .name = "{CHOICE3}", .bytes = &.{ 0xFE, 0x72 } },
        .{ .name = "{HARP}", .bytes = &.{ 0xFE, 0x79, 0x2D } },
        .{ .name = "{MENU}", .bytes = &.{ 0xFE, 0x6D, 0x00 } },
        .{ .name = "{BOTTOM}", .bytes = &.{ 0xFE, 0x6D, 0x00 } },
        .{ .name = "{NOBORDER}", .bytes = &.{ 0xFE, 0x6B, 0x02 } },
        .{ .name = "{CHANGEPIC}", .bytes = &.{ 0xFE, 0x67, 0xFE, 0x67 } },
        .{ .name = "{CHANGEMUSIC}", .bytes = &.{ 0xFE, 0x67 } },
        .{ .name = "{PAGEBREAK}", .bytes = &.{ 0xFE, 0x7D } },
        .{ .name = "{INTRO}", .bytes = &.{ 0xFE, 0x6E, 0x00, 0xFE, 0x77, 0x07, 0xFC, 0x03, 0xFE, 0x6B, 0x02, 0xFE, 0x67 } },
        .{ .name = "{NOTEXT}", .bytes = &.{ 0xFE, 0x6E, 0x00, 0xFE, 0x6B, 0x04 } },
        .{ .name = "{IBOX}", .bytes = &.{ 0xFE, 0x6B, 0x02, 0xFE, 0x77, 0x07, 0xFC, 0x03 } },
        .{ .name = "{C:GREEN}", .bytes = &.{ 0xFE, 0x77, 0x07 } },
        .{ .name = "{C:YELLOW}", .bytes = &.{ 0xFE, 0x77, 0x02 } },
        .{ .name = "{C:WHITE}", .bytes = &.{ 0xFE, 0x77, 0x06 } },
        .{ .name = "{C:INV_WHITE}", .bytes = &.{ 0xFE, 0x77, 0x16 } },
        .{ .name = "{C:INV_YELLOW}", .bytes = &.{ 0xFE, 0x77, 0x12 } },
        .{ .name = "{C:INV_GREEN}", .bytes = &.{ 0xFE, 0x77, 0x17 } },
        .{ .name = "{C:RED}", .bytes = &.{ 0xFE, 0x77, 0x01 } },
        .{ .name = "{C:INV_RED}", .bytes = &.{ 0xFE, 0x77, 0x11 } },
    };
    for (kCommands) |c| if (std.mem.eql(u8, c.name, t)) return c.bytes;
    return null;
}

fn isCommandChar(c: u8) bool {
    return (c >= 'A' and c <= 'Z') or (c >= '0' and c <= '9') or c == '_' or c == ':';
}

/// The length of the command `s` starts with (re '^\{[A-Z0-9_:]+\}'), or 0.
fn commandAt(s: []const u8) usize {
    if (s.len < 3 or s[0] != '{') return 0;
    var i: usize = 1;
    while (i < s.len and isCommandChar(s[i])) : (i += 1) {}
    if (i == 1 or i >= s.len or s[i] != '}') return 0;
    return i + 1;
}

/// The command `s` ends with, a period after it or not (re
/// '(\{[A-Z0-9_:]+\})\.?$').
fn commandAtEnd(s: []const u8) ?[]const u8 {
    var e = s.len;
    if (e > 0 and s[e - 1] == '.') e -= 1;
    if (e < 3 or s[e - 1] != '}') return null;
    var i = e - 1;
    while (i > 0 and isCommandChar(s[i - 1])) i -= 1;
    if (i == 0 or i == e - 1 or s[i - 1] != '{') return null;
    return s[i - 1 .. e];
}

/// MultiByteCoreTextMapper.charlen: how much of a line a character takes.
fn erCharLen(cp: u21) usize {
    return switch (cp) {
        '>', 0xBC, 0xBD, 0x2665, 0x168B...0x168E => 2,
        '@' => 4,
        else => 1,
    };
}

fn erWordLen(w: []const u8) usize {
    var n: usize = 0;
    var it = std.unicode.Utf8View.initUnchecked(w).iterator();
    while (it.nextCodepoint()) |cp| n += erCharLen(cp);
    return n;
}

/// splitword: as much of `w` as `room` holds, and the rest.
fn erSplitWord(w: []const u8, room: isize) [2][]const u8 {
    var l: isize = 0;
    var it = std.unicode.Utf8View.initUnchecked(w).iterator();
    var at: usize = 0;
    while (it.nextCodepointSlice()) |c| {
        const cl: isize = @intCast(erCharLen(std.unicode.utf8Decode(c) catch ' '));
        if (l + cl > room) break;
        l += cl;
        at = it.i;
    }
    return .{ w[0..at], w[at..] };
}

/// RawMBTextMapper's bytes for one character, as CompressedTextMapper writes
/// them. The kana and kanji, which only kRomaji's runs use, and anything
/// else ER doesn't know (the arrows of VT's signs among them) are a space.
fn erChar(cp: u21, b: *Bytes) void {
    switch (cp) {
        '0'...'9' => b.put(&.{@intCast(cp + 0x70)}),
        'A'...'Z' => b.put(&.{@intCast(cp + 0x69)}),
        'a'...'z' => b.put(&.{@intCast(cp + 0x6F)}),
        else => {
            const kChars = [_]struct { cp: u21, b: []const u8 }{
                .{ .cp = ' ', .b = &.{0xFF} }, .{ .cp = 0x2265, .b = &.{0x99} }, // ≥
                .{ .cp = 0x300E, .b = &.{0xC4} }, // 『
                .{ .cp = 0x300F, .b = &.{0xC5} }, // 』
                .{ .cp = '?', .b = &.{0xC6} },
                .{ .cp = '!', .b = &.{0xC7} },
                .{ .cp = ',', .b = &.{0xC8} },
                .{ .cp = '-', .b = &.{0xC9} },
                .{ .cp = 0x1F844, .b = &.{0xCA} }, // 🡄
                .{ .cp = 0x1F846, .b = &.{0xCB} }, // 🡆
                .{ .cp = 0x2026, .b = &.{0x9F} }, // …
                .{ .cp = '.', .b = &.{0xCD} },
                .{ .cp = '~', .b = &.{0xCE} },
                .{ .cp = 0xFF5E, .b = &.{0xCE} }, // ～
                .{ .cp = ':', .b = &.{0xEA} },
                .{ .cp = '\'', .b = &.{0x9D} },
                .{ .cp = 0x2019, .b = &.{0x9D} }, // ’
                .{ .cp = '@', .b = &.{ 0xFE, 0x6A } },
                .{ .cp = '>', .b = &.{ 0x9B, 0x9C } },
                .{ .cp = 0xBC, .b = &.{ 0xE5, 0xE7 } }, // ¼
                .{ .cp = 0xBD, .b = &.{ 0xE6, 0xE7 } }, // ½
                .{ .cp = 0xBE, .b = &.{ 0xE8, 0xE9 } }, // ¾
                .{ .cp = 0x2665, .b = &.{ 0xEA, 0xEB } }, // ♥
                .{ .cp = 0x168B, .b = &.{ 0xFE, 0x6C, 0x00 } }, // ᚋ, the numbers shown
                .{ .cp = 0x168C, .b = &.{ 0xFE, 0x6C, 0x01 } },
                .{ .cp = 0x168D, .b = &.{ 0xFE, 0x6C, 0x02 } },
                .{ .cp = 0x168E, .b = &.{ 0xFE, 0x6C, 0x03 } },
            };
            for (kChars) |c| if (c.cp == cp) return b.put(c.b);
            b.put(&.{0xFF});
        },
    }
}

fn erString(s: []const u8, b: *Bytes) void {
    var it = std.unicode.Utf8View.initUnchecked(s).iterator();
    while (it.nextCodepoint()) |cp| erChar(cp, b);
}

/// A bump buffer for the strings the layout puts back to be laid out again.
const Scratch = struct {
    buf: [kMaxOut * 6]u8 = undefined,
    n: usize = 0,

    fn cat(s: *Scratch, parts: []const []const u8) ?[]const u8 {
        const start = s.n;
        for (parts) |p| {
            if (s.n + p.len > s.buf.len) return null;
            @memcpy(s.buf[s.n..][0..p.len], p);
            s.n += p.len;
        }
        return s.buf[start..s.n];
    }

    /// `w` with every `cmd` in it taken out (str.replace).
    fn without(s: *Scratch, w: []const u8, cmd: []const u8) ?[]const u8 {
        const start = s.n;
        var i: usize = 0;
        while (i < w.len) {
            if (std.mem.startsWith(u8, w[i..], cmd)) {
                i += cmd.len;
                continue;
            }
            if (s.n == s.buf.len) return null;
            s.buf[s.n] = w[i];
            s.n += 1;
            i += 1;
        }
        return s.buf[start..s.n];
    }

    /// ' '.join(words).
    fn join(s: *Scratch, words: []const []const u8) ?[]const u8 {
        const start = s.n;
        for (words, 0..) |w, i| {
            if (i != 0) _ = s.cat(&.{" "}) orelse return null;
            _ = s.cat(&.{w}) orelse return null;
        }
        return s.buf[start..s.n];
    }
};

const kErMaxLines = 512;
const kErMaxWords = 256;

/// CompressedTextMapper.convert($text, $pause): ER's bytes for a message
/// (VT's encoding, which they share), into `out` (kMaxOut long); null when
/// it doesn't fit.
pub fn erBytes(text_in: []const u8, pause: bool, out: []u8) ?[]u8 {
    var rbuf: [kMaxOut]u8 = undefined;
    const text = romanize(text_in, &rbuf) orelse return null;
    var scratch: Scratch = .{};
    var lines: [kErMaxLines][]const u8 = undefined;
    var head: usize = 0;
    var tail: usize = 0;
    var split = std.mem.splitScalar(u8, text, '\n');
    while (split.next()) |l| {
        if (tail == lines.len) return null;
        lines[tail] = l;
        tail += 1;
    }
    var b: Bytes = .{ .buf = out };
    b.put(&.{0xFB});
    const is_intro = std.mem.indexOf(u8, text, "{INTRO}") != null;
    var first_line = true;
    var lineindex: usize = 0;
    const wrap: isize = kWrap;

    while (head < tail) {
        var linespace: isize = wrap;
        const line = lines[head];
        head += 1;

        if (line.len != 0 and commandAt(line) == line.len) {
            if (std.mem.eql(u8, line, "{PAGEBREAK}")) {
                if (lineindex % 3 != 0) b.put(&.{0xFA});
                lineindex = 0;
            }
            if (erCommand(line)) |c| b.put(c);
            continue;
        }

        var words: [kErMaxWords][]const u8 = undefined;
        var wh: usize = 0;
        var wt: usize = 0;
        var ws = std.mem.splitScalar(u8, line, ' ');
        while (ws.next()) |w| {
            if (wt == words.len) return null;
            words[wt] = w;
            wt += 1;
        }
        if (first_line) {
            first_line = false;
        } else {
            b.put(&.{switch (lineindex) {
                0 => 0xF7,
                1 => 0xF8,
                else => 0xF9,
            }});
        }
        var pending_space = false;
        while (wh < wt) {
            var word = words[wh];
            wh += 1;

            const sc = commandAt(word);
            if (sc != 0) {
                const start_command = word[0..sc];
                if (erCommand(start_command)) |c| b.put(c);
                word = scratch.without(word, start_command) orelse return null;
            }
            var end_command: ?[]const u8 = null;
            var period = false;
            if (commandAtEnd(word)) |ec| {
                end_command = ec;
                word = scratch.without(word, ec) orelse return null;
                period = std.mem.endsWith(u8, word, ".");
            }

            const len: isize = @intCast(erWordLen(word));
            if (len > wrap) {
                const parts = erSplitWord(word, linespace);
                var rest = parts[1];
                if (end_command) |ec| {
                    rest = if (period)
                        scratch.cat(&.{ rest[0 .. rest.len - 1], ec, "." }) orelse return null
                    else
                        scratch.cat(&.{ rest, ec }) orelse return null;
                }
                wh -= 1;
                words[wh] = rest;
                head -= 1;
                lines[head] = scratch.join(words[wh..wt]) orelse return null;
                erString(parts[0], &b);
                break;
            }
            if (len <= linespace) {
                if (pending_space) erString(" ", &b);
                if (len < linespace) pending_space = true;
                linespace -= if (pending_space) len + 1 else 0;
                erString(if (period) word[0 .. word.len - 1] else word, &b);
                if (end_command) |ec| {
                    if (erCommand(ec)) |c| b.put(c);
                    if (period) erString(".", &b);
                }
            } else {
                // Out of room: the word and the rest of the line go on the
                // next.
                if (end_command) |ec| {
                    word = if (period)
                        scratch.cat(&.{ word[0 .. word.len - 1], ec, "." }) orelse return null
                    else
                        scratch.cat(&.{ word, ec }) orelse return null;
                }
                wh -= 1;
                words[wh] = word;
                head -= 1;
                lines[head] = scratch.join(words[wh..wt]) orelse return null;
                break;
            }
        }

        if (is_intro and lineindex < 3) {
            var k: isize = 0;
            while (k < linespace) : (k += 1) b.put(&.{0xFF});
        }
        const left = tail - head;
        const has_more_lines = left > 1 or (left == 1 and !std.mem.startsWith(u8, lines[head], "{"));
        lineindex += 1;
        if (pause and lineindex % 3 == 0 and has_more_lines) b.put(&.{0xFA});
        if (lineindex >= 3 and has_more_lines and !std.mem.eql(u8, lines[head], "{PAGEBREAK}")) b.put(&.{0xF6});
    }
    if (b.n > b.buf.len) return null;
    return out[0..b.n];
}

/// `text` laid out as the Entrance Randomizer does, in the US text, into
/// `out`.
pub fn erEncode(text: []const u8, pause: bool, out: []u8) ?[]u8 {
    var tmp: [kMaxOut]u8 = undefined;
    return toUs(erBytes(text, pause, &tmp) orelse return null, out);
}

fn erEncodeEntry(e: *const vt.Entry, out: []u8) ?[]u8 {
    if (e.blanked) {
        @memcpy(out[0..kNoText.len], &kNoText);
        return out[0..kNoText.len];
    }
    if (e.raw) |r| return toUs(r, out);
    return erEncode(e.text.?, e.pause, out);
}

// ------------------------------------------------------- per seed

/// A pick from one of VT's lists, the same every time for a seed: each
/// list draws from a stream of its own.
fn pick(list: []const []const u8, salt: u64) []const u8 {
    var rng = std.Random.DefaultPrng.init(game.seed() ^ (salt *% 0x9e3779b97f4a7c15));
    return list[rng.random().uintLessThan(usize, list.len)];
}

/// Each Region's getName(), by the port's Region.
const kRegionName = blk: {
    @setEvalBranchQuota(20000);
    const all = std.enums.values(locs.Region);
    var t: [all.len][]const u8 = undefined;
    for (all, 0..) |r, i| {
        t[i] = "Unknown";
        for (vt.kRegionNames) |n| {
            if (std.mem.eql(u8, n.region, @tagName(r))) t[i] = n.name;
        }
    }
    break :blk t;
};

pub fn regionName(loc: Loc, inverted: bool) []const u8 {
    return kRegionName[@backingInt(locs.regionIn(loc, inverted))];
}

/// An ItemTexts table, by the port's Item.
fn itemTextTable(comptime t: vt.ItemTexts) [items.kCount][]const u8 {
    @setEvalBranchQuota(400000);
    const all = std.enums.values(Item);
    var out: [all.len][]const u8 = undefined;
    for (all, 0..) |it, i| {
        out[i] = t.default;
        const class: []const u8 = switch (items.kind(it)) {
            .key => "Key",
            .big_key => "BigKey",
            .map => "Map",
            .compass => "Compass",
            else => "",
        };
        found: for (t.cases) |c| {
            for (c.tags) |tag| {
                const hit = switch (c.by) {
                    .item => std.mem.eql(u8, tag, @tagName(it)) or
                        // VT's alternate progressive bow is a ProgressiveBow.
                        (it == .progressive_bow_alternate and std.mem.eql(u8, tag, "progressive_bow")),
                    .class => std.mem.eql(u8, tag, class),
                };
                if (hit) {
                    out[i] = c.text;
                    break :found;
                }
            }
        }
    }
    return out;
}

const kTabletText = itemTextTable(vt.kTabletText);
const kPedestalText = itemTextTable(vt.kPedestalText);

/// The tablet's or pedestal's text about what's at `loc`.
pub fn itemText(table: *const [items.kCount][]const u8, it: Item, cfg: Config) []const u8 {
    // Retro's keys are any dungeon's (rom.genericKeys: KeyGK).
    const shown = if (cfg.genericKeys() and items.kind(it) == .key) Item.key_gk else it;
    return table[@backingInt(shown)];
}

/// Ganon's silver arrows lines (setTexts's bow hint): where the first and
/// the second of two progressive bows are, or both where the silver arrows
/// are, or one of VT's jokes.
pub const SilverLines = struct { first: []const u8, second: []const u8 };

pub fn silverLines(placed: *const hints.Placed, cfg: Config, buf1: []u8, buf2: []u8) SilverLines {
    var silvers: ?Loc = null;
    var bow_and_silvers: ?Loc = null;
    for (std.enums.values(Loc)) |l| {
        const it = placed[@backingInt(l)] orelse continue;
        switch (it) {
            .silver_arrow_upgrade => silvers = silvers orelse l,
            .bow_and_silver_arrows => bow_and_silvers = bow_and_silvers orelse l,
            else => {},
        }
    }
    const inverted = cfg.mode == .inverted;
    // The first is the alternate bow (game.altBow), handed over as 0x65.
    if (game.bowPair(placed, game.seed(), cfg)) |bows| {
        return .{ .first = arrowsIn(bows[0], inverted, buf1), .second = arrowsIn(bows[1], inverted, buf2) };
    }
    if (silvers orelse bow_and_silvers) |l| {
        const s = arrowsIn(l, inverted, buf1);
        return .{ .first = s, .second = s };
    }
    const joke = pick(&vt.kGanonNoSilvers, 5);
    return .{ .first = joke, .second = joke };
}

fn arrowsIn(loc: Loc, inverted: bool, buf: []u8) []const u8 {
    if (locs.regionIn(loc, inverted) == .ganons_tower) return "Did you find\nthe arrows in\nMy tower?";
    return std.fmt.bufPrint(buf, "Did you find\nthe arrows in\n{s}", .{regionName(loc, inverted)}) catch "Did you find\nthe arrows in\nMy tower?";
}

/// The goal's lines (setTexts): Ganon's, as he lands and as he falls into
/// the dark, while he can't be beaten, and the signs.
pub fn ganonFallInAlt(cfg: Config) []const u8 {
    return switch (cfg.goal) {
        .pedestal => "You cannot\nkill me. You\nshould go for\nyour real goal\nIt's on the\npedestal.\n\nYou dingus!\n",
        .triforce_hunt => "So you thought\nyou could come\nhere and beat\nme? I have\nhidden the\nTriforce\npieces well.\nWithout them,\nyou can't win!",
        else => "You think you\nare ready to\nface me?\n\nI will not die\n\nunless you\ncomplete your\ngoals. Dingus!",
    };
}

pub const kGanonPhase3Alt = "Got wax in\nyour ears?\nI cannot die!";

pub fn towerSign(cfg: Config, buf: []u8) []const u8 {
    const n = goals.towerCrystals(cfg);
    if (n >= 7) return named("sign_ganons_tower").text.?;
    if (n == 1) return "You need 1 crystal to enter.";
    return std.fmt.bufPrint(buf, "You need {d} crystals to enter.", .{n}) catch unreachable;
}

pub fn ganonSign(cfg: Config, buf: []u8) []const u8 {
    const n = cfg.crystals_ganon;
    const one = n == 1;
    return switch (cfg.goal) {
        .ganon => if (one)
            "To beat Ganon you must collect 1 Crystal and defeat his minion at the top of his tower."
        else
            std.fmt.bufPrint(buf, "To beat Ganon you must collect {d} Crystals and defeat his minion at the top of his tower.", .{n}) catch unreachable,
        .fast_ganon => if (one) "You need 1 Crystal to beat Ganon." else std.fmt.bufPrint(buf, "You need {d} Crystals to beat Ganon.", .{n}) catch unreachable,
        .ganonhunt => std.fmt.bufPrint(buf, "To beat Ganon you must collect {d} Triforce Pieces.", .{goals.goalRequired(cfg)}) catch unreachable,
        .pedestal => "You need to get to the pedestal... Dingus!",
        .triforce_hunt => "Go find the Triforce pieces... Dingus!",
        .dungeons => "You need to defeat all of Ganon's bosses.",
        .completionist => "You need to collect EVERY item and defeat EVERY boss.",
    };
}

pub fn murahdahla(cfg: Config, buf: []u8) []const u8 {
    return std.fmt.bufPrint(buf, "Hello @. I\nam Murahdahla, brother of\nSahasrahla and Aginah. Behold the power of\ninvisibility.\n\n\n\n\xe2\x80\xa6 \xe2\x80\xa6 \xe2\x80\xa6\n\nWait! you can see me? I knew I should have\nhidden in  a hollow tree. If you bring\n{d} triforce pieces, I can reassemble it.", .{goals.goalRequired(cfg)}) catch unreachable;
}

// ---------------------------------------------------------------- playing

var g_text: [kMaxOut]u8 = undefined;
var g_out: [kMaxOut]u8 = undefined;
var g_buf2: [256]u8 = undefined;

/// player_is_indoors.
fn indoors() bool {
    return g_ram[0x1b] != 0;
}

/// z3randomizer's BowTracking, in the file's ram copy.
fn bowTracking() u8 {
    return g_ram[0xf000 + receipt.kBowTracking];
}

/// The goal's message `msg` now (z3randomizer's DialogGanon1 and 2, and
/// the signs tables.asm points at its own), or null for the rest of the
/// script. Asked before the port's own lines, as goals.zig's were.
pub fn goalMessage(msg: u16) ?[]const u8 {
    if (!on()) return null;
    const cfg = game.config();
    if (cfg.entrance_shuffle != .none) return erGoalMessage(msg, cfg);
    const text: []const u8 = switch (msg) {
        goals.kMsgGanonIntro => if (goals.ganonVulnerable()) return null else ganonFallInAlt(cfg),
        goals.kMsgGanonDark => if (goals.ganonVulnerable()) return null else kGanonPhase3Alt,
        kMsgSignTower => towerSign(cfg, &g_text),
        kMsgSignGanon => ganonSign(cfg, &g_text),
        goals.kMsgMurahdahla => if (goals.turnInIn(cfg)) murahdahla(cfg, &g_text) else return null,
        else => return null,
    };
    return encode(text, true, &g_out);
}

/// While alttpr.com's script is spoken, message `msg` as it has it, in the
/// US text; null for the game's own (King Zora's and the merchant's, and
/// the few the US game has that VT hasn't). Asked after the port's own
/// lines (texts.zig's).
pub fn message(msg: u16) ?[]const u8 {
    if (!on()) return null;
    if (portsOwn(msg)) return null;
    const cfg = game.config();
    if (cfg.entrance_shuffle != .none) return erMessage(msg, cfg);
    if (seedText(msg, cfg)) |t| return encode(t, true, &g_out);
    const e = entry(msg) orelse return null;
    if (cfg.mode == .inverted) {
        for (vt.kInverted) |o| {
            if (std.mem.eql(u8, o.name, e.name)) return encode(o.text, o.pause, &g_out);
        }
    }
    return encodeEntry(e, &g_out);
}

/// What VT writes over message `msg` for the seed being played, if it's
/// one it does.
fn seedText(msg: u16, cfg: Config) ?[]const u8 {
    // The telepathic tiles' hints and the prize lines.
    if (hints.vtLine(msg, &g_text)) |t| return t;
    return switch (msg) {
        named("uncle_leaving_text").msg.? => pick(&vt.kUncle, 1),
        named("blind_by_the_light").msg.? => pick(&vt.kBlind, 2),
        named("kakariko_tavern_fisherman").msg.? => pick(&vt.kTavernMan, 3),
        named("ganon_fall_in").msg.? => pick(&vt.kGanon1, 4),
        named("end_triforce").msg.? => std.fmt.bufPrint(&g_text, "{{NOBORDER}}\n{s}", .{pick(&vt.kTriforce, 6)}) catch null,
        named("sign_north_of_links_house").msg.? => if (!cfg.hints) "Randomizer v31\n\n>    -veetorp" else null,
        named("tablet_ether_book").msg.? => itemText(&kTabletText, game.itemAt(.ether_tablet) orelse .nothing, cfg),
        named("tablet_bombos_book").msg.? => itemText(&kTabletText, game.itemAt(.bombos_tablet) orelse .nothing, cfg),
        named("mastersword_pedestal_translated").msg.? => itemText(&kPedestalText, game.itemAt(.master_sword_pedestal) orelse .nothing, cfg),
        // Ganon falling into the dark, while he can be beaten
        // (DialogGanon2, by BowTracking): no bow, the silver arrows, or
        // where to find them: where the alternate progressive bow is (the
        // one handed over as 0x65, game.altBow), or once it's been found
        // (BowTracking's 0x20) where the other is.
        goals.kMsgGanonDark => blk: {
            const bow = bowTracking();
            if (bow & 0x80 == 0) break :blk named("ganon_phase_3_no_bow").text.?;
            if (bow & 0x40 != 0) break :blk named("ganon_phase_3_silvers").text.?;
            const placed = placedNow();
            const lines = silverLines(placed, cfg, &g_text, &g_buf2);
            break :blk if (bow & 0x20 != 0) lines.second else lines.first;
        },
        // The fish thrown back says the line z3randomizer gives it; the
        // men in the caves say nothing (thief_money is blanked).
        kMsgThiefMoney => if (indoors()) null else named("fish_money").text.?,
        else => null,
    };
}

// ------------------------------------------- the Entrance Randomizer's
//
// A seed with entrance shuffle is the Entrance Randomizer's ROM on
// alttpr.com, text and all (VT writes ER's patch whole), so its script is
// ER's: Text.py's table (er/text_data.zig, nearly VT's line for line but
// not quite), laid out ER's way (erBytes), with what Rom.py's
// write_strings writes per seed: its hints (er/hints.zig), its own lists
// of jokes for the uncle, Blind, the tavern man, Ganon, the Triforce, the
// bomb shop's big bomb and Sahasrahla once he's given his item (which VT
// leaves blanked), each item's pedestal_hint_text on the tablets and the
// pedestal, its goal signs and Ganon's refusals, and its three Inverted
// lines. King Zora's and the merchant's sale are the port's here too.

const er_text = @import("er/text_data.zig");
const er_hints = @import("er/hints.zig");
const er_hint_data = @import("er/hint_data.zig");

/// The entry for message `msg` in ER's table.
pub fn erEntry(msg: u16) ?*const vt.Entry {
    for (&er_text.kEntries) |*e| {
        if (e.msg == msg) return e;
    }
    return null;
}

/// The entry ER calls `name`.
pub fn erNamed(comptime name: []const u8) *const vt.Entry {
    return comptime blk: {
        @setEvalBranchQuota(100000);
        for (&er_text.kEntries) |*e| {
            if (std.mem.eql(u8, e.name, name)) break :blk e;
        }
        @compileError("no ER message " ++ name);
    };
}

comptime {
    // er/hint_data.zig's jokes are junk_texts in the game's spelling, one
    // for one.
    if (er_hint_data.kJunk.len != er_text.kJunk.len) @compileError("junk_texts differ");
}

/// A hint as ER writes it: er/hints.zig's jokes are kept in the game's
/// spelling, so the joke's own.
fn erJunk(h: []const u8) []const u8 {
    for (er_hint_data.kJunk, 0..) |j, i| {
        if (std.mem.eql(u8, j, h)) return er_text.kJunk[i];
    }
    return h;
}

/// write_strings's text for the tablets and the pedestal: the item's
/// pedestal_hint_text, "Some Hot Air" for nothing there and "Unknown Item"
/// for one it has none for.
pub fn erItemText(it_in: ?Item, cfg: Config) []const u8 {
    const it = it_in orelse return "Some Hot Air";
    // Retro's keys are any dungeon's: Small Key (Universal).
    const shown = if (cfg.genericKeys() and items.kind(it) == .key) Item.key_gk else it;
    const name = er_hints.erName(shown) orelse return "Unknown Item";
    for (er_text.kPedestalHints) |h| {
        if (std.mem.eql(u8, h.name, name)) return h.text;
    }
    return "Unknown Item";
}

/// Ganon while he can't be beaten, as he lands (ganon_fall_in_alt) and
/// as he falls into the dark (ganon_phase_3_alt), by write_strings's goal
/// (the Triforce Hunt's, Ganonhunt's and the pedestal's, the rest).
pub fn erGanonFallInAlt(cfg: Config) []const u8 {
    return switch (cfg.goal) {
        .triforce_hunt, .ganonhunt => "Why are you even here?\n You can't even hurt me! Get the Triforce Pieces.",
        .pedestal => "Why are you even here?\n You can't even hurt me! Your goal is at the pedestal.",
        else => "You cannot defeat me until you finish your goal!",
    };
}

pub fn erGanonPhase3Alt(cfg: Config) []const u8 {
    return switch (cfg.goal) {
        .triforce_hunt, .ganonhunt, .pedestal => "Seriously? Go Away, I will not Die.",
        else => "Got wax in\nyour ears?\nI can not die!",
    };
}

/// sign_ganons_tower: the crystals, whatever their number (all seven
/// included).
pub fn erTowerSign(cfg: Config, buf: []u8) []const u8 {
    const n = goals.towerCrystals(cfg);
    if (n == 1) return "You need 1 crystal to enter.";
    return std.fmt.bufPrint(buf, "You need {d} crystals to enter.", .{n}) catch unreachable;
}

/// sign_ganon, by the goal (VT's fast_ganon is ER's crystals). Ganonhunt's
/// is written without its number filled in, as write_strings has it: ER
/// shows the % as a space.
pub fn erGanonSign(cfg: Config, buf: []u8) []const u8 {
    const n = cfg.crystals_ganon;
    const one = n == 1;
    return switch (cfg.goal) {
        .ganon => if (one)
            "To beat Ganon you must collect 1 crystal and defeat his minion at the top of his tower."
        else
            std.fmt.bufPrint(buf, "To beat Ganon you must collect {d} crystals and defeat his minion at the top of his tower.", .{n}) catch unreachable,
        .fast_ganon => if (one) "To beat Ganon you must collect 1 crystal." else std.fmt.bufPrint(buf, "To beat Ganon you must collect {d} crystals.", .{n}) catch unreachable,
        .ganonhunt => "You need %d triforce pieces to beat Ganon.",
        .dungeons => "You need to complete all the dungeons.",
        .completionist => "You need to complete all the dungeons and collect all items.",
        .triforce_hunt => "Go find the Triforce pieces... Ganon is invincible!",
        .pedestal => "You need to get to the pedestal... Ganon is invincible!",
    };
}

/// goalMessage, with entrance shuffle: ER's words, said when goals.zig's
/// checks say.
fn erGoalMessage(msg: u16, cfg: Config) ?[]const u8 {
    const text: []const u8 = switch (msg) {
        goals.kMsgGanonIntro => if (goals.ganonVulnerable()) return null else erGanonFallInAlt(cfg),
        goals.kMsgGanonDark => if (goals.ganonVulnerable()) return null else erGanonPhase3Alt(cfg),
        kMsgSignTower => erTowerSign(cfg, &g_text),
        kMsgSignGanon => erGanonSign(cfg, &g_text),
        goals.kMsgMurahdahla => if (goals.turnInIn(cfg)) murahdahla(cfg, &g_text) else return null,
        else => return null,
    };
    return erEncode(text, true, &g_out);
}

/// message, with entrance shuffle: ER's table, its lines per seed and its
/// Inverted lines.
fn erMessage(msg: u16, cfg: Config) ?[]const u8 {
    if (erSeedText(msg, cfg)) |t| return erEncode(t, true, &g_out);
    const e = erEntry(msg) orelse return null;
    if (cfg.mode == .inverted) {
        for (er_text.kInverted) |o| {
            if (std.mem.eql(u8, o.name, e.name)) return erEncode(o.text, o.pause, &g_out);
        }
    }
    return erEncodeEntry(e, &g_out);
}

/// What write_strings writes over message `msg` for the seed being played,
/// if it's one it does.
fn erSeedText(msg: u16, cfg: Config) ?[]const u8 {
    // Its hints, its prize lines and Ganon's silver arrows lines.
    const t = hints.erTexts();
    if (t) |tx| if (tx.get(msg)) |h| return erJunk(h);
    return switch (msg) {
        erNamed("uncle_leaving_text").msg.? => pick(&er_text.kUncle, 1),
        erNamed("blind_by_the_light").msg.? => pick(&er_text.kBlind, 2),
        erNamed("kakariko_tavern_fisherman").msg.? => pick(&er_text.kTavernMan, 3),
        // The Triforce Hunt and the pedestal keep the table's.
        erNamed("ganon_fall_in").msg.? => switch (cfg.goal) {
            .triforce_hunt, .pedestal => null,
            else => pick(&er_text.kGanon1, 4),
        },
        erNamed("end_triforce").msg.? => std.fmt.bufPrint(&g_text, "{{NOBORDER}}\n{s}", .{pick(&er_text.kTriforce, 6)}) catch null,
        erNamed("bomb_shop_big_bomb").msg.? => pick(&er_text.kBombShop2, 7),
        // "this is what shows after getting the green pendant item in
        // rando": write_strings writes it after removeUnwantedText blanks
        // it, so it's said.
        erNamed("sahasrahla_quest_have_master_sword").msg.? => pick(&er_text.kSahasrahla2, 8),
        erNamed("tablet_ether_book").msg.? => erItemText(game.itemAt(.ether_tablet), cfg),
        erNamed("tablet_bombos_book").msg.? => erItemText(game.itemAt(.bombos_tablet), cfg),
        erNamed("mastersword_pedestal_translated").msg.? => erItemText(game.itemAt(.master_sword_pedestal), cfg),
        erNamed("ganon_phase_3_no_silvers").msg.? => if (t) |tx| tx.no_silvers.get() else null,
        erNamed("ganon_phase_3_no_silvers_alt").msg.? => if (t) |tx| tx.no_silvers_alt.get() else null,
        // Ganon falling into the dark, while he can be beaten
        // (DialogGanon2, by BowTracking): no bow, the silver arrows, or
        // ER's word on where they are (ganon_phase_3_no_silvers, or its
        // _alt once BowTracking has 0x20).
        goals.kMsgGanonDark => blk: {
            const bow = bowTracking();
            if (bow & 0x80 == 0) break :blk erNamed("ganon_phase_3_no_bow").text.?;
            if (bow & 0x40 != 0) break :blk erNamed("ganon_phase_3_silvers").text.?;
            const tx = t orelse break :blk null;
            break :blk if (bow & 0x20 != 0) tx.no_silvers_alt.get() else tx.no_silvers.get();
        },
        kMsgThiefMoney => if (indoors()) null else erNamed("fish_money").text.?,
        else => null,
    };
}

var g_placed: hints.Placed = undefined;

fn placedNow() *const hints.Placed {
    for (std.enums.values(Loc)) |l| g_placed[@backingInt(l)] = game.itemAt(l);
    return &g_placed;
}

// ------------------------------------------------------- dialog.asm

/// Sahasrahla's line, whichever he'd have said (DialogSahasrahla): with
/// the green pendant his master sword line, blanked, else nothing. Null
/// for nothing said.
pub fn sahasrahlaSays() ?u16 {
    const pendants = g_ram[0xf000 + 0x374];
    return if (pendants & 4 != 0) kMsgSahasrahlaHaveMasterSword else null;
}

/// The bomb shop's line (DialogBombShopGuy): the big bomb's once Link has
/// Crystals 5 and 6, whatever else.
pub fn bombShopSays() u16 {
    const crystals = g_ram[0xf000 + 0x37a];
    return if (crystals & 5 == 5) kMsgBombShopBigBomb else kMsgBombShop;
}

/// The sign Link reads on overworld screen `area`, as z3randomizer's
/// CalculateSignIndex and tables.asm have it: on a big screen, the sign of
/// the quarter Link's in, and its own signs by the east Death Mountain
/// bridge, Ganon's Tower, the pyramid and the castle. `game_sign` is the
/// game's for the screen. The game's table gives a big screen's quarters
/// the same sign, so only z3randomizer's change anything.
pub fn signText(area: u16, big: bool, link_x: u16, link_y: u16, game_sign: u16) u16 {
    if (!on()) return game_sign;
    var at = area & 0xff;
    if (big) {
        // Below or right of the screen's middle, from the coordinates' bit
        // 9 (which way it reads flips with the screen's own place).
        if (((((link_y >> 8) & 2) << 2) ^ at) & 8 != 0) at +%= 8;
        if (((((link_x >> 8) & 2) >> 1) ^ at) & 1 != 0) at +%= 1;
    }
    return switch (at) {
        0x05 => kMsgSignBridge,
        0x44, 0x1b => kMsgSignTower,
        0x5b, 0x1c => kMsgSignGanon,
        else => game_sign,
    };
}

// ------------------------------------------------------------------ tests

const testing = std.testing;

fn hex(comptime s: []const u8) [s.len / 2]u8 {
    var out: [s.len / 2]u8 = undefined;
    _ = std.fmt.hexToBytes(&out, s) catch unreachable;
    return out;
}

test "the table is VT's, numbered as the US game opens it" {
    try testing.expectEqualStrings("I'm just going out for a pack of smokes.", named("uncle_leaving_text").text.?);
    try testing.expectEqual(@as(?u16, 0x0d), named("uncle_leaving_text").msg);
    try testing.expect(named("uncle_dying_sewer").blanked);
    try testing.expectEqual(@as(?u16, 0x33), named("sahasrahla_bring_courage").msg);
    try testing.expectEqualStrings("Why are you reading this sign? Run!!!", entry(0xa7).?.text.?);
    try testing.expectEqualStrings("Oh no! Silver! My one true weakness!", named("ganon_phase_3_silvers").text.?);
    try testing.expectEqual(@as(?u16, 0x196), named("murahdahla").msg);
    try testing.expectEqual(@as(?u16, null), named("ganon_fall_in_alt").msg);
    try testing.expect(entry(0x142) != null and std.mem.eql(u8, entry(0x142).?.name, "zora_meeting"));
    // No two entries for one message.
    for (vt.kEntries, 0..) |a, i| for (vt.kEntries[i + 1 ..]) |b| {
        if (a.msg != null) try testing.expect(a.msg != b.msg);
    };
}

test "a message is laid out byte for byte as alttpr.com's ROMs have it" {
    // Sahasrahla's information, the bomb shop's big bomb line and the
    // pause menu, as an alttpr.com ROM holds them at 0xe0000 on.
    var out: [kMaxOut]u8 = undefined;
    const e = named("sahasrahla_quest_information");
    try testing.expectEqualSlices(u8, &hex("fbfe6d01bcd0d7d0e2e1d0d7dbd0c8ffb2ffd0dccdf8c2dee4ffe6dee4dbd3ffd3deffe6d4dbdbf9e3deffd5d8ddd3ffe3d7d4ffa3faf6dfd4ddd3d0dde3e2ffd5e1dedcffe3d7d4ffa3f6d3e4ddd6d4dedde2ffd8ddffe3d7d4f6b5d8d6d7e3ffc0dee1dbd3cdfaf6beddd3d4e1e2e3d0ddd3c6f6ffff99ffe8d4e2f6ffffffffdddefe68"), vtBytes(e.text.?, e.pause, &out).?);
    const big = named("bomb_shop_big_bomb");
    try testing.expectEqualSlices(u8, &hex("fba3a0ffd1dedcd1e2ffd5dee1ffa1a0a0f8e1e4dfd4d4e2c8ffa1a0a0ffe1e4dfd4d4e2f9a1ffabb2b0ffd1dedcd1cdffb0deded3faf6d3d4d0dbe2ffd0dbdbffd3d0e8c7"), vtBytes(big.text.?, big.pause, &out).?);
    const menu = named("menu_pause");
    try testing.expectEqualSlices(u8, &hex("fbfc0099acdedde3d8dde4d4f8ffbcd0e5d4ffd0ddd3ffbae4d8e3fe72"), vtBytes(menu.text.?, menu.pause, &out).?);
    // A line with a character of more than one byte (mb_wordwrap), and
    // one of the commands that take a byte.
    const bridge = named("sign_east_death_mountain_bridge");
    try testing.expectEqualSlices(u8, &hex("fbb0dbd8e3d2d7d4d3f8e3dee4e1ddd0dcd4dde3f9e6d8ddddd4e1e2fafe792df6cececeb1b6b0ffa2a0a2a3cececef6e3d0dcf6faf6cececeb7deffb5ded6d8d2ffa2a0a2a2cececef6acd7d4e7d7e4dcd0ddf6faf6cececeb1b6b0ffa2a0a2a1cececef6b4e1d8e3d7d4dbf6faf6cececeb8c0b0ffa2a0a1a9cececef6b0dbd0ddf6faf6cececeb8c0b0ffa2a0a1a8cececef6acd7e1d8e2e3dee2b8e6d4ddf6e3d7d4ffdde4dcdfe3e8"), vtBytes(bridge.text.?, bridge.pause, &out).?);
    try testing.expectEqualSlices(u8, &hex("fbf8fd13ffb5dee2e3ffc0deded3e2"), vtBytes(named("sign_lost_woods").text.?, true, &out).?);
    try testing.expectEqualSlices(u8, &kNoTextVt, vtBytes("{NOTEXT}", false, &out).?);
}

test "in the US text: its letters and commands" {
    var out: [kMaxOut]u8 = undefined;
    // "Hello @." on one line, Link's name the US command.
    try testing.expectEqualSlices(u8, &.{ 7, 30, 37, 37, 40, kUsSpace, 0x6a, 65 }, encode("Hello @.", true, &out).?);
    // Lines two and three, then scrolled in, with a pause each box.
    const four = encode("a\nb\nc\nd", true, &out).?;
    try testing.expectEqualSlices(u8, &.{ 26, kUsLine2, 27, kUsLine3, 28, kUsWaitkey, kUsScroll, 29 }, four);
    // The choice: a cursor, and the US command. Every space is one cell,
    // as on alttpr.com.
    const sp = kUsSpace;
    try testing.expectEqualSlices(u8, &.{ sp, sp, 68, sp, 13, 40, kUsLine2, sp, sp, sp, sp, 24, 30, 44, 0x68 }, encode("  \xe2\x89\xa5 No\n    Yes\n{CHOICE}", true, &out).?);
    // And VT's cursor messages draw the cursor where the answers have it,
    // two cells in.
    try testing.expectEqualSlices(u8, &.{ kUsSpeed, 0, kUsLine3, sp, sp, sp, kUsLine2, sp, sp, 68, 0x68 }, toUs(named("set_cursor").raw.?, &out).?);
    // ':' and '~' in the places alttpr.com's font has them; the bird and
    // the arrows its wide glyphs' left halves.
    try testing.expectEqualSlices(u8, &.{ font.kColon, font.kTilde, 73, 77, 79 }, encode(":~%\xe2\x86\x91\xe2\x86\x90", true, &out).?);
    // A window and a speed.
    try testing.expectEqualSlices(u8, &.{ 0x6b, 0x02, kUsSpeed, 0x06, 7, 34 }, encode("{NOBORDER}\n{SPEED6}\nHi", true, &out).?);
    // Blanked.
    try testing.expect(isNoText(encodeEntry(named("zelda_save_sewers"), &out).?));
    try testing.expect(!isNoText(encodeEntry(named("game_race_sign"), &out).?));
}

test "every message encodes, in places alttpr.com's font has" {
    var out: [kMaxOut]u8 = undefined;
    for (&vt.kEntries) |*e| {
        const m = encodeEntry(e, &out) orelse return error.DidNotEncode;
        var i: usize = 0;
        while (i < m.len) : (i += 1) {
            const b = m[i];
            if (b < 0x67) {
                try testing.expect(b <= 94);
            } else {
                try testing.expect(b < 0x7f);
                if (usTakesByte(b)) i += 1;
            }
        }
    }
    for (vt.kInverted) |o| _ = encode(o.text, o.pause, &out) orelse return error.DidNotEncode;
    for ([_][]const []const u8{ &vt.kUncle, &vt.kBlind, &vt.kTavernMan, &vt.kGanon1, &vt.kGanonNoSilvers, &vt.kTriforce }) |list| {
        for (list) |s| _ = encode(s, true, &out) orelse return error.DidNotEncode;
    }
}

test "Japanese is romanized, and wraps" {
    var out: [kMaxOut]u8 = undefined;
    const m = encode(named("tutorial_guard_5").text.?, true, &out).?;
    try testing.expectEqual(@as(u8, 10), m[0]); // K
    try testing.expect(std.mem.indexOfScalar(u8, m, kUsLine2) != null);
}

test "the tablets and the pedestal say VT's about every item" {
    try testing.expectEqualStrings("I make things\ngo triple\nBOOM!!!", itemText(&kTabletText, .three_bombs, .{}));
    try testing.expectEqualStrings("Maximum health\nincreased!\nYeah!", itemText(&kTabletText, .boss_heart_container, .{}));
    try testing.expectEqualStrings("The big key\nof evil's bane", itemText(&kTabletText, .big_key_a2, .{}));
    try testing.expectEqualStrings("The Big Key\nof evil's bane", itemText(&kPedestalText, .big_key_a2, .{}));
    try testing.expectEqualStrings("You can now\nfind your way\nhome!", itemText(&kTabletText, .map_d3, .{}));
    try testing.expectEqualStrings("A small key\nto the Kingdom", itemText(&kTabletText, .key_d1, .{ .mode = .retro }));
    try testing.expectEqualStrings("A small key\nthat steals\nlight", itemText(&kTabletText, .key_d1, .{}));
    try testing.expectEqualStrings("I thought this\nwas meant to\nbe randomized?", itemText(&kPedestalText, .master_sword, .{}));
    try testing.expectEqualStrings("You have\nchosen the\narcher class.", itemText(&kTabletText, .progressive_bow_alternate, .{}));
    try testing.expectEqualStrings("Don't waste\nyour time!", itemText(&kTabletText, .nothing, .{}));
}

test "Ganon's silver arrows line names a region as VT does" {
    var placed: hints.Placed = @splat(null);
    placed[@backingInt(Loc.links_house)] = .silver_arrow_upgrade;
    var b1: [128]u8 = undefined;
    var b2: [128]u8 = undefined;
    const l = silverLines(&placed, .{}, &b1, &b2);
    try testing.expectEqualStrings("Did you find\nthe arrows in\nLight World", l.first);
    placed[@backingInt(Loc.links_house)] = null;
    placed[@backingInt(Loc.ganons_tower_big_chest)] = .silver_arrow_upgrade;
    try testing.expectEqualStrings("Did you find\nthe arrows in\nMy tower?", silverLines(&placed, .{}, &b1, &b2).first);
    // Two progressive bows: the first line names the alternate's region
    // (bowPair's first, handed over as 0x65), the second the other's.
    placed[@backingInt(Loc.ganons_tower_big_chest)] = .progressive_bow;
    placed[@backingInt(Loc.links_house)] = .progressive_bow;
    const pair = game.bowPair(&placed, game.seed(), .{}).?;
    const two = silverLines(&placed, .{}, &b1, &b2);
    const tower = "Did you find\nthe arrows in\nMy tower?";
    const house = "Did you find\nthe arrows in\nLight World";
    try testing.expectEqualStrings(if (pair[0] == .ganons_tower_big_chest) tower else house, two.first);
    try testing.expectEqualStrings(if (pair[1] == .ganons_tower_big_chest) tower else house, two.second);
    // The hard pool's second bow is rupees: no pair, and no silver arrows
    // to name, so one of VT's jokes.
    const hard = silverLines(&placed, .{ .item_pool = .hard }, &b1, &b2);
    try testing.expect(!std.mem.startsWith(u8, hard.first, "Did you find\nthe arrows in"));
}

test "a big screen's sign is its quarter's, and z3randomizer's own" {
    game.startForTest(1);
    defer game.stop();
    // The east Death Mountain bridge, in the top left quarter of 0x05.
    try testing.expectEqual(kMsgSignBridge, signText(0x05, true, 0x0a00 + 0x40, 0x0040, 0xa7));
    // Its bottom right quarter (0x0e) keeps the game's.
    try testing.expectEqual(@as(u16, 0xa7), signText(0x05, true, 0x0a00 + 0x240, 0x0240, 0xa7));
    // Ganon's Tower's, top right of 0x43; the pyramid's, top left of 0x5b.
    try testing.expectEqual(kMsgSignTower, signText(0x43, true, 0x0800 + 0x40, 0x0040, 0xa7));
    try testing.expectEqual(kMsgSignGanon, signText(0x5b, true, 0x0600 + 0x40, 0x0600 + 0x40, 0xa7));
}

test "Inverted's messages are VT's: its intro changes picture where the game's does" {
    var out: [kMaxOut]u8 = undefined;
    for (vt.kInverted) |o| {
        const m = encode(o.text, o.pause, &out).?;
        if (std.mem.eql(u8, o.name, "kiki_leaving_screen")) try testing.expect(isNoText(m));
        if (!std.mem.eql(u8, o.name, "intro_main")) continue;
        // Seven NextPics, as the game's intro has: the first picture and
        // three changes of two.
        var pics: usize = 0;
        var i: usize = 0;
        while (i < m.len) : (i += 1) {
            if (m[i] == 0x67) pics += 1;
            if (m[i] >= 0x67 and usTakesByte(m[i])) i += 1;
        }
        try testing.expectEqual(@as(usize, 7), pics);
    }
}

// ------------------------------------------- the Entrance Randomizer's

/// The bytes ER's layout should give: text pieces in its characters, the
/// rest as they are.
const Expect = struct {
    buf: [kMaxOut]u8 = undefined,
    b: Bytes = undefined,

    fn init(e: *Expect) *Expect {
        e.b = .{ .buf = &e.buf };
        e.b.put(&.{0xFB});
        return e;
    }
    fn t(e: *Expect, s: []const u8) *Expect {
        erString(s, &e.b);
        return e;
    }
    fn c(e: *Expect, s: []const u8) *Expect {
        e.b.put(s);
        return e;
    }
    fn get(e: *Expect) []const u8 {
        return e.buf[0..e.b.n];
    }
};

test "ER's table is its own, numbered as VT's" {
    try testing.expectEqual(vt.kEntries.len, er_text.kEntries.len);
    for (vt.kEntries, er_text.kEntries) |a, b| try testing.expectEqual(a.msg, b.msg);
    try testing.expectEqualStrings("> Randomizer", erNamed("sign_north_of_links_house").text.?);
    try testing.expectEqualStrings("A bottle for your thoughts? or to put potions in.", erNamed("witch_assistant_no_bottle").text.?);
    try testing.expectEqualStrings("I really hate mowing my yard.\nI moved my house and everyone else's to avoid it.\n{PAGEBREAK}\nI hope you don't mind.", erNamed("kakariko_flophouse_man").text.?);
    try testing.expectEqualStrings("Got wax in your ears? I cannot die!", erNamed("ganon_phase_3_alt").text.?);
    // VT's misspelling is ER's right.
    try testing.expectEqual(@as(?u16, 0xc4), erNamed("telepathic_tile_ice_entrance").msg);
    // What VT blanks, ER blanks.
    for (vt.kEntries, er_text.kEntries) |a, b| try testing.expectEqual(a.blanked, b.blanked);
    try testing.expect(erNamed("sahasrahla_quest_have_master_sword").blanked);
    // Its own lists: the uncle's first is ER's, and a missing comma joins
    // two of them, as Python reads them.
    try testing.expectEqualStrings("Good Luck!\nYou will need it.", er_text.kUncle[0]);
    try testing.expectEqualStrings("Don't forget to check Antlion Cave.We're out of\nWeetabix. To\nthe store!", er_text.kUncle[5]);
}

test "ER's layout: the line 3 command after each scroll" {
    var out: [kMaxOut]u8 = undefined;
    var e: Expect = .{};
    try testing.expectEqualSlices(u8, e.init().t("a").c(&.{0xF8}).t("b").c(&.{0xF9}).t("c").c(&.{ 0xFA, 0xF6, 0xF9 }).t("d").get(), erBytes("a\nb\nc\nd", true, &out).?);
    // VT's has the scroll alone.
    try testing.expectEqualSlices(u8, &.{ 0xFB, 0xD0, 0xF8, 0xD1, 0xF9, 0xD2, 0xFA, 0xF6, 0xD3 }, vtBytes("a\nb\nc\nd", true, &out).?);
    // Its letters are VT's.
    try testing.expectEqualSlices(u8, &.{ 0xFB, 0xB2, 0x9D, 0xDC, 0xFF, 0xA1, 0xFE, 0x6A, 0xCD }, erBytes("I'm 1@.", true, &out).?);
}

test "ER's layout: {PAGEBREAK} waits, clears the box and starts again at line 1" {
    var out: [kMaxOut]u8 = undefined;
    var e: Expect = .{};
    const want = e.init().t("I really hate").c(&.{0xF8}).t("mowing my yard.").c(&.{0xF9}).t("I moved my house")
        .c(&.{ 0xFA, 0xF6, 0xF9 }).t("and everyone else's").c(&.{ 0xF6, 0xF9 }).t("to avoid it.")
        .c(&.{ 0xFA, 0xFE, 0x7D, 0xF7 }).t("I hope you don't").c(&.{0xF8}).t("mind.").get();
    try testing.expectEqualSlices(u8, want, erBytes(erNamed("kakariko_flophouse_man").text.?, true, &out).?);
    // In the US text, the Clear command.
    const us = erEncodeEntry(erNamed("kakariko_flophouse_man"), &out).?;
    try testing.expect(std.mem.indexOf(u8, us, &.{ kUsWaitkey, 0x7d, kUsLine1 }) != null);
}

test "ER's layout keeps its quirks" {
    var out: [kMaxOut]u8 = undefined;
    // A first word of nineteen leaves the line's room as it was: the next
    // word joins it, no space between.
    var e: Expect = .{};
    try testing.expectEqualSlices(u8, e.init().t("abcdefghijklmnopqrstu").get(), erBytes("abcdefghijklmnopqrs tu", true, &out).?);
    // A word longer than a line is split where the line ends, without the
    // space before it.
    var e2: Expect = .{};
    try testing.expectEqualSlices(u8, e2.init().t("HiSupercalifragili").c(&.{0xF8}).t("sticexpialidocious").get(), erBytes("Hi Supercalifragilisticexpialidocious", true, &out).?);
    // A command at a word's ends.
    var e3: Expect = .{};
    try testing.expectEqualSlices(u8, e3.init().c(&.{ 0xFE, 0x77, 0x07 }).t("Hi").c(&.{ 0xFE, 0x77, 0x06 }).t(".").get(), erBytes("{C:GREEN}Hi{C:WHITE}.", true, &out).?);
    // {BOTTOM} is {MENU}'s bytes, and the arrows of VT's signs a space.
    var e4: Expect = .{};
    try testing.expectEqualSlices(u8, e4.init().c(&.{ 0xFE, 0x6D, 0x00 }).t(" Lake").get(), erBytes("{BOTTOM}\n\xe2\x86\x93Lake", true, &out).?);
    try testing.expectEqualSlices(u8, &kNoTextVt, erBytes("{NOTEXT}", false, &out).?);
}

test "every one of ER's messages and lines encodes" {
    var out: [kMaxOut]u8 = undefined;
    for (&er_text.kEntries) |*e| _ = erEncodeEntry(e, &out) orelse return error.DidNotEncode;
    for (er_text.kInverted) |o| _ = erEncode(o.text, o.pause, &out) orelse return error.DidNotEncode;
    for ([_][]const []const u8{ &er_text.kUncle, &er_text.kBlind, &er_text.kTavernMan, &er_text.kGanon1, &er_text.kTriforce, &er_text.kBombShop2, &er_text.kSahasrahla2, &er_text.kJunk }) |list| {
        for (list) |s| _ = erEncode(s, true, &out) orelse return error.DidNotEncode;
    }
    // The jokes er/hints.zig deals are ER's own once said.
    try testing.expectEqualStrings(er_text.kJunk[0], erJunk(er_hint_data.kJunk[0]));
}

test "ER's tablets and pedestal, signs and Ganon" {
    try testing.expectEqualStrings("Hookshot!\nBOING! BOING!", erItemText(.hookshot, .{}));
    try testing.expectEqualStrings("Some Hot Air", erItemText(null, .{}));
    try testing.expectEqualStrings("Some Hot Air", erItemText(.nothing, .{}));
    try testing.expectEqualStrings("A small key for any door", erItemText(.key_d1, .{ .mode = .retro }));
    try testing.expectEqualStrings("Sword!\nA better sword for your time!", erItemText(.progressive_sword, .{}));
    var buf: [128]u8 = undefined;
    try testing.expectEqualStrings("You need 7 crystals to enter.", erTowerSign(.{}, &buf));
    try testing.expectEqualStrings("To beat Ganon you must collect 7 crystals and defeat his minion at the top of his tower.", erGanonSign(.{}, &buf));
    try testing.expectEqualStrings("To beat Ganon you must collect 1 crystal.", erGanonSign(.{ .goal = .fast_ganon, .crystals_ganon = 1 }, &buf));
    try testing.expectEqualStrings("You need %d triforce pieces to beat Ganon.", erGanonSign(.{ .goal = .ganonhunt }, &buf));
    try testing.expectEqualStrings("Got wax in\nyour ears?\nI can not die!", erGanonPhase3Alt(.{}));
    try testing.expectEqualStrings("Seriously? Go Away, I will not Die.", erGanonPhase3Alt(.{ .goal = .pedestal }));
}
