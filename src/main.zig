//! Port of src/main.c: the SDL entry point, event loop, software renderer
//! backend, input dispatch and asset loading.
const std = @import("std");
const builtin = @import("builtin");
const c = @import("sdl.zig").c;
const config = @import("config.zig");
const util = @import("util.zig");
const audio = @import("audio.zig");
const rumble = @import("rumble.zig");
const menu = @import("menu.zig");
const preview_boot = @import("preview_boot.zig");
const rando_game = @import("rando/game.zig");
const rando_save = @import("rando/save.zig");
const rando_items = @import("rando/items.zig");
const rando_receipt = @import("rando/receipt.zig");
const msu_import = @import("msu_import.zig");
/// config.h's kMsuEnabled_MsuDeluxe.
const kMsuEnabledDeluxe: u8 = 2;
const updater = @import("updater.zig");
const tools_cli = @import("tools_cli.zig");
const settings_menu = @import("settings_menu.zig");
const title_dx = @import("title_dx.zig");
const achievements = @import("achievements.zig");
const crt = @import("crt.zig");
const crt_gpu = @import("crt_gpu.zig");
const lighting = @import("lighting.zig");
const light_gpu = @import("light_gpu.zig");
const tracker = @import("tracker.zig");
const tracker_native = @import("tracker_native.zig");
const frame_capture = @import("frame_capture.zig");
const rtl = @import("zelda_rtl_types.zig");
const vars = @import("variables.zig");
const emu = @import("zelda_cpu_infra.zig");
const snes_pkg = @import("snes");
const ppu_mod = snes_pkg.ppu;
const ppu_types = snes_pkg.ppu_types;

/// How frames reach the screen: SDL's renderer, the one implementation, and
/// the randomizer's frame through the same calls.
const RendererFuncs = extern struct {
    Initialize: ?*const fn (window: ?*c.SDL_Window) callconv(.c) bool,
    Destroy: ?*const fn () callconv(.c) void,
    BeginDraw: ?*const fn (width: c_int, height: c_int, pixels: *[*c]u8, pitch: *c_int) callconv(.c) void,
    EndDraw: ?*const fn () callconv(.c) void,
};
const MemBlk = util.MemBlk;
const Ppu = ppu_types.Ppu;
const g_zenv = &rtl.g_zenv;

const kPpuExtraLeftRight = ppu_types.kPpuExtraLeftRight;
const kPpuRenderFlags_NewRenderer = ppu_types.kPpuRenderFlags_NewRenderer;
const kPpuRenderFlags_4x4Mode7 = ppu_types.kPpuRenderFlags_4x4Mode7;
const kPpuRenderFlags_Height240 = ppu_types.kPpuRenderFlags_Height240;
const kPpuRenderFlags_NoSpriteLimits = ppu_types.kPpuRenderFlags_NoSpriteLimits;

// config.zig exports these without `pub`, so they are reached by symbol.
extern fn ParseConfigFile(filename: ?[*:0]const u8) void;
extern fn FindCmdForSdlKey(code: u32, mod: u16) c_int;
extern fn FindCmdForGamepadButton(button: c_int, modifiers: u32) c_int;

// Still in C: zelda_rtl.c
extern fn ZeldaInitialize() void;
extern fn ZeldaReset(preserve_sram: bool) void;
extern fn ZeldaDrawPpuFrame(pixel_buffer: [*]u8, pitch: usize, render_flags: u32) void;
extern fn ZeldaRunFrame(input_state: c_int) bool;
extern fn ZeldaSetLanguage(language: ?[*:0]const u8) void;
extern fn PatchCommand(cmd: u8) void;
extern fn SaveLoadSlot(cmd: c_int, which: c_int) void;
extern fn LoadDungeonRoomRebuildHUD() void;
extern fn ZeldaReadSram() void;
extern var g_wanted_zelda_features: u32;

// Still in C: load_gfx.c
extern var kGlovesColor: [2]u16;

extern fn malloc(size: usize) ?*anyopaque;
extern fn free(ptr: ?*anyopaque) void;
extern fn exit(code: c_int) noreturn;
extern fn printf(fmt: [*:0]const u8, ...) c_int;
extern fn sprintf(buf: [*]u8, fmt: [*:0]const u8, ...) c_int;
extern fn snprintf(buf: [*]u8, size: usize, fmt: [*:0]const u8, ...) c_int;
extern fn strcmp(a: [*:0]const u8, b: [*:0]const u8) c_int;
extern fn mkdir(path: [*:0]const u8, mode: c_uint) c_int;
/// The Windows CRT spells it _mkdir, and it takes no mode.
extern fn _mkdir(path: [*:0]const u8) c_int;
extern fn fopen(path: [*:0]const u8, mode: [*:0]const u8) ?*anyopaque;
extern fn fclose(f: *anyopaque) c_int;

/// Creates the save directory if it is not already there. The condition is
/// comptime, so only the call that exists on this platform is analyzed.
fn makeSaveDir() void {
    // A randomizer run keeps its saves in a folder of their own.
    const rando_dir: ?[*:0]const u8 = if (rando_save.session()) rando_save.kDir else null;
    for ([_]?[*:0]const u8{ "saves", rando_dir }) |dir| {
        const d = dir orelse continue;
        if (builtin.os.tag == .windows) {
            _ = _mkdir(d);
        } else {
            _ = mkdir(d, 0o755);
        }
    }
}

// config.h
const kKeys_Null = 0;
const kKeys_Controls = 1;
const kKeys_Controls_Last = kKeys_Controls + 11;
const kKeys_Load = kKeys_Controls_Last + 1;
const kKeys_Load_Last = kKeys_Load + 19;
const kKeys_Save = kKeys_Load_Last + 1;
const kKeys_Save_Last = kKeys_Save + 19;
const kKeys_Replay = kKeys_Save_Last + 1;
const kKeys_Replay_Last = kKeys_Replay + 19;
const kKeys_LoadRef = kKeys_Replay_Last + 1;
const kKeys_LoadRef_Last = kKeys_LoadRef + 19;
const kKeys_ReplayRef = kKeys_LoadRef_Last + 1;
const kKeys_ReplayRef_Last = kKeys_ReplayRef + 19;
const kKeys_CheatLife = kKeys_ReplayRef_Last + 1;
const kKeys_CheatKeys = kKeys_CheatLife + 1;
const kKeys_CheatEquipment = kKeys_CheatKeys + 1;
const kKeys_CheatWalkThroughWalls = kKeys_CheatEquipment + 1;
const kKeys_ClearKeyLog = kKeys_CheatWalkThroughWalls + 1;
const kKeys_StopReplay = kKeys_ClearKeyLog + 1;
const kKeys_Fullscreen = kKeys_StopReplay + 1;
const kKeys_Reset = kKeys_Fullscreen + 1;
const kKeys_Pause = kKeys_Reset + 1;
const kKeys_PauseDimmed = kKeys_Pause + 1;
const kKeys_Turbo = kKeys_PauseDimmed + 1;
const kKeys_ReplayTurbo = kKeys_Turbo + 1;
const kKeys_WindowBigger = kKeys_ReplayTurbo + 1;
const kKeys_WindowSmaller = kKeys_WindowBigger + 1;
const kKeys_DisplayPerf = kKeys_WindowSmaller + 1;
const kKeys_ToggleRenderer = kKeys_DisplayPerf + 1;
const kKeys_VolumeUp = kKeys_ToggleRenderer + 1;
const kKeys_VolumeDown = kKeys_VolumeUp + 1;
const kKeys_Total = kKeys_VolumeDown + 1;

const kGamepadBtn_Invalid: c_int = -1;
const kGamepadBtn_A: c_int = 0;
const kGamepadBtn_B: c_int = 1;
const kGamepadBtn_X: c_int = 2;
const kGamepadBtn_Y: c_int = 3;
const kGamepadBtn_Back: c_int = 4;
const kGamepadBtn_Guide: c_int = 5;
const kGamepadBtn_Start: c_int = 6;
const kGamepadBtn_L3: c_int = 7;
const kGamepadBtn_R3: c_int = 8;
const kGamepadBtn_L1: c_int = 9;
const kGamepadBtn_R1: c_int = 10;
const kGamepadBtn_DpadUp: c_int = 11;
const kGamepadBtn_DpadDown: c_int = 12;
const kGamepadBtn_DpadLeft: c_int = 13;
const kGamepadBtn_DpadRight: c_int = 14;
const kGamepadBtn_L2: c_int = 15;
const kGamepadBtn_R2: c_int = 16;
const kGamepadBtn_Count: usize = 17;

const kOutputMethod_SDL: u8 = 0;
const kOutputMethod_SDLSoftware: u8 = 1;

const kSaveLoad_Save: c_int = 0;
const kSaveLoad_Load: c_int = 1;
const kSaveLoad_Replay: c_int = 2;

const kFeatures0_DimFlashes: u32 = 65536;

/// assets.h
const kNumberOfAssets = 165;
pub export var g_asset_ptrs: [kNumberOfAssets]?[*]const u8 = @splat(null);
pub export var g_asset_sizes: [kNumberOfAssets]u32 = @splat(0);

fn assetPtr(i: usize) [*]u8 {
    return @constCast(g_asset_ptrs[i].?);
}

/// types.h only sets this when _DEBUG is defined, which this build never does.
const kDebugFlag = false;

const g_run_without_emu: bool = false;

const kDefaultFullscreen = 0;
const kMaxWindowScale = 10;
const kDefaultFreq = 44100;
const kDefaultChannels = 2;
const kDefaultSamples = 2048;

/// SDL3 dropped SDL_MIX_MAXVOLUME along with SDL_MixAudioFormat; the volume is
/// a stream gain now. The old scale is kept so the printed value reads as it did.
const kWindowTitle = "The Legend of Zelda: A Link to the Past DX";

var g_win_flags: c.SDL_WindowFlags = c.SDL_WINDOW_RESIZABLE;
var g_window: ?*c.SDL_Window = null;

/// Set by the QUIT option on the file select screen; the loop below ends when
/// the game asks to exit from inside a menu rather than through a window close.
pub export var g_quit_requested: bool = false;

var g_paused: bool = false;
var g_turbo: bool = false;
var g_replay_turbo: bool = true;
var g_cursor: bool = true;
/// In a window the pointer goes away once it's been still this long, and
/// comes back the moment it moves. Fullscreen hides it the whole time.
const kCursorIdleMs = 2000;
var g_cursor_moved_at: u64 = 0;
var g_cursor_idle = false;

/// The pointer moved or clicked: show it again if it was hidden for idling.
fn cursorMoved() void {
    g_cursor_moved_at = c.SDL_GetTicks();
    if (g_cursor_idle) {
        g_cursor_idle = false;
        if (g_cursor) _ = c.SDL_ShowCursor();
    }
}

fn hideIdleCursor() void {
    if (!g_cursor or g_cursor_idle) return;
    if (c.SDL_GetTicks() - g_cursor_moved_at < kCursorIdleMs) return;
    g_cursor_idle = true;
    _ = c.SDL_HideCursor();
}

/// Fullscreen came or went: the pointer shows in a window, starting its
/// idle time over, and stays hidden fullscreen.
fn setCursorWanted(want: bool) void {
    g_cursor = want;
    g_cursor_idle = false;
    g_cursor_moved_at = c.SDL_GetTicks();
    _ = if (want) c.SDL_ShowCursor() else c.SDL_HideCursor();
}
var g_current_window_scale: u8 = 0;
var g_gamepad_buttons: u8 = 0;
var g_input1_state: c_int = 0;
var g_display_perf: bool = false;
var g_curr_fps: c_int = 0;
var g_ppu_render_flags: u32 = 0;
var g_snes_width: c_int = 0;
var g_snes_height: c_int = 0;
var g_renderer_funcs: RendererFuncs = std.mem.zeroes(RendererFuncs);
var g_gamepad_modifiers: u32 = 0;
var g_gamepad_last_cmd: [kGamepadBtn_Count]u16 = @splat(0);

fn intMin(a: c_int, b: c_int) c_int {
    return if (a < b) a else b;
}

fn intMax(a: c_int, b: c_int) c_int {
    return if (a > b) a else b;
}

pub export fn Die(err: [*:0]const u8) callconv(.c) noreturn {
    std.debug.print("Error: {s}\n", .{err});
    exit(1);
}

pub export fn ChangeWindowScale(scale_step: c_int) callconv(.c) void {
    const masked = c.SDL_GetWindowFlags(g_window) &
        (c.SDL_WINDOW_FULLSCREEN | c.SDL_WINDOW_MINIMIZED | c.SDL_WINDOW_MAXIMIZED);
    if (masked != 0)
        return;
    // SDL3 hands out display ids instead of indices, and 0 means "unknown".
    var screen = c.SDL_GetDisplayForWindow(g_window);
    if (screen == 0) screen = c.SDL_GetPrimaryDisplay();
    var max_scale: c_int = kMaxWindowScale;
    var bounds: c.SDL_Rect = undefined;
    var bt: c_int = -1;
    var bl: c_int = 0;
    var bb: c_int = 0;
    var br: c_int = 0;
    // note this takes into effect Windows display scaling, i.e., resolution is divided by scale factor
    if (c.SDL_GetDisplayUsableBounds(screen, &bounds)) {
        // this call may take a while before it is reported by Windows (or not at all in my testing)
        if (!c.SDL_GetWindowBordersSize(g_window, &bt, &bl, &bb, &br)) {
            // guess based on Windows 10/11 defaults
            bl = 1;
            br = 1;
            bb = 1;
            bt = 31;
        }
        // Allow a scale level slightly above the max that fits on screen
        const mw = @divTrunc(bounds.w - bl - br + @divTrunc(g_snes_width, 4), g_snes_width);
        const mh = @divTrunc(bounds.h - bt - bb + @divTrunc(g_snes_height, 4), g_snes_height);
        max_scale = intMin(mw, mh);
    }
    const new_scale = intMax(intMin(@as(c_int, g_current_window_scale) + scale_step, max_scale), 1);
    g_current_window_scale = @intCast(new_scale);
    const w = new_scale * g_snes_width;
    const h = new_scale * g_snes_height;

    _ = c.SDL_SetWindowSize(g_window, w, h);
    if (bt >= 0) {
        // Center the window on top of the mouse. SDL3 reports the pointer in
        // floats.
        var mxf: f32 = 0;
        var myf: f32 = 0;
        _ = c.SDL_GetGlobalMouseState(&mxf, &myf);
        const mx: c_int = @intFromFloat(mxf);
        const my: c_int = @intFromFloat(myf);
        const wx = intMax(intMin(mx - @divTrunc(w, 2), bounds.x + bounds.w - bl - br - w), bounds.x + bl);
        const wy = intMax(intMin(my - @divTrunc(h, 2), bounds.y + bounds.h - bt - bb - h), bounds.y + bt);
        _ = c.SDL_SetWindowPosition(g_window, wx, wy);
    } else {
        _ = c.SDL_SetWindowPosition(g_window, c.SDL_WINDOWPOS_CENTERED, c.SDL_WINDOWPOS_CENTERED);
    }
}

const RESIZE_BORDER = 20;

fn HitTestCallback(win: ?*c.SDL_Window, pt: [*c]const c.SDL_Point, data: ?*anyopaque) callconv(.c) c.SDL_HitTestResult {
    _ = data;
    const flags = c.SDL_GetWindowFlags(win);
    if ((flags & c.SDL_WINDOW_FULLSCREEN) != 0)
        return c.SDL_HITTEST_NORMAL;

    if ((c.SDL_GetModState() & c.SDL_KMOD_CTRL) != 0)
        return c.SDL_HITTEST_DRAGGABLE;

    var w: c_int = 0;
    var h: c_int = 0;
    _ = c.SDL_GetWindowSize(win, &w, &h);

    if (pt[0].y < RESIZE_BORDER) {
        return if (pt[0].x < RESIZE_BORDER)
            c.SDL_HITTEST_RESIZE_TOPLEFT
        else if (pt[0].x >= w - RESIZE_BORDER)
            c.SDL_HITTEST_RESIZE_TOPRIGHT
        else
            c.SDL_HITTEST_RESIZE_TOP;
    } else if (pt[0].y >= h - RESIZE_BORDER) {
        return if (pt[0].x < RESIZE_BORDER)
            c.SDL_HITTEST_RESIZE_BOTTOMLEFT
        else if (pt[0].x >= w - RESIZE_BORDER)
            c.SDL_HITTEST_RESIZE_BOTTOMRIGHT
        else
            c.SDL_HITTEST_RESIZE_BOTTOM;
    } else {
        if (pt[0].x < RESIZE_BORDER) {
            return c.SDL_HITTEST_RESIZE_LEFT;
        } else if (pt[0].x >= w - RESIZE_BORDER) {
            return c.SDL_HITTEST_RESIZE_RIGHT;
        }
    }
    return c.SDL_HITTEST_NORMAL;
}

var perf_history: [64]f32 = @splat(0);
var perf_average: f32 = 0;
var perf_history_pos: usize = 0;

/// The --verify path: every frame of the script runs on the original ROM too,
/// and a mismatch prints what differs (and then retries that frame for ever,
/// as the comparison always has; run it under a timeout).
fn verifyAgainstRom(rom: [*:0]const u8, script: [*:0]const u8) c_int {
    if (!LoadRom(rom)) return 1;
    settings_menu.enabled = false;
    var frames: usize = 0;
    // "replay:N" replays chapter snapshot N's recorded playthrough instead.
    const s = std.mem.span(script);
    if (std.mem.startsWith(u8, s, "replay:")) {
        const n = std.fmt.parseInt(c_int, s[7..], 10) catch return 1;
        SaveLoadSlot(kSaveLoad_Replay, 256 + n);
        while (ZeldaRunFrame(0)) frames += 1;
        std.debug.print("--verify: replayed {d} frames of chapter {d}, all matching the original\n", .{ frames, n });
        return 0;
    }
    var it = std.mem.tokenizeScalar(u8, std.mem.span(script), ',');
    while (it.next()) |text| {
        const step = frame_capture.parseStep(text) catch |err| {
            std.debug.print("--verify: bad step '{s}': {s}\n", .{ text, @errorName(err) });
            return 1;
        };
        for (0..step.frames) |_| {
            _ = ZeldaRunFrame(step.buttons);
            frames += 1;
        }
    }
    std.debug.print("--verify: {d} frames matched the original\n", .{frames});
    return 0;
}

/// `--preview <options> <script> <out.bmp>`: --render from power-on with its
/// options as an argument rather than the environment, "ROOM=4|CRT=off|
/// SCALE=2|SET=Graphics.Particles=0;Graphics.HdWater=1", which is how the
/// start menu asks for its pictures of the settings (setting_previews.zig).
var g_preview_spec: ?[]const u8 = null;
var g_preview_dash = "-".*;
var g_preview_argv: [3][*:0]u8 = undefined;

/// One of --render's options: from --preview's argument when there is one,
/// or else the environment.
fn renderOpt(comptime name: []const u8, buf: []u8) ?[]const u8 {
    if (g_preview_spec) |spec| {
        var it = std.mem.splitScalar(u8, spec, '|');
        while (it.next()) |kv| {
            if (kv.len > name.len and std.mem.startsWith(u8, kv, name) and kv[name.len] == '=') {
                const v = kv[name.len + 1 ..];
                const n = @min(v.len, buf.len);
                @memcpy(buf[0..n], v[0..n]);
                return buf[0..n];
            }
        }
        return null;
    }
    return if (std.c.getenv(name ++ "")) |v| std.mem.span(v) else null;
}

/// SET="Graphics.Particles=0;Graphics.HdWater=1": settings over zelda3.ini's
/// for a picture, applied before the game's set up so even the screen's
/// shape follows them.
fn applyRenderSets() void {
    var buf: [512]u8 = undefined;
    const sets = renderOpt("SET", &buf) orelse return;
    var it = std.mem.tokenizeScalar(u8, sets, ';');
    while (it.next()) |kv| {
        const dot = std.mem.indexOfScalar(u8, kv, '.') orelse continue;
        const eq = std.mem.indexOfScalar(u8, kv, '=') orelse continue;
        if (eq < dot or !config.applySetting(kv[0..dot], kv[dot + 1 .. eq], kv[eq + 1 ..])) std.debug.print("--render: SET {s}?\n", .{kv});
    }
}

/// RECEIVE=item@frame for --render: hands Link item receipt `item` (0x.. for
/// hex, or a randomizer item's name, progressive_sword, which is worked out
/// from what Link has then) that many frames into the script, the way an NPC
/// does, or with item@frame:chest as though from a chest just above him.
/// Up to eight, separated by ';'. To see what a receipt shows and does.
const render_receive = struct {
    extern fn Link_ReceiveItem(item: u8, chest_position: c_int) void;
    const Gift = struct { item: ?u8, rando: ?rando_items.Item, at: u32, chest: bool };
    var gifts: [8]Gift = undefined;
    var count: usize = 0;
    var frame: u32 = 0;

    fn parse(spec: []const u8) void {
        var it = std.mem.tokenizeScalar(u8, spec, ';');
        while (it.next()) |one| {
            if (count == gifts.len) return;
            const at_sign = std.mem.indexOfScalar(u8, one, '@') orelse one.len;
            const rest = if (at_sign < one.len) one[at_sign + 1 ..] else "";
            const colon = std.mem.indexOfScalar(u8, rest, ':') orelse rest.len;
            const name = one[0..at_sign];
            gifts[count] = .{
                .item = std.fmt.parseInt(u8, name, 0) catch null,
                .rando = std.meta.stringToEnum(rando_items.Item, name),
                .at = std.fmt.parseInt(u32, rest[0..colon], 0) catch 0,
                .chest = colon < rest.len,
            };
            count += 1;
        }
    }

    fn tick() void {
        defer frame += 1;
        for (gifts[0..count]) |g| {
            if (g.at != frame) continue;
            const it = g.item orelse if (g.rando) |r| rando_receipt.byteFor(r) else continue;
            if (!g.chest) {
                vars.item_receipt_method.* = 0;
                Link_ReceiveItem(it, 0);
                continue;
            }
            // A chest's position is its tilemap word offset in the room.
            const y = vars.link_y_coord.* -% (vars.dung_loade_bgoffs_v_copy.* & 0xff00) -% 16;
            const x = vars.link_x_coord.* -% (vars.dung_loade_bgoffs_h_copy.* & 0xff00);
            vars.item_receipt_method.* = 1;
            Link_ReceiveItem(it, @as(c_int, (y << 4) & 0x1f80) | @as(c_int, (x >> 2) & 0x7e));
        }
    }
};

/// SAY=msg@frame for --render: opens message `msg` that many frames into
/// the script, to see a line as the game lays it out.
const render_say = struct {
    extern fn Main_ShowTextMessage() void;
    var msg: ?u16 = null;
    var at: u32 = 0;
    var frame: u32 = 0;
    var pokes: [16]struct { at: u32, addr: u17, value: u8 } = undefined;
    var poke_count: usize = 0;

    fn parsePokes(spec: []const u8) void {
        var it = std.mem.tokenizeScalar(u8, spec, ';');
        while (it.next()) |one| {
            if (poke_count == pokes.len) return;
            var parts = std.mem.splitScalar(u8, one, ':');
            const f = std.fmt.parseInt(u32, parts.next() orelse continue, 0) catch continue;
            const addr = std.fmt.parseInt(u17, parts.next() orelse continue, 0) catch continue;
            const value = std.fmt.parseInt(u8, parts.next() orelse continue, 0) catch continue;
            pokes[poke_count] = .{ .at = f, .addr = addr, .value = value };
            poke_count += 1;
        }
    }

    fn parse(spec: []const u8) void {
        const at_sign = std.mem.indexOfScalar(u8, spec, '@') orelse spec.len;
        msg = std.fmt.parseInt(u16, spec[0..at_sign], 0) catch null;
        at = if (at_sign < spec.len) std.fmt.parseInt(u32, spec[at_sign + 1 ..], 0) catch 0 else 0;
    }

    fn tick() void {
        defer frame += 1;
        for (pokes[0..poke_count]) |p| {
            if (p.at == frame) vars.g_ram[p.addr] = p.value;
        }
        const m = msg orelse return;
        if (frame != at) return;
        vars.dialogue_message_index.* = m;
        Main_ShowTextMessage();
    }
};

/// The --render path: load a chapter snapshot, play the script, and write the
/// frame it ends on. Runs before SDL is started, so no window ever opens.
fn renderToFile(ref_arg: [*:0]const u8, script: [*:0]const u8, out: [*:0]const u8) c_int {
    // "-" starts from power-on instead of a snapshot, and "s<n>" from one of
    // your own quick-save slots (F1 to F10) instead of a chapter.
    const ref_str = std.mem.span(ref_arg);
    if (ref_str.len >= 2 and ref_str[0] == 's') {
        const slot = std.fmt.parseInt(c_int, ref_str[1..], 10) catch {
            std.debug.print("--render: s<n> is a quick-save slot, 0 to 9\n", .{});
            return 1;
        };
        SaveLoadSlot(kSaveLoad_Load, slot);
    } else if (!std.mem.eql(u8, ref_str, "-")) {
        const ref = std.fmt.parseInt(c_int, std.mem.span(ref_arg), 10) catch {
            std.debug.print("--render: the snapshot is a number from 0 to 12, or -\n", .{});
            return 1;
        };
        SaveLoadSlot(kSaveLoad_Load, 256 + ref);
    }
    // ROOM=n (with "-") boots from power-on straight into dungeon entrance
    // n, the way the start menu's pictures of the settings are taken.
    var opt_buf: [512]u8 = undefined;
    if (renderOpt("ROOM", &opt_buf)) |e| preview_boot.entrance = std.fmt.parseInt(u8, e, 0) catch null;
    // DARK=1 makes it a Dark World file, for that world's dungeons, and
    // ROOMID=n puts it in room n of the entrance's dungeon instead.
    preview_boot.dark_world = renderOpt("DARK", &opt_buf) != null;
    if (renderOpt("ROOMID", &opt_buf)) |rid| preview_boot.room = std.fmt.parseInt(u16, rid, 0) catch null;
    // BOSS=1 has ROOMID's boss beaten already, so its prize falls.
    preview_boot.boss_beaten = renderOpt("BOSS", &opt_buf) != null;
    // RANDO=n plays the built-in randomizer's seed n, made with RSET's
    // settings ("mode:inverted,goal:pedestal", as rando/save.zig's
    // parseSettings reads them) or alttpr.com's defaults.
    if (renderOpt("RANDO", &opt_buf)) |s| {
        const seed = std.fmt.parseInt(u64, s, 10) catch 0;
        var set_buf: [256]u8 = undefined;
        const cfg = if (renderOpt("RSET", &set_buf)) |t| @import("rando/save.zig").parseSettings(t) orelse blk: {
            std.debug.print("--render: RSET has a setting it doesn't know: {s}\n", .{t});
            break :blk @import("rando/world.zig").Config{};
        } else @import("rando/world.zig").Config{};
        if (!rando_game.start(seed, cfg)) std.debug.print("--render: seed {d} would not fill\n", .{seed});
        // BOSSES=slot:boss,... (rando/world.zig's BossSlot and Boss names)
        // puts those bosses in those arenas, to look at a swap.
        if (renderOpt("BOSSES", &set_buf)) |t| {
            var it = std.mem.tokenizeScalar(u8, t, ',');
            while (it.next()) |pair| {
                const colon = std.mem.indexOfScalar(u8, pair, ':') orelse continue;
                const W = @import("rando/world.zig");
                const slot = std.meta.stringToEnum(W.BossSlot, pair[0..colon]) orelse continue;
                const boss = std.meta.stringToEnum(W.Boss, pair[colon + 1 ..]) orelse continue;
                rando_game.setBossForTest(slot, boss);
            }
        }
    }
    // OUTSIDE=n boots onto the overworld where room n's exit comes out.
    if (renderOpt("OUTSIDE", &opt_buf)) |o| preview_boot.outside = std.fmt.parseInt(u16, o, 0) catch null;
    // BIRD=k boots onto the overworld at the flute's spot k, 0 to 7, and
    // SPOT=lake at one of preview_boot's own.
    if (renderOpt("BIRD", &opt_buf)) |o| preview_boot.bird = std.fmt.parseInt(c_int, o, 0) catch null;
    if (renderOpt("SPOT", &opt_buf)) |o| preview_boot.spot = preview_boot.spotNamed(o);
    // NEWFILE=1 starts a brand-new file instead (Open mode with RANDO=n).
    preview_boot.new_file = renderOpt("NEWFILE", &opt_buf) != null;
    // SRAM=path reads that file's three save slots, as the game reads
    // saves/sram.dat, to look at the file select from power-on.
    if (renderOpt("SRAM", &opt_buf)) |p| {
        var path: [513:0]u8 = undefined;
        @memcpy(path[0..p.len], p);
        path[p.len] = 0;
        const f = std.c.fopen(&path, "rb") orelse {
            std.debug.print("--render: can't read SRAM file {s}\n", .{p});
            return 1;
        };
        _ = std.c.fread(g_zenv.sram.?, 1, 8192, f);
        _ = std.c.fclose(f);
    }
    // AUTOPICK=1 (with --rando) has the file select go straight into the
    // first file, or naming one, as the menu's Continue and New Seed do.
    if (renderOpt("AUTOPICK", &opt_buf) != null) rando_save.auto_pick = true;
    // ENTRANCE=n goes in through dungeon entrance n first (0x.. for hex), the
    // way continuing a save made in a dungeon does: a way to any room.
    if (std.c.getenv("ENTRANCE")) |e| {
        const n = std.fmt.parseInt(u8, std.mem.span(e), 0) catch {
            std.debug.print("--render: ENTRANCE is a number from 0 to 132\n", .{});
            return 1;
        };
        vars.which_entrance.* = n;
        vars.player_is_indoors.* = 1;
        LoadDungeonRoomRebuildHUD();
    }
    // POKE=addr:value,... writes bytes of the game's RAM first, to set up
    // whatever the script needs (0x202:6 has the fire rod in hand).
    if (std.c.getenv("POKE")) |pokes| {
        var pit = std.mem.tokenizeScalar(u8, std.mem.span(pokes), ',');
        while (pit.next()) |poke| {
            const colon = std.mem.indexOfScalar(u8, poke, ':') orelse {
                std.debug.print("--render: POKE wants addr:value, not '{s}'\n", .{poke});
                return 1;
            };
            const addr = std.fmt.parseInt(u17, poke[0..colon], 0) catch return 1;
            vars.g_ram[addr] = std.fmt.parseInt(u8, poke[colon + 1 ..], 0) catch return 1;
        }
    }
    if (renderOpt("RECEIVE", &opt_buf)) |r| render_receive.parse(r);
    // SAY=msg@frame opens message msg (0x.. for hex) that many frames in,
    // as a sign or a telepathic tile would.
    if (renderOpt("SAY", &opt_buf)) |m| render_say.parse(m);
    // LATEPOKE=frame:addr:value;... is POKE that many frames in, once the
    // game's under way (0x20:0x80 moves Link down to y 0x..80).
    if (renderOpt("LATEPOKE", &opt_buf)) |m| render_say.parsePokes(m);
    // TRACKER=overlay|window|off draws the built-in randomizer's tracker
    // with a RANDO=n picture, at twice the size;
    // TRACKER_OPTS="Size=compact;Maps=current" sets its options.
    var tracker_buf: [32]u8 = undefined;
    const tracker_mode: ?tracker.Mode = if (renderOpt("TRACKER", &tracker_buf)) |t| tracker.Mode.fromName(t) orelse .overlay else null;
    if (tracker_mode) |m| config.g_tracker = @tagName(m);
    // TRACKER_CLICK="x,y;x,y,right" clicks the tracker at points in its
    // own layout units, and TRACKER_HOVER="x,y" leaves the pointer there.
    if (renderOpt("TRACKER_CLICK", &opt_buf)) |t| tracker_native.g_preview.parseClicks(t);
    if (renderOpt("TRACKER_HOVER", &opt_buf)) |t| tracker_native.g_preview.parseHover(t);
    // TRACKER_FULL=1 brings the tracker up over the whole picture, as its
    // button does; letters move its cursor first (TRACKER_FULL=RRD).
    if (renderOpt("TRACKER_FULL", &opt_buf)) |t| tracker_native.g_preview.parseFull(t);
    if (renderOpt("TRACKER_OPTS", &opt_buf)) |t| {
        var kvs = std.mem.tokenizeScalar(u8, t, ';');
        while (kvs.next()) |kv| {
            const eq = std.mem.indexOfScalar(u8, kv, '=') orelse continue;
            var key: [64]u8 = undefined;
            const k = std.fmt.bufPrint(&key, "Tracker{s}", .{kv[0..eq]}) catch continue;
            if (!config.g_tracker_opts.set(k, kv[eq + 1 ..])) std.debug.print("TRACKER_OPTS: {s}?\n", .{kv});
        }
    }

    // Every frame's drawn, as in the window, though only the last is kept:
    // the lighting and particles carry things over from one drawn frame to
    // the next (which fires were seen burning, how far a room's dimmed).
    const scratch_w: usize = @intCast(g_snes_width);
    const scratch_h: usize = @intCast(g_snes_height);
    const scratch = std.heap.c_allocator.alloc(u32, scratch_w * scratch_h) catch return 1;
    defer std.heap.c_allocator.free(scratch);
    // VIDEO=<file> and AUDIO=<file.wav> keep every frame and its sound, for
    // cutting into video (frame_capture.Recorder), and MUSIC=0 leaves the
    // music out of the sound, keeping the sound effects.
    var video_buf: [1024]u8 = undefined;
    var audio_buf: [1024]u8 = undefined;
    var recorder = frame_capture.Recorder.open(renderOpt("VIDEO", &video_buf), renderOpt("AUDIO", &audio_buf)) catch |err| {
        std.debug.print("--render: could not open VIDEO or AUDIO: {s}\n", .{@errorName(err)});
        return 1;
    };
    defer recorder.close();
    var music_buf: [8]u8 = undefined;
    if (renderOpt("MUSIC", &music_buf)) |m| {
        if (std.mem.eql(u8, m, "0")) audio.hearOnlySoundEffects();
    }
    var sound: [frame_capture.Recorder.samples_per_frame * 2]i16 = undefined;
    // With CRT= too, every frame goes through the GPU as the window's do:
    // its lighting, HD water and lava, and the look, at SCALE.
    var crt_buf: [32]u8 = undefined;
    const crt_name = renderOpt("CRT", &crt_buf);
    var gpu_video: ?GpuShot = null;
    if (recorder.video != null) {
        if (crt_name) |name| gpu_video = GpuShot.init(scratch_w, scratch_h, name) orelse return 1;
    }
    var video_w = scratch_w;
    var video_h = scratch_h;
    var it = std.mem.tokenizeScalar(u8, std.mem.span(script), ',');
    while (it.next()) |text| {
        const step = frame_capture.parseStep(text) catch |err| {
            std.debug.print("--render: bad step '{s}': {s}\n", .{ text, @errorName(err) });
            return 1;
        };
        for (0..step.frames) |_| {
            render_receive.tick();
            render_say.tick();
            _ = ZeldaRunFrame(step.buttons);
            rumble.reset();
            tracker_native.afterFrame();
            lighting.g_gpu = gpu_video != null;
            ZeldaDrawPpuFrame(@ptrCast(scratch.ptr), scratch_w * 4, g_ppu_render_flags & ~kPpuRenderFlags_4x4Mode7);
            if (recorder.audio != null) {
                audio.ZeldaRenderAudio(&sound, frame_capture.Recorder.samples_per_frame, 2);
                recorder.sound(&sound);
            }
            if (recorder.video != null) {
                // What the window draws over the game, as it would.
                title_dx.drawOver(@ptrCast(scratch.ptr), scratch_w * 4, scratch_w, scratch_h, 1);
                @import("select_file.zig").drawOver(@ptrCast(scratch.ptr), scratch_w * 4, scratch_w, scratch_h, 1);
                @import("retry_room.zig").drawOver(@ptrCast(scratch.ptr), scratch_w * 4, scratch_w, scratch_h, 1);
                settings_menu.drawOver(@ptrCast(scratch.ptr), scratch_w * 4, scratch_w, scratch_h, 1);
                if (gpu_video) |*gs| {
                    lighting.g_gpu = false;
                    const light = lighting.takeGpuFrame(@ptrCast(scratch.ptr), scratch_w * 4);
                    const shot = gs.shoot(scratch, light, 1) orelse return 1;
                    defer c.SDL_DestroySurface(shot);
                    const px = c.SDL_ConvertSurface(shot, c.SDL_PIXELFORMAT_XRGB8888) orelse return 1;
                    defer c.SDL_DestroySurface(px);
                    video_w = @intCast(px.*.w);
                    video_h = @intCast(px.*.h);
                    recorder.frameRows(@ptrCast(px.*.pixels.?), video_w, video_h, @intCast(px.*.pitch));
                } else recorder.frame(scratch);
            }
            lighting.g_gpu = false;
        }
    }
    if (gpu_video) |*gs| gs.deinit();
    if (recorder.video != null) std.debug.print("--render: {d} frames of {d}x{d}\n", .{ recorder.frames, video_w, video_h });

    if (std.c.getenv("ENTRANCE") != null or renderOpt("ROOM", &opt_buf) != null) std.debug.print("room 0x{x:0>3}, lights out {d}, lantern {d}, lit torches {d}, layers 0x{x:0>2}/0x{x:0>2}, Link at 0x{x:0>4},0x{x:0>4}, scroll 0x{x:0>4},0x{x:0>4}, module 0x{x:0>2}/0x{x:0>2}\n", .{
        vars.dungeon_room_index.*,            vars.dung_want_lights_out.*,
        vars.hdr_dungeon_dark_with_lantern.*, vars.dung_num_lit_torches.*,
        vars.TM_copy.*,                       vars.TS_copy.*,
        vars.link_x_coord.*,                  vars.link_y_coord.*,
        vars.BG2HOFS_copy2.*,                 vars.BG2VOFS_copy2.*,
        vars.main_module_index.*,             vars.submodule_index.*,
    });

    const width: usize = @intCast(g_snes_width);
    const height: usize = @intCast(g_snes_height);
    const pixels = std.heap.c_allocator.alloc(u32, width * height) catch return 1;
    defer std.heap.c_allocator.free(pixels);
    // One pixel per SNES pixel, so no 4x Mode 7. With CRT=, the frame's lit
    // by the GPU, as the window does it.
    lighting.g_gpu = crt_name != null;
    ZeldaDrawPpuFrame(@ptrCast(pixels.ptr), width * 4, g_ppu_render_flags & ~kPpuRenderFlags_4x4Mode7);
    title_dx.drawOver(@ptrCast(pixels.ptr), width * 4, width, height, 1);
    @import("select_file.zig").drawOver(@ptrCast(pixels.ptr), width * 4, width, height, 1);
    @import("retry_room.zig").drawOver(@ptrCast(pixels.ptr), width * 4, width, height, 1);
    settings_menu.drawOver(@ptrCast(pixels.ptr), width * 4, width, height, 1);
    lighting.g_gpu = false;
    const light = lighting.takeGpuFrame(@ptrCast(pixels.ptr), width * 4);
    if (tracker_mode != null and crt_name == null and tracker_native.shown()) {
        const shot = tracker_native.compose(std.heap.c_allocator, pixels, width, height) catch return 1;
        defer std.heap.c_allocator.free(shot.px);
        frame_capture.writeBmp(out, shot.px, shot.w, shot.h) catch |err| {
            std.debug.print("--render: could not write {s}: {s}\n", .{ out, @errorName(err) });
            return 1;
        };
        return 0;
    }
    if (crt_name) |name| return crtShot(pixels, width, height, name, out, light);
    frame_capture.writeBmp(out, pixels, width, height) catch |err| {
        std.debug.print("--render: could not write {s}: {s}\n", .{ out, @errorName(err) });
        return 1;
    };
    return 0;
}

/// For `CRT=<look> zelda3 --render ...`: the frame through a CRT look as the
/// window would show it, drawn by the real shaders in a window nobody sees.
/// `SCALE=n` makes it n screen pixels to a SNES pixel (3 unless said), and
/// the look's own curve and bezel come with it, as when it's picked in the
/// menu. Needs SDL's GPU renderer, which is the only one with the shaders.
fn crtShot(pixels: []u32, width: usize, height: usize, name: []const u8, out: [*:0]const u8, light: ?*const lighting.GpuFrame) c_int {
    var gs = GpuShot.init(width, height, name) orelse return 1;
    defer gs.deinit();
    // The same frame a few times over, so the afterglow settles as it
    // would on a picture that's held still.
    const shot = gs.shoot(pixels, light, 8) orelse return 1;
    defer c.SDL_DestroySurface(shot);
    if (!c.SDL_SaveBMP(shot, out)) {
        std.debug.print("--render: could not write {s}: {s}\n", .{ out, c.SDL_GetError() });
        return 1;
    }
    return 0;
}

/// The GPU half of the window, in a window nobody sees: lighting, HD water
/// and lava, and the CRT look, for --render's pictures, one frame or (with
/// VIDEO=) every frame of a script.
const GpuShot = struct {
    width: usize,
    height: usize,
    out_w: c_int,
    out_h: c_int,
    preset: crt.Preset,
    curvature: u8,
    bezel: bool,
    r: *c.SDL_Renderer,
    frame: *c.SDL_Texture,
    target: *c.SDL_Texture,

    fn init(width: usize, height: usize, name: []const u8) ?GpuShot {
        const preset = crt.Preset.fromName(name) orelse {
            std.debug.print("--render: CRT={s}? off, scanlines, arcade, soft, tv, composite or lcd\n", .{name});
            return null;
        };
        var scale_buf: [16]u8 = undefined;
        const scale: usize = if (renderOpt("SCALE", &scale_buf)) |s| std.fmt.parseInt(usize, s, 10) catch 3 else 3;
        const out_w: c_int = @intCast(width * scale);
        const out_h: c_int = @intCast(height * scale);
        // No Dock icon on a Mac for a window nobody sees, which matters when the
        // start menu is making pictures this way one after another.
        _ = c.SDL_SetHint(c.SDL_HINT_MAC_BACKGROUND_APP, "1");
        if (!c.SDL_Init(c.SDL_INIT_VIDEO)) return null;
        g_window = c.SDL_CreateWindow("CRT", out_w, out_h, c.SDL_WINDOW_HIDDEN) orelse {
            c.SDL_Quit();
            return null;
        };
        config.g_config.hdr = false;
        const r = createGpuRenderer() orelse {
            std.debug.print("--render: CRT needs SDL's GPU renderer: {s}\n", .{c.SDL_GetError()});
            c.SDL_DestroyWindow(g_window);
            c.SDL_Quit();
            return null;
        };
        crt_gpu.init(r);
        light_gpu.init(r);
        var gs = GpuShot{
            .width = width,
            .height = height,
            .out_w = out_w,
            .out_h = out_h,
            .preset = preset,
            .curvature = 0,
            .bezel = false,
            .r = r,
            .frame = undefined,
            .target = undefined,
        };
        const fail = struct {
            fn f(g: *GpuShot, comptime msg: []const u8) ?GpuShot {
                if (msg.len != 0) std.debug.print(msg, .{});
                light_gpu.destroy();
                crt_gpu.destroy();
                c.SDL_DestroyRenderer(g.r);
                c.SDL_DestroyWindow(g_window);
                c.SDL_Quit();
                return null;
            }
        }.f;
        if (!crt_gpu.shaderReady()) return fail(&gs, "--render: the CRT shaders wouldn't load\n");
        gs.frame = c.SDL_CreateTexture(r, c.SDL_PIXELFORMAT_XRGB8888, c.SDL_TEXTUREACCESS_STATIC, @intCast(width), @intCast(height)) orelse return fail(&gs, "");
        _ = c.SDL_SetTextureBlendMode(gs.frame, c.SDL_BLENDMODE_NONE);
        gs.target = c.SDL_CreateTexture(r, c.SDL_PIXELFORMAT_ARGB8888, c.SDL_TEXTUREACCESS_TARGET, out_w, out_h) orelse {
            c.SDL_DestroyTexture(gs.frame);
            return fail(&gs, "");
        };
        var d = crt.defaultsFor(preset);
        // CRT_FLAT=1: the look without its curve or bezel, so pictures of
        // different looks line up pixel for pixel side by side.
        var flat_buf: [8]u8 = undefined;
        if (renderOpt("CRT_FLAT", &flat_buf) != null) {
            d.curvature = 0;
            d.bezel = false;
        }
        gs.curvature = d.curvature;
        gs.bezel = d.bezel;
        return gs;
    }

    fn deinit(gs: *GpuShot) void {
        c.SDL_DestroyTexture(gs.target);
        c.SDL_DestroyTexture(gs.frame);
        light_gpu.destroy();
        crt_gpu.destroy();
        c.SDL_DestroyRenderer(gs.r);
        c.SDL_DestroyWindow(g_window);
        c.SDL_Quit();
    }

    /// The frame lit and drawn through the look, `passes` times (more lets
    /// a still's afterglow settle), read back as a surface to be freed.
    fn shoot(gs: *GpuShot, pixels: []u32, light: ?*const lighting.GpuFrame, passes: usize) ?*c.SDL_Surface {
        const r = gs.r;
        const width = gs.width;
        const height = gs.height;
        if (light != null and !light_gpu.ready()) {
            std.debug.print("--render: the lighting shaders wouldn't load; lit on the CPU\n", .{});
            lighting.relightFrame(@ptrCast(pixels.ptr), width * 4, light.?);
        }
        _ = c.SDL_UpdateTexture(gs.frame, null, pixels.ptr, @intCast(width * 4));
        _ = c.SDL_SetRenderTarget(r, gs.target);
        var src = c.SDL_FRect{ .x = 0, .y = 0, .w = @floatFromInt(width), .h = @floatFromInt(height) };
        const area = c.SDL_FRect{ .x = 0, .y = 0, .w = @floatFromInt(gs.out_w), .h = @floatFromInt(gs.out_h) };
        const frame_scale = crt.scaleFor(gs.out_h, @intCast(height));
        var game = gs.frame;
        if (light) |l| {
            if (light_gpu.ready()) {
                const s: c_int = if (gs.preset == .off) frame_scale else 1;
                if (light_gpu.apply(r, gs.frame, @intCast(width), @intCast(height), l, s)) |lit| {
                    game = lit;
                    src = .{ .x = 0, .y = 0, .w = src.w * @as(f32, @floatFromInt(s)), .h = src.h * @as(f32, @floatFromInt(s)) };
                }
            }
        }
        _ = c.SDL_SetRenderTarget(r, gs.target);
        for (0..passes) |_| {
            const f = crt_gpu.draw(r, game, src, @intCast(width), @intCast(height), gs.preset, .{}, frame_scale, gs.bezel, false, null) orelse return null;
            _ = c.SDL_SetRenderDrawColor(r, 0, 0, 0, 255);
            _ = c.SDL_RenderClear(r);
            crt_gpu.present(r, f, area, area, @as(f32, @floatFromInt(gs.curvature)) / 100, gs.bezel);
        }
        return c.SDL_RenderReadPixels(r, null);
    }
};

fn crtPreset() crt.Preset {
    return std.enums.fromInt(crt.Preset, config.g_config.crt_filter) orelse .off;
}

/// Set while a frame of the port's own is being shown, which the CRT filter,
/// the curve and the bezel draw over.
var g_port_frame = false;

fn crtWanted() bool {
    return crtPreset() != .off or config.g_config.crt_curvature != 0 or config.g_config.crt_bezel or
        config.g_config.pixel_scaling == 1 or config.g_config.pixel_scaling == 3;
}

fn crtTuning() crt.Tuning {
    const pc = struct {
        fn f(v: u8) f32 {
            return @as(f32, @floatFromInt(v)) / 100;
        }
    }.f;
    return .{
        .scanlines = pc(config.g_config.crt_scanlines),
        .mask = pc(config.g_config.crt_mask),
        .glow = pc(config.g_config.crt_glow),
        .afterglow = pc(config.g_config.crt_afterglow),
    };
}

/// How many screen pixels to a SNES pixel the frame's drawn at before the
/// last bit of the way to the window: for the CRT looks, enough for their
/// lines and phosphors; for a plain picture, the nearest whole number to the
/// window's, so the last step's smoothing is a sliver at each pixel's edge.
fn frameScale() u8 {
    const h = pictureHeight();
    // xBR, like the CRT looks, wants room to draw its slopes in.
    if (crtPreset() != .off or config.g_config.pixel_scaling == 3) return crt.scaleFor(h, g_snes_height);
    const fit = @divTrunc(h + @divTrunc(g_snes_height, 2), @max(g_snes_height, 1));
    return @intCast(std.math.clamp(fit, 1, crt.kMaxScale));
}

/// The window's height in pixels that the picture really fills, letterboxed
/// to its shape unless it's stretched.
fn pictureHeight() c_int {
    var w: c_int = 0;
    var h: c_int = 0;
    if (g_renderer == null or !c.SDL_GetRenderOutputSize(g_renderer, &w, &h)) return g_snes_height;
    if (config.g_config.ignore_aspect_ratio) return h;
    return @min(h, @divTrunc(w * g_snes_height, @max(g_snes_width, 1)));
}

/// The renderer's units to a SNES pixel across and down: 1 with the
/// picture letterboxed to its shape, or the window's own pixels when it's
/// stretched to fill it.
fn renderUnits() [2]f32 {
    var lw: c_int = 0;
    var lh: c_int = 0;
    var mode: c.SDL_RendererLogicalPresentation = c.SDL_LOGICAL_PRESENTATION_DISABLED;
    _ = c.SDL_GetRenderLogicalPresentation(g_renderer, &lw, &lh, &mode);
    if (mode != c.SDL_LOGICAL_PRESENTATION_DISABLED) return .{ 1, 1 };
    _ = c.SDL_GetCurrentRenderOutputSize(g_renderer, &lw, &lh);
    return .{ @as(f32, @floatFromInt(lw)) / @as(f32, @floatFromInt(@max(g_snes_width, 1))), @as(f32, @floatFromInt(lh)) / @as(f32, @floatFromInt(@max(g_snes_height, 1))) };
}

fn DrawPpuFrameWithPerf() void {
    const ppu: *Ppu = @ptrCast(@alignCast(g_zenv.ppu.?));
    const render_scale = ppu_mod.PpuGetCurrentRenderScale(ppu, g_ppu_render_flags);
    var pixel_buffer: [*c]u8 = null;
    var pitch: c_int = 0;
    g_renderer_funcs.BeginDraw.?(g_snes_width * render_scale, g_snes_height * render_scale, &pixel_buffer, &pitch);
    if (pixel_buffer == null) return;
    drawFrame(pixel_buffer, pitch, render_scale);
    g_port_frame = true;
    defer g_port_frame = false;
    g_renderer_funcs.EndDraw.?();
}

/// The game's frame and everything drawn over it, into `pixel_buffer`.
fn drawFrame(pixel_buffer: [*c]u8, pitch: c_int, render_scale: c_int) void {
    // The frame's lit on the GPU as it's shown (SdlRenderer_EndDraw), if it
    // can be; the light's mask rides along in the pixels until then.
    lighting.g_gpu = g_renderer_funcs.EndDraw == kSdlRendererFuncs.EndDraw and light_gpu.ready() and render_scale == 1;
    if (g_display_perf or config.g_config.display_perf_title) {
        const before = c.SDL_GetPerformanceCounter();
        ZeldaDrawPpuFrame(pixel_buffer, @intCast(pitch), g_ppu_render_flags);
        const after = c.SDL_GetPerformanceCounter();
        const v: f32 = @floatCast(@as(f64, @floatFromInt(c.SDL_GetPerformanceFrequency())) /
            @as(f64, @floatFromInt(after - before)));
        perf_average += v - perf_history[perf_history_pos];
        perf_history[perf_history_pos] = v;
        perf_history_pos = (perf_history_pos + 1) & 63;
        g_curr_fps = @intFromFloat(perf_average * (1.0 / 64.0));
    } else {
        ZeldaDrawPpuFrame(pixel_buffer, @intCast(pitch), g_ppu_render_flags);
    }
    lighting.g_gpu = false;
    title_dx.drawOver(pixel_buffer, @intCast(pitch), @intCast(g_snes_width), @intCast(g_snes_height), @intCast(render_scale));
    @import("select_file.zig").drawOver(pixel_buffer, @intCast(pitch), @intCast(g_snes_width), @intCast(g_snes_height), @intCast(render_scale));
    @import("retry_room.zig").drawOver(pixel_buffer, @intCast(pitch), @intCast(g_snes_width), @intCast(g_snes_height), @intCast(render_scale));
    settings_menu.drawOver(pixel_buffer, @intCast(pitch), @intCast(g_snes_width), @intCast(g_snes_height), @intCast(render_scale));
    achievements.hidden = settings_menu.isOpen();
    achievements.drawOver(pixel_buffer, @intCast(pitch), @intCast(g_snes_width), @intCast(g_snes_height), @intCast(render_scale));
    tracker_native.drawToast(pixel_buffer, @intCast(pitch), @intCast(g_snes_width), @intCast(g_snes_height), @intCast(render_scale));
    if (g_display_perf)
        RenderNumber(pixel_buffer + @as(usize, @intCast(pitch * render_scale)), @intCast(pitch), g_curr_fps, render_scale == 4);
    g_light_frame = lighting.takeGpuFrame(pixel_buffer, @intCast(pitch));
}

/// The frame being drawn, left for the GPU to light as it's shown.
var g_light_frame: ?*const lighting.GpuFrame = null;

var g_audio_mutex: ?*c.SDL_Mutex = null;
var g_audio_stream: ?*c.SDL_AudioStream = null;
var g_audiobuffer: ?[*]u8 = null;
var g_audiobuffer_cur: ?[*]u8 = null;
var g_audiobuffer_end: ?[*]u8 = null;
var g_frames_per_block: c_int = 0;
var g_audio_channels: u8 = 0;

/// SDL3 asks the app to push into the stream rather than handing it a buffer to
/// fill, and scales the samples itself, so the SDL_MixAudioFormat step the C
/// used for the volume is gone (see ApplyAudioVolume).
fn AudioCallback(
    userdata: ?*anyopaque,
    stream: ?*c.SDL_AudioStream,
    additional_amount: c_int,
    total_amount: c_int,
) callconv(.c) void {
    _ = .{ userdata, total_amount };
    var len = additional_amount;
    c.SDL_LockMutex(g_audio_mutex);
    while (len > 0) {
        if (@intFromPtr(g_audiobuffer_end.?) - @intFromPtr(g_audiobuffer_cur.?) == 0) {
            audio.ZeldaRenderAudio(@ptrCast(@alignCast(g_audiobuffer.?)), g_frames_per_block, g_audio_channels);
            g_audiobuffer_cur = g_audiobuffer;
            g_audiobuffer_end = g_audiobuffer.? +
                @as(usize, @intCast(g_frames_per_block)) * g_audio_channels * @sizeOf(i16);
        }
        const avail: c_int = @intCast(@intFromPtr(g_audiobuffer_end.?) - @intFromPtr(g_audiobuffer_cur.?));
        const n = intMin(len, avail);
        _ = c.SDL_PutAudioStreamData(stream, g_audiobuffer_cur.?, n);
        g_audiobuffer_cur = g_audiobuffer_cur.? + @as(usize, @intCast(n));
        len -= n;
    }

    audio.ZeldaDiscardUnusedAudioFrames();
    c.SDL_UnlockMutex(g_audio_mutex);
}

// State for sdl renderer
var g_renderer: ?*c.SDL_Renderer = null;
var g_texture: ?*c.SDL_Texture = null;
var g_sdl_renderer_rect: c.SDL_Rect = std.mem.zeroes(c.SDL_Rect);

fn createGpuRenderer() ?*c.SDL_Renderer {
    const props = c.SDL_CreateProperties();
    defer c.SDL_DestroyProperties(props);
    _ = c.SDL_SetStringProperty(props, c.SDL_PROP_RENDERER_CREATE_NAME_STRING, "gpu");
    _ = c.SDL_SetPointerProperty(props, c.SDL_PROP_RENDERER_CREATE_WINDOW_POINTER, g_window);
    _ = c.SDL_SetBooleanProperty(props, c.SDL_PROP_RENDERER_CREATE_GPU_SHADERS_SPIRV_BOOLEAN, true);
    _ = c.SDL_SetBooleanProperty(props, c.SDL_PROP_RENDERER_CREATE_GPU_SHADERS_MSL_BOOLEAN, true);
    // HDR: drawing in linear light, which can go past white. Without the
    // setting, or if it won't have it, the usual.
    if (config.g_config.hdr) {
        _ = c.SDL_SetNumberProperty(props, c.SDL_PROP_RENDERER_CREATE_OUTPUT_COLORSPACE_NUMBER, c.SDL_COLORSPACE_SRGB_LINEAR);
        if (c.SDL_CreateRendererWithProperties(props)) |r| return r;
        _ = c.SDL_SetNumberProperty(props, c.SDL_PROP_RENDERER_CREATE_OUTPUT_COLORSPACE_NUMBER, c.SDL_COLORSPACE_SRGB);
    }
    return c.SDL_CreateRendererWithProperties(props);
}

fn SdlRenderer_Init(window: ?*c.SDL_Window) callconv(.c) bool {
    _ = window;

    // SDL3 picks the backend by name and sets vsync separately; the old
    // SDL_RENDERER_* creation flags are gone.
    const software = config.g_config.output_method == kOutputMethod_SDLSoftware;
    // SDL's GPU renderer first, which the CRT filter's shader runs on, said
    // to take SPIR-V and MSL so it settles on Vulkan or Metal; anything that
    // can't have it gets SDL's usual pick, and the filter without the shader.
    const renderer = if (software)
        c.SDL_CreateRenderer(g_window, c.SDL_SOFTWARE_RENDERER)
    else
        createGpuRenderer() orelse c.SDL_CreateRenderer(g_window, null);
    if (renderer == null) {
        _ = printf("Failed to create renderer: %s\n", c.SDL_GetError());
        return false;
    }
    if (!software)
        _ = c.SDL_SetRenderVSync(renderer, 1);
    if (kDebugFlag) {
        // SDL_GetRendererInfo is gone; the formats come from a renderer
        // property holding a SDL_PIXELFORMAT_UNKNOWN-terminated list.
        _ = printf("Supported texture formats:");
        const formats: ?[*]const c.SDL_PixelFormat = @ptrCast(@alignCast(c.SDL_GetPointerProperty(
            c.SDL_GetRendererProperties(renderer),
            c.SDL_PROP_RENDERER_TEXTURE_FORMATS_POINTER,
            null,
        )));
        if (formats) |list| {
            var i: usize = 0;
            while (list[i] != c.SDL_PIXELFORMAT_UNKNOWN) : (i += 1)
                _ = printf(" %s", c.SDL_GetPixelFormatName(list[i]));
        }
        _ = printf("\n");
    }
    g_renderer = renderer;
    crt_gpu.init(renderer.?);
    crt_gpu.report(renderer.?);
    light_gpu.init(renderer.?);
    if (!config.g_config.ignore_aspect_ratio)
        _ = c.SDL_SetRenderLogicalPresentation(renderer, g_snes_width, g_snes_height, c.SDL_LOGICAL_PRESENTATION_LETTERBOX);

    const tex_mult: c_int = if (g_ppu_render_flags & kPpuRenderFlags_4x4Mode7 != 0) 4 else 1;
    const tex_w = g_snes_width * tex_mult;
    const tex_h = g_snes_height * tex_mult;
    // SDL_HINT_RENDER_SCALE_QUALITY was replaced by a per-texture scale mode,
    // which defaults to linear, so nearest is asked for in ensureTexture.
    return ensureTexture(tex_w, tex_h);
}

fn SdlRenderer_Destroy() callconv(.c) void {
    light_gpu.destroy();
    crt_gpu.destroy();
    c.SDL_DestroyTexture(g_texture);
    c.SDL_DestroyRenderer(g_renderer);
}

/// How the frame's scaled to the window: smooth if asked for. Sharp scaling
/// and the CRT filter set their own as they draw.
fn textureScaleMode() c.SDL_ScaleMode {
    return if (config.g_config.pixel_scaling == 2) c.SDL_SCALEMODE_LINEAR else c.SDL_SCALEMODE_NEAREST;
}

var g_texture_w: c_int = 0;
var g_texture_h: c_int = 0;

/// A texture at least this big, made afresh when a frame wants one bigger
/// than the last.
fn ensureTexture(width: c_int, height: c_int) bool {
    if (g_texture != null and width <= g_texture_w and height <= g_texture_h) return true;
    const w = @max(width, g_texture_w);
    const h = @max(height, g_texture_h);
    // XRGB: the PPU leaves the top byte at zero, and the CRT filter's blends
    // need the frame opaque.
    const t = c.SDL_CreateTexture(g_renderer, c.SDL_PIXELFORMAT_XRGB8888, c.SDL_TEXTUREACCESS_STREAMING, w, h) orelse {
        _ = printf("Failed to create texture: %s\n", c.SDL_GetError());
        return false;
    };
    if (g_texture) |old| c.SDL_DestroyTexture(old);
    g_texture = t;
    g_texture_w = w;
    g_texture_h = h;
    _ = c.SDL_SetTextureScaleMode(t, textureScaleMode());
    // Drawn over what's there, not blended with it.
    _ = c.SDL_SetTextureBlendMode(t, c.SDL_BLENDMODE_NONE);
    return true;
}

fn SdlRenderer_BeginDraw(width: c_int, height: c_int, pixels: *[*c]u8, pitch: *c_int) callconv(.c) void {
    pixels.* = null;
    if (!ensureTexture(width, height)) return;
    g_sdl_renderer_rect.w = width;
    g_sdl_renderer_rect.h = height;
    if (!c.SDL_LockTexture(g_texture, &g_sdl_renderer_rect, @ptrCast(pixels), pitch)) {
        _ = printf("Failed to lock texture: %s\n", c.SDL_GetError());
        return;
    }
}

fn SdlRenderer_EndDraw() callconv(.c) void {
    const paced = @import("os.zig").is_switch;
    if (paced) c.gpuTimeBegin();
    c.SDL_UnlockTexture(g_texture);
    // SDL_RenderCopy became SDL_RenderTexture, which takes float rects.
    var src = c.SDL_FRect{
        .x = @floatFromInt(g_sdl_renderer_rect.x),
        .y = @floatFromInt(g_sdl_renderer_rect.y),
        .w = @floatFromInt(g_sdl_renderer_rect.w),
        .h = @floatFromInt(g_sdl_renderer_rect.h),
    };
    // Dynamic lighting: the frame lit at the size it'll be shown, or at the
    // SNES's for the looks that go back down to that and work from there.
    var shown = g_texture.?;
    if (g_light_frame) |f| {
        g_light_frame = null;
        const s: c_int = if (crtPreset() != .off or config.g_config.pixel_scaling == 3) 1 else g_pace.scale(frameScale());
        g_lit_scale = s;
        if (light_gpu.apply(g_renderer.?, g_texture.?, g_texture_w, g_texture_h, f, s)) |lit| {
            shown = lit;
            src = .{ .x = 0, .y = 0, .w = src.w * @as(f32, @floatFromInt(s)), .h = src.h * @as(f32, @floatFromInt(s)) };
        }
    }
    _ = c.SDL_RenderClear(g_renderer);
    if (!(g_port_frame and crtWanted() and presentCrt(shown, src))) {
        _ = c.SDL_SetTextureScaleMode(shown, textureScaleMode());
        _ = c.SDL_RenderTexture(g_renderer, shown, &src, null);
    }
    // The built-in randomizer's tracker, beside the game or over it.
    if (g_port_frame and tracker_native.shown())
        tracker_native.present(g_renderer.?, g_snes_width, g_snes_height, renderUnits());
    if (paced) c.gpuTimeEnd();
    const worked = if (paced) c.SDL_GetPerformanceCounter() else 0;
    _ = c.SDL_RenderPresent(g_renderer); // vsyncs to 60 FPS?
    if (paced) keepPace(worked);
}

/// Only ever moves on the Switch (see pace.zig).
var g_pace: @import("pace.zig").Pace = .{};
var g_pace_last: u64 = 0;
var g_pace_height: c_int = 0;
var g_pace_frames: u32 = 0;
var g_lit_scale: c_int = 0;

/// After each frame's shown. `worked` is when the game was done with it, and
/// had only the screen to wait for.
fn keepPace(worked: u64) void {
    const now = c.SDL_GetPerformanceCounter();
    const tick = 1000 / @as(f32, @floatFromInt(c.SDL_GetPerformanceFrequency()));
    const ms = @as(f32, @floatFromInt(now -% g_pace_last)) * tick;
    const cpu = @as(f32, @floatFromInt(worked -% g_pace_last)) * tick;
    const first = g_pace_last == 0;
    g_pace_last = now;
    if (first) return;
    // Docked and not, it's another GPU speed and another size of screen.
    const height = pictureHeight();
    if (height != g_pace_height) {
        g_pace_height = height;
        g_pace = .{};
    }
    const moved = g_pace.frame(ms, cpu, c.gpuTimeTaken());
    light_gpu.g_simple = g_pace.simple();
    // Now and then early on, for the log.
    g_pace_frames +|= 1;
    if (g_pace_frames <= 18000 and (moved or g_pace_frames % 600 == 0))
        std.debug.print("Pace: {d:.1} ms a frame, the game {d:.1}, the GPU {d:.1}; picture {d} high, light at {d}x, {s}step {d}, {s} {x:0>2}\n", .{
            g_pace.frame_ms,                                                                                 g_pace.cpu_ms,
            g_pace.gpu_ms,                                                                                   height,
            g_lit_scale,                                                                                     if (moved) "now " else "",
            g_pace.step,                                                                                     if (vars.player_is_indoors.* != 0) "room" else "area",
            if (vars.player_is_indoors.* != 0) vars.dungeon_room_index.* else vars.overworld_screen_index.*,
        });
}

/// Shows the frame through the CRT filter, sharp scaling or xBR, with the
/// curve and the bezel. False if it couldn't, for the plain frame instead.
fn presentCrt(frame: *c.SDL_Texture, src: c.SDL_FRect) bool {
    const r = g_renderer.?;
    // The picture's area in the renderer's own coordinates, and what that
    // comes to on the screen.
    var lw: c_int = 0;
    var lh: c_int = 0;
    var mode: c.SDL_RendererLogicalPresentation = c.SDL_LOGICAL_PRESENTATION_DISABLED;
    _ = c.SDL_GetRenderLogicalPresentation(r, &lw, &lh, &mode);
    if (mode == c.SDL_LOGICAL_PRESENTATION_DISABLED) _ = c.SDL_GetCurrentRenderOutputSize(r, &lw, &lh);
    var pixels: c.SDL_FRect = undefined;
    if (!c.SDL_GetRenderLogicalPresentationRect(r, &pixels))
        pixels = .{ .x = 0, .y = 0, .w = @floatFromInt(lw), .h = @floatFromInt(lh) };
    const fw: f32 = @floatFromInt(lw);
    const to_px = pixels.w / @max(fw, 1);

    // The game's part of the frame, in the renderer's coordinates.
    const area = c.SDL_FRect{ .x = 0, .y = 0, .w = fw, .h = @floatFromInt(lh) };
    const f = crt_gpu.draw(r, frame, src, g_snes_width, g_snes_height, crtPreset(), crtTuning(), frameScale(), config.g_config.crt_bezel, config.g_config.pixel_scaling == 3, crt_gpu.hdrOf(r)) orelse return false;
    const game_px = c.SDL_FRect{ .x = pixels.x + area.x * to_px, .y = pixels.y + area.y * to_px, .w = area.w * to_px, .h = area.h * to_px };
    crt_gpu.present(r, f, area, game_px, @as(f32, @floatFromInt(config.g_config.crt_curvature)) / 100, config.g_config.crt_bezel);
    return true;
}

const kSdlRendererFuncs = RendererFuncs{
    .Initialize = &SdlRenderer_Init,
    .Destroy = &SdlRenderer_Destroy,
    .BeginDraw = &SdlRenderer_BeginDraw,
    .EndDraw = &SdlRenderer_EndDraw,
};

// The process entry point. Zig's test runner brings its own `main`, so this is
// only exported when building the game itself.
comptime {
    // The Switch's main is platform/switch/system.c's, which gives this one
    // a stack to run on.
    if (!builtin.is_test) @export(&zeldaMain, .{ .name = if (@import("os.zig").is_switch) "zelda_main" else "main" });
}

/// Everything the port itself needs before the window opens: its assets,
/// its game state, and the settings that only it reads.
fn portSetup() void {
    LoadAssets();
    LoadLinkGraphics();

    ZeldaInitialize();
    const ppu: *Ppu = @ptrCast(@alignCast(g_zenv.ppu.?));
    ppu.extraLeftRight = @min(config.g_config.extended_aspect_ratio, kPpuExtraLeftRight);
    g_snes_width = @as(c_int, config.g_config.extended_aspect_ratio) * 2 + 256;
    g_snes_height = if (config.g_config.extend_y) 240 else 224;

    // Delay actually setting those features in ram until any snapshots finish playing.
    g_wanted_zelda_features = config.g_config.features0;

    g_ppu_render_flags = @as(u32, @intFromBool(config.g_config.new_renderer)) * kPpuRenderFlags_NewRenderer |
        @as(u32, @intFromBool(config.g_config.enhanced_mode7)) * kPpuRenderFlags_4x4Mode7 |
        @as(u32, @intFromBool(config.g_config.extend_y)) * kPpuRenderFlags_Height240 |
        @as(u32, @intFromBool(config.g_config.no_sprite_limits)) * kPpuRenderFlags_NoSpriteLimits;
    // audio_freq: Use common sampling rates (see user config file. values higher than 48000 are not supported.)
    if (config.g_config.audio_freq < 11025 or config.g_config.audio_freq > 48000)
        config.g_config.audio_freq = kDefaultFreq;

    // A deluxe pack says so in its own folder, so switching packs needs no
    // second setting. (An old ini's "deluxe" still counts, for --config.)
    if (config.g_config.enable_msu != 0) if (config.g_config.msu_path) |p| {
        if (msu_import.packIsDeluxe(std.heap.c_allocator, std.mem.span(p))) config.g_config.enable_msu |= kMsuEnabledDeluxe;
    };
    // The MSU player resamples each track to AudioFreq itself, whatever rate
    // the track was made at. ZeldaEnableMsu scales the volume ramp by
    // audio_freq, so it has to run after the rate above is settled.
    audio.ZeldaEnableMsu(config.g_config.enable_msu);
    ZeldaSetLanguage(config.g_config.language);
}

fn zeldaMain(argc_in: c_int, argv_in: [*][*:0]u8) callconv(.c) c_int {
    var argc = argc_in - 1;
    var argv = argv_in + 1;
    var config_file: ?[*:0]const u8 = null;
    const alloc = std.heap.c_allocator;

    // `zelda3 tools [command]` is the asset tools. A command runs where it
    // was typed and exits; no command opens their window, which closes into
    // the start menu, as the menu's own Tools entry does.
    var open_tools = false;
    if (argc >= 1 and strcmp(argv[0], "tools") == 0) {
        const args = alloc.alloc([:0]const u8, @intCast(argc - 1)) catch return 1;
        defer alloc.free(args);
        for (args, 0..) |*a, i| a.* = std.mem.span(argv[i + 1]);
        if (!tools_cli.wantsWindow(args)) return tools_cli.command(alloc, args);
        open_tools = true;
        argc = 0;
    }

    // `--menu-shot <screen> <out.bmp>` draws a menu screen with no window,
    // for working on it. Paths should be absolute.
    if (argc == 3 and strcmp(argv[0], "--menu-shot") == 0) {
        menu.enterDataDirectory();
        menu.screenshot(alloc, std.mem.span(argv[1]), argv[2]) catch |err| {
            std.debug.print("--menu-shot: {s}\n", .{@errorName(err)});
            return 1;
        };
        return 0;
    }

    // `--check-update <releases|nightly> [file]` asks GitHub what the start
    // menu would, and with a file downloads the update there too.
    if ((argc == 2 or argc == 3) and strcmp(argv[0], "--check-update") == 0) {
        const to: ?[:0]const u8 = if (argc == 3) std.mem.span(argv[2]) else null;
        return if (updater.checkFromCommandLine(updater.Channel.fromName(std.mem.span(argv[1])), to)) 0 else 1;
    }

    // `--update <releases|nightly>` installs what the Update button would.
    if (argc == 2 and strcmp(argv[0], "--update") == 0) {
        return if (updater.updateFromCommandLine(updater.Channel.fromName(std.mem.span(argv[1])))) 0 else 1;
    }

    // `--rando <seed|random>` plays the built-in randomizer as the start
    // menu's Randomizer screen does, without the menu: the next new file made
    // at the file select is randomized with that seed, at the default
    // settings. It can go before the
    // other options too, as in `--rando 7 --render - <script> <out.bmp>`.
    var built_in_rando = false;
    if (argc >= 2 and strcmp(argv[0], "--rando") == 0) {
        const seed = rando_save.parseSeed(std.mem.span(argv[1])) orelse {
            std.debug.print("--rando: the seed is a number, or random\n", .{});
            return 1;
        };
        // Its folder's made once the data directory's been entered, below.
        rando_save.setPending(seed, .{});
        built_in_rando = true;
        argc -= 2;
        argv += 2;
    }
    // `--race <file.dxrace>` plays a race seed (rando/race.zig) the same way,
    // in its race's folder, its seed kept out of sight. The file's read now,
    // before the data directory's entered.
    var cli_race: ?@import("rando/race.zig").Race = null;
    if (argc >= 2 and strcmp(argv[0], "--race") == 0) {
        const race = @import("rando/race.zig");
        // A locked one wants `--password <its password>` after it.
        const password: ?[*:0]const u8 = if (argc >= 4 and strcmp(argv[2], "--password") == 0) argv[3] else null;
        const file = race.readAny(argv[1]) catch |err| {
            std.debug.print("--race: {s}\n", .{race.errorText(err)});
            return 1;
        };
        const r = switch (file) {
            .open => |open| open,
            .locked => |locked| locked: {
                const typed = password orelse {
                    std.debug.print("--race: that race seed is locked: add --password <its password>\n", .{});
                    return 1;
                };
                const pw = race.parsePassword(std.mem.span(typed)) orelse {
                    std.debug.print("--race: a password is sixteen letters and digits, XXXX-XXXX-XXXX-XXXX\n", .{});
                    return 1;
                };
                break :locked locked.unlock(pw) catch |err| {
                    std.debug.print("--race: {s}\n", .{race.errorText(err)});
                    return 1;
                };
            },
        };
        rando_save.setPending(r.seed, r.settings);
        rando_save.pending_race = r.spoilers;
        cli_race = r;
        built_in_rando = true;
        const used: c_int = if (password != null) 4 else 2;
        argc -= used;
        argv += @intCast(used);
    }

    // `--render <ref> <script> <out.bmp>` plays a script from a snapshot with
    // no window and saves the last frame. See frame_capture.zig.
    var render_request: ?[*]const [*:0]u8 = null;
    // `--verify <rom> <script>` plays a script with the original ROM running
    // alongside the port, comparing RAM and VRAM every frame, and no window.
    var verify_request: ?[*]const [*:0]u8 = null;
    if (argc == 3 and strcmp(argv[0], "--verify") == 0) {
        verify_request = argv + 1;
        argc = 0;
        menu.enterDataDirectory();
    }
    if (argc == 4 and strcmp(argv[0], "--render") == 0) {
        render_request = argv + 1;
        argc = 0;
        menu.enterDataDirectory();
    }
    if (argc == 4 and strcmp(argv[0], "--preview") == 0) {
        g_preview_spec = std.mem.span(argv[1]);
        g_preview_argv = .{ &g_preview_dash, argv[2], argv[3] };
        render_request = &g_preview_argv;
        argc = 0;
        menu.enterDataDirectory();
    }

    // Flags that do one job and exit rather than starting the game.
    if (argc == 1) {
        const arg = std.mem.span(argv[0]);
        if (std.mem.eql(u8, arg, "--build-assets")) {
            menu.enterDataDirectory();
            return if (menu.buildAssetsFromCommandLine(alloc)) 0 else 1;
        }
        if (std.mem.eql(u8, arg, "--data-dir")) {
            menu.enterDataDirectory();
            menu.printDataDirectory();
            return 0;
        }
        if (std.mem.eql(u8, arg, "--menu-shot")) return 1;
        if (std.mem.eql(u8, arg, "--version")) {
            std.debug.print("ALTTP-DX {s}{s}{s}\n", .{ updater.version, if (updater.commit.len != 0) " " else "", updater.commit });
            return 0;
        }
        if (std.mem.eql(u8, arg, "--pad-info")) {
            menu.reportPads();
            return 0;
        }
    }

    if (render_request != null or verify_request != null) {
        // Already in the data directory, and no menu for a picture.
    } else if (argc >= 2 and strcmp(argv[0], "--config") == 0) {
        config_file = argv[1];
        argc -= 2;
        argv += 2;
    }
    // A ROM on the command line is the original to compare the port
    // against. An alttpr.com seed isn't one; those have a player of their
    // own.
    if (render_request == null and verify_request == null and argc == 1 and menu.isAlttprSeed(std.mem.span(argv[0]))) {
        std.debug.print("{s} is an alttpr.com seed. Play it with alttpr-player.\n", .{argv[0]});
        return 1;
    }
    if (render_request != null or verify_request != null or config_file != null) {
        // No menu for these either.
    } else {
        menu.enterDataDirectory();
        // An update finishes here: the files it set aside go.
        updater.cleanUp();
        // An MSU pack from before packs had folders gets one.
        menu.tidyMsu(alloc);
        // The start menu shows when zelda3.ini asks for it, and always when
        // the assets are missing or from another version, since stale assets
        // misbehave in ways that look like game bugs. A mod's or a
        // translation's are this version's, and go straight in. Comparing
        // against a ROM (zelda3 <rom>) is a developer tool and goes straight in.
        if (open_tools or (argc == 0 and (!menu.checkAssets(alloc).playable() or (!built_in_rando and menu.wantsStartMenu(alloc))))) {
            // `zelda3 tools` opens the menu on them.
            menu.g_open_tools = open_tools;
            const outcome = menu.run(alloc) catch |err| {
                std.debug.print("The start menu failed: {s}\n", .{@errorName(err)});
                return 1;
            };
            if (outcome == .quit) return 0;
        }
    }
    ParseConfigFile(config_file);
    if (render_request != null) applyRenderSets();
    // --rando's seed gets a folder of its own for its saves, as the menu's
    // New Seed gives one.
    if (render_request == null and cli_race != null) {
        const r = cli_race.?;
        var dir_buf: [128]u8 = undefined;
        if (@import("rando/seed_saves.zig").raceRun(&dir_buf, r.code, true)) |run| {
            rando_save.startRun(run.dir, r.seed, r.settings);
            rando_save.pending_race = r.spoilers;
            std.debug.print("Race seed: {s}, saved in {s}\n", .{ if (run.has_file) "continuing" else "a new game", run.dir });
        } else |err| std.debug.print("Race seed: couldn't make a folder for its saves: {s}\n", .{@errorName(err)});
    }
    if (render_request == null and rando_save.session() and !rando_save.hasRunDir()) {
        var dir_buf: [128]u8 = undefined;
        if (@import("rando/seed_saves.zig").newRun(&dir_buf, rando_save.pending_seed.?, rando_save.pending_settings)) |dir| {
            rando_save.startRun(dir, rando_save.pending_seed.?, rando_save.pending_settings);
            std.debug.print("Randomizer seed {d}: a new game, saved in {s}\n", .{ rando_save.pending_seed.?, dir });
        } else |err| std.debug.print("Randomizer: couldn't make a folder for seed {d}'s saves: {s}\n", .{ rando_save.pending_seed.?, @errorName(err) });
    }
    portSetup();

    if (render_request) |r| return renderToFile(r[0], r[1], r[2]);
    if (verify_request) |v| return verifyAgainstRom(v[0], v[1]);

    // SDL3 folded SDL_WINDOW_FULLSCREEN_DESKTOP into SDL_WINDOW_FULLSCREEN: a
    // fullscreen window stays at the desktop resolution unless a display mode
    // is pinned on it, which is what fullscreen=2 does once the window exists.
    if (config.g_config.fullscreen != 0)
        g_win_flags |= c.SDL_WINDOW_FULLSCREEN;

    // Window scale (1=100%, 2=200%, 3=300%, etc.)
    g_current_window_scale = if (config.g_config.window_scale == 0)
        2
    else
        @intCast(intMin(config.g_config.window_scale, kMaxWindowScale));

    // Currently, the SPC/DSP implementation only supports up to stereo.
    if (config.g_config.audio_channels < 1 or config.g_config.audio_channels > 2)
        config.g_config.audio_channels = kDefaultChannels;

    // audio_samples: power of 2
    if (config.g_config.audio_samples <= 0 or
        (config.g_config.audio_samples & (config.g_config.audio_samples -% 1)) != 0)
        config.g_config.audio_samples = kDefaultSamples;

    // set up SDL
    if (builtin.os.tag == .macos) {
        // macOS's GameController framework and SDL's own HIDAPI driver both
        // claim some USB pads, so one controller enumerates twice under two
        // different mappings. Both then deliver an event per press, and where
        // the two mappings disagree about which button sits where, one press
        // fires two different bindings - a SNES pad ends up with B and A doing
        // the same thing. HIDAPI is the one that maps these correctly, so leave
        // GameController out of it. SDL_SetHint yields to the environment, so
        // SDL_JOYSTICK_MFI=1 still turns it back on.
        _ = c.SDL_SetHint(c.SDL_HINT_JOYSTICK_MFI, "0");
    }
    if (!c.SDL_Init(c.SDL_INIT_VIDEO | c.SDL_INIT_AUDIO | c.SDL_INIT_GAMEPAD)) {
        _ = printf("Failed to init SDL: %s\n", c.SDL_GetError());
        return 1;
    }

    const custom_size = config.g_config.window_width != 0 and config.g_config.window_height != 0;
    const window_width = if (custom_size) config.g_config.window_width else @as(c_int, g_current_window_scale) * g_snes_width;
    const window_height = if (custom_size) config.g_config.window_height else @as(c_int, g_current_window_scale) * g_snes_height;

    g_renderer_funcs = kSdlRendererFuncs;

    // SDL3 drops the x/y arguments; an unpositioned window is the default.
    const window = c.SDL_CreateWindow(kWindowTitle, window_width, window_height, g_win_flags);
    if (window == null) {
        _ = printf("Failed to create window: %s\n", c.SDL_GetError());
        return 1;
    }
    g_window = window;
    if (config.g_config.fullscreen == 2) {
        // Exclusive fullscreen: pin the closest real mode to the wanted size.
        var mode: c.SDL_DisplayMode = undefined;
        const display = c.SDL_GetDisplayForWindow(window);
        if (c.SDL_GetClosestFullscreenDisplayMode(display, window_width, window_height, 0.0, false, &mode))
            _ = c.SDL_SetWindowFullscreenMode(window, &mode);
    }
    _ = c.SDL_SetWindowHitTest(window, HitTestCallback, null);

    if (!g_renderer_funcs.Initialize.?(window))
        return 1;

    // SDL3's SDL_AudioSpec carries only the format; the buffer size moved to a
    // hint and the callback is passed to SDL_OpenAudioDeviceStream. The spec
    // describes what the app produces and the stream converts to the device,
    // so there is no "have" to read back.
    var spec: c.SDL_AudioSpec = std.mem.zeroes(c.SDL_AudioSpec);
    g_audio_mutex = c.SDL_CreateMutex();
    if (g_audio_mutex == null) Die("No mutex");

    if (config.g_config.enable_audio) {
        spec.freq = config.g_config.audio_freq;
        spec.format = c.SDL_AUDIO_S16;
        spec.channels = config.g_config.audio_channels;
        var samples_str: [16]u8 = undefined;
        _ = snprintf(&samples_str, samples_str.len, "%d", @as(c_int, config.g_config.audio_samples));
        _ = c.SDL_SetHint(c.SDL_HINT_AUDIO_DEVICE_SAMPLE_FRAMES, @ptrCast(&samples_str));
        g_audio_stream = c.SDL_OpenAudioDeviceStream(c.SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, &AudioCallback, null);
        if (g_audio_stream == null) {
            _ = printf("Failed to open audio device: %s\n", c.SDL_GetError());
            return 1;
        }
        g_audio_channels = @intCast(spec.channels);
        g_frames_per_block = @divTrunc(534 * spec.freq, 32000);
        g_audiobuffer = @ptrCast(malloc(@as(usize, @intCast(g_frames_per_block)) * g_audio_channels * @sizeOf(i16)));
        g_audiobuffer_cur = g_audiobuffer;
        g_audiobuffer_end = g_audiobuffer;
        applyVolume();
        // SDL_OpenAudioDeviceStream hands back a paused device.
        _ = c.SDL_ResumeAudioStreamDevice(g_audio_stream);
    }

    if (argc >= 1 and !g_run_without_emu) {
        _ = LoadRom(argv[0]);
        // The RAM comparison against the original would trip over a menu the
        // original never had, so Select keeps its two choices.
        settings_menu.enabled = false;
    }

    makeSaveDir();
    // Not while the game is being compared against the original.
    if (settings_menu.enabled) achievements.init(std.heap.c_allocator);

    ZeldaReadSram();

    // SDL3 enumerates joysticks by instance id instead of by index.
    var joystick_count: c_int = 0;
    if (c.SDL_GetJoysticks(&joystick_count)) |joysticks| {
        for (joysticks[0..@intCast(joystick_count)]) |id|
            OpenOneGamepad(id);
        c.SDL_free(joysticks);
    }

    var running = true;
    var event: c.SDL_Event = undefined;
    // SDL_GetTicks is 64-bit in SDL3.
    var lastTick = c.SDL_GetTicks();
    var curTick: u64 = 0;
    var frameCtr: u32 = 0;
    var audiopaused = true;

    if (config.g_config.autosave)
        HandleCommand(kKeys_Load + 0, true);

    while (running) {
        while (c.SDL_PollEvent(&event)) {
            // The settings' Controls tab waiting for a key or button takes
            // the next press whole, before it can mean anything to the game.
            if (settings_menu.capturing()) {
                switch (event.type) {
                    c.SDL_EVENT_KEY_DOWN => {
                        if (!event.key.repeat) settings_menu.captureKey(event.key.key);
                        continue;
                    },
                    c.SDL_EVENT_GAMEPAD_BUTTON_DOWN => {
                        const b = RemapSdlButton(event.gbutton.button);
                        if (b >= 0) settings_menu.captureButton(b);
                        continue;
                    },
                    c.SDL_EVENT_GAMEPAD_AXIS_MOTION => {
                        const b = config.gamepadTriggerFromSdl(event.gaxis.axis, event.gaxis.value);
                        if (b >= 0) {
                            settings_menu.captureButton(b);
                            continue;
                        }
                    },
                    else => {},
                }
            }
            // The built-in randomizer's tracker, in its window or full
            // screen.
            if (tracker_native.handleEvent(&event)) {
                if (event.type == c.SDL_EVENT_MOUSE_MOTION) cursorMoved();
                continue;
            }
            // The pointer over its panel or overlay is the tracker's, never
            // the game's.
            if (g_renderer) |r| if (tracker_native.handleGameMouse(r, &event)) {
                cursorMoved();
                continue;
            };
            switch (event.type) {
                c.SDL_EVENT_GAMEPAD_ADDED => OpenOneGamepad(event.gdevice.which),
                c.SDL_EVENT_GAMEPAD_AXIS_MOTION => HandleGamepadAxisInput(event.gaxis.which, event.gaxis.axis, event.gaxis.value),
                c.SDL_EVENT_GAMEPAD_BUTTON_DOWN, c.SDL_EVENT_GAMEPAD_BUTTON_UP => {
                    const b = RemapSdlButton(event.gbutton.button);
                    if (b >= 0)
                        HandleGamepadInput(b, event.type == c.SDL_EVENT_GAMEPAD_BUTTON_DOWN);
                },
                c.SDL_EVENT_MOUSE_WHEEL => {
                    // SDL3 reports wheel deltas as floats.
                    if ((c.SDL_GetModState() & c.SDL_KMOD_CTRL) != 0 and event.wheel.y != 0)
                        ChangeWindowScale(if (event.wheel.y > 0) 1 else -1);
                },
                c.SDL_EVENT_MOUSE_MOTION => cursorMoved(),
                c.SDL_EVENT_MOUSE_BUTTON_DOWN => {
                    cursorMoved();
                    if (event.button.button == c.SDL_BUTTON_LEFT and event.button.down and event.button.clicks == 2) {
                        if ((g_win_flags & c.SDL_WINDOW_FULLSCREEN) == 0 and
                            (c.SDL_GetModState() & c.SDL_KMOD_SHIFT) != 0)
                        {
                            g_win_flags ^= c.SDL_WINDOW_BORDERLESS;
                            _ = c.SDL_SetWindowBordered(g_window, (g_win_flags & c.SDL_WINDOW_BORDERLESS) == 0);
                        }
                    }
                },
                c.SDL_EVENT_KEY_DOWN => HandleInput(event.key.key, event.key.mod, true),
                c.SDL_EVENT_KEY_UP => HandleInput(event.key.key, event.key.mod, false),
                c.SDL_EVENT_QUIT => running = false,
                // With the tracker in a window of its own, closing the game's
                // window isn't the last window closing, so SDL sends no QUIT.
                // The tracker's own close was taken above; any other is ours.
                c.SDL_EVENT_WINDOW_CLOSE_REQUESTED => running = false,
                else => {},
            }
        }
        hideIdleCursor();

        if (g_quit_requested)
            running = false;

        if (g_paused != audiopaused) {
            audiopaused = g_paused;
            if (g_audio_stream) |stream|
                _ = if (audiopaused) c.SDL_PauseAudioStreamDevice(stream) else c.SDL_ResumeAudioStreamDevice(stream);
        }

        if (g_paused) {
            c.SDL_Delay(16);
            continue;
        }

        // Clear gamepad inputs when joypad directional inputs to avoid wonkiness
        var inputs = g_input1_state;
        if (g_input1_state & 0xf0 != 0)
            g_gamepad_buttons = 0;
        inputs |= g_gamepad_buttons;

        // The built-in randomizer's tracker brought up over the whole
        // picture takes the pad, and the game waits under it.
        var game_runs = true;
        if (tracker_native.filterPad(@intCast(inputs & 0xfff))) |pad| {
            inputs = (inputs & ~@as(c_int, 0xfff)) | pad;
        } else game_runs = false;

        var is_replay = false;
        c.SDL_LockMutex(g_audio_mutex);
        if (game_runs) is_replay = ZeldaRunFrame(inputs);
        c.SDL_UnlockMutex(g_audio_mutex);

        // A replay is someone else's playthrough, so it doesn't shake the pad.
        if (!game_runs) {
            // Nothing happened to shake it.
        } else if (is_replay) {
            rumble.reset();
        } else {
            rumble.afterFrame(audio.lastSoundEffect1(), audio.lastSoundEffect2());
            achievements.afterFrame();
        }

        frameCtr +%= 1;

        if ((g_turbo != (is_replay and g_replay_turbo)) and
            (frameCtr & (if (g_turbo) @as(u32, 0xf) else 0x7f)) != 0)
        {
            continue;
        }

        tracker_native.afterFrame();
        DrawPpuFrameWithPerf();
        tracker_native.presentWindow();

        if (config.g_config.display_perf_title) {
            var title: [60]u8 = undefined;
            _ = snprintf(&title, title.len, "%s | FPS: %d", kWindowTitle.ptr, g_curr_fps);
            _ = c.SDL_SetWindowTitle(g_window, @ptrCast(&title));
        }

        // if vsync isn't working, delay manually
        curTick = c.SDL_GetTicks();

        // (On the Switch it always is, and waiting as well would only have
        // the next frame miss it.)
        if (!config.g_config.disable_frame_delay and !@import("os.zig").is_switch) {
            const delays = [3]u8{ 17, 17, 16 }; // 60 fps
            lastTick +%= delays[frameCtr % 3];

            if (lastTick > curTick) {
                var delta = lastTick - curTick;
                if (delta > 500) {
                    lastTick = curTick -% 500;
                    delta = 500;
                }
                c.SDL_Delay(@intCast(delta));
            } else if (curTick -% lastTick > 500) {
                lastTick = curTick;
            }
        }
    }
    if (config.g_config.autosave)
        HandleCommand(kKeys_Save + 0, true);

    // clean sdl
    if (g_audio_stream) |stream| {
        _ = c.SDL_PauseAudioStreamDevice(stream);
        // Destroying a stream from SDL_OpenAudioDeviceStream closes its device.
        c.SDL_DestroyAudioStream(stream);
        g_audio_stream = null;
    }

    c.SDL_DestroyMutex(g_audio_mutex);
    free(g_audiobuffer);

    g_renderer_funcs.Destroy.?();

    c.SDL_DestroyWindow(window);
    c.SDL_Quit();
    return 0;
}

const kFont = [100]u8{
    0x1c, 0x36, 0x63, 0x63, 0x63, 0x63, 0x63, 0x63, 0x36, 0x1c,
    0x18, 0x1c, 0x1e, 0x18, 0x18, 0x18, 0x18, 0x18, 0x18, 0x7e,
    0x3e, 0x63, 0x60, 0x30, 0x18, 0x0c, 0x06, 0x03, 0x63, 0x7f,
    0x3e, 0x63, 0x60, 0x60, 0x3c, 0x60, 0x60, 0x60, 0x63, 0x3e,
    0x30, 0x38, 0x3c, 0x36, 0x33, 0x7f, 0x30, 0x30, 0x30, 0x78,
    0x7f, 0x03, 0x03, 0x03, 0x3f, 0x60, 0x60, 0x60, 0x63, 0x3e,
    0x1c, 0x06, 0x03, 0x03, 0x3f, 0x63, 0x63, 0x63, 0x63, 0x3e,
    0x7f, 0x63, 0x60, 0x60, 0x30, 0x18, 0x0c, 0x0c, 0x0c, 0x0c,
    0x3e, 0x63, 0x63, 0x63, 0x3e, 0x63, 0x63, 0x63, 0x63, 0x3e,
    0x3e, 0x63, 0x63, 0x63, 0x7e, 0x60, 0x60, 0x60, 0x30, 0x1e,
};

fn RenderDigit(dst_in: [*]u8, pitch: usize, digit: usize, color: u32, big: bool) void {
    const p = kFont[digit * 10 ..];
    var dst = dst_in;
    if (!big) {
        for (0..10) |y| {
            var v: u32 = p[y];
            var x: usize = 0;
            while (v != 0) : ({
                x += 1;
                v >>= 1;
            }) {
                if (v & 1 != 0) {
                    const row: [*]align(1) u32 = @ptrCast(dst);
                    row[x] = color;
                }
            }
            dst += pitch;
        }
    } else {
        for (0..10) |y| {
            var v: u32 = p[y];
            var x: usize = 0;
            while (v != 0) : ({
                x += 1;
                v >>= 1;
            }) {
                if (v & 1 != 0) {
                    const row: [*]align(1) u32 = @ptrCast(dst);
                    const row2: [*]align(1) u32 = @ptrCast(dst + pitch);
                    row[x * 2 + 1] = color;
                    row[x * 2] = color;
                    row2[x * 2 + 1] = color;
                    row2[x * 2] = color;
                }
            }
            dst += pitch * 2;
        }
    }
}

fn RenderNumber(dst: [*]u8, pitch: usize, n: c_int, big: bool) void {
    var buf: [32]u8 = undefined;
    _ = sprintf(&buf, "%d", n);
    const shift: u1 = @intFromBool(big);

    var s: usize = 0;
    var i: usize = 2 * 4;
    while (buf[s] != 0) : ({
        s += 1;
        i += 8 * 4;
    }) {
        RenderDigit(dst + ((pitch + i + 4) << shift), pitch, buf[s] - '0', 0x404040, big);
    }
    s = 0;
    i = 2 * 4;
    while (buf[s] != 0) : ({
        s += 1;
        i += 8 * 4;
    }) {
        RenderDigit(dst + (i << shift), pitch, buf[s] - '0', 0xffffff, big);
    }
}

const kKbdRemap = [13]u8{ 0, 4, 5, 6, 7, 2, 3, 8, 0, 9, 1, 10, 11 };

/// Brings the window and renderer in line with g_config after the in-game
/// settings menu changes something they otherwise read only at startup.
pub fn applyDisplaySettings() void {
    const want_full = config.g_config.fullscreen != 0;
    if (want_full != ((g_win_flags & c.SDL_WINDOW_FULLSCREEN) != 0)) {
        g_win_flags ^= c.SDL_WINDOW_FULLSCREEN;
        _ = c.SDL_SetWindowFullscreen(g_window, want_full);
        setCursorWanted(!want_full);
    }
    const live = kPpuRenderFlags_NewRenderer | kPpuRenderFlags_NoSpriteLimits;
    g_ppu_render_flags = g_ppu_render_flags & ~live |
        @as(u32, @intFromBool(config.g_config.new_renderer)) * kPpuRenderFlags_NewRenderer |
        @as(u32, @intFromBool(config.g_config.no_sprite_limits)) * kPpuRenderFlags_NoSpriteLimits;
    if (g_texture) |t|
        _ = c.SDL_SetTextureScaleMode(t, textureScaleMode());
}

fn HandleCommand(j: u32, pressed: bool) void {
    if (j <= kKeys_Controls_Last) {
        if (pressed)
            g_input1_state |= @as(c_int, 1) << @intCast(kKbdRemap[j])
        else
            g_input1_state &= ~(@as(c_int, 1) << @intCast(kKbdRemap[j]));
        return;
    }

    if (j == kKeys_Turbo) {
        g_turbo = pressed;
        return;
    }

    // Everything that might access audio state
    // (like SaveLoad and Reset) must have the lock.
    c.SDL_LockMutex(g_audio_mutex);
    HandleCommand_Locked(j, pressed);
    c.SDL_UnlockMutex(g_audio_mutex);
}

pub export fn ZeldaApuLock() callconv(.c) void {
    c.SDL_LockMutex(g_audio_mutex);
}

pub export fn ZeldaApuUnlock() callconv(.c) void {
    c.SDL_UnlockMutex(g_audio_mutex);
}

fn HandleCommand_Locked(j: u32, pressed: bool) void {
    if (!pressed)
        return;
    // T moves the built-in randomizer's tracker along.
    if (j == kKeys_ReplayTurbo and tracker_native.shown()) {
        tracker_native.cycleMode();
        return;
    }
    // Loading, replaying or resetting changes health in one step, which the
    // rumble would otherwise take for a hit.
    if (j <= kKeys_ReplayRef_Last or j == kKeys_Reset)
        rumble.reset();
    // A cheat: achievements wait for a fresh start. Snapshots are fine.
    if (j >= kKeys_CheatLife and j <= kKeys_CheatWalkThroughWalls)
        achievements.noteAssist();
    if (j <= kKeys_Load_Last) {
        SaveLoadSlot(kSaveLoad_Load, @intCast(j - kKeys_Load));
    } else if (j <= kKeys_Save_Last) {
        SaveLoadSlot(kSaveLoad_Save, @intCast(j - kKeys_Save));
    } else if (j <= kKeys_Replay_Last) {
        SaveLoadSlot(kSaveLoad_Replay, @intCast(j - kKeys_Replay));
    } else if (j <= kKeys_LoadRef_Last) {
        SaveLoadSlot(kSaveLoad_Load, @intCast(256 + j - kKeys_LoadRef));
    } else if (j <= kKeys_ReplayRef_Last) {
        SaveLoadSlot(kSaveLoad_Replay, @intCast(256 + j - kKeys_ReplayRef));
    } else {
        switch (j) {
            kKeys_CheatLife => PatchCommand('w'),
            kKeys_CheatEquipment => PatchCommand('W'),
            kKeys_CheatKeys => PatchCommand('o'),
            kKeys_CheatWalkThroughWalls => PatchCommand('E'),
            kKeys_ClearKeyLog => PatchCommand('k'),
            kKeys_StopReplay => PatchCommand('l'),
            kKeys_Fullscreen => {
                g_win_flags ^= c.SDL_WINDOW_FULLSCREEN;
                _ = c.SDL_SetWindowFullscreen(g_window, (g_win_flags & c.SDL_WINDOW_FULLSCREEN) != 0);
                setCursorWanted(!g_cursor);
            },
            kKeys_Reset => ZeldaReset(true),
            kKeys_Pause => g_paused = !g_paused,
            // The C dims the screen here only on Windows.
            kKeys_PauseDimmed => g_paused = !g_paused,
            kKeys_ReplayTurbo => g_replay_turbo = !g_replay_turbo,
            kKeys_WindowBigger => ChangeWindowScale(1),
            kKeys_WindowSmaller => ChangeWindowScale(-1),
            kKeys_DisplayPerf => g_display_perf = !g_display_perf,
            kKeys_ToggleRenderer => g_ppu_render_flags ^= kPpuRenderFlags_NewRenderer,
            kKeys_VolumeUp, kKeys_VolumeDown => HandleVolumeAdjustment(if (j == kKeys_VolumeUp) 1 else -1),
            else => unreachable, // assert(0)
        }
    }
}

fn HandleInput(keyCode: c.SDL_Keycode, keyMod: c.SDL_Keymod, pressed: bool) void {
    const j = FindCmdForSdlKey(keyCode, keyMod);
    if (j != 0)
        HandleCommand(@intCast(j), pressed);
}

fn OpenOneGamepad(id: c.SDL_JoystickID) void {
    if (!c.SDL_IsGamepad(id)) return;
    // SDL queues an "added" event for pads that were already plugged in, so the
    // startup sweep and that event both reach here for the same id. Opening
    // twice is harmless - SDL hands back the same gamepad - but reporting it
    // twice is just noise.
    if (c.SDL_GetGamepadFromID(id) != null) return;
    const gamepad = c.SDL_OpenGamepad(id);
    if (gamepad == null) {
        std.debug.print("Could not open gamepad {d}: {s}\n", .{ id, c.SDL_GetError() });
        return;
    }
    // The bindings go by position, so print the letter SDL says sits at each
    // one. A pad whose printed faces disagree with this line is the usual cause
    // of "my buttons are swapped", and it says whether the fault is SDL's
    // mapping for the device or the [GamepadMap] section.
    // Whether it can rumble goes on the end, since plenty of pads, the
    // SNES-style ones included, have no motor to drive.
    const can_rumble = c.SDL_GetBooleanProperty(c.SDL_GetGamepadProperties(gamepad), c.SDL_PROP_GAMEPAD_CAP_RUMBLE_BOOLEAN, false);
    std.debug.print("Gamepad {d}: {s} [south={s} east={s} west={s} north={s}] rumble={s}\n", .{
        id,
        gamepadName(gamepad),
        buttonLabelName(gamepad, c.SDL_GAMEPAD_BUTTON_SOUTH),
        buttonLabelName(gamepad, c.SDL_GAMEPAD_BUTTON_EAST),
        buttonLabelName(gamepad, c.SDL_GAMEPAD_BUTTON_WEST),
        buttonLabelName(gamepad, c.SDL_GAMEPAD_BUTTON_NORTH),
        if (can_rumble) "yes" else "no",
    });
}

/// SDL_GetGamepadName returns a C string that may be null.
fn gamepadName(gamepad: ?*c.SDL_Gamepad) [*:0]const u8 {
    return c.SDL_GetGamepadName(gamepad) orelse "unknown";
}

/// The letter or shape printed on a face button, for the diagnostic above.
fn buttonLabelName(gamepad: ?*c.SDL_Gamepad, button: c_int) []const u8 {
    return switch (c.SDL_GetGamepadButtonLabel(gamepad, button)) {
        c.SDL_GAMEPAD_BUTTON_LABEL_A => "A",
        c.SDL_GAMEPAD_BUTTON_LABEL_B => "B",
        c.SDL_GAMEPAD_BUTTON_LABEL_X => "X",
        c.SDL_GAMEPAD_BUTTON_LABEL_Y => "Y",
        c.SDL_GAMEPAD_BUTTON_LABEL_CROSS => "Cross",
        c.SDL_GAMEPAD_BUTTON_LABEL_CIRCLE => "Circle",
        c.SDL_GAMEPAD_BUTTON_LABEL_SQUARE => "Square",
        c.SDL_GAMEPAD_BUTTON_LABEL_TRIANGLE => "Triangle",
        else => "?",
    };
}

/// SDL3 names the face buttons by position rather than by Xbox letter:
/// south is A, east is B, west is X and north is Y.
///
/// Position is what the bindings want, not the letter printed on the pad. The
/// stock [GamepadMap] line maps gamepad B to SNES A, A to SNES B, Y to SNES X
/// and X to SNES Y - a cross-map that lines up only if those names mean Xbox
/// labels, which sit at south/east/west/north. So a gamepad's south button has
/// to arrive here as kGamepadBtn_A whatever its face says, and the SNES pad
/// whose south button reads "B" still ends up driving SNES B.
fn RemapSdlButton(button: u8) c_int {
    return config.gamepadButtonFromSdl(button);
}

/// Gives the game's window the keyboard back: a tracker window opening
/// takes it, and closing one can leave no window of ours with it.
pub fn focusGameWindow() void {
    if (g_window) |w| _ = c.SDL_RaiseWindow(w);
}

/// The game's window, for a tracker window to open beside.
pub fn gameWindow() ?*c.SDL_Window {
    return g_window;
}

fn HandleGamepadInput(button: c_int, pressed: bool) void {
    const bit = @as(u32, 1) << @intCast(button);
    if ((g_gamepad_modifiers & bit != 0) == pressed)
        return;
    g_gamepad_modifiers ^= bit;
    // The built-in randomizer's tracker can have a trigger, to bring it up
    // over the whole picture; it's no button of the SNES pad's.
    if (button == kGamepadBtn_L2 or button == kGamepadBtn_R2) {
        if (pressed and tracker_native.trigger(button == kGamepadBtn_R2)) {
            g_gamepad_last_cmd[@intCast(button)] = 0;
            return;
        }
    }
    if (pressed)
        g_gamepad_last_cmd[@intCast(button)] = @intCast(FindCmdForGamepadButton(button, g_gamepad_modifiers));
    if (g_gamepad_last_cmd[@intCast(button)] != 0)
        HandleCommand(g_gamepad_last_cmd[@intCast(button)], pressed);
}

/// The volume keys step the Volume setting itself, 5% at a time, so they and
/// the settings screens always agree. They don't save it; the settings do.
fn HandleVolumeAdjustment(volume_adjustment: c_int) void {
    // Upstream can drive the Windows system volume mixer from here
    // instead. This port always adjusts its own mix, on every platform.
    const v: c_int = config.g_config.volume;
    config.g_config.volume = @intCast(intMin(intMax(0, v + volume_adjustment * 5), 100));
    applyVolume();
    _ = printf("[Volume]=%i%%\n", @as(c_int, config.g_config.volume));
}

/// Puts the Volume setting into the mix, which takes it straight away: the
/// audio stream scales whatever goes through it from the next buffer on.
pub fn applyVolume() void {
    ApplyAudioVolume();
}

/// The volume used to be folded into each callback by SDL_MixAudioFormat. SDL3
/// scales the stream itself, with 1.0 meaning untouched samples.
fn ApplyAudioVolume() void {
    if (g_audio_stream) |stream|
        _ = c.SDL_SetAudioStreamGain(stream, @as(f32, @floatFromInt(@min(config.g_config.volume, 100))) / 100);
}

/// Approximates atan2(y, x) normalized to the [0,4) range
/// with a maximum error of 0.1620 degrees
/// normalized_atan(x) ~ (b x + x^2) / (1 + 2 b x + x^2)
fn ApproximateAtan2(y: f32, x: f32) f32 {
    const sign_mask: u32 = 0x80000000;
    const b: f32 = 0.596227;
    // Extract the sign bits
    const ux_s = sign_mask & @as(u32, @bitCast(x));
    const uy_s = sign_mask & @as(u32, @bitCast(y));
    // Determine the quadrant offset
    const q: f32 = @floatFromInt((~ux_s & uy_s) >> 29 | ux_s >> 30);
    // Calculate the arctangent in the first quadrant
    var bxy_a = b * x * y;
    if (bxy_a < 0.0) bxy_a = -bxy_a; // avoid fabs
    const num = bxy_a + y * y;
    const atan_1q = num / (x * x + bxy_a + num + 0.000001);
    // Translate it to the proper quadrant
    const uatan_2q = (ux_s ^ uy_s) | @as(u32, @bitCast(atan_1q));
    return q + @as(f32, @bitCast(uatan_2q));
}

const kSegmentToButtons = [8]u8{
    1 << 4, // 0 = up
    1 << 4 | 1 << 7, // 1 = up, right
    1 << 7, // 2 = right
    1 << 7 | 1 << 5, // 3 = right, down
    1 << 5, // 4 = down
    1 << 5 | 1 << 6, // 5 = down, left
    1 << 6, // 6 = left
    1 << 6 | 1 << 4, // 7 = left, up
};

var last_gamepad_id: c.SDL_JoystickID = 0;
var last_x: c_int = 0;
var last_y: c_int = 0;

fn HandleGamepadAxisInput(gamepad_id: c.SDL_JoystickID, axis: u8, value: i16) void {
    if (axis == c.SDL_GAMEPAD_AXIS_LEFTX or axis == c.SDL_GAMEPAD_AXIS_LEFTY) {
        // ignore other gamepads unless they have a big input
        if (last_gamepad_id != gamepad_id) {
            if (value > -16000 and value < 16000)
                return;
            last_gamepad_id = gamepad_id;
            last_x = 0;
            last_y = 0;
        }
        if (axis == c.SDL_GAMEPAD_AXIS_LEFTX) last_x = value else last_y = value;
        var buttons: u8 = 0;
        if (stickPastDeadzone(last_x, last_y)) {
            // in the non deadzone part, divide the circle into eight 45 degree
            // segments rotated by 22.5 degrees that control which direction to move.
            const angle = segmentAngle(@floatFromInt(last_y), @floatFromInt(last_x));
            buttons = kSegmentToButtons[(angle +% 16 +% 64) >> 5];
        }
        g_gamepad_buttons = buttons;
    } else if (axis == c.SDL_GAMEPAD_AXIS_LEFT_TRIGGER or axis == c.SDL_GAMEPAD_AXIS_RIGHT_TRIGGER) {
        if (value < 12000 or value >= 16000) // hysteresis
            HandleGamepadInput(if (axis == c.SDL_GAMEPAD_AXIS_LEFT_TRIGGER) kGamepadBtn_L2 else kGamepadBtn_R2, value >= 12000);
    }
}

/// Squared in 64 bits: a stick pinned to (-32768, -32768) sums to exactly 2^31,
/// one past what a c_int holds, and safe builds panic on it (issue #4).
fn stickPastDeadzone(x: c_int, y: c_int) bool {
    const x2 = @as(i64, x) * x;
    const y2 = @as(i64, y) * y;
    return x2 + y2 >= 10000 * 10000;
}

/// The C rounds the [0,4) angle into a byte; 4.0 wraps to 0 exactly as the
/// (uint8)(int) cast pair does.
fn segmentAngle(y: f32, x: f32) u8 {
    const v = ApproximateAtan2(y, x) * 64.0 + 0.5;
    const i: i32 = @intFromFloat(v);
    return @truncate(@as(u32, @bitCast(i)));
}

fn LoadRom(filename: [*:0]const u8) bool {
    var length: usize = 0;
    const file = util.ReadWholeFile(filename, &length) orelse Die("Failed to read file");
    const result = emu.EmuInitialize(file, length);
    free(file);
    return result;
}

fn ParseLinkGraphics(file: [*]const u8, length: usize) bool {
    if (length < 27 or !std.mem.eql(u8, file[0..4], "ZSPR"))
        return false;
    const pixel_offs = std.mem.readInt(u32, file[9..13], .little);
    const pixel_length = std.mem.readInt(u16, file[13..15], .little);
    const palette_offs = std.mem.readInt(u32, file[15..19], .little);
    const palette_length = std.mem.readInt(u16, file[19..21], .little);
    if (@as(u64, pixel_offs) + pixel_length > length or
        @as(u64, palette_offs) + palette_length > length or
        pixel_length != 0x7000)
        return false;
    if (g_asset_sizes[81] != 150 or g_asset_sizes[57] != 0x7000)
        Die("ParseLinkGraphics: Invalid asset sizes");
    @memcpy(assetPtr(57)[0..0x7000], (file + pixel_offs)[0..0x7000]);
    if (palette_length >= 120)
        @memcpy(assetPtr(81)[0..120], (file + palette_offs)[0..120]);
    if (palette_length >= 124)
        @memcpy(@as([*]u8, @ptrCast(&kGlovesColor))[0..4], (file + palette_offs + 120)[0..4]);
    return true;
}

fn LoadLinkGraphics() void {
    if (config.g_config.link_graphics) |lg| {
        std.debug.print("Loading Link Graphics: {s}\n", .{lg});
        var length: usize = 0;
        const file = util.ReadWholeFile(lg, &length);
        if (file == null or !ParseLinkGraphics(file.?, length))
            Die("Unable to load file");
        free(file);
    }
}

const kAssetsSig = @import("asset_pack.zig").kGameHeader;

fn LoadAssets() void {
    var length: usize = 0;
    var data = util.ReadWholeFile("zelda3_assets.dat", &length);
    if (data == null) {
        var bps_length: usize = 0;
        var bps_src_length: usize = 0;
        const bps = util.ReadWholeFile("zelda3_assets.bps", &bps_length) orelse
            Die("Failed to read zelda3_assets.dat. Please see the README for information about how you get this file.");
        const bps_src = util.ReadWholeFile("zelda3.sfc", &bps_src_length) orelse
            Die("Missing file: zelda3.sfc");
        data = util.ApplyBps(bps_src, bps_src_length, bps, bps_length, &length);
        if (data == null)
            Die("Unable to apply zelda3_assets.bps. Please make sure you got the right version of 'zelda3.sfc'");
    }
    const d = data.?;

    if (length < 16 + 32 + 32 + 8 + kNumberOfAssets * 4 or
        !std.mem.eql(u8, d[0..48], &kAssetsSig) or
        std.mem.readInt(u32, d[80..84], .little) != kNumberOfAssets)
        Die("Invalid assets file");

    var offset: u32 = 88 + kNumberOfAssets * 4 + std.mem.readInt(u32, d[84..88], .little);

    for (0..kNumberOfAssets) |i| {
        const size = std.mem.readInt(u32, d[88 + i * 4 ..][0..4], .little);
        offset = (offset + 3) & ~@as(u32, 3);
        if (@as(u64, offset) + size > length)
            Die("Assets file corruption");
        g_asset_sizes[i] = size;
        g_asset_ptrs[i] = d + offset;
        offset += size;
    }

    if (config.g_config.features0 & kFeatures0_DimFlashes != 0) { // patch dungeon floor palettes
        const pal: [*]align(1) u16 = @ptrCast(assetPtr(79));
        pal[0x484] = 0x70;
        pal[0x485] = 0x95;
        pal[0x486] = 0x57;
    }
}

pub export fn FindInAssetArray(asset: c_int, idx: c_int) callconv(.c) MemBlk {
    return util.FindIndexInMemblk(MemBlk{
        .ptr = g_asset_ptrs[@intCast(asset)],
        .size = g_asset_sizes[@intCast(asset)],
    }, @intCast(idx));
}

const testing = std.testing;

test "the key command enum matches the C numbering" {
    try testing.expectEqual(0, kKeys_Null);
    try testing.expectEqual(1, kKeys_Controls);
    try testing.expectEqual(12, kKeys_Controls_Last);
    try testing.expectEqual(13, kKeys_Load);
    try testing.expectEqual(32, kKeys_Load_Last);
    try testing.expectEqual(33, kKeys_Save);
    try testing.expectEqual(53, kKeys_Replay);
    try testing.expectEqual(73, kKeys_LoadRef);
    try testing.expectEqual(93, kKeys_ReplayRef);
    try testing.expectEqual(113, kKeys_CheatLife);
    try testing.expectEqual(123, kKeys_Turbo);
    try testing.expectEqual(130, kKeys_VolumeDown);
    try testing.expectEqual(131, kKeys_Total);
}

test "gamepad buttons map onto the SDL gamepad enum" {
    try testing.expectEqual(kGamepadBtn_A, RemapSdlButton(c.SDL_GAMEPAD_BUTTON_SOUTH));
    try testing.expectEqual(kGamepadBtn_DpadRight, RemapSdlButton(c.SDL_GAMEPAD_BUTTON_DPAD_RIGHT));
    try testing.expectEqual(kGamepadBtn_R1, RemapSdlButton(c.SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER));
    // Anything unknown is rejected rather than mapped.
    try testing.expectEqual(-1, RemapSdlButton(200));
    try testing.expectEqual(17, kGamepadBtn_Count);
}

test "the approximate atan2 tracks the real one" {
    // Normalized to [0,4) instead of radians, so scale before comparing.
    const cases = [_][2]f32{
        .{ 1, 0 },  .{ 1, 1 },   .{ 0, 1 },   .{ -1, 1 },
        .{ -1, 0 }, .{ -1, -1 }, .{ 0, -1 },  .{ 1, -1 },
        .{ 3, 4 },  .{ -7, 2 },  .{ 100, 5 }, .{ -3, -9 },
    };
    for (cases) |yx| {
        const y = yx[0];
        const x = yx[1];
        const got = ApproximateAtan2(y, x);
        var want = std.math.atan2(y, x) / (std.math.pi / 2.0);
        if (want < 0) want += 4.0;
        const diff = @abs(got - want);
        // The comment promises 0.1620 degrees; 4 units == 360 degrees.
        try testing.expect(@min(diff, 4.0 - diff) < 0.0025);
    }
}

test "stick angles fall into the eight movement segments" {
    // Up on a gamepad is negative y, and the table's entry 0 is up.
    try testing.expectEqual(@as(u8, 1 << 4), kSegmentToButtons[0]);
    try testing.expectEqual(@as(u8, 1 << 7), kSegmentToButtons[2]);
    try testing.expectEqual(@as(u8, 1 << 5), kSegmentToButtons[4]);
    try testing.expectEqual(@as(u8, 1 << 6), kSegmentToButtons[6]);
    // Every segment sets one or two direction bits and nothing else.
    for (kSegmentToButtons) |b| {
        try testing.expect(b & 0x0f == 0);
        const n = @popCount(b);
        try testing.expect(n == 1 or n == 2);
    }
    // The rotation puts a pure axis reading in the middle of its segment.
    const idx = (segmentAngle(0, 32000) +% 16 +% 64) >> 5;
    try testing.expectEqual(@as(u8, 1 << 7), kSegmentToButtons[idx]); // right
}

test "a stick pinned to a corner clears the deadzone without overflowing" {
    // Issue #4: some pads report the full -32768 on both axes up-left.
    try testing.expect(stickPastDeadzone(-32768, -32768));
    try testing.expect(stickPastDeadzone(32767, -32768));
    try testing.expect(stickPastDeadzone(10000, 0));
    try testing.expect(!stickPastDeadzone(7000, 7000));
    try testing.expect(!stickPastDeadzone(0, 0));
    const idx = (segmentAngle(-32768, -32768) +% 16 +% 64) >> 5;
    try testing.expectEqual(@as(u8, 1 << 6 | 1 << 4), kSegmentToButtons[idx]); // up-left
}

test "the keyboard remap covers every control key" {
    try testing.expectEqual(13, kKbdRemap.len);
    // Entries index joypad bits, so none may exceed 11.
    for (kKbdRemap) |v|
        try testing.expect(v <= 11);
}

test "the digit font holds ten 10-row glyphs" {
    try testing.expectEqual(100, kFont.len);
    // '1' is a narrow glyph and '0' is a ring; spot-check both.
    try testing.expectEqual(@as(u8, 0x1c), kFont[0]);
    try testing.expectEqual(@as(u8, 0x7e), kFont[19]);
}

test "rendering a digit lights the pixels its glyph names" {
    const pitch = 64 * @sizeOf(u32);
    var fb: [pitch * 16]u8 = @splat(0);
    RenderDigit(&fb, pitch, 1, 0xffffff, false);
    // Row 0 of '1' is 0x18 == bits 3 and 4.
    const row0: [*]align(1) u32 = @ptrCast(&fb);
    try testing.expectEqual(@as(u32, 0), row0[2]);
    try testing.expectEqual(@as(u32, 0xffffff), row0[3]);
    try testing.expectEqual(@as(u32, 0xffffff), row0[4]);
    try testing.expectEqual(@as(u32, 0), row0[5]);
    // Last row is 0x7e == bits 1..6.
    const row9: [*]align(1) u32 = @ptrCast(fb[pitch * 9 ..]);
    try testing.expectEqual(@as(u32, 0), row9[0]);
    try testing.expectEqual(@as(u32, 0xffffff), row9[1]);
    try testing.expectEqual(@as(u32, 0xffffff), row9[6]);
    try testing.expectEqual(@as(u32, 0), row9[7]);
}

test "the assets signature is the 48 bytes the loader checks" {
    try testing.expectEqual(48, kAssetsSig.len);
    try testing.expectEqualSlices(u8, "Zelda3_v0     \n", kAssetsSig[0..15]);
    try testing.expectEqual(@as(u8, 0), kAssetsSig[15]);
    try testing.expectEqual(@as(u8, 207), kAssetsSig[47]);
}

test "the frame delay pattern averages to 60 fps" {
    const delays = [3]u8{ 17, 17, 16 };
    var total: u32 = 0;
    for (delays) |d| total += d;
    try testing.expectEqual(50, total); // 3 frames per 50ms == 60fps
}
