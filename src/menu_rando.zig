//! The start menu's Built-in Randomizer's New Seed: alttpr.com's settings
//! and presets (rando/options.zig), a seed, its spoiler log, and Play,
//! which starts a new game of the seed in a save folder of its own
//! (rando/seed_saves.zig). menu_rando_saves.zig has the front page before
//! it and Continue.
//!
//! The screen keeps its own state here, for as long as the menu runs, so
//! coming back to it finds the same seed and settings. Typing a seed takes
//! the keyboard's text: menu.zig hands it over while typing() says so, and
//! turns SDL's text input on and off to match.
//!
//! The modern screen has the settings down the left and the seed, what the
//! picked row does, Tracker Settings and Play on the right; the retro one has
//! them one under another, the settings scrolling, with Play kept in view.
//! Tracker Settings opens menu.zig's page of the tracker's options, and back
//! from it finds this screen as it was left.
const std = @import("std");
const c = @import("sdl.zig").c;
const start_page = @import("start_page.zig");
const P = start_page;
const kit = @import("menu_kit.zig");
const Rect = kit.Rect;
const draw_mod = @import("tools_draw.zig");
const fileio = @import("fileio.zig");
const rando_save = @import("rando/save.zig");
const fill = @import("rando/fill.zig");
const spoiler = @import("rando/spoiler.zig");
const options = @import("rando/options.zig");
const hash_code = @import("rando/hash_code.zig");
const race = @import("rando/race.zig");
const picture = @import("menu_picture.zig");
const tracker_native = @import("tracker_native.zig");

const Settings = rando_save.Settings;
const Setting = options.Setting;
const Preset = options.Preset;

/// What the screen's rows do, top to bottom: the preset, each setting (by
/// its options.Setting name), then the seed's rows, Tracker Settings and
/// Play.
pub const Row = enum {
    preset,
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
    roll,
    type_seed,
    spoiler,
    race,
    tracker_settings,
    play,
};
const kRowCount = @typeInfo(Row).@"enum".field_names.len;
/// The rows that are settings, the preset's included.
const kSettingRows = 1 + std.enums.values(Setting).len;

comptime {
    // The settings' rows are options.Setting's, in its order.
    for (std.enums.values(Setting), 1..) |s, i| std.debug.assert(std.mem.eql(u8, @tagName(s), @tagName(@as(Row, @fromBackingInt(@intCast(i))))));
}

/// The seed being looked at, rolled the first time the screen opens.
var g_seed: ?u64 = null;
/// The settings' choices. The crystal counts are the ones shown when they
/// aren't Random.
var g_settings: Settings = .{};
/// Open Tower and Ganon Vulnerable set to Random: the seed picks when Play
/// is pressed (resolved).
var g_random_tower = false;
var g_random_ganon = false;
var g_row: Row = .play;
/// The row the pointer's over, so moving it doesn't fight the keys.
var g_hover: ?Row = null;
/// The first of the retro screen's scrolling rows in view.
var g_top: usize = 0;
var g_typing = false;
var g_typed: [20]u8 = undefined;
var g_typed_len: usize = 0;
/// Where the last spoiler log went, to say so.
var g_saved: [1100]u8 = undefined;
var g_saved_len: usize = 0;
/// The seed and settings that log is for: another seed's isn't this one's.
var g_saved_for: ?struct { seed: u64, settings: Settings } = null;

/// What the menu is asked to do.
pub const Action = union(enum) {
    none,
    leave,
    /// Start the game with this seed waiting for the next new file.
    play: struct { seed: u64, settings: Settings },
    /// Something to say in the footer.
    status: []const u8,
    /// Open the page of the tracker's options.
    tracker_settings,
    /// Ask where to save the race seed just made, starting at this path;
    /// the answer goes to finishRace.
    save_race: [:0]const u8,
};

pub const Input = struct {
    move: i32 = 0,
    adjust: i32 = 0,
    confirm: bool = false,
    back: bool = false,
    /// Start on a pad: Play, from anywhere.
    start: bool = false,
    clicked: bool = false,
    hovered: bool = false,
    x: f32 = 0,
    y: f32 = 0,
    wheel: i32 = 0,
    /// Which style's rows the pointer is over.
    modern: bool = true,
};

/// Opening the screen: the seed from last time, or a new one.
pub fn open() void {
    if (g_seed == null) g_seed = roll();
    g_typing = false;
    g_race_open = false;
    g_race_done = false;
    g_race_focus = .spoilers;
}

pub fn seed() u64 {
    return g_seed orelse 0;
}

/// Whether a seed's being typed, so the keyboard's text comes here.
pub fn typing() bool {
    return g_typing;
}

/// A seed picked at random, kept to nine digits or so, which are easier to
/// read out and type than the twenty a u64 can run to. Any of those can be
/// typed in, though.
fn roll() u64 {
    var b: [8]u8 = undefined;
    std.Io.Threaded.global_single_threaded.io().random(&b);
    return 1 + std.mem.readInt(u64, &b, .little) % 999_999_999;
}

// ----------------------------------------------------------------- typing

/// Typed text: its digits go on the end, anything else is left out.
pub fn typeText(text: []const u8) void {
    if (!g_typing) return;
    for (text) |ch| {
        if (!std.ascii.isDigit(ch) or g_typed_len == g_typed.len) continue;
        // No leading zeros: 0 then 7 is 7.
        if (g_typed_len == 1 and g_typed[0] == '0') g_typed_len = 0;
        g_typed[g_typed_len] = ch;
        g_typed_len += 1;
    }
}

pub fn backspace() void {
    if (g_typing and g_typed_len != 0) g_typed_len -= 1;
}

fn typed() []const u8 {
    return g_typed[0..g_typed_len];
}

fn startTyping() void {
    g_typing = true;
    g_typed_len = 0;
}

/// Keeps what was typed as the seed. Nothing typed keeps the seed there
/// was. A status when it isn't a seed, and typing carries on.
fn finishTyping() ?[]const u8 {
    if (g_typed_len == 0) {
        g_typing = false;
        return null;
    }
    const s = std.fmt.parseInt(u64, typed(), 10) catch return "TOO BIG: SEEDS GO UP TO 18446744073709551615";
    g_typing = false;
    g_seed = s;
    return "SEED SET";
}

/// A pad has no digits: up and down change the last one, right adds one
/// and left takes one away.
fn padType(in: Input) void {
    if (in.adjust > 0) typeText("0");
    if (in.adjust < 0) backspace();
    if (in.move != 0) {
        if (g_typed_len == 0) typeText("0");
        const last = &g_typed[g_typed_len - 1];
        const d: i32 = @as(i32, last.*) - '0';
        last.* = '0' + @as(u8, @intCast(@mod(d - in.move, 10)));
    }
}

// --------------------------------------------------------------- settings

/// The setting a row is, if it's one.
fn settingOf(r: Row) ?Setting {
    const i = @backingInt(r);
    if (i == 0 or i >= kSettingRows) return null;
    return @fromBackingInt(@intCast(i - 1));
}

/// Open Tower and Ganon Vulnerable have Random after their counts.
fn hasRandom(s: Setting) bool {
    return s == .crystals_tower or s == .crystals_ganon;
}

fn randomFlag(s: Setting) ?*bool {
    return switch (s) {
        .crystals_tower => &g_random_tower,
        .crystals_ganon => &g_random_ganon,
        else => null,
    };
}

/// How many choices the screen has for `s`.
fn choiceCount(s: Setting) usize {
    return options.choices(s).len + @intFromBool(hasRandom(s));
}

/// Which of them is picked: Random is the one after the counts.
fn pickOf(s: Setting) usize {
    if (randomFlag(s)) |f| if (f.*) return options.choices(s).len;
    return options.index(g_settings, s);
}

fn setPick(s: Setting, i: usize) void {
    if (randomFlag(s)) |f| {
        f.* = i >= options.choices(s).len;
        if (f.*) return;
    }
    options.setIndex(&g_settings, s, i);
}

/// The picked choice's name, alttpr.com's or the short one.
fn pickName(s: Setting, short: bool) []const u8 {
    const i = pickOf(s);
    if (i >= options.choices(s).len) return "Random";
    const ch = options.choices(s)[i];
    return if (short) ch.shortName() else ch.name;
}

/// The preset the settings are, or null for Custom. Random crystals are
/// in none of them.
fn preset() ?Preset {
    if (g_random_tower or g_random_ganon) return null;
    return options.presetOf(g_settings);
}

fn presetName(short: bool) []const u8 {
    const p = preset() orelse return "Custom";
    return if (short) p.shortName() else p.name();
}

/// The choice `dir` on from `at` of `n`, round at either end.
fn wrapStep(at: usize, n: usize, dir: i32) usize {
    const ni: i32 = @intCast(n);
    return @intCast(@mod(@as(i32, @intCast(at)) + dir, ni));
}

fn stepSetting(row: Row, dir: i32) void {
    if (row == .preset) {
        const all = std.enums.values(Preset);
        // From Custom, right is the first preset and left the last.
        const next: usize = if (preset()) |p| wrapStep(@backingInt(p), all.len, dir) else if (dir > 0) 0 else all.len - 1;
        g_settings = all[next].config();
        g_random_tower = false;
        g_random_ganon = false;
        return;
    }
    const s = settingOf(row) orelse return;
    setPick(s, wrapStep(pickOf(s), choiceCount(s), dir));
    keepRules(s);
}

/// alttpr.com's rules between settings, after `changed` changes: All
/// Dungeons wants Ganon at seven crystals (and gives way to Defeat Ganon
/// when he's set to anything else), and Completionist wants every location
/// reachable.
fn keepRules(changed: Setting) void {
    switch (changed) {
        .goal => switch (g_settings.goal) {
            .dungeons => {
                g_settings.crystals_ganon = 7;
                g_random_ganon = false;
            },
            .completionist => g_settings.accessibility = .locations,
            else => {},
        },
        .crystals_ganon => if (g_settings.goal == .dungeons and (g_random_ganon or g_settings.crystals_ganon != 7)) {
            g_settings.goal = .ganon;
        },
        else => {},
    }
}

/// A count from 0 to 7 for `s_seed`, the same every time: what Random
/// comes to. `salt` tells the tower's from Ganon's.
fn randomCrystals(s_seed: u64, salt: u64) u8 {
    var z = s_seed +% salt *% 0x9E3779B97F4A7C15 +% 0x6a09e667f3bcc909;
    z = (z ^ (z >> 30)) *% 0xBF58476D1CE4E5B9;
    z = (z ^ (z >> 27)) *% 0x94D049BB133111EB;
    z ^= z >> 31;
    return @intCast(z % 8);
}

/// The settings this seed is made with: the choices, with Random's
/// crystals worked out from the seed.
fn resolved() Settings {
    return resolvedFor(seed());
}

/// The settings seed `s` would be made with.
fn resolvedFor(s: u64) Settings {
    var st = g_settings;
    if (g_random_tower) st.crystals_tower = randomCrystals(s, 1);
    if (g_random_ganon) st.crystals_ganon = randomCrystals(s, 2);
    return st;
}

// ----------------------------------------------------------------- doing

/// The spoiler log's file name: the seed, and when the settings aren't the
/// defaults, which preset they are or a short tag for them, since they make
/// another world of the same seed.
fn spoilerName(buf: []u8, s: u64, st: Settings) ![:0]const u8 {
    if (options.presetOf(st) == .default) return std.mem.printSentinel(buf, "spoiler-{d}.txt", .{s}, 0);
    var tag_buf: [32]u8 = undefined;
    return std.mem.printSentinel(buf, "spoiler-{d}-{s}.txt", .{ s, try options.fileTag(&tag_buf, st) }, 0);
}

/// Writes this seed's spoiler log beside zelda3.ini, which is in the
/// working directory while the menu's up.
fn saveSpoiler() []const u8 {
    return writeSpoiler(seed(), resolved());
}

/// Writes seed `s`'s spoiler log, made with `st`, beside zelda3.ini. What
/// to say about it.
pub fn writeSpoiler(s: u64, st: Settings) []const u8 {
    const text = spoiler.text(std.heap.c_allocator, s, st) catch return "THIS SEED WON'T GENERATE: ROLL ANOTHER";
    defer std.heap.c_allocator.free(text);
    var name_buf: [96]u8 = undefined;
    const name = spoilerName(&name_buf, s, st) catch return "COULD NOT NAME THE FILE";
    fileio.writeWholeFile(name, text) catch return "COULD NOT WRITE THE SPOILER LOG";
    g_saved_len = besideIni(&g_saved, name).len;
    g_saved_for = .{ .seed = s, .settings = st };
    return "SPOILER LOG SAVED BESIDE ZELDA3.INI";
}

/// The whole path of `name`, a file in the working directory, in `buf`.
fn besideIni(buf: []u8, name: []const u8) []const u8 {
    var dir_buf: [1024]u8 = undefined;
    const dir = fileio.workingDirectory(&dir_buf) catch ".";
    const sep: []const u8 = if (dir.len != 0 and (dir[dir.len - 1] == '/' or dir[dir.len - 1] == '\\')) "" else if (std.mem.indexOfScalar(u8, dir, '\\') != null) "\\" else "/";
    return std.fmt.bufPrint(buf, "{s}{s}{s}", .{ dir, sep, name }) catch blk: {
        const n = @min(name.len, buf.len);
        @memcpy(buf[0..n], name[0..n]);
        break :blk buf[0..n];
    };
}

// ----------------------------------------------------------------- race

/// The race question: open, and which spoilers are picked.
var g_race_open = false;
/// The race seed just made, shown until Done: its code, to post, and where
/// its file went.
var g_race_done = false;
var g_race_done_choice: usize = 1;
var g_race_pick: race.Spoilers = .off;
/// Whether the race made is locked with a password, and which of the
/// question's two rows the keys are on.
var g_race_lock = false;
var g_race_focus: enum { lock, spoilers } = .spoilers;
/// The last race seed made here: its code, and where its file went.
var g_last_race: ?race.Code = null;
var g_race_path: [1100]u8 = undefined;
var g_race_path_len: usize = 0;
var g_race_strip: picture.CodeStrip = .{};

/// Whether the race question, or what it made, is up.
pub fn raceOpen() bool {
    return g_race_open or g_race_done;
}

/// For screenshots: the race question up, with `pick` picked.
pub fn openRaceForShot(pick: race.Spoilers, lock: bool) void {
    g_race_open = true;
    g_race_pick = pick;
    g_race_lock = lock;
    g_race_focus = if (lock) .lock else .spoilers;
}

/// For screenshots: what a race seed made shows, for `code`.
pub fn raceDoneForShot(code: race.Code, path: []const u8, lock: ?race.Password) void {
    g_last_race = code;
    g_made_lock = lock;
    g_race_done_choice = doneCount() - 1;
    g_race_path_len = @min(path.len, g_race_path.len);
    @memcpy(g_race_path[0..g_race_path_len], path[0..g_race_path_len]);
    g_race_done = true;
}

/// Makes a race seed of these settings with the spoilers picked, a seed
/// rolled where nobody sees it, and asks where to save its file
/// (finishRace writes it there).
fn makeRace() Action {
    g_race_open = false;
    const r = for (0..50) |_| {
        const s = race.rollSeed();
        if (race.tryMake(s, resolvedFor(s), g_race_pick)) |made| break made;
    } else return .{ .status = "THESE SETTINGS WON'T MAKE A SEED" };
    g_made = r;
    g_made_lock = if (g_race_lock) race.makePassword() else null;
    // Where to start the system's save dialog: the folder the last one went
    // in, or beside zelda3.ini, with the race's own name.
    var name_buf: [128]u8 = undefined;
    const name = race.fileName(&name_buf, r) catch "race.dxrace";
    const dir = if (g_race_dir_len != 0) g_race_dir[0..g_race_dir_len] else blk: {
        var full: [1100]u8 = undefined;
        const ini_dir = besideIni(&full, "");
        const n = @min(ini_dir.len, g_race_dir.len);
        @memcpy(g_race_dir[0..n], ini_dir[0..n]);
        break :blk g_race_dir[0..n];
    };
    const sep: []const u8 = if (dir.len == 0 or dir[dir.len - 1] == '/' or dir[dir.len - 1] == '\\') "" else "/";
    const where = std.fmt.bufPrintSentinel(&g_save_at, "{s}{s}{s}", .{ dir, sep, name }, 0) catch return .{ .status = "COULD NOT NAME THE RACE SEED FILE" };
    return .{ .save_race = where };
}

/// The race made, waiting on the save dialog; where that dialog starts;
/// and the folder the last race file went in.
var g_made: ?race.Race = null;
/// Its password, when it's locked.
var g_made_lock: ?race.Password = null;
var g_save_at: [1200]u8 = undefined;
var g_race_dir: [1100]u8 = undefined;
var g_race_dir_len: usize = 0;
/// Whether the race made has been put on Continue.
var g_race_kept = false;

/// The save dialog's answer: writes the race made to `path` (.dxrace added
/// when it's missing), and its spoiler log beside it when only its maker
/// gets one. What to say about it.
pub fn finishRace(path: []const u8) []const u8 {
    const r = g_made orelse return "";
    var full_buf: [1200]u8 = undefined;
    const full = (if (std.ascii.endsWithIgnoreCase(path, race.kExtension))
        std.fmt.bufPrintSentinel(&full_buf, "{s}", .{path}, 0)
    else
        std.fmt.bufPrintSentinel(&full_buf, "{s}" ++ race.kExtension, .{path}, 0)) catch return "THAT PATH IS TOO LONG";
    race.writeAt(full, r, g_made_lock) catch return "COULD NOT WRITE THE RACE SEED FILE";
    g_race_path_len = @min(full.len, g_race_path.len);
    @memcpy(g_race_path[0..g_race_path_len], full[0..g_race_path_len]);
    const dir = if (std.mem.lastIndexOfAny(u8, full, "/\\")) |i| full[0..i] else "";
    g_race_dir_len = @min(dir.len, g_race_dir.len);
    @memcpy(g_race_dir[0..g_race_dir_len], dir[0..g_race_dir_len]);
    g_last_race = r.code;
    g_race_done = true;
    g_race_kept = false;
    g_race_done_choice = doneCount() - 1;
    var sb: [1200]u8 = undefined;
    if (g_made_lock) |pw| _ = race.writePasswordIn(&sb, dir, r, pw) catch return "RACE SEED SAVED, BUT NOT ITS PASSWORD FILE: COPY THE PASSWORD";
    if (r.spoilers == .creator) {
        _ = race.writeSpoilerIn(&sb, dir, r) catch return "RACE SEED SAVED, BUT NOT ITS SPOILER LOG";
        return if (g_made_lock != null) "RACE SEED, PASSWORD AND SPOILER LOG SAVED" else "RACE SEED AND ITS SPOILER LOG SAVED";
    }
    return if (g_made_lock != null) "RACE SEED AND ITS PASSWORD SAVED" else "RACE SEED SAVED";
}

/// The save dialog closed without a place picked.
pub fn raceSaveCancelled() []const u8 {
    if (g_made == null) return "";
    g_made = null;
    return "RACE SEED NOT SAVED";
}

/// Puts the race just made on Continue, kept for later: for a maker who
/// races it too.
fn keepMadeRace() []const u8 {
    const r = g_made orelse return "";
    const seed_saves = @import("rando/seed_saves.zig");
    var buf: [128]u8 = undefined;
    const run = seed_saves.raceRun(&buf, r.code, true) catch return "COULD NOT MAKE A FOLDER FOR IT";
    if (!run.has_file and !seed_saves.raceKept(run.dir)) seed_saves.keepRace(run.dir, r) catch return "COULD NOT SAVE IT TO CONTINUE";
    g_race_kept = true;
    return "ADDED TO CONTINUE";
}

const kSpoilerChoices = [_][]const u8{ "Off", "Creator Only", "On", "Mystery" };
const kRaceBox = Rect{ .x = P.kW / 2 - 310, .y = 120, .w = 620, .h = 272 };

fn raceChoiceRect(i: usize) Rect {
    const w: f32 = 128;
    const gap: f32 = 10;
    const total = w * 4 + gap * 3;
    return .{ .x = kRaceBox.x + (kRaceBox.w - total) / 2 + @as(f32, @floatFromInt(i)) * (w + gap), .y = kRaceBox.y + 126, .w = w, .h = 36 };
}

/// The question's box to tick: lock it with a password.
fn raceLockRect() Rect {
    return .{ .x = P.kW / 2 - 150, .y = kRaceBox.y + 58, .w = 300, .h = 32 };
}

fn raceLockAbout() []const u8 {
    return if (g_race_lock)
        "Locked: nobody can open the file until you post its password, so share it early and post the password at the start. You get the password once it's saved."
    else
        "Not locked: anyone with the file can open it straight away. Lock it to hand the file round before the race starts.";
}

/// Opens the folder the race file went in, in the system's file manager.
fn showRaceFolder() void {
    const path = g_race_path[0..g_race_path_len];
    const slash = std.mem.lastIndexOfAny(u8, path, "/\\") orelse return;
    var url: [2400]u8 = undefined;
    var w = std.Io.Writer.fixed(&url);
    w.writeAll(if (path.len != 0 and path[0] == '/') "file://" else "file:///") catch return;
    for (path[0..slash]) |ch| switch (ch) {
        'A'...'Z', 'a'...'z', '0'...'9', '/', '-', '_', '.', '~', ':' => w.writeByte(ch) catch return,
        '\\' => w.writeByte('/') catch return,
        else => w.print("%{X:0>2}", .{ch}) catch return,
    };
    w.writeByte(0) catch return;
    _ = c.SDL_OpenURL(@ptrCast(w.buffered().ptr));
}

/// What the Race Seed Made dialog's buttons do: Copy Password only for
/// a locked one.
const DoneChoice = enum { keep, copy, folder, done };

fn doneChoice(i: usize) DoneChoice {
    if (g_made_lock == null) return switch (i) {
        0 => .keep,
        1 => .folder,
        else => .done,
    };
    return @enumFromInt(@as(u2, @intCast(@min(i, 3))));
}

fn doneCount() usize {
    return if (g_made_lock != null) 4 else 3;
}

fn doneLabel(d: DoneChoice) []const u8 {
    return switch (d) {
        .keep => if (g_race_kept) "On Continue" else "Add to Continue",
        .copy => "Copy Password",
        .folder => "Show in Folder",
        .done => "Done",
    };
}

fn doneChoices(buf: *[4][]const u8) [][]const u8 {
    for (0..doneCount()) |i| buf[i] = doneLabel(doneChoice(i));
    return buf[0..doneCount()];
}

fn raceDoneChoiceRect(i: usize) Rect {
    const n = doneCount();
    const w: f32 = if (n == 4) 136 else 180;
    const gap: f32 = 10;
    const total = w * @as(f32, @floatFromInt(n)) + gap * @as(f32, @floatFromInt(n - 1));
    return .{ .x = P.kW / 2 - total / 2 + (w + gap) * @as(f32, @floatFromInt(i)), .y = kRaceBox.y + kRaceBox.h - 56, .w = w, .h = 38 };
}

/// Puts the race just made's password on the clipboard.
fn copyPassword() []const u8 {
    const pw = g_made_lock orelse return "";
    var buf: [race.kPasswordChars + 3]u8 = undefined;
    var z: [race.kPasswordChars + 4]u8 = undefined;
    const text = race.formatPassword(pw, &buf);
    @memcpy(z[0..text.len], text);
    z[text.len] = 0;
    if (!c.SDL_SetClipboardText(@ptrCast(&z))) return "COULD NOT COPY THE PASSWORD";
    return "PASSWORD COPIED: KEEP IT SECRET UNTIL THE START";
}

fn raceDoneInput(in: Input) Action {
    if (in.back) {
        g_race_done = false;
        return .none;
    }
    const n = doneCount();
    const step = if (in.adjust != 0) in.adjust else in.move;
    if (step != 0) g_race_done_choice = @intCast(@mod(@as(i64, @intCast(g_race_done_choice)) + step, @as(i64, @intCast(n))));
    var pick = in.confirm or in.start;
    if (in.modern) for (0..n) |i| if (raceDoneChoiceRect(i).contains(in.x, in.y)) {
        if (in.hovered or in.clicked) g_race_done_choice = i;
        if (in.clicked) pick = true;
    };
    if (!pick) return .none;
    switch (doneChoice(g_race_done_choice)) {
        .keep => return .{ .status = if (g_race_kept) "IT'S ON CONTINUE ALREADY" else keepMadeRace() },
        .copy => return .{ .status = copyPassword() },
        .folder => showRaceFolder(),
        .done => {
            g_race_done = false;
            g_made = null;
            g_made_lock = null;
        },
    }
    return .none;
}

fn raceInput(in: Input) Action {
    if (g_race_done) return raceDoneInput(in);
    if (in.back) {
        g_race_open = false;
        return .{ .status = "NO RACE SEED MADE" };
    }
    // Up and down go between the box to tick and the spoilers; left and
    // right change the one the keys are on.
    if (in.move != 0) g_race_focus = if (g_race_focus == .lock) .spoilers else .lock;
    if (in.adjust != 0) switch (g_race_focus) {
        .lock => g_race_lock = !g_race_lock,
        .spoilers => g_race_pick = @enumFromInt(@as(u8, @intCast(wrapStep(@backingInt(g_race_pick), 4, in.adjust)))),
    };
    if (in.modern and raceLockRect().contains(in.x, in.y)) {
        if (in.hovered) g_race_focus = .lock;
        if (in.clicked) {
            g_race_focus = .lock;
            g_race_lock = !g_race_lock;
        }
        return .none;
    }
    for (0..4) |i| {
        if (!in.modern or !raceChoiceRect(i).contains(in.x, in.y)) continue;
        if (in.hovered or in.clicked) {
            g_race_pick = @enumFromInt(@as(u8, @intCast(i)));
            g_race_focus = .spoilers;
        }
        if (in.clicked) return makeRace();
    }
    // A, on the box, ticks it; Start makes the race wherever the keys are.
    if (in.confirm and g_race_focus == .lock) {
        g_race_lock = !g_race_lock;
        return .none;
    }
    if (in.confirm or in.start) return makeRace();
    return .none;
}

fn drawRace(page: *const P.Page) void {
    const p = &page.paint;
    p.fill(.{ .x = 0, .y = 0, .w = P.kW, .h = P.kH }, draw_mod.Color.hex(0x000000).alpha(150));
    var rects: [4]Rect = undefined;
    for (&rects, 0..) |*r, i| r.* = raceChoiceRect(i);
    const L = P.Line;
    const lines = [_]L{
        .{ .text = "Spoilers", .tone = .accent },
    };
    page.dialog(.{
        .box = kRaceBox,
        .title = "Make a Race Seed",
        .lines = &lines,
        .choices = &kSpoilerChoices,
        .choice_rects = &rects,
        .picked = @backingInt(g_race_pick),
        .check = .{ .rect = raceLockRect(), .label = "Lock it with a password", .on = g_race_lock, .focused = g_race_focus == .lock },
    });
    // What the row the keys are on means, under the choices.
    const about_text = if (g_race_focus == .lock) raceLockAbout() else race.spoilersAbout(g_race_pick);
    _ = page.wrap(.body, kRaceBox.x + 40, kRaceBox.y + 178, kRaceBox.w - 80, 22, P.kMuted, about_text, 3);
}

/// The race seed just made: its code, to post with the file, and where the
/// file went.
fn drawRaceDone(page: *const P.Page) void {
    const p = &page.paint;
    const code = g_last_race orelse return;
    p.fill(.{ .x = 0, .y = 0, .w = P.kW, .h = P.kH }, draw_mod.Color.hex(0x000000).alpha(150));
    const path = g_race_path[0..g_race_path_len];
    const slash = std.mem.lastIndexOfAny(u8, path, "/\\");
    const name = if (slash) |i| path[i + 1 ..] else path;
    const L = P.Line;
    var pw_line_buf: [64]u8 = undefined;
    var pw_buf: [race.kPasswordChars + 3]u8 = undefined;
    const creator_line = if (g_race_pick == .creator) "Its spoiler log is beside it, for you alone." else "";
    const lines_open = [_]L{
        .{ .text = "" },
        .{ .text = "" },
        .{ .text = name, .tone = .plain },
        .{ .text = "Share the file, and post the code so racers can check theirs." },
        .{ .text = "Racing it too? Add it to Continue to play it later." },
        .{ .text = creator_line },
    };
    const lines_locked = [_]L{
        .{ .text = "" },
        .{ .text = "" },
        .{ .text = name, .tone = .plain },
        .{ .text = if (g_made_lock) |pw| std.fmt.bufPrint(&pw_line_buf, "Password:  {s}", .{race.formatPassword(pw, &pw_buf)}) catch "" else "", .tone = .accent },
        .{ .text = "Share the file now; post the password when the race starts." },
        .{ .text = "The password's saved beside the file too. Don't share that one." },
        .{ .text = creator_line },
    };
    var cb: [4][]const u8 = undefined;
    const choices = doneChoices(&cb);
    var rects: [4]Rect = undefined;
    for (0..choices.len) |i| rects[i] = raceDoneChoiceRect(i);
    page.dialog(.{ .box = kRaceBox, .title = if (g_made_lock != null) "Locked Race Seed Made" else "Race Seed Made", .lines = if (g_made_lock != null) &lines_locked else &lines_open, .choices = choices, .choice_rects = rects[0..choices.len], .picked = g_race_done_choice });
    const scale: f32 = 2;
    g_race_strip.draw(p.r, tracker_native.menuGfx(), code, P.kW / 2 - picture.CodeStrip.width(scale) / 2, kRaceBox.y + 58, scale);
}

/// The seed's code (rando/hash_code.zig), worked out again only when the
/// seed or a setting changes, and the picture of it.
var g_code: hash_code.Memo = .{};
var g_code_strip: picture.CodeStrip = .{};
const kCodeScale: f32 = 1.5;

/// Lets go of the codes' textures, before their renderer goes.
pub fn release() void {
    g_code_strip.release();
    g_race_strip.release();
}

/// Where this seed's spoiler log was saved, if it has been.
fn savedPath() ?[]const u8 {
    const f = g_saved_for orelse return null;
    if (f.seed != seed() or !std.meta.eql(f.settings, resolved())) return null;
    return g_saved[0..g_saved_len];
}

/// Play, once the seed's known to make a world that can be finished.
fn play() Action {
    const st = resolved();
    var w = fill.generate(seed(), st) catch return .{ .status = "THIS SEED WON'T GENERATE: ROLL ANOTHER" };
    if (!fill.beatable(&w)) return .{ .status = "THIS SEED CAN'T BE FINISHED: ROLL ANOTHER" };
    return .{ .play = .{ .seed = seed(), .settings = st } };
}

fn doRow(row: Row) Action {
    switch (row) {
        .roll => {
            g_seed = roll();
            return .{ .status = "NEW SEED" };
        },
        .type_seed => {
            startTyping();
            return .none;
        },
        .spoiler => return .{ .status = saveSpoiler() },
        .race => {
            g_race_open = true;
            return .none;
        },
        .tracker_settings => return .tracker_settings,
        .play => return play(),
        else => {
            stepSetting(row, 1);
            return .none;
        },
    }
}

// ----------------------------------------------------------------- input

pub fn input(in: Input) Action {
    if (raceOpen()) return raceInput(in);
    const under = rowUnder(in.modern, in.x, in.y);
    const on_seed = seedRect(in.modern).contains(in.x, in.y);
    if (in.hovered and under != g_hover) {
        g_hover = under;
        if (under) |r| g_row = r;
    }

    if (g_typing) {
        if (in.clicked and on_seed) return .none;
        if (in.clicked) {
            // A click anywhere else keeps what was typed, then does what it
            // would have.
            if (finishTyping()) |said| if (g_typing) return .{ .status = said };
        } else {
            if (in.back) {
                g_typing = false;
                return .{ .status = "SEED UNCHANGED" };
            }
            if (in.confirm) {
                if (finishTyping()) |said| return .{ .status = said };
                return .none;
            }
            padType(in);
            return .none;
        }
    }

    if (in.clicked) {
        if (on_seed) {
            g_row = .type_seed;
            startTyping();
            return .none;
        }
        if (under) |r| {
            g_row = r;
            return doRow(r);
        }
    }
    if (in.back) return .leave;
    if (in.start) {
        g_row = .play;
        return play();
    }
    var move = in.move;
    if (in.wheel != 0 and move == 0) move = -std.math.sign(in.wheel);
    if (move != 0) {
        g_row = @fromBackingInt(@intCast(wrapStep(@backingInt(g_row), kRowCount, move)));
        // The pointer's row is the one it moves onto next, not the one the
        // keys just left.
        g_hover = null;
    }
    keepInView();
    if (in.adjust != 0) stepSetting(g_row, in.adjust);
    if (in.confirm) return doRow(g_row);
    return .none;
}

// ----------------------------------------------------------------- layout

// The modern screen: the preset and settings down the left; on the right,
// what the picked row does, the seed, its buttons, Tracker Settings and Play.
const kLeft = Rect{ .x = 40, .y = P.kBodyTop, .w = 440, .h = P.kBodyBottom - P.kBodyTop };
const kRight = Rect{ .x = 496, .y = P.kBodyTop, .w = 424, .h = P.kBodyBottom - P.kBodyTop };
/// As tall as the rows can be with all of them in the box, up to 25.
const kSetRowH: f32 = @min(25, @floor((kLeft.h - kPresetGap - 10) / @as(f32, kSettingRows)));
/// The space between the preset and the settings it sets.
const kPresetGap: f32 = 8;
const kSetTop: f32 = kLeft.y + (kLeft.h - kSetRowH * kSettingRows - kPresetGap) / 2;
const kSeedBox = Rect{ .x = kRight.x + 16, .y = kRight.y + 172, .w = kRight.w - 32, .h = 64 };
const kChipsY: f32 = kSeedBox.y + kSeedBox.h + 8;
const kChipH: f32 = 32;
const kChipGap: f32 = 8;
/// Tracker Settings, under the seed's three buttons and as wide as them.
const kTrackerBox = Rect{ .x = kSeedBox.x, .y = kChipsY + kChipH + kChipGap, .w = kSeedBox.w, .h = kChipH };
const kPlayBox = Rect{ .x = kRight.x + kRight.w / 2 - 130, .y = kTrackerBox.y + kTrackerBox.h + 10, .w = 260, .h = 46 };
/// Where what the picked row does has to end, above the seed.
const kInfoBottom: f32 = kSeedBox.y - 6;
/// Where that starts, under the row's name, and under a setting's value.
const kInfoTop: f32 = kRight.y + 44;
const kInfoValueH: f32 = 22;
const kInfoLineH: f32 = 19;

comptime {
    // The longest help there is, five lines under a setting's value, fits
    // above the seed, and Play inside the panel.
    std.debug.assert(@floor((kInfoBottom - kInfoTop - kInfoValueH) / kInfoLineH) >= 5);
    std.debug.assert(kPlayBox.y + kPlayBox.h <= kRight.y + kRight.h - 10);
}

// The retro screen: the seed, then the rows one under another in the
// menu's 640 by 480, as many as fit, scrolling, with Play kept under them.
const kRetroW: f32 = 640;
const kRetroSeedY: f32 = 72;
const kRetroRowsY: f32 = 100;
const kRetroRowH: f32 = 22;
/// How many of the rows above Play show at once.
const kRetroVisible = 9;
const kRetroScrolled = kRowCount - 1;
const kRetroPlayY: f32 = kRetroRowsY + kRetroRowH * kRetroVisible + 4;
const kRetroInfoY: f32 = kRetroPlayY + kRetroRowH + 8;

/// Scrolls the retro rows so the picked one shows.
fn keepInView() void {
    const i: usize = @backingInt(g_row);
    if (i >= kRetroScrolled) return;
    if (i < g_top) g_top = i;
    if (i >= g_top + kRetroVisible) g_top = i + 1 - kRetroVisible;
    g_top = @min(g_top, kRetroScrolled - kRetroVisible);
}

fn seedRect(modern: bool) Rect {
    if (modern) return kSeedBox;
    return .{ .x = 32, .y = kRetroSeedY - 5, .w = kRetroW - 64, .h = kit.kRowH + 6 };
}

/// Nowhere: a retro row scrolled out of view.
const kNowhere = Rect{ .x = -1000, .y = -1000, .w = 0, .h = 0 };

fn rowRect(modern: bool, r: Row) Rect {
    const i: usize = @backingInt(r);
    if (modern) {
        if (i < kSettingRows) {
            const fi: f32 = @floatFromInt(i);
            const gap: f32 = if (i == 0) 0 else kPresetGap;
            return .{ .x = kLeft.x + 10, .y = kSetTop + kSetRowH * fi + gap, .w = kLeft.w - 20, .h = kSetRowH - 2 };
        }
        if (r == .play) return kPlayBox;
        // Make Race Seed and Tracker Settings share a row.
        const half = (kTrackerBox.w - kChipGap) / 2;
        if (r == .race) return .{ .x = kTrackerBox.x, .y = kTrackerBox.y, .w = half, .h = kTrackerBox.h };
        if (r == .tracker_settings) return .{ .x = kTrackerBox.x + half + kChipGap, .y = kTrackerBox.y, .w = half, .h = kTrackerBox.h };
        const n: f32 = @floatFromInt(i - kSettingRows);
        const w = (kSeedBox.w - 2 * kChipGap) / 3;
        return .{ .x = kSeedBox.x + n * (w + kChipGap), .y = kChipsY, .w = w, .h = kChipH };
    }
    if (r == .play) return .{ .x = 32, .y = kRetroPlayY - 3, .w = kRetroW - 64, .h = kit.kRowH };
    if (i < g_top or i >= g_top + kRetroVisible) return kNowhere;
    const fi: f32 = @floatFromInt(i - g_top);
    return .{ .x = 32, .y = kRetroRowsY + kRetroRowH * fi - 3, .w = kRetroW - 64, .h = kit.kRowH };
}

fn rowUnder(modern: bool, x: f32, y: f32) ?Row {
    for (0..kRowCount) |i| {
        const r: Row = @fromBackingInt(@intCast(i));
        if (rowRect(modern, r).contains(x, y)) return r;
    }
    return null;
}

fn rowLabel(r: Row) []const u8 {
    if (settingOf(r)) |s| return options.title(s);
    return switch (r) {
        .preset => "Preset",
        .roll => "Roll a New Seed",
        .type_seed => "Type a Seed",
        .spoiler => "Save Spoiler Log",
        .race => "Make Race Seed",
        .tracker_settings => "Tracker Settings",
        .play => "Play",
        else => unreachable,
    };
}

fn retroLabel(r: Row) []const u8 {
    if (settingOf(r)) |s| return options.shortTitle(s);
    return rowLabel(r);
}

fn rowValue(r: Row, short: bool) []const u8 {
    if (r == .preset) return presetName(short);
    const s = settingOf(r) orelse return "";
    return pickName(s, short);
}

// ------------------------------------------------------------------- help

/// What each preset is, in Preset's order, then Custom.
const kPresetHelp = [_][]const u8{
    "alttpr.com's default: Open, no glitches, Advanced placement and 100% Inventory, to defeat Ganon with seven crystals for his tower and seven for him, swords randomized and hints on.",
    "The gentlest start: Standard with Zelda's rescue first, Basic placement, 100% Locations, a sword from the start, and no hints.",
    "Overworld Glitches with Basic placement, 100% Locations and Fast Ganon: the favorite of VT himself.",
    "Keysanity, with every dungeon item anywhere, and Crossed entrance shuffle, with 100% Locations and Fast Ganon.",
    "Fast Ganon with no crystals needed for either, Basic placement, Beatable Only and a sword from the start: the quickest there is.",
    "Inverted and swordless, with Keysanity, Insanity entrance shuffle, Expert items and functionality, random bosses, random enemies and their damage, Expert enemy health, Beatable Only and no hints.",
    "Settings that are none of alttpr.com's presets. Pick a preset here to start over from it.",
};

/// What each choice of each setting does, in options.choices' order, with
/// Random after the crystal counts: alttpr.com's own help, made short.
fn choiceHelp(s: Setting) []const []const u8 {
    return switch (s) {
        .mode => &.{
            "As in the original: rescue Zelda from Hyrule Castle and take her to the Sanctuary before Hyrule opens up. Your uncle gives you something to fight with, and the sewers have a light cone without the Lamp.",
            "Starts as if the prologue's done: Zelda's been rescued, and you can start at Link's House or the Sanctuary. Hyrule Castle's chests wait for whenever you visit.",
            "Link starts in the Dark World and must make his way to the Light World. Ganon's and Agahnim's Towers trade places, portals and the Mirror go the other way, and without the Moon Pearl he's a bunny in the Light World.",
            "A throwback to the first Zelda: the bow shoots rupees once a shop's Rupee Quiver is bought, small keys open any dungeon's doors and can be anywhere or bought, and take-any caves offer hearts and a sword.",
        },
        .glitches => &.{
            "No glitches are needed.",
            "Needs overworld boots and Mirror clips, dungeon bunny revival, Super Bunny, Surfing Bunny and Water Walk, and most minor glitches.",
            "Everything Overworld Glitches needs, plus underworld clips that take you into other dungeons.",
            "Everything above, plus fake flutes, overworld screenwraps, and bootless clips above and below ground.",
            "No logic at all: items can be anywhere, and getting them may take glitches no other logic expects, or be impossible.",
        },
        .item_placement => &.{
            "For new players: nothing in obscure spots that take niche knowledge, and no hard execution to progress. A late Dark World dungeon always has sword and defense upgrades somewhere before it.",
            "For experienced players: as much glitchless reach as there is. Dark rooms with torches count as lit with the Fire Rod; other dark rooms want the Lamp.",
        },
        .dungeon_items => &.{
            "Every dungeon's items stay in it, shuffled within it.",
            "Maps and compasses can be anywhere, not only their own dungeon; the keys stay home. Without its map, the world map won't show a dungeon's prize.",
            "Maps, compasses and small keys can be anywhere; big keys stay home. Without its map, the world map won't show a dungeon's prize.",
            "Maps, compasses, small keys and big keys can all be anywhere. Without its map, the world map won't show a dungeon's prize.",
        },
        .accessibility => &.{
            "Every inventory item can be had, though some keys may not be: a big key in a big chest, or a small key behind doors you've spent your keys on.",
            "All 216 locations can be reached however the keys are used: no big key in a big chest, and no small key where a door could lock it in.",
            "Only finishing the game is sure. Items, and even dungeons, it doesn't need may be out of reach.",
        },
        .goal => &.{
            "Climb all of Ganon's Tower, then defeat Ganon. How many crystals each wants is set below.",
            "Only defeat Ganon: the hole to him is always open, so Ganon's Tower can be skipped.",
            "Beat every dungeon, Agahnim's Tower and Ganon's Tower included, then Ganon. Ganon wants all seven crystals.",
            "Collect the three pendants and pull the Triforce from the pedestal in the Lost Woods.",
            "The Triforce is in 30 pieces around Hyrule. Take 20 to Murahdahla, Sahasrahla's younger brother, in the Hyrule Castle courtyard.",
            "The Triforce is in pieces around Hyrule, and Ganon can only be hurt once you have enough of them. The hole to him is always open.",
            "Collect every item and beat every dungeon, Agahnim's and Ganon's Towers included. Needs 100% Locations.",
        },
        .crystals_tower => &kTowerHelp,
        .crystals_ganon => &kGanonHelp,
        .weapons => &.{
            "All four progressive swords are shuffled in. In Standard your uncle always gives something to clear the prologue: a sword, the Hammer, the bow, bombs, or a rod or cane with magic.",
            "Link starts with a sword already. Perhaps he hid it under his pillow?",
            "The swords are where the original has them: Link's uncle, the pedestal, the blacksmiths and the Pyramid's fairy.",
            "No swords at all; they're 20 rupees instead. The Hammer hurts Ganon and breaks Agahnim's barrier, curtains are open, and the medallions work only at their emblems.",
        },
        .item_pool => &.{
            "Up to 20 hearts, the Red Mail, the Golden Sword, the Mirror Shield and the Silver Arrows, with capacity upgrades for bombs and arrows.",
            "Up to 14 hearts, no mail upgrade, the Tempered Sword and Fire Shield at best, no Silver Arrows unless swordless, and no capacity upgrades.",
            "Up to 8 hearts, no mail upgrade, the Master Sword and Fighter's Shield at best, no Silver Arrows unless swordless, and no capacity upgrades.",
        },
        .item_functionality => &.{
            "Items work as in the original.",
            "Potions heal less, the Bug Net can't catch fairies, the Cape burns magic twice as fast, Byrna doesn't protect, boomerangs don't stun, and the Silver Arrows only work on Ganon.",
            "As Hard, with weaker potions still, and the Hookshot doesn't stun either.",
        },
        .hints => &.{
            "The telepathic tiles around the world give hints about where things are.",
            "The telepathic tiles keep their hints to themselves.",
        },
        .boss_shuffle => &.{
            "Every boss is in its own dungeon.",
            "The bosses (but not Agahnim or Ganon) are shuffled among the arenas, Ganon's Tower's three included, so Armos, Lanmolas and Moldorm turn up twice.",
            "As Simple, but which three bosses turn up twice is picked at random.",
            "Every arena's boss is picked at random: some may turn up more than once, and some not at all.",
        },
        .entrance_shuffle => &.{
            "Every door leads where it always has.",
            "Dungeons swap entrances with dungeons, and caves with caves of the same kind, each world kept to itself. Multi-entrance places keep their entrances together.",
            "As Simple, but single-entrance caves and houses are shuffled among all of each world's doors.",
            "As Restricted, but multi-entrance caves are shuffled across all of each world's doors too.",
            "As Full, but the Light World and the Dark World swap doors with each other: a cave's way in may be in one world and its way out in the other.",
            "Every door on its own: a cave's entrance and its exit are shuffled separately, so going back the way you came may take you somewhere else.",
        },
        .enemy_shuffle => &.{
            "Enemies stay where they are.",
            "Every room and area gets new enemies, picked to suit its sprite graphics. Rooms that must be cleared get ones that can be killed, an enemy carrying a key stays one that can, water rooms get swimmers, each area has its own enemy under bushes, and Thieves can be killed.",
            "As Shuffled, and more bushes hide enemies, tile rooms throw their tiles in a pattern of Enemizer's, and a Thief may or may not be killable.",
        },
        .pot_shuffle => &.{
            "Pots hold what they always have.",
            "What's under the pots is shuffled among the pots of each room.",
        },
        .enemy_damage => &.{
            "Enemies hit as hard as they always have.",
            "Each kind of enemy hits in one of eight damage classes picked at random, and each class hits anywhere from nothing to four hearts. Blue and red mail still cut it to three quarters and three eighths. Bosses hit as they always have.",
            "As Shuffled, but each class's damage in each mail is picked on its own, up to eight hearts, so a mail upgrade may not help.",
        },
        .enemy_health => &.{
            "Enemies have their own health.",
            "Every enemy has 1 to 3 health: one or two slashes of the Fighter's Sword. Bosses keep theirs.",
            "Every enemy has 2 to 24 health, a lot more than usual on average. Bosses keep theirs.",
            "Every enemy has 4 to 49 health. Bosses keep theirs.",
        },
    };
}

/// Help for 0 crystals, then 1 to 7, then Random.
// Kept as constants: built inside choiceHelp, each would be a temporary
// whose slice outlives it, and the panel would read freed stack.
const kTowerHelp = crystalHelp(
    "Ganon's Tower is open from the start.",
    "Ganon's Tower opens once you have this many crystals.",
    "The seed picks from 0 to 7 when you press Play, and a sign outside Ganon's Tower says how many. The spoiler log has the number.",
);
const kGanonHelp = crystalHelp(
    "Ganon can be beaten as soon as you reach him.",
    "Ganon can only be hurt once you have this many crystals.",
    "The seed picks from 0 to 7 when you press Play, and a sign on the Pyramid says how many. The spoiler log has the number.",
);

fn crystalHelp(comptime none: []const u8, comptime some: []const u8, comptime random: []const u8) [9][]const u8 {
    var out: [9][]const u8 = @splat(some);
    out[0] = none;
    out[8] = random;
    return out;
}

const kRowHelp = [_][]const u8{
    "A new seed, picked at random. The same seed with the same settings always makes the same world, so a friend can play the one you did.",
    "Type in a seed someone shared to play the world they did. Any whole number up to 18446744073709551615 works.",
    "Writes every location and what this seed put there to a text file beside zelda3.ini, with the settings, prizes and medallions, for when you're stuck, or for after.",
    "Makes a race seed with these settings: a file to share, as alttpr.com's race seeds are, with a seed nobody sees. You pick who gets the spoilers. Racers open it from the randomizer's front page and compare its code before the start.",
    "Where the item tracker goes while you play, and what it shows: items, dungeons, maps, keys, prizes and logic colors. Kept in zelda3.ini, for every seed.",
    "Starts a new game of this seed with these settings, saved in a folder of its own. Name the file and you're in; Continue, on the randomizer's front page, picks it up again later.",
};

/// What the picked row does, for the panel beside it.
fn about(r: Row) []const u8 {
    if (r == .preset) {
        const p = preset() orelse return kPresetHelp[kPresetHelp.len - 1];
        return kPresetHelp[@backingInt(p)];
    }
    if (settingOf(r)) |s| return choiceHelp(s)[pickOf(s)];
    return kRowHelp[@backingInt(r) - kSettingRows];
}

// ------------------------------------------------------------------ draw

fn ui_rect(r: Rect) draw_mod.Rect {
    return .{ .x = r.x, .y = r.y, .w = r.w, .h = r.h };
}

fn seedText(buf: []u8) []const u8 {
    return std.fmt.bufPrint(buf, "{d}", .{seed()}) catch "";
}

pub fn draw(page: *const P.Page, t: f32) void {
    const p = &page.paint;
    page.panel(kLeft);
    page.panel(kRight);

    // The preset and the settings.
    var fit_buf: [120]u8 = undefined;
    for (0..kSettingRows) |i| {
        const r: Row = @fromBackingInt(@intCast(i));
        const box = rowRect(true, r);
        const picked = g_row == r and !g_typing;
        page.band(box, picked, t);
        if (!picked and g_hover == r) p.fillRound(ui_rect(box), 6, P.kCream.alpha(10));
        const value = rowValue(r, false);
        const vw = p.textWidth(.strong, value);
        const right = box.x + box.w - 12;
        const vy = box.y + (box.h - p.lineHeight(.strong)) / 2;
        const label_style: draw_mod.Style = if (r == .preset) .item else .body;
        const ty = box.y + (box.h - p.lineHeight(label_style)) / 2;
        const label_col = if (picked) P.kCream else if (r == .preset) P.kGoldHi else P.kMuted;
        p.text(label_style, box.x + 26, ty, label_col, p.fit(label_style, rowLabel(r), right - 30 - vw - 26 - box.x, &fit_buf));
        p.text(.strong, right - 14 - vw, vy, if (picked) P.kGoldHi else P.kTeal, value);
        page.chevrons(right - 14 - vw - 16, right, box.y + box.h / 2, if (picked) P.kGold else P.kDim);
    }
    // A rule under the preset, which sets everything beneath it.
    const rule_y = rowRect(true, .mode).y - kPresetGap / 2 - 1;
    page.fade(.{ .x = kLeft.x + 24, .y = rule_y, .w = kLeft.w - 48, .h = 1 }, P.kGold.alpha(80), P.kGold.alpha(0), true);

    // What the picked row does.
    const x = kRight.x + 24;
    const w = kRight.w - 48;
    const pick = if (g_typing) Row.type_seed else g_row;
    p.text(.subtitle, x, kRight.y + 14, P.kGoldHi, rowLabel(pick));
    var y: f32 = kInfoTop;
    if (pick == .preset or settingOf(pick) != null) {
        p.text(.strong, x, y, P.kTeal, p.fit(.strong, rowValue(pick, false), w, &fit_buf));
        y += kInfoValueH;
    }
    var say_buf: [400]u8 = undefined;
    var say: []const u8 = about(pick);
    if (pick == .type_seed and g_typing) {
        say = std.fmt.bufPrint(&say_buf, "{s} Enter keeps it, Esc puts the old one back. On a pad, up and down change the last digit, right adds one, left takes one away.", .{say}) catch say;
    }
    const lines: usize = @intFromFloat(@max(1, (kInfoBottom - y) / kInfoLineH));
    y = page.wrap(.body, x, y, w, kInfoLineH, P.kMuted, say, lines);
    if (pick == .spoiler) if (savedPath()) |path| {
        p.text(.small, x, y + 2, P.kTeal, "Saved to");
        _ = page.wrap(.small, x + p.textWidth(.small, "Saved to ") + 2, y + 2, w - p.textWidth(.small, "Saved to ") - 2, 15, P.kCream, path, 2);
    };

    // The seed, big, or what's being typed, with the preset beside it.
    const sb = kSeedBox;
    p.box(ui_rect(sb), 10, if (g_typing) 1.5 else 1, if (g_typing) P.kTeal else P.kChipLine, P.kChip);
    page.heading(sb.x + 16, sb.y + 6, sb.w - 32, 16, "Seed");
    var num_buf: [24]u8 = undefined;
    const shown = if (g_typing) typed() else seedText(&num_buf);
    const big = draw_mod.Style.headline;
    const ny = sb.y + 22 + (sb.h - 22 - p.lineHeight(big)) / 2;
    if (g_typing) {
        p.text(big, sb.x + 16, ny, P.kCream, shown);
        // The caret, blinking.
        const cx = sb.x + 16 + p.textWidth(big, shown) + 3;
        if (@mod(t, 1.0) < 0.6) p.fill(.{ .x = cx, .y = ny + 4, .w = 2, .h = p.lineHeight(big) - 8 }, P.kTeal);
        if (g_typed_len == 0) p.text(.small, cx + 12, ny + (p.lineHeight(big) - p.lineHeight(.small)) / 2, P.kDim, "Type a seed");
    } else {
        p.textEx(big, sb.x + 16, ny, P.kGoldHi, P.kGold, 1, shown);
        // Its code: another seed, another setting or another version of
        // the game that fills it differently all show other pictures.
        const cw = picture.CodeStrip.width(kCodeScale);
        const ch = picture.CodeStrip.height(kCodeScale);
        const room = sb.w - 32 - p.textWidth(big, shown) - 16;
        if (cw <= room) if (g_code.get(seed(), resolved())) |code| {
            g_code_strip.draw(p.r, tracker_native.menuGfx(), code, sb.x + sb.w - 16 - cw, ny + (p.lineHeight(big) - ch) / 2, kCodeScale);
            return drawButtons(page, t);
        };
        // A seed too long to leave room, or one that won't fill: the
        // preset, as another preset makes another world of the same number.
        const note = presetName(false);
        const nw = @min(p.textWidth(.small, note), sb.w / 2);
        p.text(.small, sb.x + sb.w - 16 - nw, ny + (p.lineHeight(big) - p.lineHeight(.small)) / 2, if (preset() == .default) P.kDim else P.kTeal, p.fit(.small, note, sb.w / 2, &fit_buf));
    }
    drawButtons(page, t);
}

/// The seed's buttons, Tracker Settings under them, and Play.
fn drawButtons(page: *const P.Page, t: f32) void {
    const p = &page.paint;
    var fit_buf: [120]u8 = undefined;

    // The seed's buttons, and Tracker Settings under them.
    for (kSettingRows..kRowCount - 1) |i| {
        const r: Row = @fromBackingInt(@intCast(i));
        const box = rowRect(true, r);
        const picked = g_row == r and !g_typing;
        const typing_here = r == .type_seed and g_typing;
        const lit = picked or typing_here;
        p.box(ui_rect(box), 8, if (lit) 1.5 else 1, if (lit) P.kGold else if (g_hover == r) P.kTeal.alpha(160) else P.kChipLine, if (lit) P.kTeal.alpha(40) else P.kChip);
        const label = p.fit(.strong, if (typing_here) "Typing\u{2026}" else rowLabel(r), box.w - 12, &fit_buf);
        p.text(.strong, box.x + (box.w - p.textWidth(.strong, label)) / 2, box.y + (box.h - p.lineHeight(.strong)) / 2, if (lit) P.kGoldHi else P.kMuted, label);
        // An arrow at its end: it opens a page, as Back's arrow leaves one.
        if (r == .tracker_settings) {
            const arrow = "\xe2\x86\x92";
            p.text(.strong, box.x + box.w - 16 - p.textWidth(.strong, arrow), box.y + (box.h - p.lineHeight(.strong)) / 2, if (lit) P.kGoldHi else P.kDim, arrow);
        }
    }
    page.playButton(kPlayBox, "Play", g_row == .play and !g_typing, t);
    if (g_race_open) drawRace(page);
    if (g_race_done) drawRaceDone(page);
}

/// The footer's keys, for what's picked.
pub fn hints(out: *[5]P.Hint) []const P.Hint {
    if (g_race_done) {
        const done_list: []const P.Hint = &.{ .{ .key = "\xe2\x86\x90 \xe2\x86\x92", .action = "Choose" }, .{ .key = "A / Enter", .action = doneLabel(doneChoice(g_race_done_choice)) }, .{ .key = "B / Esc", .action = "Done" } };
        @memcpy(out[0..done_list.len], done_list);
        return out[0..done_list.len];
    }
    if (g_race_open) {
        const race_list: []const P.Hint = if (g_race_focus == .lock)
            &.{ .{ .key = "A / \xe2\x86\x90 \xe2\x86\x92", .action = "Lock" }, .{ .key = "\xe2\x86\x91 \xe2\x86\x93", .action = "Spoilers" }, .{ .key = "Start", .action = "Make" }, .{ .key = "B / Esc", .action = "Cancel" } }
        else
            &.{ .{ .key = "\xe2\x86\x90 \xe2\x86\x92", .action = "Spoilers" }, .{ .key = "\xe2\x86\x91 \xe2\x86\x93", .action = "Lock" }, .{ .key = "A / Enter", .action = "Make" }, .{ .key = "B / Esc", .action = "Cancel" } };
        @memcpy(out[0..race_list.len], race_list);
        return out[0..race_list.len];
    }
    const back = P.Hint{ .key = "B / Esc", .action = "Back" };
    const choose = P.Hint{ .key = "\xe2\x86\x91 \xe2\x86\x93", .action = "Choose" };
    const play_key = P.Hint{ .key = "Start", .action = "Play" };
    const list: []const P.Hint = if (g_typing)
        &.{ .{ .key = "0-9", .action = "Type" }, .{ .key = "\xe2\x86\x91 \xe2\x86\x93 \xe2\x86\x90 \xe2\x86\x92", .action = "Digits" }, .{ .key = "A / Enter", .action = "Keep" }, .{ .key = "B / Esc", .action = "Cancel" } }
    else switch (g_row) {
        .roll => &.{ choose, .{ .key = "A / Enter", .action = "Roll" }, play_key, back },
        .type_seed => &.{ choose, .{ .key = "A / Enter", .action = "Type" }, play_key, back },
        .spoiler => &.{ choose, .{ .key = "A / Enter", .action = "Save" }, play_key, back },
        .race => &.{ choose, .{ .key = "A / Enter", .action = "Make" }, play_key, back },
        .tracker_settings => &.{ choose, .{ .key = "A / Enter", .action = "Open" }, play_key, back },
        .play => &.{ choose, .{ .key = "A / Enter", .action = "Play" }, back },
        else => &.{ choose, .{ .key = "\xe2\x86\x90 \xe2\x86\x92", .action = "Change" }, play_key, back },
    };
    @memcpy(out[0..list.len], list);
    return out[0..list.len];
}

// ----------------------------------------------------------------- retro

/// The retro screen, in the menu's own font, under its header.
pub fn drawRetro(r: *c.SDL_Renderer, t: f32) void {
    keepInView();
    var buf: [64]u8 = undefined;
    const x: f32 = 56;
    // The seed, and the preset it's made with.
    if (g_typing) kit.fillRound(r, 32, kRetroSeedY - 5, kRetroW - 64, kit.kRowH + 6, 6, kit.kColorRowHi);
    kit.drawText(r, x, kRetroSeedY, kit.kColorTextDim, "SEED");
    var num_buf: [24]u8 = undefined;
    const shown = if (g_typing) typed() else seedText(&num_buf);
    kit.drawText(r, 160, kRetroSeedY, if (g_typing) kit.kColorText else kit.kColorSelect, shown);
    if (g_typing and @mod(t, 1.0) < 0.6) kit.drawText(r, 160 + kit.textWidth(shown, kit.kScale), kRetroSeedY, kit.kColorSelect, "_");

    for (0..kRowCount) |i| {
        const row: Row = @fromBackingInt(@intCast(i));
        const box = rowRect(false, row);
        if (box.h == 0) continue;
        const y = box.y + 3;
        const picked = g_row == row and !g_typing;
        if (row == .play) {
            if (picked) kit.drawRowHighlight(r, box.x, box.y, box.w, box.h);
            kit.drawTextCentered(r, kRetroW / 2, y, if (picked) kit.kColorSelect else kit.kColorOk, "PLAY THIS SEED", kit.kScale);
            continue;
        }
        if (picked) kit.drawRowHighlight(r, box.x, box.y, box.w, box.h);
        const label_col = if (picked) kit.kColorSelect else if (row == .preset) kit.kColorSection else kit.kColorText;
        kit.drawText(r, x, y, label_col, upper(&buf, retroLabel(row)));
        const value = rowValue(row, true);
        var vbuf: [32]u8 = undefined;
        if (value.len != 0) kit.drawText(r, 360, y, kit.kColorValue, upper(&vbuf, value));
    }

    // How far down the list is.
    const bar_y = kRetroRowsY - 3;
    const bar_h = kRetroRowH * kRetroVisible - 4;
    kit.fillRect(r, kRetroW - 30, bar_y, 2, bar_h, kit.kColorLine);
    const top: f32 = @floatFromInt(g_top);
    const all: f32 = @floatFromInt(kRetroScrolled);
    kit.fillRect(r, kRetroW - 30, bar_y + bar_h * top / all, 2, bar_h * kRetroVisible / all, kit.kColorSelect);

    // What the picked row does, in the small type.
    var y: f32 = kRetroInfoY;
    const pick = if (g_typing) Row.type_seed else g_row;
    var lines = Wrap{ .text = about(pick), .width = 70 };
    var n: usize = 0;
    var line_buf: [80]u8 = undefined;
    const max_lines: usize = if (pick == .type_seed and g_typing) 4 else 5;
    while (lines.next()) |line| : (n += 1) {
        if (n == max_lines) break;
        kit.drawTextScaled(r, 40, y, kit.kColorText, upper(&line_buf, line), 1);
        y += 11;
    }
    if (pick == .type_seed and g_typing) {
        kit.drawTextScaled(r, 40, y, kit.kColorTextDim, "ENTER KEEPS IT, ESC PUTS THE OLD ONE BACK. PAD: UP/DOWN CHANGE A DIGIT.", 1);
    }
    if (pick == .spoiler) if (savedPath()) |path| {
        var pbuf: [80]u8 = undefined;
        const tail = if (path.len > 62) path[path.len - 62 ..] else path;
        const said = std.fmt.bufPrint(&pbuf, "SAVED: {s}", .{tail}) catch "";
        kit.drawTextScaled(r, 40, y, kit.kColorSection, said, 1);
    };
    if (pick == .race and g_last_race != null) {
        var pbuf: [80]u8 = undefined;
        const path = g_race_path[0..g_race_path_len];
        const tail = if (path.len > 62) path[path.len - 62 ..] else path;
        kit.drawTextScaled(r, 40, y, kit.kColorSection, std.fmt.bufPrint(&pbuf, "SAVED: {s}", .{tail}) catch "", 1);
    }
    if (g_race_open) drawRaceRetro(r);
    if (g_race_done) drawRaceDoneRetro(r);
}

/// The race question, in the retro menu's dress.
fn drawRaceRetro(r: *c.SDL_Renderer) void {
    const box = Rect{ .x = 60, .y = 96, .w = kRetroW - 120, .h = 270 };
    kit.fillRound(r, box.x - 2, box.y - 2, box.w + 4, box.h + 4, 8, kit.kColorLine);
    kit.fillRound(r, box.x, box.y, box.w, box.h, 8, kit.kColorRandoBg);
    kit.drawTextCentered(r, kRetroW / 2, box.y + 14, kit.kColorSelect, "MAKE A RACE SEED", kit.kScale);
    const lock_y = box.y + 40;
    if (g_race_focus == .lock) kit.drawRowHighlight(r, box.x + 40, lock_y - 3, box.w - 80, kit.kRowH);
    kit.drawTextCentered(r, kRetroW / 2, lock_y, if (g_race_focus == .lock) kit.kColorSelect else kit.kColorText, if (g_race_lock) "PASSWORD LOCK: ON" else "PASSWORD LOCK: OFF", kit.kScale);
    kit.drawTextCentered(r, kRetroW / 2, box.y + 70, kit.kColorTextDim, "SPOILERS", 1);
    var buf: [32]u8 = undefined;
    for (kSpoilerChoices, 0..) |label, i| {
        const y = box.y + 86 + @as(f32, @floatFromInt(i)) * kit.kRowH;
        const picked = i == @backingInt(g_race_pick);
        if (picked) kit.drawRowHighlight(r, box.x + 40, y - 3, box.w - 80, kit.kRowH);
        kit.drawTextCentered(r, kRetroW / 2, y, if (picked) (if (g_race_focus == .spoilers) kit.kColorSelect else kit.kColorValue) else kit.kColorText, upper(&buf, label), kit.kScale);
    }
    var lines = Wrap{ .text = if (g_race_focus == .lock) raceLockAbout() else race.spoilersAbout(g_race_pick), .width = 60 };
    var line_buf: [80]u8 = undefined;
    var y = box.y + 86 + 4 * kit.kRowH + 6;
    while (lines.next()) |line| : (y += 11) kit.drawTextScaled(r, box.x + 24, y, kit.kColorText, upper(&line_buf, line), 1);
}

/// What making a race seed made, in the retro menu's dress.
fn drawRaceDoneRetro(r: *c.SDL_Renderer) void {
    const code = g_last_race orelse return;
    const box = Rect{ .x = 40, .y = 96, .w = kRetroW - 80, .h = 270 };
    kit.fillRound(r, box.x - 2, box.y - 2, box.w + 4, box.h + 4, 8, kit.kColorLine);
    kit.fillRound(r, box.x, box.y, box.w, box.h, 8, kit.kColorRandoBg);
    kit.drawTextCentered(r, kRetroW / 2, box.y + 14, kit.kColorSelect, if (g_made_lock != null) "LOCKED RACE SEED MADE" else "RACE SEED MADE", kit.kScale);
    var code_buf: [96]u8 = undefined;
    var w = std.Io.Writer.fixed(&code_buf);
    hash_code.write(code, &w) catch {};
    var ub: [128]u8 = undefined;
    kit.drawTextCentered(r, kRetroW / 2, box.y + 42, kit.kColorValue, upper(&ub, w.buffered()), 1);
    const path = g_race_path[0..g_race_path_len];
    const name = if (std.mem.lastIndexOfAny(u8, path, "/\\")) |i| path[i + 1 ..] else path;
    kit.drawTextCentered(r, kRetroW / 2, box.y + 58, kit.kColorText, upper(&ub, name), 1);
    if (g_made_lock) |pw| {
        var pw_buf: [race.kPasswordChars + 3]u8 = undefined;
        var line: [64]u8 = undefined;
        kit.drawTextCentered(r, kRetroW / 2, box.y + 78, kit.kColorSelect, std.fmt.bufPrint(&line, "PASSWORD: {s}", .{race.formatPassword(pw, &pw_buf)}) catch "", kit.kScale);
        kit.drawTextCentered(r, kRetroW / 2, box.y + 102, kit.kColorText, "POST IT WHEN THE RACE STARTS. IT'S SAVED BESIDE THE FILE.", 1);
    } else {
        kit.drawTextCentered(r, kRetroW / 2, box.y + 84, kit.kColorText, "SHARE THE FILE, AND POST THE CODE.", 1);
    }
    var cb: [4][]const u8 = undefined;
    const choices = doneChoices(&cb);
    var lb: [32]u8 = undefined;
    for (choices, 0..) |label, i| {
        const y = box.y + 128 + @as(f32, @floatFromInt(i)) * kit.kRowH;
        const picked = i == g_race_done_choice;
        if (picked) kit.drawRowHighlight(r, box.x + 80, y - 3, box.w - 160, kit.kRowH);
        kit.drawTextCentered(r, kRetroW / 2, y, if (picked) kit.kColorSelect else kit.kColorText, upper(&lb, label), kit.kScale);
    }
}

/// The retro footer's two lines.
pub fn retroHints() [2][]const u8 {
    if (g_race_done) return .{ "CHOOSE UP/DOWN   PICK A/ENTER", "DONE B/ESC" };
    if (g_race_open) return if (g_race_focus == .lock) .{ "LOCK A   SPOILERS UP/DOWN", "MAKE START   CANCEL B/ESC" } else .{ "SPOILERS LEFT/RIGHT   LOCK UP/DOWN", "MAKE A/ENTER   CANCEL B/ESC" };
    if (g_typing) return .{ "TYPE 0-9   PAD UP/DOWN/LEFT/RIGHT", "KEEP A/ENTER   CANCEL B/ESC" };
    return switch (g_row) {
        .roll, .type_seed, .spoiler, .race, .tracker_settings, .play => .{ "CHOOSE UP/DOWN   SELECT A/ENTER", "PLAY START   BACK B/ESC" },
        else => .{ "CHANGE  LEFT/RIGHT OR A", "PLAY START   BACK B/ESC" },
    };
}

fn upper(buf: []u8, s: []const u8) []const u8 {
    const n = @min(buf.len, s.len);
    for (s[0..n], 0..) |ch, i| buf[i] = std.ascii.toUpper(ch);
    return buf[0..n];
}

/// Splits text into lines of at most `width` characters, at spaces.
const Wrap = struct {
    text: []const u8,
    width: usize,
    at: usize = 0,

    fn next(self: *Wrap) ?[]const u8 {
        while (self.at < self.text.len and self.text[self.at] == ' ') self.at += 1;
        if (self.at >= self.text.len) return null;
        const rest = self.text[self.at..];
        if (rest.len <= self.width) {
            self.at = self.text.len;
            return rest;
        }
        var cut = self.width;
        while (cut > 0 and rest[cut] != ' ') cut -= 1;
        if (cut == 0) cut = self.width;
        self.at += cut;
        return rest[0..cut];
    }
};

// ------------------------------------------------------------- for shots

/// For screenshots: seed `s`, these settings (Open Tower and Ganon
/// Vulnerable at Random when asked), and `row` picked; typing `typed_text`,
/// when there is some.
pub fn setForShot(s: u64, st: Settings, random: struct { tower: bool = false, ganon: bool = false }, row: ?Row, typed_text: ?[]const u8) void {
    g_seed = s;
    g_settings = st;
    g_random_tower = random.tower;
    g_random_ganon = random.ganon;
    if (row) |r| g_row = r;
    keepInView();
    if (typed_text) |tt| {
        startTyping();
        typeText(tt);
    }
}

// ------------------------------------------------------------------ tests

fn resetForTest() void {
    g_settings = .{};
    g_random_tower = false;
    g_random_ganon = false;
    g_typing = false;
    g_top = 0;
    g_race_open = false;
    g_race_done = false;
    g_race_lock = false;
    g_race_focus = .spoilers;
    g_made = null;
    g_made_lock = null;
    g_race_kept = false;
}

test "typing takes digits only, and keeps a seed only when it is one" {
    g_seed = 5;
    startTyping();
    typeText("0a1b2 3");
    try std.testing.expectEqualStrings("123", typed());
    backspace();
    try std.testing.expectEqual(@as(?[]const u8, "SEED SET"), finishTyping());
    try std.testing.expectEqual(@as(u64, 12), seed());
    try std.testing.expect(!typing());

    startTyping();
    typeText("99999999999999999999");
    try std.testing.expect(finishTyping() != null);
    try std.testing.expect(typing());
    try std.testing.expectEqual(@as(u64, 12), seed());
    g_typing = false;

    // Nothing typed keeps the seed there was.
    startTyping();
    try std.testing.expectEqual(@as(?[]const u8, null), finishTyping());
    try std.testing.expectEqual(@as(u64, 12), seed());
}

test "a pad types by changing the last digit" {
    startTyping();
    padType(.{ .move = -1 });
    try std.testing.expectEqualStrings("1", typed());
    padType(.{ .adjust = 1 });
    padType(.{ .move = 1 });
    try std.testing.expectEqualStrings("19", typed());
    padType(.{ .adjust = -1 });
    try std.testing.expectEqualStrings("1", typed());
    g_typing = false;
}

test "the settings step round, and Play hands over the seed and settings" {
    defer resetForTest();
    resetForTest();
    g_seed = 42;
    // alttpr.com's order: Basic before Advanced.
    stepSetting(.item_placement, 1);
    try std.testing.expectEqual(Settings.ItemPlacement.basic, g_settings.item_placement);
    stepSetting(.item_placement, 1);
    try std.testing.expectEqual(Settings.ItemPlacement.advanced, g_settings.item_placement);
    stepSetting(.accessibility, -1);
    try std.testing.expectEqual(Settings.Accessibility.none, g_settings.accessibility);
    stepSetting(.item_placement, -1);
    stepSetting(.hints, 1);
    try std.testing.expect(!g_settings.hints);
    stepSetting(.mode, -1);
    try std.testing.expectEqual(Settings.Mode.standard, g_settings.mode);
    try std.testing.expectEqualStrings("Custom", presetName(false));
    const act = play();
    try std.testing.expectEqual(@as(u64, 42), act.play.seed);
    try std.testing.expect(std.meta.eql(Settings{ .item_placement = .basic, .accessibility = .none, .hints = false, .mode = .standard }, act.play.settings));
}

test "every setting row steps through all its choices and back" {
    defer resetForTest();
    resetForTest();
    for (std.enums.values(Setting)) |s| {
        const row: Row = @fromBackingInt(@intCast(@backingInt(s) + 1));
        try std.testing.expectEqual(@as(?Setting, s), settingOf(row));
        try std.testing.expectEqual(choiceCount(s), choiceHelp(s).len);
        const start = pickOf(s);
        var seen: usize = 0;
        for (0..choiceCount(s)) |_| {
            stepSetting(row, 1);
            seen += 1;
            if (!std.mem.eql(u8, rowLabel(row), options.title(s))) return error.TestUnexpectedResult;
            try std.testing.expect(rowValue(row, false).len != 0);
        }
        try std.testing.expectEqual(choiceCount(s), seen);
        // Round to where it started, the rules aside.
        resetForTest();
        try std.testing.expectEqual(start, pickOf(s));
    }
}

test "the preset row steps through alttpr.com's presets, and settings that are none of them are Custom" {
    defer resetForTest();
    resetForTest();
    try std.testing.expectEqual(@as(?Preset, .default), preset());
    stepSetting(.preset, 1);
    try std.testing.expectEqual(@as(?Preset, .beginner), preset());
    try std.testing.expectEqual(Settings.Mode.standard, g_settings.mode);
    try std.testing.expectEqual(Settings.Accessibility.locations, g_settings.accessibility);
    stepSetting(.preset, -1);
    stepSetting(.preset, -1);
    try std.testing.expectEqual(@as(?Preset, .nightmare), preset());
    try std.testing.expectEqualStrings("Nightmare", rowValue(.preset, false));
    try std.testing.expect(std.mem.indexOf(u8, about(.preset), "Insanity entrance shuffle") != null);
    stepSetting(.weapons, 1);
    try std.testing.expectEqual(@as(?Preset, null), preset());
    try std.testing.expectEqualStrings("Custom", rowValue(.preset, false));
    try std.testing.expectEqualStrings(kPresetHelp[kPresetHelp.len - 1], about(.preset));
    // From Custom, right goes to the first.
    stepSetting(.preset, 1);
    try std.testing.expectEqual(@as(?Preset, .default), preset());
    // Random crystals are none of them.
    stepSetting(.crystals_tower, 1);
    try std.testing.expect(g_random_tower);
    try std.testing.expectEqualStrings("Random", rowValue(.crystals_tower, false));
    try std.testing.expectEqual(@as(?Preset, null), preset());
    stepSetting(.crystals_tower, 1);
    try std.testing.expect(!g_random_tower);
    try std.testing.expectEqualStrings("0 Crystals", rowValue(.crystals_tower, false));
}

test "Random crystals come from the seed, the same every time" {
    defer resetForTest();
    resetForTest();
    g_random_tower = true;
    g_random_ganon = true;
    var seen: [8]bool = @splat(false);
    var s: u64 = 1;
    while (s <= 200) : (s += 1) {
        g_seed = s;
        const a = resolved();
        try std.testing.expect(std.meta.eql(a, resolved()));
        try std.testing.expect(a.crystals_tower <= 7 and a.crystals_ganon <= 7);
        seen[a.crystals_tower] = true;
    }
    for (seen) |b| try std.testing.expect(b);
    // Play hands over the counts, not Random.
    g_seed = 42;
    const act = play();
    try std.testing.expectEqual(resolved().crystals_tower, act.play.settings.crystals_tower);
}

test "alttpr.com's rules between the goal and Ganon's crystals" {
    defer resetForTest();
    resetForTest();
    g_settings.crystals_ganon = 3;
    g_settings.goal = .fast_ganon;
    stepSetting(.goal, 1);
    try std.testing.expectEqual(Settings.Goal.dungeons, g_settings.goal);
    try std.testing.expectEqual(@as(u8, 7), g_settings.crystals_ganon);
    stepSetting(.crystals_ganon, -1);
    try std.testing.expectEqual(Settings.Goal.ganon, g_settings.goal);
    g_settings.goal = .ganonhunt;
    stepSetting(.goal, 1);
    try std.testing.expectEqual(Settings.Goal.completionist, g_settings.goal);
    try std.testing.expectEqual(Settings.Accessibility.locations, g_settings.accessibility);
}

test "the keys go through every row, and the retro list keeps the picked one in view" {
    defer resetForTest();
    resetForTest();
    g_row = .play;
    _ = input(.{ .move = 1 });
    try std.testing.expectEqual(Row.preset, g_row);
    try std.testing.expectEqual(@as(usize, 0), g_top);
    for (0..@backingInt(Row.tracker_settings)) |_| _ = input(.{ .move = 1 });
    try std.testing.expectEqual(Row.tracker_settings, g_row);
    try std.testing.expectEqual(@as(usize, kRetroScrolled - kRetroVisible), g_top);
    try std.testing.expect(rowRect(false, .preset).h == 0);
    try std.testing.expect(rowUnder(false, 100, kRetroPlayY + 4) == .play);
    // Every row has a place on the modern screen, none on top of another.
    for (0..kRowCount) |i| {
        const a = rowRect(true, @fromBackingInt(@intCast(i)));
        try std.testing.expectEqual(@as(?Row, @fromBackingInt(@intCast(i))), rowUnder(true, a.x + a.w / 2, a.y + a.h / 2));
    }
    // Left and right change the picked setting.
    g_row = .boss_shuffle;
    _ = input(.{ .adjust = 1 });
    try std.testing.expect(g_settings.boss_shuffle == .simple);
}

test "Tracker Settings asks for the tracker's page, from the keys or a click, and leaves the seed alone" {
    defer resetForTest();
    resetForTest();
    g_seed = 77;
    g_row = .race;
    _ = input(.{ .move = 1 });
    try std.testing.expectEqual(Row.tracker_settings, g_row);
    try std.testing.expect(input(.{ .confirm = true }) == .tracker_settings);
    try std.testing.expectEqualStrings(kRowHelp[@backingInt(Row.tracker_settings) - kSettingRows], about(.tracker_settings));
    g_row = .play;
    for ([_]bool{ true, false }) |modern| {
        const box = rowRect(modern, .tracker_settings);
        if (box.h == 0) continue;
        try std.testing.expect(input(.{ .clicked = true, .x = box.x + box.w / 2, .y = box.y + box.h / 2, .modern = modern }) == .tracker_settings);
    }
    try std.testing.expectEqual(@as(u64, 77), seed());
    try std.testing.expectEqual(Row.tracker_settings, g_row);
}

test "Make Race Seed asks which spoilers, and Back leaves without making one" {
    defer resetForTest();
    resetForTest();
    g_seed = 77;
    g_row = .spoiler;
    _ = input(.{ .move = 1 });
    try std.testing.expectEqual(Row.race, g_row);
    try std.testing.expect(input(.{ .confirm = true }) == .none);
    try std.testing.expect(raceOpen());
    // Left and right go round the four, as alttpr.com names them.
    g_race_pick = .off;
    _ = input(.{ .adjust = -1 });
    try std.testing.expectEqual(race.Spoilers.mystery, g_race_pick);
    _ = input(.{ .adjust = 1 });
    _ = input(.{ .adjust = 1 });
    try std.testing.expectEqual(race.Spoilers.creator, g_race_pick);
    const said = input(.{ .back = true });
    try std.testing.expect(!raceOpen());
    try std.testing.expectEqualStrings("NO RACE SEED MADE", said.status);
    // It and Tracker Settings share a row, each with a half to click.
    const a = rowRect(true, .race);
    const b = rowRect(true, .tracker_settings);
    try std.testing.expect(a.x + a.w < b.x and a.y == b.y);
    try std.testing.expectEqual(@as(u64, 77), seed());
}

test "spoiler logs are named for their seed and settings" {
    var buf: [96]u8 = undefined;
    try std.testing.expectEqualStrings("spoiler-7.txt", try spoilerName(&buf, 7, .{}));
    try std.testing.expectEqualStrings("spoiler-7-beginner.txt", try spoilerName(&buf, 7, Preset.beginner.config()));
    const name = try spoilerName(&buf, 7, .{ .item_placement = .basic, .accessibility = .locations });
    try std.testing.expect(std.mem.startsWith(u8, name, "spoiler-7-custom-") and name.len == "spoiler-7-custom-123456.txt".len);
}

test "rolled seeds stay short" {
    for (0..50) |_| {
        const s = roll();
        try std.testing.expect(s >= 1 and s < 1_000_000_000);
    }
}

test "the crystal rows' help is kept, not a temporary the panel reads after it's gone" {
    try std.testing.expect(choiceHelp(.crystals_tower).ptr == &kTowerHelp);
    try std.testing.expect(choiceHelp(.crystals_ganon).ptr == &kGanonHelp);
    try std.testing.expectEqualStrings(kTowerHelp[pickOf(.crystals_tower)], about(.crystals_tower));
}

test "the Race Seed Made dialog takes the clicks and keys, not the screen behind it" {
    defer resetForTest();
    resetForTest();
    raceDoneForShot(.{ 0, 1, 2, 3, 4 }, "/nowhere/race.dxrace", null);
    g_row = .race;
    // Hovering where a row sits behind it leaves the row be.
    const behind = rowRect(true, .hints);
    _ = input(.{ .hovered = true, .modern = true, .x = behind.x + 4, .y = behind.y + 4 });
    try std.testing.expectEqual(Row.race, g_row);
    try std.testing.expect(raceOpen());
    // Clicking Done closes it.
    const done = raceDoneChoiceRect(2);
    _ = input(.{ .clicked = true, .modern = true, .x = done.x + done.w / 2, .y = done.y + done.h / 2 });
    try std.testing.expect(!raceOpen());
    // And so does Esc.
    raceDoneForShot(.{ 0, 1, 2, 3, 4 }, "/nowhere/race.dxrace", null);
    _ = input(.{ .back = true });
    try std.testing.expect(!raceOpen());
}

test "Add to Continue on Race Seed Made puts the race on Continue" {
    const fio = @import("fileio.zig");
    const seed_saves = @import("rando/seed_saves.zig");
    const io = std.Io.Threaded.global_single_threaded.io();
    var cwd_buf: [1024]u8 = undefined;
    const home = try fio.workingDirectory(&cwd_buf);
    const root = ".zig-cache/race-done-test";
    std.Io.Dir.cwd().deleteTree(io, root) catch {};
    try std.Io.Dir.cwd().createDirPath(io, root ++ "/saves/rando");
    try fio.setWorkingDirectory(root);
    defer {
        fio.setWorkingDirectory(home) catch {};
        std.Io.Dir.cwd().deleteTree(io, root) catch {};
    }
    defer resetForTest();
    resetForTest();
    g_made = race.make(.{}, .off).?;
    var dir_buf: [1024]u8 = undefined;
    const here = try fio.workingDirectory(&dir_buf);
    var path_buf: [1100]u8 = undefined;
    _ = finishRace(try std.fmt.bufPrint(&path_buf, "{s}/shared", .{here}));
    try std.testing.expect(raceOpen());
    const add = raceDoneChoiceRect(0);
    const said = input(.{ .clicked = true, .modern = true, .x = add.x + add.w / 2, .y = add.y + add.h / 2 });
    try std.testing.expectEqualStrings("ADDED TO CONTINUE", said.status);
    var entries: [4]seed_saves.Entry = undefined;
    try std.testing.expectEqual(@as(usize, 1), seed_saves.list(&entries));
    try std.testing.expect(!entries[0].started);
}
