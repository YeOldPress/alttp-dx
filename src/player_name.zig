//! A file's name, as the save keeps it: six words, each the tile of a letter
//! on the naming screen.
//!
//! The US game's letters are in tiles of its own font, and a file named with
//! the Japanese ROM keeps its capitals the same way, so either ROM reads
//! them. Kana are the port's own addition to that: the tile the Japanese game
//! has the letter in, with kKana set, which no US letter has. The US game's
//! font hasn't got them, so away from the Japanese one they're spelled out.

const std = @import("std");

/// Where a file keeps it.
pub const kOffset = 0x3d9;
pub const kLetters = 6;
/// What the Japanese game's naming screen has room for.
pub const kJapaneseLetters = 4;

/// A place with no letter in it.
pub const kBlank: u16 = 0xa9;
const kKana: u16 = 0x200;

/// The Japanese font's glyphs that are kana: hiragana, then as many katakana
/// in the same order.
const kKanaEach = 80;
pub const kKanaGlyphs = kKanaEach * 2;
/// Its wave dash, the one mark on its naming screen the US font lacks.
pub const kWave: u8 = 0xce;

pub const Letter = union(enum) {
    /// A letter by its place in the US alphabet (asset_text_tables.zig).
    us: u8,
    /// A glyph of the Japanese font's first page.
    kana: u8,

    pub fn of(w: u16) Letter {
        const c: u8 = @truncate((w & 0xf) | (w >> 1 & 0xf0));
        return if (w & kKana != 0) .{ .kana = c } else .{ .us = c };
    }

    pub fn word(self: Letter) u16 {
        return switch (self) {
            .us => |c| tile(c),
            .kana => |g| tile(g) | kKana,
        };
    }
};

/// The tile a glyph's top half is in, sixteen glyphs to a row and each over
/// its bottom half. Both fonts are laid out so.
pub fn tile(g: u8) u16 {
    return (@as(u16, g) >> 4) * 32 + (g & 15);
}

/// The letters of the name in `block`, a save file, less the blanks after it.
pub fn read(block: [*]const u8, buf: *[kLetters]Letter) []Letter {
    var n: usize = 0;
    for (buf, 0..) |*l, i| {
        const w = std.mem.readInt(u16, block[kOffset + i * 2 ..][0..2], .little);
        l.* = .of(w);
        if (w != kBlank) n = i + 1;
    }
    return buf[0..n];
}

pub fn hasKana(name: []const Letter) bool {
    for (name) |l| if (l == .kana) return true;
    return false;
}

const kSounds = [kKanaEach][]const u8{
    "a",  "i",   "u",  "e",  "o",  "ya", "yu", "yo", "ka", "ki",  "ku",  "ke", "ko", "wa", "o",  "n",
    "sa", "shi", "su", "se", "so", "ga", "gi", "gu", "ta", "chi", "tsu", "te", "to", "ge", "go", "za",
    "na", "ni",  "nu", "ne", "no", "ji", "zu", "ze", "ha", "hi",  "fu",  "he", "ho", "zo", "da", "ji",
    "ma", "mi",  "mu", "me", "mo", "zu", "de", "do", "ra", "ri",  "ru",  "re", "ro", "ba", "bi", "bu",
    "be", "bo",  "pa", "pi", "pu", "pe", "po", "ya", "yu", "yo",  "",    "a",  "i",  "u",  "e",  "o",
};
const kSmallYa = 71;
const kSmallTsu = 74;
const kSmallA = 75;

/// A name with kana in it spelled in Latin letters, as much of it as six
/// hold: リンク is Rinku. The marks that aren't sounds are left out.
pub fn romaji(name: []const Letter, buf: *[kLetters]u8) []const u8 {
    var s: [kLetters * 3 + 1]u8 = undefined;
    var n: usize = 0;
    var doubled = false;
    // Whether what's before is a kana, which a small one after it changes.
    var after_kana = false;
    for (name) |l| {
        const g = switch (l) {
            .us => |c| {
                if (asciiOf(c)) |ch| if (std.ascii.isAlphanumeric(ch)) {
                    s[n] = std.ascii.toLower(ch);
                    n += 1;
                };
                after_kana = false;
                continue;
            },
            .kana => |g| if (g < kKanaGlyphs) g % kKanaEach else continue,
        };
        if (g == kSmallTsu) {
            doubled = true;
            continue;
        }
        var sound = kSounds[g];
        if (after_kana and g >= kSmallYa and n != 0) {
            // きゃ is kya and しゃ sha; ファ is fa, and ウィ wi.
            const vowel = s[n - 1];
            const y = g < kSmallTsu;
            if (y and vowel == 'i') {
                n -= 1;
                if (n != 0 and (s[n - 1] == 'h' or s[n - 1] == 'j')) sound = sound[1..];
            } else if (!y and vowel == 'u' and n == 1) {
                s[0] = 'w';
            } else if (!y and n > 1 and (vowel == 'u' or vowel == 'i')) {
                n -= 1;
            }
        }
        if (doubled) {
            s[n] = sound[0];
            n += 1;
            doubled = false;
        }
        @memcpy(s[n..][0..sound.len], sound);
        n += sound.len;
        after_kana = true;
    }
    n = @min(n, kLetters);
    @memcpy(buf[0..n], s[0..n]);
    if (n != 0) buf[0] = std.ascii.toUpper(buf[0]);
    return buf[0..n];
}

/// The name in the US alphabet's letters, for the US font.
pub fn usLetters(name: []const Letter, buf: *[kLetters]u8) []const u8 {
    if (hasKana(name)) {
        const n = romaji(name, buf).len;
        for (buf[0..n]) |*ch| ch.* = switch (ch.*) {
            'A'...'Z' => ch.* - 'A',
            'a'...'z' => ch.* - 'a' + 26,
            else => ch.* - '0' + 52,
        };
        return buf[0..n];
    }
    for (name, buf[0..name.len]) |l, *c| c.* = l.us;
    return buf[0..name.len];
}

/// What a US letter is in ASCII, or null for one with nothing to say.
pub fn asciiOf(c: u8) ?u8 {
    return switch (c) {
        0...25 => 'A' + c,
        26...51 => 'a' + (c - 26),
        52...61 => '0' + (c - 52),
        62 => '!',
        63 => '?',
        0x59 => ' ',
        // The naming screen's other I and i.
        0x5f => 'I',
        0x60 => 'i',
        else => null,
    };
}

const testing = std.testing;

fn spelled(comptime glyphs: []const u8, buf: *[kLetters]u8) []const u8 {
    var l: [glyphs.len]Letter = undefined;
    for (&l, glyphs) |*x, g| x.* = .{ .kana = g };
    return romaji(&l, buf);
}

test "a letter survives the save, and kana never pass for a US one" {
    for (0..128) |c| {
        const l = Letter{ .us = @intCast(c) };
        try testing.expectEqual(l, Letter.of(l.word()));
        try testing.expect(l.word() < 0x100);
    }
    for (0..kKanaGlyphs) |g| {
        const l = Letter{ .kana = @intCast(g) };
        try testing.expectEqual(l, Letter.of(l.word()));
    }
    try testing.expectEqual(kBlank, (Letter{ .us = 0x59 }).word());
}

test "kana are spelled out" {
    var b: [kLetters]u8 = undefined;
    // リンク, ゼルダ, and りんく in hiragana.
    try testing.expectEqualStrings("Rinku", spelled(&.{ 137, 95, 90 }, &b));
    try testing.expectEqualStrings("Zeruda", spelled(&.{ 119, 138, 126 }, &b));
    try testing.expectEqualStrings("Rinku", spelled(&.{ 57, 15, 10 }, &b));
    // しゃ, きゅ, ちょ, じゃ, ファ, ウィ, やった.
    try testing.expectEqualStrings("Sha", spelled(&.{ 17, 71 }, &b));
    try testing.expectEqualStrings("Kyu", spelled(&.{ 9, 72 }, &b));
    try testing.expectEqualStrings("Cho", spelled(&.{ 25, 73 }, &b));
    try testing.expectEqualStrings("Ja", spelled(&.{ 37, 71 }, &b));
    try testing.expectEqualStrings("Fa", spelled(&.{ 122, 155 }, &b));
    try testing.expectEqualStrings("Wi", spelled(&.{ 82, 156 }, &b));
    try testing.expectEqualStrings("Yatta", spelled(&.{ 5, 74, 24 }, &b));
    // Only as much as there's room for, and nothing to say is nothing.
    try testing.expectEqualStrings("Shitsu", spelled(&.{ 17, 26, 17, 26 }, &b));
    try testing.expectEqualStrings("", spelled(&.{74}, &b));
    try testing.expectEqualStrings("", spelled(&.{kWave}, &b));
}

test "any four kana can be spelled" {
    var b: [kLetters]u8 = undefined;
    for (0..kKanaEach) |i| for (0..kKanaEach) |j| {
        const l = [_]Letter{ .{ .kana = @intCast(i) }, .{ .kana = @intCast(j) }, .{ .kana = @intCast(i) }, .{ .kana = @intCast(j) }, .{ .kana = @intCast(j) }, .{ .kana = @intCast(i) } };
        for (romaji(&l, &b)) |ch| try testing.expect(std.ascii.isAlphabetic(ch));
    };
}
