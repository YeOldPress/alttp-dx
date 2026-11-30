//! The start menu's Built-in Randomizer front page, New Seed or Continue,
//! and Continue's list: every seed being played (rando/seed_saves.zig),
//! newest first, and for the one picked what it's made with and how far
//! along it is. Playing one goes straight into its file. Under the seeds,
//! Tracker Settings opens the tracker's options, as New Seed's does.
//!
//! Both screens come in the modern style and the retro one, like the rest
//! of the menu. New Seed is menu_rando.zig's screen, as it always was.
const std = @import("std");
const c = @import("sdl.zig").c;
const start_page = @import("start_page.zig");
const P = start_page;
const kit = @import("menu_kit.zig");
const Rect = kit.Rect;
const draw_mod = @import("tools_draw.zig");
const seed_saves = @import("rando/seed_saves.zig");
const options = @import("rando/options.zig");
const tracker_native = @import("tracker_native.zig");
const tracker = @import("tracker.zig");
const menu_rando = @import("menu_rando.zig");
const picture = @import("menu_picture.zig");
const hash_code = @import("rando/hash_code.zig");
const race_mod = @import("rando/race.zig");

const Entry = seed_saves.Entry;
const Setting = options.Setting;

/// More than anyone keeps going at once; the oldest past it aren't shown.
const kMax = 64;
var g_entries: [kMax]Entry = undefined;
var g_count: usize = 0;
/// When the list was read, for "3 days ago".
var g_now: i96 = 0;

/// The front page's choice: New Seed, Continue, or Race Seed.
var g_home: usize = 0;
const kHomeCards = 3;
var g_home_hover: ?usize = null;
/// Continue's picked row: a seed, or g_count for Tracker Settings under
/// them; and the first seed showing.
var g_row: usize = 0;
var g_top: usize = 0;
var g_hover: ?usize = null;
/// The seed X was pressed on once: a second press deletes it.
var g_confirm: ?usize = null;
/// What the panel shows of the picked seed: its file, as the file select
/// would, or what it's made with. Left and right switch.
const Tab = enum { file, settings };
var g_tab: Tab = .file;

pub const Action = union(enum) {
    none,
    leave,
    /// The front page's New Seed: the settings and seed screen.
    new_seed,
    /// The front page's Continue.
    list,
    /// The front page's Race Seed: the system's picker, for a race file.
    open_race,
    /// Play this seed's file: its folder (saves/rando/...), seed and
    /// settings.
    play: struct { dir: []const u8, seed: u64, settings: seed_saves.Settings, race: ?race_mod.Spoilers = null },
    /// The tracker's options, on a page of their own.
    tracker_settings,
    status: []const u8,
};

pub const Input = struct {
    move: i32 = 0,
    adjust: i32 = 0,
    confirm: bool = false,
    back: bool = false,
    start: bool = false,
    /// X, or Delete.
    delete: bool = false,
    /// Y, or I: the spoiler log.
    info: bool = false,
    clicked: bool = false,
    hovered: bool = false,
    x: f32 = 0,
    y: f32 = 0,
    wheel: i32 = 0,
    modern: bool = true,
};

/// Reads the seeds afresh: on opening either screen, and after a delete.
/// Files from before seeds had folders get theirs first.
pub fn refresh() void {
    _ = seed_saves.migrate();
    g_count = seed_saves.list(&g_entries);
    g_now = seed_saves.now();
    if (g_row >= g_count) g_row = g_count -| 1;
    g_confirm = null;
    g_card.forget();
}

/// Opening the front page, on Continue when there's something to continue.
pub fn openHome() void {
    refresh();
    g_race = null;
    g_locked = null;
    g_home = if (g_count != 0) 1 else 0;
}

pub fn openList() void {
    refresh();
    g_row = 0;
    g_top = 0;
}

pub fn count() usize {
    return g_count;
}

// ------------------------------------------------------------- home

fn homeRect(modern: bool, i: usize) Rect {
    const fi: f32 = @floatFromInt(i);
    if (modern) return .{ .x = 60 + 290 * fi, .y = 168, .w = 260, .h = 210 };
    return .{ .x = 100, .y = 100 + 96 * fi, .w = 640 - 200, .h = 76 };
}

pub fn homeInput(in: Input) Action {
    if (g_locked != null) return lockedInput(in);
    if (g_race != null) return raceInput(in);
    var under: ?usize = null;
    for (0..kHomeCards) |i| {
        if (homeRect(in.modern, i).contains(in.x, in.y)) under = i;
    }
    if (in.hovered and under != g_home_hover) {
        g_home_hover = under;
        if (under) |i| g_home = i;
    }
    if (in.back) return .leave;
    var pick = in.confirm;
    if (in.clicked) if (under) |i| {
        g_home = i;
        pick = true;
    };
    const step = if (in.move != 0) in.move else in.adjust;
    if (step != 0) g_home = @intCast(@mod(@as(i64, @intCast(g_home)) + step, kHomeCards));
    if (!pick) return .none;
    if (g_home == 0) return .new_seed;
    if (g_home == 2) return .open_race;
    if (g_count == 0) return .{ .status = "NO SEEDS IN PROGRESS YET" };
    return .list;
}

fn continueLine(buf: []u8) []const u8 {
    if (g_count == 0) return "Nothing to continue yet";
    const e = &g_entries[0];
    var tb: [32]u8 = undefined;
    if (g_count == 1) return std.fmt.bufPrint(buf, "{s}, {s}", .{ e.title(&tb), e.presetName() }) catch "";
    return std.fmt.bufPrint(buf, "{d} seeds in progress", .{g_count}) catch "";
}

pub fn drawHome(page: *const P.Page, t: f32) void {
    var buf: [64]u8 = undefined;
    page.card(homeRect(true, 0), "New Seed", "Pick settings and a seed", g_home == 0, true, false, t);
    page.card(homeRect(true, 1), "Continue", continueLine(&buf), g_home == 1, false, g_count == 0, t);
    page.card(homeRect(true, 2), "Race Seed", "Open a race file to play", g_home == 2, false, false, t);
    const p = &page.paint;
    const line = "Each seed keeps its own save. The ordinary game's files are its own too.";
    p.textCentered(.body, P.kW / 2, 418, P.kDim, line);
    if (g_race != null) drawRace(page);
    if (g_locked != null) drawLocked(page);
}

pub fn drawHomeRetro(r: *c.SDL_Renderer) void {
    var buf: [64]u8 = undefined;
    var ubuf: [64]u8 = undefined;
    const labels = [_][]const u8{ "NEW SEED", "CONTINUE", "RACE SEED" };
    for (labels, 0..) |label, i| {
        const box = homeRect(false, i);
        const picked = g_home == i;
        const off = i == 1 and g_count == 0;
        kit.fillRound(r, box.x, box.y, box.w, box.h, 8, if (off) kit.kColorDisabledBg else kit.kColorRandoBg);
        if (picked) kit.drawRowHighlight(r, box.x - 4, box.y - 4, box.w + 8, box.h + 8);
        kit.fillRound(r, box.x, box.y, box.w, box.h, 8, if (off) kit.kColorDisabledBg else kit.kColorRandoBg);
        kit.drawTextCentered(r, 320, box.y + 18, if (picked) kit.kColorSelect else kit.kColorText, label, kit.kScale);
        const sub = switch (i) {
            0 => "PICK SETTINGS AND A SEED",
            1 => upper(&ubuf, continueLine(&buf)),
            else => "OPEN A RACE FILE TO PLAY",
        };
        kit.drawTextCentered(r, 320, box.y + 18 + kit.kRowH + 8, kit.kColorValue, sub, 1);
    }
    drawRaceRetro(r);
    drawLockedRetro(r);
}

pub fn homeHints(out: *[5]P.Hint) []const P.Hint {
    if (g_locked != null) {
        const locked_list: []const P.Hint = &.{ .{ .key = "Type / Paste", .action = "Password" }, .{ .key = "A / Enter", .action = "Unlock" }, .{ .key = "B / Esc", .action = "Cancel" } };
        @memcpy(out[0..locked_list.len], locked_list);
        return out[0..locked_list.len];
    }
    if (g_race != null) {
        var cb: [3][]const u8 = undefined;
        const race_list: []const P.Hint = &.{ .{ .key = "\xe2\x86\x90 \xe2\x86\x92", .action = "Choose" }, .{ .key = "A / Enter", .action = raceChoices(&cb)[g_race_choice] }, .{ .key = "B / Esc", .action = "Cancel" } };
        @memcpy(out[0..race_list.len], race_list);
        return out[0..race_list.len];
    }
    const list: []const P.Hint = &.{ .{ .key = "A / Enter", .action = "Select" }, .{ .key = "B / Esc", .action = "Back" } };
    @memcpy(out[0..list.len], list);
    return out[0..list.len];
}

pub fn homeRetroHints() [2][]const u8 {
    if (g_locked != null) return .{ "TYPE OR PASTE THE PASSWORD", "UNLOCK A/ENTER   CANCEL B/ESC" };
    if (g_race != null) return .{ "CHOOSE LEFT/RIGHT   A/ENTER", "CANCEL B/ESC" };
    return .{ "SELECT A/ENTER", "BACK B/ESC" };
}

// ------------------------------------------------------------- race

/// A race file just opened, waiting on Play, Save for Later or Cancel;
/// whether its folder has a file already (Play continues it then), and
/// whether it's kept on Continue already.
var g_race: ?race_mod.Race = null;
var g_race_has_file = false;
var g_race_kept = false;
var g_race_choice: usize = 0;
var g_race_strip: picture.CodeStrip = .{};

/// Opens the race file at `path` for its question, or a locked one for
/// its password. What to say when it won't open; empty when it did.
pub fn openRaceFile(path: [:0]const u8) []const u8 {
    switch (race_mod.readAny(path) catch |err| return race_mod.errorText(err)) {
        .open => |r| return showRace(r),
        .locked => |locked| {
            // Unlocked here before and kept on Continue: no password needed.
            var buf: [128]u8 = undefined;
            const run = seed_saves.raceRun(&buf, locked.code(), false) catch return "COULD NOT READ THAT RACE SEED FILE";
            if (seed_saves.raceKept(run.dir)) {
                var pbuf: [192]u8 = undefined;
                const kept = std.fmt.bufPrintSentinel(&pbuf, "{s}/" ++ seed_saves.kRaceFile, .{run.dir}, 0) catch "";
                if (race_mod.readFile(kept)) |r| return showRace(r) else |_| {}
            }
            g_locked = locked;
            g_pw_len = 0;
            g_lock_choice = 0;
            g_race = null;
            return "";
        },
    }
}

fn showRace(r: race_mod.Race) []const u8 {
    var buf: [128]u8 = undefined;
    const run = seed_saves.raceRun(&buf, r.code, false) catch return "COULD NOT READ THAT RACE SEED FILE";
    g_race = r;
    g_race_has_file = run.has_file;
    g_race_kept = run.has_file or seed_saves.raceKept(run.dir);
    g_race_choice = 0;
    return "";
}

// ------------------------------------------------------ locked races

/// A locked race file opened, waiting on its password; what's been typed
/// of that, its characters without the dashes; and which button's picked.
var g_locked: ?race_mod.Locked = null;
var g_pw: [race_mod.kPasswordChars]u8 = undefined;
var g_pw_len: usize = 0;
var g_lock_choice: usize = 0;
const kLockChoices = [_][]const u8{ "Unlock", "Cancel" };

/// Whether a password's being typed, so the keyboard's text comes here.
pub fn typing() bool {
    return g_locked != null;
}

/// Text typed or pasted: its password characters, in capitals, the dashes
/// and anything else left out.
pub fn typeText(text: []const u8) void {
    if (g_locked == null) return;
    for (text) |ch| {
        const d = race_mod.passwordDigit(ch) orelse continue;
        if (g_pw_len == g_pw.len) return;
        g_pw[g_pw_len] = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"[d];
        g_pw_len += 1;
    }
}

pub fn backspace() void {
    if (g_locked != null and g_pw_len != 0) g_pw_len -= 1;
}

/// What's been typed, in fours with dashes; `pad` fills what's still to
/// come with it, for the retro menu.
fn typedPassword(buf: *[race_mod.kPasswordChars + 3]u8, pad: ?u8) []const u8 {
    var n: usize = 0;
    for (0..race_mod.kPasswordChars) |i| {
        if (i == g_pw_len and pad == null) break;
        if (i != 0 and i % 4 == 0) {
            buf[n] = '-';
            n += 1;
        }
        buf[n] = if (i < g_pw_len) g_pw[i] else pad.?;
        n += 1;
    }
    return buf[0..n];
}

/// A pad has no letters: up and down change the last character, right
/// adds one and left takes one away.
fn padTypePassword(in: Input) void {
    if (in.adjust > 0) typeText("0");
    if (in.adjust < 0) backspace();
    if (in.move != 0) {
        if (g_pw_len == 0) typeText("0");
        const alphabet = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
        const last = &g_pw[g_pw_len - 1];
        const i: i32 = @intCast(std.mem.indexOfScalar(u8, alphabet, last.*) orelse 0);
        last.* = alphabet[@intCast(@mod(i - in.move, 32))];
    }
}

fn unlock() Action {
    const locked = g_locked orelse return .none;
    if (g_pw_len != race_mod.kPasswordChars) return .{ .status = "A PASSWORD IS SIXTEEN LETTERS AND DIGITS" };
    const pw = race_mod.parsePassword(g_pw[0..g_pw_len]) orelse return .{ .status = "A PASSWORD IS SIXTEEN LETTERS AND DIGITS" };
    const r = locked.unlock(pw) catch |err| {
        if (err == error.WrongPassword) return .{ .status = "THAT ISN'T ITS PASSWORD" };
        g_locked = null;
        return .{ .status = race_mod.errorText(err) };
    };
    g_locked = null;
    const said = showRace(r);
    return .{ .status = if (said.len != 0) said else "UNLOCKED" };
}

fn lockedInput(in: Input) Action {
    if (in.back) {
        g_locked = null;
        return .none;
    }
    for (0..kLockChoices.len) |i| {
        if (!in.modern or !raceChoiceRect(i, kLockChoices.len).contains(in.x, in.y)) continue;
        if (in.hovered or in.clicked) g_lock_choice = i;
        if (in.clicked) {
            if (i == 0) return unlock();
            g_locked = null;
            return .none;
        }
    }
    if (in.confirm or in.start) {
        if (g_lock_choice == 1) {
            g_locked = null;
            return .none;
        }
        return unlock();
    }
    padTypePassword(in);
    return .none;
}

fn drawLocked(page: *const P.Page) void {
    const p = &page.paint;
    const locked = g_locked orelse return;
    p.fill(.{ .x = 0, .y = 0, .w = P.kW, .h = P.kH }, draw_mod.Color.hex(0x000000).alpha(150));
    var tb: [race_mod.kPasswordChars + 3]u8 = undefined;
    const L = P.Line;
    // Room for the code under the field.
    const lines = [_]L{
        .{ .text = "" },
        .{ .text = "" },
        .{ .text = "Type or paste the password the organizer posts at the start." },
        .{ .text = "Till then, compare the code with everyone racing." },
    };
    var rects: [2]Rect = undefined;
    for (&rects, 0..) |*r, i| r.* = raceChoiceRect(i, kLockChoices.len);
    const blink = @mod(c.SDL_GetTicks(), 1000) < 600;
    page.dialog(.{ .box = kRaceBox, .title = "Locked Race Seed", .lines = &lines, .choices = &kLockChoices, .choice_rects = &rects, .picked = g_lock_choice, .field = typedPassword(&tb, null), .caret = blink });
    const scale: f32 = 2;
    g_race_strip.draw(p.r, tracker_native.menuGfx(), locked.code(), P.kW / 2 - picture.CodeStrip.width(scale) / 2, kRaceBox.y + 100, scale);
}

fn drawLockedRetro(r: *c.SDL_Renderer) void {
    const locked = g_locked orelse return;
    const box = Rect{ .x = 60, .y = 110, .w = 640 - 120, .h = 220 };
    kit.fillRound(r, box.x - 2, box.y - 2, box.w + 4, box.h + 4, 8, kit.kColorLine);
    kit.fillRound(r, box.x, box.y, box.w, box.h, 8, kit.kColorRandoBg);
    kit.drawTextCentered(r, 320, box.y + 14, kit.kColorSelect, "LOCKED RACE SEED", kit.kScale);
    var code_buf: [96]u8 = undefined;
    var w = std.Io.Writer.fixed(&code_buf);
    hash_code.write(locked.code(), &w) catch {};
    var ub: [96]u8 = undefined;
    kit.drawTextCentered(r, 320, box.y + 48, kit.kColorValue, upper(&ub, w.buffered()), 1);
    var tb: [race_mod.kPasswordChars + 3]u8 = undefined;
    kit.drawTextCentered(r, 320, box.y + 80, kit.kColorSelect, typedPassword(&tb, '_'), kit.kScale);
    kit.drawTextCentered(r, 320, box.y + 120, kit.kColorText, "TYPE OR PASTE THE PASSWORD THE ORGANIZER", 1);
    kit.drawTextCentered(r, 320, box.y + 134, kit.kColorText, "POSTS AT THE START. TILL THEN, COMPARE THE CODE.", 1);
    var lb: [16]u8 = undefined;
    for (kLockChoices, 0..) |label, i| {
        const y = box.y + 164 + @as(f32, @floatFromInt(i)) * kit.kRowH;
        if (g_lock_choice == i) kit.drawRowHighlight(r, box.x + 80, y - 3, box.w - 160, kit.kRowH);
        kit.drawTextCentered(r, 320, y, if (g_lock_choice == i) kit.kColorSelect else kit.kColorText, upper(&lb, label), kit.kScale);
    }
}

/// The race question's buttons: Play (or Continue), then Save for Later
/// unless it's on Continue already, then Cancel.
fn raceChoices(buf: *[3][]const u8) [][]const u8 {
    buf[0] = raceVerb();
    if (g_race_kept) {
        buf[1] = "Cancel";
        return buf[0..2];
    }
    buf[1] = "Save for Later";
    buf[2] = "Cancel";
    return buf[0..3];
}

fn raceVerb() []const u8 {
    return if (g_race_has_file) "Continue" else "Play";
}

const kRaceBox = Rect{ .x = P.kW / 2 - 280, .y = 120, .w = 560, .h = 270 };

fn raceChoiceRect(i: usize, n: usize) Rect {
    const w: f32 = 160;
    const gap: f32 = 16;
    const total = w * @as(f32, @floatFromInt(n)) + gap * @as(f32, @floatFromInt(n - 1));
    return .{ .x = P.kW / 2 - total / 2 + (w + gap) * @as(f32, @floatFromInt(i)), .y = kRaceBox.y + kRaceBox.h - 56, .w = w, .h = 38 };
}

fn raceInput(in: Input) Action {
    if (in.back) {
        g_race = null;
        return .none;
    }
    var cb: [3][]const u8 = undefined;
    const n = raceChoices(&cb).len;
    const step = if (in.adjust != 0) in.adjust else in.move;
    if (step != 0) g_race_choice = @intCast(@mod(@as(i64, @intCast(g_race_choice)) + step, @as(i64, @intCast(n))));
    var pick = in.confirm or in.start;
    if (in.modern) for (0..n) |i| if (raceChoiceRect(i, n).contains(in.x, in.y)) {
        if (in.hovered or in.clicked) g_race_choice = i;
        if (in.clicked) pick = true;
    };
    if (!pick) return .none;
    const r = g_race.?;
    g_race = null;
    if (g_race_choice == n - 1) return .none; // Cancel
    var buf: [128]u8 = undefined;
    const run = seed_saves.raceRun(&buf, r.code, true) catch return .{ .status = "COULD NOT MAKE A FOLDER FOR ITS SAVES" };
    if (!run.has_file and !seed_saves.raceKept(run.dir)) seed_saves.keepRace(run.dir, r) catch return .{ .status = "COULD NOT SAVE THE RACE" };
    if (g_race_choice == 1) {
        // Save for Later: on Continue, not started.
        refresh();
        return .{ .status = "SAVED TO CONTINUE" };
    }
    g_dir_len = @min(run.dir.len, g_dir_buf.len);
    @memcpy(g_dir_buf[0..g_dir_len], run.dir[0..g_dir_len]);
    return .{ .play = .{ .dir = g_dir_buf[0..g_dir_len], .seed = r.seed, .settings = r.settings, .race = r.spoilers } };
}

/// What the race file says it is: its code, its settings (unless it's a
/// mystery) and its spoilers. Never its seed.
fn raceLines(r: race_mod.Race, buf: *[2][96]u8) [2][]const u8 {
    const settings = if (r.spoilers == .mystery) "Settings: hidden, a mystery" else std.fmt.bufPrint(&buf[0], "Settings: {s}", .{options.presetName(r.settings)}) catch "";
    const spoil = std.fmt.bufPrint(&buf[1], "Spoilers: {s}", .{race_mod.spoilersName(r.spoilers)}) catch "";
    return .{ settings, spoil };
}

fn drawRace(page: *const P.Page) void {
    const p = &page.paint;
    const r = g_race orelse return;
    p.fill(.{ .x = 0, .y = 0, .w = P.kW, .h = P.kH }, draw_mod.Color.hex(0x000000).alpha(150));
    var lb: [2][96]u8 = undefined;
    const info = raceLines(r, &lb);
    const L = P.Line;
    // Room for the code at the top.
    const lines = [_]L{
        .{ .text = "" },
        .{ .text = "" },
        .{ .text = info[0], .tone = .plain },
        .{ .text = info[1], .tone = .plain },
        .{ .text = if (g_race_has_file) "You've started this race: Continue picks it up." else if (g_race_kept) "It's on Continue already, kept for later." else "Compare the code with everyone racing before the start." },
    };
    var cb: [3][]const u8 = undefined;
    const choices = raceChoices(&cb);
    var rects: [3]Rect = undefined;
    for (0..choices.len) |i| rects[i] = raceChoiceRect(i, choices.len);
    page.dialog(.{ .box = kRaceBox, .title = "Race Seed", .lines = &lines, .choices = choices, .choice_rects = rects[0..choices.len], .picked = g_race_choice });
    const scale: f32 = 2;
    g_race_strip.draw(p.r, tracker_native.menuGfx(), r.code, P.kW / 2 - picture.CodeStrip.width(scale) / 2, kRaceBox.y + 58, scale);
}

/// The race question in the retro menu's dress.
pub fn drawRaceRetro(r: *c.SDL_Renderer) void {
    const rc = g_race orelse return;
    const box = Rect{ .x = 60, .y = 110, .w = 640 - 120, .h = 220 };
    kit.fillRound(r, box.x - 2, box.y - 2, box.w + 4, box.h + 4, 8, kit.kColorLine);
    kit.fillRound(r, box.x, box.y, box.w, box.h, 8, kit.kColorRandoBg);
    kit.drawTextCentered(r, 320, box.y + 14, kit.kColorSelect, "RACE SEED", kit.kScale);
    var code_buf: [96]u8 = undefined;
    var w = std.Io.Writer.fixed(&code_buf);
    hash_code.write(rc.code, &w) catch {};
    var ub: [96]u8 = undefined;
    kit.drawTextCentered(r, 320, box.y + 48, kit.kColorValue, upper(&ub, w.buffered()), 1);
    var lb: [2][96]u8 = undefined;
    const info = raceLines(rc, &lb);
    var ub2: [96]u8 = undefined;
    kit.drawTextCentered(r, 320, box.y + 72, kit.kColorText, upper(&ub2, info[0]), 1);
    kit.drawTextCentered(r, 320, box.y + 86, kit.kColorText, upper(&ub2, info[1]), 1);
    var cb: [3][]const u8 = undefined;
    const choices = raceChoices(&cb);
    var ub3: [32]u8 = undefined;
    for (choices, 0..) |label_mixed, i| {
        const label = upper(&ub3, label_mixed);
        const y = box.y + 120 + @as(f32, @floatFromInt(i)) * kit.kRowH;
        if (g_race_choice == i) kit.drawRowHighlight(r, box.x + 80, y - 3, box.w - 160, kit.kRowH);
        kit.drawTextCentered(r, 320, y, if (g_race_choice == i) kit.kColorSelect else kit.kColorText, label, kit.kScale);
    }
}

// ------------------------------------------------------------- list

// The modern list: the seeds down the left, the picked one's details on
// the right.
const kLeft = Rect{ .x = 40, .y = P.kBodyTop, .w = 400, .h = P.kBodyBottom - P.kBodyTop };
const kRight = Rect{ .x = 456, .y = P.kBodyTop, .w = 464, .h = P.kBodyBottom - P.kBodyTop };
const kRowH: f32 = 54;
const kRowsTop: f32 = kLeft.y + 12;
/// Tracker Settings, across the foot of the list.
const kTrackerBox = Rect{ .x = kLeft.x + 10, .y = kLeft.y + kLeft.h - 12 - 36, .w = kLeft.w - 20, .h = 36 };
const kVisible: usize = @intFromFloat((kTrackerBox.y - 8 - kRowsTop) / kRowH);
const kPlayBox = Rect{ .x = kRight.x + kRight.w - 24 - 150, .y = kRight.y + 16, .w = 150, .h = 40 };

// The retro list: the seeds at the top, the picked one's details under.
const kRetroRowsY: f32 = 72;
const kRetroRowH: f32 = 22;
const kRetroVisible: usize = 6;
/// Retro's Tracker Settings, under the picked seed's details.
const kRetroTrackerY: f32 = 392;

fn rowRect(modern: bool, slot: usize) Rect {
    const fs: f32 = @floatFromInt(slot);
    if (modern) return .{ .x = kLeft.x + 10, .y = kRowsTop + kRowH * fs, .w = kLeft.w - 20, .h = kRowH - 4 };
    return .{ .x = 32, .y = kRetroRowsY + kRetroRowH * fs, .w = 640 - 64, .h = kRetroRowH };
}

fn visible(modern: bool) usize {
    return if (modern) kVisible else kRetroVisible;
}

fn rowUnder(modern: bool, x: f32, y: f32) ?usize {
    for (0..visible(modern)) |slot| {
        const i = g_top + slot;
        if (i >= g_count) break;
        if (rowRect(modern, slot).contains(x, y)) return i;
    }
    return null;
}

/// Whether Tracker Settings, under the seeds, is the row picked.
fn onTracker() bool {
    return g_row >= g_count;
}

fn trackerRect(modern: bool) Rect {
    if (modern) return kTrackerBox;
    return .{ .x = 32, .y = kRetroTrackerY - 3, .w = 640 - 64, .h = kit.kRowH };
}

fn keepInView(modern: bool) void {
    const n = visible(modern);
    if (onTracker()) return;
    if (g_row < g_top) g_top = g_row;
    if (g_row >= g_top + n) g_top = g_row + 1 - n;
    g_top = @min(g_top, g_count -| n);
}

fn playPicked() Action {
    if (onTracker()) return .none;
    const e = &g_entries[g_row];
    const st = e.settings orelse return .{ .status = "THIS SEED'S FROM ANOTHER VERSION" };
    var buf: [128]u8 = undefined;
    const dir = seed_saves.pathOf(&buf, e.folder());
    // The menu copies it before this buffer goes.
    g_dir_len = @min(dir.len, g_dir_buf.len);
    @memcpy(g_dir_buf[0..g_dir_len], dir[0..g_dir_len]);
    return .{ .play = .{ .dir = g_dir_buf[0..g_dir_len], .seed = e.seed, .settings = st, .race = e.race } };
}
var g_dir_buf: [128]u8 = undefined;
var g_dir_len: usize = 0;

pub fn listInput(in: Input) Action {
    const on_tracker_box = trackerRect(in.modern).contains(in.x, in.y);
    const under = if (on_tracker_box) g_count else rowUnder(in.modern, in.x, in.y);
    if (in.hovered and under != g_hover) {
        g_hover = under;
        if (under) |i| {
            if (g_row != i) g_confirm = null;
            g_row = i;
        }
    }
    if (in.back) {
        if (g_confirm != null) {
            g_confirm = null;
            return .{ .status = "NOT DELETED" };
        }
        return .leave;
    }
    if (in.clicked and in.modern and !onTracker() and g_count != 0) {
        for (std.enums.values(Tab), 0..) |tab, i| if (tabRect(i).contains(in.x, in.y)) {
            g_tab = tab;
            return .none;
        };
    }
    if (in.adjust != 0 and !onTracker()) g_tab = if (g_tab == .file) .settings else .file;
    if (in.clicked) {
        if (on_tracker_box) {
            g_row = g_count;
            g_confirm = null;
            return .tracker_settings;
        }
        if (in.modern and kPlayBox.contains(in.x, in.y)) return playPicked();
        if (under) |i| {
            // A click picks a seed, and a click on the picked one plays it.
            if (g_row == i) return playPicked();
            g_row = i;
            g_confirm = null;
            return .none;
        }
    }
    var move = in.move;
    if (in.wheel != 0 and move == 0) move = -std.math.sign(in.wheel);
    if (move != 0) {
        const at = @as(i64, @intCast(g_row)) + move;
        g_row = @intCast(std.math.clamp(at, 0, @as(i64, @intCast(g_count))));
        g_confirm = null;
        g_hover = null;
    }
    keepInView(in.modern);
    if (onTracker()) {
        if (in.confirm) return .tracker_settings;
        return .none;
    }
    if (in.confirm or in.start) return playPicked();
    if (in.info) {
        const e = &g_entries[g_row];
        if (!e.spoilerShared()) return .{ .status = "THIS RACE KEEPS ITS SPOILER LOG HIDDEN" };
        const st = e.settings orelse return .{ .status = "THIS SEED'S FROM ANOTHER VERSION" };
        if (e.race) |r| {
            const code = entryCode(e) orelse return .{ .status = "THIS SEED WON'T GENERATE" };
            var nb: [128]u8 = undefined;
            _ = race_mod.writeSpoiler(&nb, .{ .seed = e.seed, .settings = st, .spoilers = r, .code = code }) catch return .{ .status = "COULD NOT WRITE THE SPOILER LOG" };
            return .{ .status = "SPOILER LOG SAVED BESIDE ZELDA3.INI" };
        }
        return .{ .status = menu_rando.writeSpoiler(e.seed, st) };
    }
    if (in.delete) {
        if (g_confirm != g_row) {
            g_confirm = g_row;
            return .{ .status = "PRESS X AGAIN TO DELETE THIS SEED'S SAVES" };
        }
        seed_saves.remove(g_entries[g_row].folder()) catch return .{ .status = "COULD NOT DELETE IT" };
        refresh();
        keepInView(in.modern);
        return .{ .status = "DELETED" };
    }
    return .none;
}

fn ui_rect(r: Rect) draw_mod.Rect {
    return .{ .x = r.x, .y = r.y, .w = r.w, .h = r.h };
}

/// The line under a seed in the list: who, how far, when.
fn summary(buf: []u8, e: *const Entry) []const u8 {
    var nb: [6]u8 = undefined;
    var ab: [32]u8 = undefined;
    const name = e.name(&nb);
    const when = seed_saves.ago(&ab, e.played, g_now);
    if (!e.started) return std.fmt.bufPrint(buf, "Not started  \u{00b7}  kept {s}", .{when}) catch "";
    return std.fmt.bufPrint(buf, "{s}  \u{00b7}  {d} hearts  \u{00b7}  {s}", .{ if (name.len == 0) "?" else name, e.hearts(), when }) catch "";
}

pub fn drawList(page: *const P.Page, t: f32) void {
    const p = &page.paint;
    page.panel(kLeft);
    page.panel(kRight);
    var buf: [96]u8 = undefined;
    var fit_buf: [96]u8 = undefined;
    drawTrackerButton(page);
    if (onTracker()) drawTrackerAbout(page);
    if (g_count == 0) {
        p.textCentered(.body, kLeft.x + kLeft.w / 2, kLeft.y + 40, P.kDim, "No seeds in progress");
        return;
    }
    for (0..kVisible) |slot| {
        const i = g_top + slot;
        if (i >= g_count) break;
        const e = &g_entries[i];
        const box = rowRect(true, slot);
        const picked = g_row == i;
        page.band(box, picked, t);
        if (!picked and g_hover == i) p.fillRound(ui_rect(box), 6, P.kCream.alpha(10));
        const head = e.title(&buf);
        p.text(.strong, box.x + 24, box.y + 6, if (picked) P.kGoldHi else P.kCream, head);
        const preset = e.presetName();
        const pw = p.textWidth(.small, preset);
        p.text(.small, box.x + box.w - 14 - pw, box.y + 9, if (e.beaten()) P.kOk else P.kTeal, preset);
        var sb: [96]u8 = undefined;
        p.text(.small, box.x + 24, box.y + 28, if (picked) P.kCream else P.kMuted, p.fit(.small, summary(&sb, e), box.w - 40, &fit_buf));
    }
    if (g_count > kVisible) {
        const nf: f32 = @floatFromInt(g_count);
        page.scrollbar(kLeft.x + kLeft.w - 8, kLeft.y + 12, kLeft.h - 24, @as(f32, @floatFromInt(g_top)) / nf, @as(f32, @floatFromInt(kVisible)) / nf);
    }
    if (!onTracker()) drawDetails(page, t, &g_entries[g_row]);
}

/// Tracker Settings across the foot of the list, with an arrow at its end,
/// as New Seed's has.
fn drawTrackerButton(page: *const P.Page) void {
    const p = &page.paint;
    const box = kTrackerBox;
    const lit = onTracker();
    const hover = g_hover != null and g_hover.? >= g_count;
    p.box(ui_rect(box), 8, if (lit) 1.5 else 1, if (lit) P.kGold else if (hover) P.kTeal.alpha(160) else P.kChipLine, if (lit) P.kTeal.alpha(40) else P.kChip);
    const label = "Tracker Settings";
    const ty = box.y + (box.h - p.lineHeight(.strong)) / 2;
    p.text(.strong, box.x + (box.w - p.textWidth(.strong, label)) / 2, ty, if (lit) P.kGoldHi else P.kMuted, label);
    const arrow = "\xe2\x86\x92";
    p.text(.strong, box.x + box.w - 16 - p.textWidth(.strong, arrow), ty, if (lit) P.kGoldHi else P.kDim, arrow);
}

const kTrackerAbout = "Where the item tracker goes while you play, and what it shows: items, dungeons, maps, keys, prizes and logic colors. Kept in zelda3.ini, for every seed.";

/// What Tracker Settings does, where a seed's details would be.
fn drawTrackerAbout(page: *const P.Page) void {
    const p = &page.paint;
    const x = kRight.x + 24;
    p.text(.subtitle, x, kRight.y + 12, P.kGoldHi, "Tracker Settings");
    _ = page.wrap(.body, x, kRight.y + 52, kRight.w - 48, 26, P.kMuted, kTrackerAbout, 6);
}

/// The picked seed: its name and seed, how far along it is, and every
/// setting it's made with.
fn drawDetails(page: *const P.Page, t: f32, e: *const Entry) void {
    const p = &page.paint;
    var buf: [96]u8 = undefined;
    var fit_buf: [96]u8 = undefined;
    const x = kRight.x + 24;
    const w = kRight.w - 48;
    var nb: [6]u8 = undefined;
    const name = e.name(&nb);
    const shown_name = if (!e.started) "Race Seed" else if (name.len == 0) "Link" else name;
    p.text(.subtitle, x, kRight.y + 12, P.kGoldHi, shown_name);
    // Its code, at the name's end of the row, as alttpr.com's file select
    // has one: the same five pictures mean the same game. Its label goes
    // when a long name leaves no room for it.
    if (entryCode(e)) |code| {
        const cw = picture.CodeStrip.width(kCodeScale);
        const cx = kPlayBox.x - 28 - cw;
        const lx = cx - 8 - p.textWidth(.small, "Code");
        if (x + p.textWidth(.subtitle, shown_name) + 12 <= lx) p.text(.small, lx, kRight.y + 16, P.kDim, "Code");
        g_code_strip.draw(p.r, tracker_native.menuGfx(), code, cx, kRight.y + 10, kCodeScale);
    }
    var ab: [32]u8 = undefined;
    const when = seed_saves.ago(&ab, e.played, g_now);
    var tb: [32]u8 = undefined;
    const sub = if (e.race != null)
        (if (e.race.? == .mystery)
            std.fmt.bufPrint(&buf, "Race  \u{00b7}  Mystery  \u{00b7}  {s}", .{when})
        else
            std.fmt.bufPrint(&buf, "Race  \u{00b7}  {s}  \u{00b7}  Spoilers {s}  \u{00b7}  {s}", .{ e.presetName(), race_mod.spoilersName(e.race.?), when })) catch ""
    else
        std.fmt.bufPrint(&buf, "{s}  \u{00b7}  {s}  \u{00b7}  {s}", .{ e.title(&tb), e.presetName(), when }) catch "";
    p.text(.small, x, kRight.y + 42, P.kMuted, p.fit(.small, sub, kPlayBox.x - x - 12, &fit_buf));
    page.playButton(kPlayBox, "Play", true, t);

    // The tabs, and beside them how far along it is.
    for (std.enums.values(Tab), 0..) |tab, i| {
        const r = tabRect(i);
        const on = g_tab == tab;
        p.box(ui_rect(r), r.h / 2, 1, if (on) P.kGold else P.kChipLine, if (on) draw_mod.Color.hex(0x1d2a2f) else P.kChip);
        p.textCentered(.small, r.x + r.w / 2, r.y + (r.h - p.lineHeight(.small)) / 2, if (on) P.kGoldHi else P.kMuted, if (tab == .file) "File" else "Settings");
    }
    var prog_buf: [96]u8 = undefined;
    var w_ = std.Io.Writer.fixed(&prog_buf);
    if (!e.started) {
        w_.print("Not started", .{}) catch {};
    } else w_.print("{d} / {d} items", .{ tracker_native.itemsFound(&e.block), tracker_native.kItemLocations }) catch {};
    if (e.started) if (e.settings) |st| if (st.goal == .triforce_hunt or st.goal == .ganonhunt) {
        w_.print("  \u{00b7}  {d} / {d} pieces", .{ e.pieces(), st.triforcePieces().required }) catch {};
    };
    if (e.beaten()) w_.print("  \u{00b7}  Beaten", .{}) catch {};
    const prog = w_.buffered();
    const tabs_end = tabRect(1).x + tabRect(1).w + 12;
    p.text(.small, x + w - p.textWidth(.small, prog), kTabY + (kTabH - p.lineHeight(.small)) / 2, if (e.beaten()) P.kOk else P.kMuted, p.fit(.small, prog, x + w - tabs_end, &fit_buf));

    switch (g_tab) {
        .file => if (e.started)
            drawCard(page, e, kRight.x + (kRight.w - kCardShownW) / 2, kTabY + kTabH + 10)
        else
            drawUnstarted(page, e, x, kTabY + kTabH + 14, w),
        .settings => {
            const y = kTabY + kTabH + 14;
            if (!e.settingsShown()) {
                _ = page.wrap(.body, x, y, w, 24, P.kMuted, "A mystery race: its settings stay hidden. You find out what you're playing as you go.", 3);
                return;
            }
            const s = e.settings orelse {
                p.text(.small, x, y, P.kWarn, "Made by another version: its settings can't be read here.");
                return;
            };
            var sv: [std.enums.values(Setting).len]Stat = undefined;
            for (std.enums.values(Setting), 0..) |set, i| sv[i] = .{ .label = options.shortTitle(set), .value = options.shortValueName(s, set) };
            _ = drawPairs(page, x, y, w, &sv, 20);
        },
    }

    // Where it's kept, at the panel's foot.
    var pb: [128]u8 = undefined;
    const where = std.fmt.bufPrint(&buf, "Saved in {s}", .{seed_saves.pathOf(&pb, e.folder())}) catch "";
    p.text(.small, x, kRight.y + kRight.h - 30, P.kDim, p.fit(.small, where, w, &fit_buf));
}

/// A race kept for later, in place of its file: what it is, and that Play
/// starts it.
fn drawUnstarted(page: *const P.Page, e: *const Entry, x: f32, y: f32, w: f32) void {
    const p = &page.paint;
    if (e.settings == null) {
        _ = page.wrap(.body, x, y, w, 24, P.kWarn, "Made by another version of DX: it can't be played here.", 3);
        return;
    }
    const r = e.race orelse return;
    var buf: [96]u8 = undefined;
    const settings = if (r == .mystery) "Settings: hidden, a mystery" else std.fmt.bufPrint(&buf, "Settings: {s}", .{options.presetName(e.settings.?)}) catch "";
    p.text(.body, x, y, P.kCream, settings);
    var sb: [64]u8 = undefined;
    p.text(.body, x, y + 26, P.kCream, std.fmt.bufPrint(&sb, "Spoilers: {s}", .{race_mod.spoilersName(r)}) catch "");
    _ = page.wrap(.body, x, y + 64, w, 24, P.kMuted, race_mod.spoilersAbout(r), 3);
    _ = page.wrap(.body, x, y + 150, w, 24, P.kMuted, "Kept for later. Play names a file and starts the race; compare the code with the other racers first.", 3);
}

const kTabY: f32 = kRight.y + 70;
const kTabH: f32 = 26;

fn tabRect(i: usize) Rect {
    return .{ .x = kRight.x + 24 + 96 * @as(f32, @floatFromInt(i)), .y = kTabY, .w = 88, .h = kTabH };
}

/// The card, shown at twice the tracker's units, drawn again only when the
/// seed picked (or the renderer) changes.
const kCardShownW: f32 = @floatFromInt(tracker.kCardW * 2);
var g_card: picture.Picture(tracker.kCardW, tracker.kCardH) = .{};

fn drawCard(page: *const P.Page, e: *const Entry, x: f32, y: f32) void {
    const r = page.paint.r;
    if (g_card.canvas(r, g_row)) |cv| {
        tracker.drawFileCard(cv, tracker_native.menuGfx(), .{ .save = &e.block }, picture.kKey);
        g_card.upload(r);
    }
    g_card.show(r, x, y, 2);
}

/// The seed's code (rando/hash_code.zig), worked out once for the seed
/// picked, and the picture of it.
var g_code: hash_code.Memo = .{};
var g_code_strip: picture.CodeStrip = .{};
const kCodeScale: f32 = 1.5;

fn entryCode(e: *const Entry) ?hash_code.Code {
    const st = e.settings orelse return null;
    return g_code.get(e.seed, st);
}

/// Lets go of the card's and the code's textures, before their renderer
/// goes.
pub fn release() void {
    g_card.release();
    g_code_strip.release();
    g_race_strip.release();
}

fn fmtN(buf: []u8, comptime f: []const u8, args: anytype) []const u8 {
    return std.fmt.bufPrint(buf, f, args) catch "";
}

const Stat = struct { label: []const u8, value: []const u8 };

/// Labels and values in two columns, down then across. Where it ends.
fn drawPairs(page: *const P.Page, x: f32, y: f32, w: f32, list: []const Stat, line_h: f32) f32 {
    const p = &page.paint;
    var fit_buf: [64]u8 = undefined;
    const col_w = w / 2;
    const rows = (list.len + 1) / 2;
    for (list, 0..) |s, i| {
        const col: f32 = @floatFromInt(i / rows);
        const row: f32 = @floatFromInt(i % rows);
        const cx = x + col * col_w;
        const cy = y + row * line_h;
        p.text(.small, cx, cy, P.kDim, s.label);
        const vx = cx + @min(p.textWidth(.small, s.label) + 10, col_w * 0.55);
        p.text(.small, @max(vx, cx + col_w * 0.55), cy, P.kCream, p.fit(.small, s.value, col_w * 0.45 - 8, &fit_buf));
    }
    return y + @as(f32, @floatFromInt(rows)) * line_h;
}

pub fn listHints(out: *[5]P.Hint) []const P.Hint {
    const hidden = g_count != 0 and !onTracker() and !g_entries[g_row].spoilerShared();
    const list: []const P.Hint = if (onTracker())
        &.{ .{ .key = "A / Enter", .action = "Open" }, .{ .key = "B / Esc", .action = "Back" } }
    else if (hidden)
        &.{
            .{ .key = "A / Enter", .action = "Play" },
            .{ .key = "\xe2\x86\x90 \xe2\x86\x92", .action = if (g_tab == .file) "Settings" else "File" },
            .{ .key = "X / Del", .action = if (g_confirm != null) "Delete, really" else "Delete" },
            .{ .key = "B / Esc", .action = "Back" },
        }
    else
        &.{
            .{ .key = "A / Enter", .action = "Play" },
            .{ .key = "\xe2\x86\x90 \xe2\x86\x92", .action = if (g_tab == .file) "Settings" else "File" },
            .{ .key = "Y / I", .action = "Spoiler log" },
            .{ .key = "X / Del", .action = if (g_confirm != null) "Delete, really" else "Delete" },
            .{ .key = "B / Esc", .action = "Back" },
        };
    @memcpy(out[0..list.len], list);
    return out[0..list.len];
}

pub fn listRetroHints() [2][]const u8 {
    if (onTracker()) return .{ "OPEN A/ENTER", "BACK B/ESC" };
    if (g_count != 0 and !g_entries[g_row].spoilerShared()) return .{ "PLAY A/ENTER", "DELETE X/DEL   BACK B/ESC" };
    return .{ "PLAY A/ENTER   SPOILER LOG Y/I", "DELETE X/DEL   BACK B/ESC" };
}

pub fn drawListRetro(r: *c.SDL_Renderer) void {
    keepInView(false);
    var buf: [96]u8 = undefined;
    var ubuf: [96]u8 = undefined;
    // Tracker Settings, at the foot.
    const tb = trackerRect(false);
    if (onTracker()) kit.drawRowHighlight(r, tb.x, tb.y, tb.w, tb.h);
    kit.drawText(r, 48, kRetroTrackerY, if (onTracker()) kit.kColorSelect else kit.kColorText, "TRACKER SETTINGS");
    if (g_count == 0) {
        kit.drawTextCentered(r, 320, 140, kit.kColorTextDim, "NO SEEDS IN PROGRESS", kit.kScale);
        return;
    }
    for (0..kRetroVisible) |slot| {
        const i = g_top + slot;
        if (i >= g_count) break;
        const e = &g_entries[i];
        const box = rowRect(false, slot);
        const picked = g_row == i;
        if (picked) kit.drawRowHighlight(r, box.x, box.y, box.w, box.h);
        const y = box.y + 3;
        kit.drawText(r, 48, y, if (picked) kit.kColorSelect else kit.kColorText, if (e.race != null) "RACE SEED" else fmtN(&buf, "{d}", .{e.seed}));
        kit.drawText(r, 300, y, kit.kColorValue, upper(&ubuf, e.presetName()));
        var nb: [6]u8 = undefined;
        var nbu: [6]u8 = undefined;
        kit.drawText(r, 480, y, kit.kColorTextDim, upper(&nbu, e.name(&nb)));
    }
    // The picked one's details, in the small type.
    if (onTracker()) {
        var y0: f32 = kRetroRowsY + kRetroRowH * kRetroVisible + 10;
        kit.fillRect(r, 40, y0 - 5, 640 - 80, 1, kit.kColorLine);
        var it = std.mem.splitScalar(u8, "WHERE THE ITEM TRACKER GOES WHILE YOU PLAY, AND WHAT IT SHOWS.|KEPT IN ZELDA3.INI, FOR EVERY SEED.", '|');
        while (it.next()) |line| {
            kit.drawTextScaled(r, 40, y0, kit.kColorTextDim, line, 1);
            y0 += 12;
        }
        return;
    }
    const e = &g_entries[g_row];
    var y: f32 = kRetroRowsY + kRetroRowH * kRetroVisible + 10;
    kit.fillRect(r, 40, y - 5, 640 - 80, 1, kit.kColorLine);
    var ab: [32]u8 = undefined;
    const when = seed_saves.ago(&ab, e.played, g_now);
    if (!e.started) {
        kit.drawTextScaled(r, 40, y, kit.kColorSection, "NOT STARTED: KEPT FOR LATER. PLAY STARTS THE RACE.", 1);
        return;
    }
    const found = tracker_native.itemsFound(&e.block);
    const prog = fmtN(&buf, "{d} HEARTS  {d}/3 PENDANTS  {d}/7 CRYSTALS  {d}/{d} ITEMS  {s}", .{ e.hearts(), e.pendants(), e.crystals(), found, tracker_native.kItemLocations, if (e.beaten()) "BEATEN" else "" });
    kit.drawTextScaled(r, 40, y, kit.kColorSection, prog, 1);
    y += 12;
    kit.drawTextScaled(r, 40, y, kit.kColorTextDim, upper(&ubuf, fmtN(&buf, "Played {s}", .{when})), 1);
    y += 16;
    if (!e.settingsShown()) {
        kit.drawTextScaled(r, 40, y, kit.kColorTextDim, "A MYSTERY RACE: ITS SETTINGS STAY HIDDEN", 1);
        return;
    }
    const s = e.settings orelse {
        kit.drawTextScaled(r, 40, y, kit.kColorWarn, "MADE BY ANOTHER VERSION: ITS SETTINGS CAN'T BE READ", 1);
        return;
    };
    const all = std.enums.values(Setting);
    const rows = (all.len + 1) / 2;
    for (all, 0..) |set, i| {
        const cx: f32 = if (i < rows) 40 else 340;
        const cy = y + 11 * @as(f32, @floatFromInt(i % rows));
        var lb: [40]u8 = undefined;
        var vb: [40]u8 = undefined;
        kit.drawTextScaled(r, cx, cy, kit.kColorTextDim, upper(&lb, options.shortTitle(set)), 1);
        kit.drawTextScaled(r, cx + 150, cy, kit.kColorText, upper(&vb, options.shortValueName(s, set)), 1);
    }
}

fn upper(buf: []u8, s: []const u8) []const u8 {
    const n = @min(buf.len, s.len);
    for (s[0..n], 0..) |ch, i| buf[i] = std.ascii.toUpper(ch);
    return buf[0..n];
}

// ------------------------------------------------------------- for shots

/// For screenshots: the front page on `home` (0 New Seed, 1 Continue), or
/// the list on row `row`.
pub fn setForShot(home: ?usize, row: ?usize) void {
    if (home) |h| g_home = h;
    if (row) |r| g_row = @min(r, g_count);
    // RANDO_TAB=settings: the picked seed's settings rather than its file.
    if (std.c.getenv("RANDO_TAB")) |t| g_tab = std.meta.stringToEnum(Tab, std.mem.span(t)) orelse .file;
    keepInView(true);
}

test "left and right, or a click on a tab, switch the panel between the file and its settings" {
    const saved_count = g_count;
    defer {
        g_count = saved_count;
        g_tab = .file;
    }
    g_count = 1;
    g_row = 0;
    g_tab = .file;
    _ = listInput(.{ .adjust = 1 });
    try std.testing.expectEqual(Tab.settings, g_tab);
    _ = listInput(.{ .adjust = -1 });
    try std.testing.expectEqual(Tab.file, g_tab);
    const r = tabRect(1);
    try std.testing.expectEqual(Action.none, listInput(.{ .clicked = true, .x = r.x + 4, .y = r.y + 4 }));
    try std.testing.expectEqual(Tab.settings, g_tab);
    // Not on Tracker Settings, which has no tabs.
    g_row = 1;
    _ = listInput(.{ .adjust = 1 });
    try std.testing.expectEqual(Tab.settings, g_tab);
}

test "Continue's Tracker Settings sits under the seeds, by keys and by click" {
    const saved_count = g_count;
    defer g_count = saved_count;
    g_count = 2;
    g_row = 0;
    g_top = 0;
    g_confirm = null;
    // Down past the last seed is Tracker Settings, and no further.
    _ = listInput(.{ .move = 1 });
    _ = listInput(.{ .move = 1 });
    try std.testing.expect(onTracker());
    _ = listInput(.{ .move = 1 });
    try std.testing.expectEqual(@as(usize, 2), g_row);
    // Start plays a seed, not this; A opens it; X deletes nothing.
    try std.testing.expectEqual(Action.none, listInput(.{ .start = true }));
    try std.testing.expectEqual(Action.none, listInput(.{ .delete = true }));
    try std.testing.expectEqual(Action.tracker_settings, listInput(.{ .confirm = true }));
    // A click on it opens it from anywhere, in both styles.
    g_row = 0;
    for ([_]bool{ true, false }) |modern| {
        const b = trackerRect(modern);
        try std.testing.expectEqual(Action.tracker_settings, listInput(.{ .clicked = true, .x = b.x + 5, .y = b.y + 5, .modern = modern }));
    }
    // Clear of the seeds' rows in both.
    try std.testing.expect(rowRect(true, kVisible - 1).y + kRowH <= kTrackerBox.y);
    try std.testing.expect(rowRect(false, kRetroVisible - 1).y + kRetroRowH <= kRetroTrackerY);
}

test "a locked race file asks for its password, and opens with it" {
    const fio = @import("fileio.zig");
    const io = std.Io.Threaded.global_single_threaded.io();
    var cwd_buf: [1024]u8 = undefined;
    const home = try fio.workingDirectory(&cwd_buf);
    const root = ".zig-cache/locked-race-test";
    std.Io.Dir.cwd().deleteTree(io, root) catch {};
    try std.Io.Dir.cwd().createDirPath(io, root ++ "/saves/rando");
    try fio.setWorkingDirectory(root);
    defer {
        fio.setWorkingDirectory(home) catch {};
        std.Io.Dir.cwd().deleteTree(io, root) catch {};
        g_locked = null;
        g_race = null;
    }
    const r = race_mod.make(.{}, .off).?;
    const pw = race_mod.makePassword();
    try race_mod.writeAt("locked.dxrace", r, pw);
    try std.testing.expectEqualStrings("", openRaceFile("locked.dxrace"));
    try std.testing.expect(typing());
    try std.testing.expect(g_race == null);
    // Too short, then wrong: it stays asking.
    typeText("abc");
    try std.testing.expectEqualStrings("A PASSWORD IS SIXTEEN LETTERS AND DIGITS", homeInput(.{ .confirm = true }).status);
    g_pw_len = 0;
    var wrong = pw;
    wrong[0] ^= 0x80;
    var wb: [race_mod.kPasswordChars + 3]u8 = undefined;
    typeText(race_mod.formatPassword(wrong, &wb));
    try std.testing.expectEqualStrings("THAT ISN'T ITS PASSWORD", homeInput(.{ .confirm = true }).status);
    try std.testing.expect(typing());
    // The right one, pasted in lower case with its dashes.
    for (0..race_mod.kPasswordChars) |_| backspace();
    var pb: [race_mod.kPasswordChars + 3]u8 = undefined;
    var lower: [race_mod.kPasswordChars + 3]u8 = undefined;
    typeText(std.ascii.lowerString(&lower, race_mod.formatPassword(pw, &pb)));
    var shown: [race_mod.kPasswordChars + 3]u8 = undefined;
    try std.testing.expectEqualStrings(race_mod.formatPassword(pw, &pb), typedPassword(&shown, null));
    try std.testing.expectEqualStrings("UNLOCKED", homeInput(.{ .confirm = true }).status);
    try std.testing.expect(!typing());
    try std.testing.expectEqual(r.seed, g_race.?.seed);
    // Save for Later keeps it, and the locked file opens without asking
    // again after that.
    g_race_choice = 1;
    try std.testing.expectEqualStrings("SAVED TO CONTINUE", homeInput(.{ .confirm = true }).status);
    try std.testing.expectEqualStrings("", openRaceFile("locked.dxrace"));
    try std.testing.expect(!typing());
    try std.testing.expectEqual(r.seed, g_race.?.seed);
}
