//! Race seeds: a game shared as a small file instead of a seed number, the
//! way alttpr.com's race ROMs share one. Whoever makes it picks the
//! settings; the seed is rolled where nobody sees it, and the file says
//! what the spoilers are (save.Spoilers): nobody's, the maker's alone, the
//! racers', or nobody's with the settings hidden too, a mystery. The code
//! (hash_code.zig) is what racers compare before the start.
//!
//! The seed and settings go in the file scrambled, so they can't be read
//! off it or typed into New Seed. That keeps honest racers from spoiling
//! themselves by accident; it can't stop a determined one, any more than
//! alttpr.com's ROM can, since the game has to unscramble it to play it.
//!
//! A locked race is sealed for real: encrypted with a password the game
//! doesn't know (ChaCha20-Poly1305, its key from the password by HKDF).
//! The file goes round before the race and nobody can open it, its maker
//! aside, until the password's posted at the start. Only the code shows
//! before then, so racers can tell they have the right file. The password
//! is 80 random bits, sixteen letters and digits: too many to guess.
//!
//! An open race file, 64 bytes:
//!
//!   0   "ALTTPDXR", the marker
//!   8   the file's format, kFormat
//!   9   twelve random bytes, the scrambling's nonce
//!   21  scrambled (ChaCha20, a key built into the game):
//!         0   the save format version the seed was filled by (save.kVersion)
//!         1   the spoilers, save.Spoilers
//!         2   the seed, a u64, little-endian
//!         10  the settings, as the save keeps them (save.encode)
//!         34  the code, five bytes
//!         39  a CRC-32 of the 39 bytes before it
//!
//! A locked one, 85 bytes:
//!
//!   0   "ALTTPDXR", the marker
//!   8   kFormatLocked
//!   9   twelve random bytes, the encryption's nonce
//!   21  the code, five bytes, as it is (and checked with the rest)
//!   26  the 43 bytes an open file scrambles, encrypted with the password
//!   69  the encryption's 16-byte tag: a wrong password, or any change to
//!       the file, fails it
const std = @import("std");
const save = @import("save.zig");
const fill = @import("fill.zig");
const spoiler = @import("spoiler.zig");
const hash_code = @import("hash_code.zig");

pub const Spoilers = save.Spoilers;
pub const Settings = save.Settings;
pub const Code = hash_code.Code;

pub const kExtension = ".dxrace";
const kMagic = "ALTTPDXR";
const kFormat: u8 = 1;
const kFormatLocked: u8 = 2;
const kNonceAt = 9;
const kBodyAt = kNonceAt + 12;
const kBodyLen = 43;
pub const kFileLen = kBodyAt + kBodyLen;
const ChaCha = std.crypto.stream.chacha.ChaCha20IETF;
const kKey: [32]u8 = "A Link to the Past DX race seeds".*;
const Aead = std.crypto.aead.chacha_poly.ChaCha20Poly1305;
const kLockedCodeAt = kBodyAt;
const kLockedBodyAt = kLockedCodeAt + 5;
const kLockedTagAt = kLockedBodyAt + kBodyLen;
pub const kLockedLen = kLockedTagAt + Aead.tag_length;
/// The longest a race file runs.
pub const kMaxFileLen = kLockedLen;

comptime {
    std.debug.assert(kFileLen == 64);
    std.debug.assert(kLockedLen == 85);
}

/// What a race file holds.
pub const Race = struct {
    seed: u64,
    settings: Settings,
    spoilers: Spoilers,
    code: Code,
};

/// The spoilers' names and what each means, as New Seed offers them.
pub fn spoilersName(s: Spoilers) []const u8 {
    return switch (s) {
        .off => "Off",
        .creator => "Creator Only",
        .on => "On",
        .mystery => "Mystery",
    };
}

pub fn spoilersAbout(s: Spoilers) []const u8 {
    return switch (s) {
        .off => "Nobody can see the spoiler log, not even you. The settings show.",
        .creator => "Only you get the spoiler log, saved beside the race file. The racers don't, and the settings show.",
        .on => "Everyone racing it can see the spoiler log: a spoiler race.",
        .mystery => "Nobody can see the spoiler log or the settings. The racers find out what they're playing as they go.",
    };
}

// ------------------------------------------------------------ the file

fn random(buf: []u8) void {
    std.Io.Threaded.global_single_threaded.io().random(buf);
}

/// What a race file keeps of `r`, before it's scrambled or encrypted.
fn packBody(r: Race) [kBodyLen]u8 {
    var body: [kBodyLen]u8 = undefined;
    body[0] = save.kVersion;
    body[1] = @backingInt(r.spoilers);
    std.mem.writeInt(u64, body[2..10], r.seed, .little);
    body[10..34].* = save.encode(r.settings);
    body[34..39].* = r.code;
    std.mem.writeInt(u32, body[39..43], std.hash.Crc32.hash(body[0..39]), .little);
    return body;
}

fn unpackBody(body: [kBodyLen]u8) Error!Race {
    if (std.mem.readInt(u32, body[39..43], .little) != std.hash.Crc32.hash(body[0..39])) return error.Damaged;
    const spoilers = std.enums.fromInt(Spoilers, body[1]) orelse return error.Damaged;
    if (body[0] != save.kVersion) return error.OtherVersion;
    const settings = save.decode(body[10..34].*) orelse return error.OtherVersion;
    return .{
        .seed = std.mem.readInt(u64, body[2..10], .little),
        .settings = settings,
        .spoilers = spoilers,
        .code = body[34..39].*,
    };
}

/// `r` as a race file, scrambled with `nonce`.
pub fn encode(r: Race, nonce: [12]u8) [kFileLen]u8 {
    var out: [kFileLen]u8 = undefined;
    @memcpy(out[0..8], kMagic);
    out[8] = kFormat;
    out[kNonceAt..][0..12].* = nonce;
    const body = packBody(r);
    ChaCha.xor(out[kBodyAt..], &body, 0, kKey, nonce);
    return out;
}

// --------------------------------------------------------- locked ones

/// A locked race's password: ten random bytes, said as sixteen letters
/// and digits (Crockford's base 32, which leaves out I, L, O and U so
/// nothing reads as something else).
pub const Password = [10]u8;
const kAlphabet = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
/// The password's sixteen characters.
pub const kPasswordChars = 16;

pub fn makePassword() Password {
    var p: Password = undefined;
    random(&p);
    return p;
}

/// The password as it's posted, "7KQF-2MXP-9RTA-HC3D".
pub fn formatPassword(p: Password, buf: *[kPasswordChars + 3]u8) []const u8 {
    var bits: u80 = std.mem.readInt(u80, &p, .big);
    var chars: [kPasswordChars]u8 = undefined;
    var i: usize = kPasswordChars;
    while (i > 0) {
        i -= 1;
        chars[i] = kAlphabet[@intCast(bits & 31)];
        bits >>= 5;
    }
    var n: usize = 0;
    for (chars, 0..) |ch, k| {
        if (k != 0 and k % 4 == 0) {
            buf[n] = '-';
            n += 1;
        }
        buf[n] = ch;
        n += 1;
    }
    return buf[0..n];
}

/// One character of a password as typed: its value, the letters that
/// look like digits read as them; null for one that's no part of one.
pub fn passwordDigit(ch: u8) ?u5 {
    const up = std.ascii.toUpper(ch);
    const c = switch (up) {
        'O' => '0',
        'I', 'L' => '1',
        else => up,
    };
    const i = std.mem.indexOfScalar(u8, kAlphabet, c) orelse return null;
    return @intCast(i);
}

/// A password as someone typed or pasted it: any case, with or without
/// the dashes and spaces. Null when it isn't sixteen of its characters.
pub fn parsePassword(text: []const u8) ?Password {
    var bits: u80 = 0;
    var n: usize = 0;
    for (text) |ch| {
        if (ch == '-' or ch == ' ' or ch == '\t' or ch == '\n' or ch == '\r') continue;
        const d = passwordDigit(ch) orelse return null;
        if (n == kPasswordChars) return null;
        bits = bits << 5 | d;
        n += 1;
    }
    if (n != kPasswordChars) return null;
    var p: Password = undefined;
    std.mem.writeInt(u80, &p, bits, .big);
    return p;
}

fn lockKey(p: Password, nonce: [12]u8) [Aead.key_length]u8 {
    const Hkdf = std.crypto.kdf.hkdf.HkdfSha256;
    const prk = Hkdf.extract(&nonce, &p);
    var key: [Aead.key_length]u8 = undefined;
    Hkdf.expand(&key, "A Link to the Past DX locked race", prk);
    return key;
}

/// `r` as a locked race file, opened only by `password`.
pub fn encodeLocked(r: Race, password: Password, nonce: [12]u8) [kLockedLen]u8 {
    var out: [kLockedLen]u8 = undefined;
    @memcpy(out[0..8], kMagic);
    out[8] = kFormatLocked;
    out[kNonceAt..][0..12].* = nonce;
    out[kLockedCodeAt..][0..5].* = r.code;
    const body = packBody(r);
    Aead.encrypt(out[kLockedBodyAt..][0..kBodyLen], out[kLockedTagAt..][0..Aead.tag_length], &body, out[0..kLockedBodyAt], nonce, lockKey(password, nonce));
    return out;
}

/// A locked race file as read, waiting on its password.
pub const Locked = struct {
    bytes: [kLockedLen]u8,

    /// Its code, which shows before it's unlocked.
    pub fn code(self: *const Locked) Code {
        return self.bytes[kLockedCodeAt..][0..5].*;
    }

    /// The race, with the right password. Checked as decode checks it.
    pub fn unlock(self: *const Locked, password: Password) Error!Race {
        const r = try self.unlockUnchecked(password);
        try checkCode(r);
        return r;
    }

    pub fn unlockUnchecked(self: *const Locked, password: Password) Error!Race {
        const b = &self.bytes;
        const nonce = b[kNonceAt..][0..12].*;
        var body: [kBodyLen]u8 = undefined;
        Aead.decrypt(&body, b[kLockedBodyAt..][0..kBodyLen], b[kLockedTagAt..][0..Aead.tag_length].*, b[0..kLockedBodyAt], nonce, lockKey(password, nonce)) catch return error.WrongPassword;
        const r = try unpackBody(body);
        if (!std.mem.eql(u8, &r.code, &self.code())) return error.Damaged;
        return r;
    }
};

/// A race file as read: open, or locked until its password's typed.
pub const File = union(enum) {
    open: Race,
    locked: Locked,
};

/// Reads a race file, open or locked. An open one's checked as decode
/// checks it; a locked one is once it's unlocked.
pub fn decodeAny(bytes: []const u8) Error!File {
    if (bytes.len >= 9 and std.mem.eql(u8, bytes[0..8], kMagic) and bytes[8] == kFormatLocked) {
        if (bytes.len != kLockedLen) return error.Damaged;
        return .{ .locked = .{ .bytes = bytes[0..kLockedLen].* } };
    }
    return .{ .open = try decode(bytes) };
}

pub const Error = error{
    /// Not a race file at all.
    NotARaceFile,
    /// One, but damaged.
    Damaged,
    /// Made by a newer version, in a format this one doesn't know.
    NewerFormat,
    /// Made by a version whose seeds fill differently, or whose settings
    /// this one doesn't know: it would be another game here.
    OtherVersion,
    /// Locked: it needs its password (decodeAny, Locked.unlock).
    Locked,
    /// Locked, and that isn't its password.
    WrongPassword,
};

fn checkCode(r: Race) Error!void {
    const code = hash_code.of(r.seed, r.settings) orelse return error.OtherVersion;
    if (!std.mem.eql(u8, &code, &r.code)) return error.OtherVersion;
}

/// What a race file says. It's checked: the seed fills to the code it
/// was made with, or it's another version's (OtherVersion).
pub fn decode(bytes: []const u8) Error!Race {
    const r = try decodeUnchecked(bytes);
    try checkCode(r);
    return r;
}

/// What a race file says, without filling its seed to check the code: for
/// a list of the races kept on Continue, read every time it opens.
pub fn decodeUnchecked(bytes: []const u8) Error!Race {
    if (bytes.len < 9 or !std.mem.eql(u8, bytes[0..8], kMagic)) return error.NotARaceFile;
    if (bytes[8] == kFormatLocked) return error.Locked;
    if (bytes[8] != kFormat) return if (bytes[8] > kFormatLocked) error.NewerFormat else error.Damaged;
    if (bytes.len != kFileLen) return error.Damaged;
    var body: [kBodyLen]u8 = undefined;
    ChaCha.xor(&body, bytes[kBodyAt..][0..kBodyLen], 0, kKey, bytes[kNonceAt..][0..12].*);
    return unpackBody(body);
}

/// What to say about a race file that won't open.
pub fn errorText(err: anyerror) []const u8 {
    return switch (err) {
        error.NotARaceFile => "THAT ISN'T A RACE SEED FILE",
        error.Damaged => "THAT RACE SEED FILE IS DAMAGED",
        error.NewerFormat => "THAT RACE SEED NEEDS A NEWER VERSION OF DX",
        error.OtherVersion => "THAT RACE SEED WAS MADE BY ANOTHER VERSION OF DX",
        error.Locked => "THAT RACE SEED IS LOCKED: IT NEEDS ITS PASSWORD",
        error.WrongPassword => "THAT ISN'T ITS PASSWORD",
        else => "COULD NOT READ THAT RACE SEED FILE",
    };
}

/// A seed nobody's seen, for a race.
pub fn rollSeed() u64 {
    var b: [8]u8 = undefined;
    random(&b);
    return std.mem.readInt(u64, &b, .little);
}

/// A race of seed `s` with `settings`, when it makes a world that can be
/// finished.
pub fn tryMake(s: u64, settings: Settings, spoilers: Spoilers) ?Race {
    var w = fill.generate(s, settings) catch return null;
    if (!fill.beatable(&w)) return null;
    return .{ .seed = s, .settings = settings, .spoilers = spoilers, .code = hash_code.ofWorld(&w, s) };
}

/// A new race of `settings`, its seed rolled until one makes a world that
/// can be finished. Null when none does (settings nothing can fill).
pub fn make(settings: Settings, spoilers: Spoilers) ?Race {
    for (0..50) |_| if (tryMake(rollSeed(), settings, spoilers)) |r| return r;
    return null;
}

/// The code as a name for files and folders, "bow-hammer-book-cape-map".
pub fn codeTag(buf: []u8, code: Code) []const u8 {
    var n: usize = 0;
    for (code, 0..) |c, i| {
        if (i != 0 and n < buf.len) {
            buf[n] = '-';
            n += 1;
        }
        for (hash_code.kNames[c]) |ch| {
            if (ch == ' ' or n == buf.len) continue;
            buf[n] = std.ascii.toLower(ch);
            n += 1;
        }
    }
    return buf[0..n];
}

/// Reads the race file at `path` (a locked one is error.Locked).
pub fn readFile(path: [*:0]const u8) !Race {
    return switch (try readAny(path)) {
        .open => |r| r,
        .locked => error.Locked,
    };
}

/// Reads the race file at `path`, open or locked.
pub fn readAny(path: [*:0]const u8) !File {
    const fileio = @import("../fileio.zig");
    const bytes = fileio.readWholeFile(std.heap.c_allocator, path) catch return error.CouldNotRead;
    defer std.heap.c_allocator.free(bytes);
    return decodeAny(bytes);
}

/// The name a race's file goes by, `race-<code>.dxrace`, in `buf`.
pub fn fileName(buf: []u8, r: Race) ![:0]const u8 {
    var tag_buf: [80]u8 = undefined;
    return std.fmt.bufPrintSentinel(buf, "race-{s}" ++ kExtension, .{codeTag(&tag_buf, r.code)}, 0);
}

/// Writes `r` as a race file at `path`, locked with `lock` when there's
/// one.
pub fn writeAt(path: [*:0]const u8, r: Race, lock: ?Password) !void {
    var nonce: [12]u8 = undefined;
    random(&nonce);
    const fileio = @import("../fileio.zig");
    if (lock) |p| return fileio.writeWholeFile(path, &encodeLocked(r, p, nonce));
    try fileio.writeWholeFile(path, &encode(r, nonce));
}

/// Writes `r` as `race-<code>.dxrace` in the working directory. The file's
/// name, in `buf`.
pub fn writeFile(buf: []u8, r: Race, lock: ?Password) ![:0]const u8 {
    const name = try fileName(buf, r);
    try writeAt(name, r, lock);
    return name;
}

/// Writes a locked race's password as `race-<code>-password.txt` in folder
/// `dir`, for its maker to post at the start. The file's path, in `buf`.
pub fn writePasswordIn(buf: []u8, dir: []const u8, r: Race, p: Password) ![:0]const u8 {
    const fileio = @import("../fileio.zig");
    var tag_buf: [80]u8 = undefined;
    const sep: []const u8 = if (dir.len == 0 or dir[dir.len - 1] == '/' or dir[dir.len - 1] == '\\') "" else "/";
    const name = try std.fmt.bufPrintSentinel(buf, "{s}{s}race-{s}-password.txt", .{ dir, sep, codeTag(&tag_buf, r.code) }, 0);
    var pw_buf: [kPasswordChars + 3]u8 = undefined;
    var text_buf: [256]u8 = undefined;
    const text = try std.fmt.bufPrint(&text_buf, "Password: {s}\n\nThe race file opens with it. Keep it to yourself until the race starts,\nthen post it for everyone. Don't share this file.\n", .{formatPassword(p, &pw_buf)});
    try fileio.writeWholeFile(name, text);
    return name;
}

/// A race's spoiler log, its seed's line said as "Race Seed", in memory
/// `alloc` owns.
pub fn spoilerText(alloc: std.mem.Allocator, r: Race) ![]u8 {
    const text = try spoiler.text(alloc, r.seed, r.settings);
    defer alloc.free(text);
    const nl = std.mem.indexOfScalar(u8, text, '\n') orelse text.len;
    return std.mem.concat(alloc, u8, &.{ "Race Seed", text[nl..] });
}

/// Writes a race's spoiler log as `race-<code>-spoiler.txt` in folder
/// `dir` (the working directory for ""). The file's path, in `buf`.
pub fn writeSpoilerIn(buf: []u8, dir: []const u8, r: Race) ![:0]const u8 {
    const fileio = @import("../fileio.zig");
    var tag_buf: [80]u8 = undefined;
    const sep: []const u8 = if (dir.len == 0 or dir[dir.len - 1] == '/' or dir[dir.len - 1] == '\\') "" else "/";
    const name = try std.fmt.bufPrintSentinel(buf, "{s}{s}race-{s}-spoiler.txt", .{ dir, sep, codeTag(&tag_buf, r.code) }, 0);
    const text = try spoilerText(std.heap.c_allocator, r);
    defer std.heap.c_allocator.free(text);
    try fileio.writeWholeFile(name, text);
    return name;
}

/// Writes a race's spoiler log as `race-<code>-spoiler.txt` in the working
/// directory. The file's name, in `buf`.
pub fn writeSpoiler(buf: []u8, r: Race) ![:0]const u8 {
    return writeSpoilerIn(buf, "", r);
}

const testing = std.testing;

test "a race file reads back what went in, and doesn't show it" {
    const settings = Settings{ .mode = .inverted, .boss_shuffle = .simple };
    const r = make(settings, .mystery).?;
    const bytes = encode(r, @splat(7));
    const back = try decode(&bytes);
    try testing.expectEqual(r.seed, back.seed);
    try testing.expect(std.meta.eql(r.settings, back.settings));
    try testing.expectEqual(Spoilers.mystery, back.spoilers);
    try testing.expectEqual(r.code, back.code);
    try testing.expectEqual(hash_code.of(r.seed, settings).?, r.code);
    // The seed isn't in the file as it is.
    var seed_bytes: [8]u8 = undefined;
    std.mem.writeInt(u64, &seed_bytes, r.seed, .little);
    try testing.expect(std.mem.indexOf(u8, &bytes, &seed_bytes) == null);
    // Another nonce, other bytes, the same race.
    const again = encode(r, @splat(9));
    try testing.expect(!std.mem.eql(u8, &bytes, &again));
    try testing.expectEqual(r.seed, (try decode(&again)).seed);
}

test "a damaged, foreign or other version's race file is turned away" {
    const r = make(.{}, .off).?;
    var bytes = encode(r, @splat(1));
    try testing.expectError(error.NotARaceFile, decode("hello"));
    var flipped = bytes;
    flipped[30] ^= 1;
    try testing.expectError(error.Damaged, decode(&flipped));
    var newer = bytes;
    newer[8] = kFormatLocked + 1;
    try testing.expectError(error.NewerFormat, decode(&newer));
    // A code that doesn't match what the seed fills to here: another
    // version made it.
    var other = r;
    other.code[0] = (other.code[0] + 1) % 32;
    bytes = encode(other, @splat(1));
    try testing.expectError(error.OtherVersion, decode(&bytes));
}

test "a code names files" {
    var buf: [80]u8 = undefined;
    try testing.expectEqualStrings("bow-magicpowder-crystal-map-greenpotion", codeTag(&buf, .{ 0, 5, 31, 29, 18 }));
}

test "a race's spoiler log keeps its seed to itself" {
    const a = testing.allocator;
    const r = make(.{}, .creator).?;
    const text = try spoilerText(a, r);
    defer a.free(text);
    try testing.expect(std.mem.startsWith(u8, text, "Race Seed\nPreset: "));
    var num: [24]u8 = undefined;
    try testing.expect(std.mem.indexOf(u8, text, try std.fmt.bufPrint(&num, "{d}", .{r.seed})) == null);
}

test "a locked race opens with its password and nothing else, and shows only its code" {
    const r = make(.{ .mode = .open }, .off).?;
    const pw = makePassword();
    const bytes = encodeLocked(r, pw, @splat(3));
    try testing.expectEqual(@as(usize, 85), bytes.len);
    try testing.expectError(error.Locked, decode(&bytes));
    const file = try decodeAny(&bytes);
    const locked = file.locked;
    try testing.expectEqual(r.code, locked.code());
    const back = try locked.unlock(pw);
    try testing.expectEqual(r.seed, back.seed);
    try testing.expect(std.meta.eql(r.settings, back.settings));
    // Another password, even one bit off, doesn't open it.
    var wrong = pw;
    wrong[9] ^= 1;
    try testing.expectError(error.WrongPassword, locked.unlock(wrong));
    // The built-in key that opens open files doesn't either: the body
    // read as an open file's is noise.
    var as_open = bytes[0..kFileLen].*;
    as_open[8] = kFormat;
    try testing.expectError(error.Damaged, decode(&as_open));
    // Nor does a file with its code changed to match another race.
    var swapped = bytes;
    swapped[kLockedCodeAt] ^= 1;
    try testing.expectError(error.WrongPassword, (try decodeAny(&swapped)).locked.unlock(pw));
    // And an open file still reads as one.
    const open = try decodeAny(&encode(r, @splat(3)));
    try testing.expectEqual(r.seed, open.open.seed);
}

test "a password reads back however it's typed" {
    const pw: Password = .{ 0x00, 0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88, 0xff };
    var buf: [kPasswordChars + 3]u8 = undefined;
    const shown = formatPassword(pw, &buf);
    try testing.expectEqual(@as(usize, 19), shown.len);
    try testing.expectEqual(@as(u8, '-'), shown[4]);
    try testing.expectEqual(pw, parsePassword(shown).?);
    var lower: [19]u8 = undefined;
    _ = std.ascii.lowerString(&lower, shown);
    try testing.expectEqual(pw, parsePassword(&lower).?);
    var bare: [16]u8 = undefined;
    var n: usize = 0;
    for (shown) |ch| if (ch != '-') {
        bare[n] = ch;
        n += 1;
    };
    try testing.expectEqual(pw, parsePassword(&bare).?);
    // O for 0 and I or L for 1.
    try testing.expectEqual(passwordDigit('0'), passwordDigit('o'));
    try testing.expectEqual(passwordDigit('1'), passwordDigit('L'));
    try testing.expect(parsePassword("too short") == null);
    try testing.expect(parsePassword("UUUU-UUUU-UUUU-UUUU") == null);
    try testing.expect(parsePassword(shown[0..18]) == null);
}
