//! SDL3's API, the part of it the game uses, implemented on SDL2.
//!
//! The Switch only has SDL2 (devkitPro packages no SDL3), and the game is
//! written against SDL3. With -Dsdl2 this file is what `@import("sdl_c")`
//! resolves to: types and constants come straight from SDL3's own headers, so
//! events, enums and structs look exactly as they do on SDL3, and every
//! function below turns an SDL3 call into the SDL2 one.
//!
//! When the game starts using an SDL function this file doesn't have, the
//! -Dsdl2 build stops with "no member named ...". That's the to-do list.
//!
//! Conventions that differ between the two and are fixed up at the boundary:
//! - SDL3 joystick and display IDs start at 1 with 0 meaning none. SDL2 instance
//!   IDs and display indices start at 0. Here an SDL3 ID is the SDL2 one plus 1.
//! - SDL3 returns bool for success; SDL2 mostly returns 0 or a negative error.
//! - SDL3 reports gamepad buttons by position. SDL2 swaps A/B and X/Y on
//!   Nintendo controllers unless SDL_GAMECONTROLLER_USE_BUTTON_LABELS is off,
//!   which SDL_Init turns off.
const std = @import("std");
const s3 = @import("sdl3");
const s2 = @import("sdl2");
const debug_font = @import("debug_font.zig");
const gles = @import("gles.zig");

const is_switch = @import("builtin").os.tag == .freestanding;

// Opaque handles are SDL2's own; SDL3's would only be pointers to nothing.
pub const SDL_Window = s2.SDL_Window;
pub const SDL_Renderer = s2.SDL_Renderer;
pub const SDL_Texture = s2.SDL_Texture;
pub const SDL_Surface = s2.SDL_Surface;
pub const SDL_Gamepad = s2.SDL_GameController;
pub const SDL_Mutex = s2.SDL_mutex;

fn ok(result: c_int) bool {
    return result == 0;
}

// ------------------------------------------------------------------- core

pub fn SDL_Init(flags: s3.SDL_InitFlags) bool {
    _ = s2.SDL_SetHint(s2.SDL_HINT_GAMECONTROLLER_USE_BUTTON_LABELS, "0");
    s2.SDL_SetMainReady();
    var f: u32 = 0;
    if (flags & s3.SDL_INIT_VIDEO != 0) f |= s2.SDL_INIT_VIDEO;
    if (flags & s3.SDL_INIT_AUDIO != 0) f |= s2.SDL_INIT_AUDIO;
    if (flags & s3.SDL_INIT_GAMEPAD != 0) f |= s2.SDL_INIT_GAMECONTROLLER;
    if (!ok(s2.SDL_Init(f))) return false;
    // SDL2 starts out taking typed text and SDL3 doesn't. On the Switch that
    // would have the keyboard up over the game.
    if (f & s2.SDL_INIT_VIDEO != 0) s2.SDL_StopTextInput();
    return true;
}

/// Only ever asked for audio, beside what SDL_Init started.
pub fn SDL_InitSubSystem(flags: s3.SDL_InitFlags) bool {
    return ok(s2.SDL_InitSubSystem(if (flags & s3.SDL_INIT_AUDIO != 0) s2.SDL_INIT_AUDIO else 0));
}

pub fn SDL_QuitSubSystem(flags: s3.SDL_InitFlags) void {
    s2.SDL_QuitSubSystem(if (flags & s3.SDL_INIT_AUDIO != 0) s2.SDL_INIT_AUDIO else 0);
}

pub fn SDL_Quit() void {
    if (is_switch) stepRumble(true);
    s2.SDL_Quit();
}

pub fn SDL_GetError() [*c]const u8 {
    return s2.SDL_GetError();
}

pub fn SDL_free(mem: ?*anyopaque) void {
    s2.SDL_free(mem);
}

pub fn SDL_getenv(name: [*c]const u8) [*c]const u8 {
    return s2.SDL_getenv(name);
}

pub fn SDL_Delay(ms: u32) void {
    s2.SDL_Delay(ms);
}

pub fn SDL_GetTicks() u64 {
    return s2.SDL_GetTicks64();
}

pub fn SDL_GetPerformanceCounter() u64 {
    return s2.SDL_GetPerformanceCounter();
}

pub fn SDL_GetPerformanceFrequency() u64 {
    return s2.SDL_GetPerformanceFrequency();
}

/// SDL2 has no hint for the audio buffer size; it goes in the AudioSpec.
var g_audio_sample_frames: u16 = 0;

pub fn SDL_SetHint(name: [*c]const u8, value: [*c]const u8) bool {
    if (std.mem.eql(u8, std.mem.span(name), s3.SDL_HINT_AUDIO_DEVICE_SAMPLE_FRAMES)) {
        g_audio_sample_frames = std.fmt.parseInt(u16, std.mem.span(value), 10) catch 0;
        return true;
    }
    return s2.SDL_SetHint(name, value) != 0;
}

pub fn SDL_ResetHint(name: [*c]const u8) bool {
    return s2.SDL_ResetHint(name) != 0;
}

pub fn SDL_OpenURL(url: [*c]const u8) bool {
    return ok(s2.SDL_OpenURL(url));
}

pub fn SDL_GetClipboardText() [*c]u8 {
    return s2.SDL_GetClipboardText();
}

pub fn SDL_SetClipboardText(text: [*c]const u8) bool {
    return ok(s2.SDL_SetClipboardText(text));
}

/// SDL3 owns the string it hands back; SDL2's has to be freed. Keeping the
/// first one for the life of the program gives SDL3's behavior.
var g_base_path: [*c]u8 = null;

pub fn SDL_GetBasePath() [*c]const u8 {
    if (g_base_path == null) g_base_path = s2.SDL_GetBasePath();
    return g_base_path;
}

pub fn SDL_GetPrefPath(org: [*c]const u8, app: [*c]const u8) [*c]u8 {
    return s2.SDL_GetPrefPath(org, app);
}

pub fn SDL_CreateMutex() ?*SDL_Mutex {
    return s2.SDL_CreateMutex();
}

pub fn SDL_DestroyMutex(mutex: ?*SDL_Mutex) void {
    s2.SDL_DestroyMutex(mutex);
}

pub fn SDL_LockMutex(mutex: ?*SDL_Mutex) void {
    _ = s2.SDL_LockMutex(mutex);
}

pub fn SDL_UnlockMutex(mutex: ?*SDL_Mutex) void {
    _ = s2.SDL_UnlockMutex(mutex);
}

// SDL3 properties are a big keyed store. The game asks one thing of a pad's,
// nothing SDL2 can answer of a renderer's, and fills in a few of its own to
// open a window with. A pad's ID is its slot plus one; the game's own start
// past those.

const Prop = struct {
    name: []const u8 = "",
    number: i64 = 0,
    pointer: ?*anyopaque = null,
};

const PropSet = struct { used: bool = false, n: usize = 0, props: [12]Prop = undefined };

const kFirstOwnSet = 100;
var g_prop_sets: [4]PropSet = @splat(.{});

pub fn SDL_CreateProperties() s3.SDL_PropertiesID {
    for (&g_prop_sets, 0..) |*set, i| {
        if (set.used) continue;
        set.used = true;
        set.n = 0;
        return @intCast(kFirstOwnSet + i);
    }
    return 0;
}

pub fn SDL_DestroyProperties(props: s3.SDL_PropertiesID) void {
    if (propSet(props)) |set| set.used = false;
}

fn propSet(id: s3.SDL_PropertiesID) ?*PropSet {
    if (id < kFirstOwnSet or id >= kFirstOwnSet + g_prop_sets.len) return null;
    return &g_prop_sets[id - kFirstOwnSet];
}

fn prop(id: s3.SDL_PropertiesID, name: []const u8) ?*Prop {
    const set = propSet(id) orelse return null;
    for (set.props[0..set.n]) |*p| if (std.mem.eql(u8, p.name, name)) return p;
    return null;
}

fn setProp(id: s3.SDL_PropertiesID, p: Prop) bool {
    if (prop(id, p.name)) |old| {
        old.* = p;
        return true;
    }
    const set = propSet(id) orelse return false;
    if (set.n == set.props.len) return false;
    set.props[set.n] = p;
    set.n += 1;
    return true;
}

/// The names and strings are all constants of the game's, so they're kept by
/// address.
pub fn SDL_SetStringProperty(props: s3.SDL_PropertiesID, name: [*c]const u8, value: [*c]const u8) bool {
    return setProp(props, .{ .name = std.mem.span(name), .pointer = @ptrCast(@constCast(value)) });
}

pub fn SDL_SetPointerProperty(props: s3.SDL_PropertiesID, name: [*c]const u8, value: ?*anyopaque) bool {
    return setProp(props, .{ .name = std.mem.span(name), .pointer = value });
}

pub fn SDL_SetNumberProperty(props: s3.SDL_PropertiesID, name: [*c]const u8, value: i64) bool {
    return setProp(props, .{ .name = std.mem.span(name), .number = value });
}

pub fn SDL_SetBooleanProperty(props: s3.SDL_PropertiesID, name: [*c]const u8, value: bool) bool {
    return setProp(props, .{ .name = std.mem.span(name), .number = @intFromBool(value) });
}

pub fn SDL_GetFloatProperty(props: s3.SDL_PropertiesID, name: [*c]const u8, default_value: f32) f32 {
    _ = .{ props, name };
    return default_value;
}

var g_prop_pads: [16]?*SDL_Gamepad = @splat(null);

pub fn SDL_GetGamepadProperties(gamepad: ?*SDL_Gamepad) s3.SDL_PropertiesID {
    for (&g_prop_pads, 0..) |*slot, i| {
        if (slot.* == gamepad or slot.* == null) {
            slot.* = gamepad;
            return @intCast(i + 1);
        }
    }
    return 0;
}

/// The renderer and the texture asked about last. The game asks for their
/// properties and reads them in the same breath.
const kRendererSet = 50;
const kTextureSet = 51;
var g_prop_renderer: ?*SDL_Renderer = null;
var g_prop_texture: ?*SDL_Texture = null;

pub fn SDL_GetRendererProperties(renderer: ?*SDL_Renderer) s3.SDL_PropertiesID {
    g_prop_renderer = renderer;
    return kRendererSet;
}

pub fn SDL_GetBooleanProperty(props: s3.SDL_PropertiesID, name: [*c]const u8, default_value: bool) bool {
    if (props == 0 or props > g_prop_pads.len) return default_value;
    if (std.mem.eql(u8, std.mem.span(name), s3.SDL_PROP_GAMEPAD_CAP_RUMBLE_BOOLEAN))
        return is_switch or s2.SDL_GameControllerHasRumble(g_prop_pads[props - 1]) != 0;
    return default_value;
}

/// Asked for the renderer's GPU device, which is gles.zig's when it can run
/// the game's shaders, and for a texture as the GPU knows it, which is the
/// same one.
pub fn SDL_GetPointerProperty(props: s3.SDL_PropertiesID, name: [*c]const u8, default_value: ?*anyopaque) ?*anyopaque {
    const n = std.mem.span(name);
    if (props == kRendererSet and std.mem.eql(u8, n, s3.SDL_PROP_RENDERER_GPU_DEVICE_POINTER))
        return if (g_prop_renderer) |r| @ptrCast(gles.device(r)) else default_value;
    if (props == kTextureSet and std.mem.eql(u8, n, s3.SDL_PROP_TEXTURE_GPU_TEXTURE_POINTER)) return g_prop_texture;
    return default_value;
}

// ----------------------------------------------------------------- windows

// SDL3 builds its window flags with SDL_UINT64_C, which translate-c can't
// follow for every target, so these are written out. They're SDL3's ABI.
pub const SDL_WINDOW_FULLSCREEN: u64 = 0x1;
pub const SDL_WINDOW_OPENGL: u64 = 0x2;
pub const SDL_WINDOW_HIDDEN: u64 = 0x8;
pub const SDL_WINDOW_BORDERLESS: u64 = 0x10;
pub const SDL_WINDOW_RESIZABLE: u64 = 0x20;
pub const SDL_WINDOW_MINIMIZED: u64 = 0x40;
pub const SDL_WINDOW_MAXIMIZED: u64 = 0x80;
pub const SDL_WINDOW_HIGH_PIXEL_DENSITY: u64 = 0x2000;

const window_flag_map = [_]struct { u64, u32 }{
    .{ SDL_WINDOW_OPENGL, s2.SDL_WINDOW_OPENGL },
    .{ SDL_WINDOW_HIDDEN, s2.SDL_WINDOW_HIDDEN },
    .{ SDL_WINDOW_BORDERLESS, s2.SDL_WINDOW_BORDERLESS },
    .{ SDL_WINDOW_RESIZABLE, s2.SDL_WINDOW_RESIZABLE },
    .{ SDL_WINDOW_MINIMIZED, s2.SDL_WINDOW_MINIMIZED },
    .{ SDL_WINDOW_MAXIMIZED, s2.SDL_WINDOW_MAXIMIZED },
    .{ SDL_WINDOW_HIGH_PIXEL_DENSITY, s2.SDL_WINDOW_ALLOW_HIGHDPI },
};

/// Whether fullscreen means a real display mode (SDL_SetWindowFullscreenMode
/// was given one) or SDL3's default borderless desktop fullscreen.
var g_exclusive_fullscreen = false;

fn fullscreenFlag() u32 {
    return if (g_exclusive_fullscreen) s2.SDL_WINDOW_FULLSCREEN else s2.SDL_WINDOW_FULLSCREEN_DESKTOP;
}

fn windowFlagsTo2(flags: u64) u32 {
    var out: u32 = 0;
    if (flags & SDL_WINDOW_FULLSCREEN != 0) out |= fullscreenFlag();
    for (window_flag_map) |m| {
        if (flags & m[0] != 0) out |= m[1];
    }
    return out;
}

/// The Switch has the one window, the size of the screen it's on: 720p in
/// the hand, 1080p in the dock. SDL2 sees to it being docked and undocked
/// later, so long as the window's resizable, but starts out at 1080p
/// wherever it is. No other size or fullscreen means anything there.
fn switchWindow(title: [*c]const u8) ?*SDL_Window {
    const docked = nx_docked();
    return s2.SDL_CreateWindow(title, 0, 0, if (docked) 1920 else 1280, if (docked) 1080 else 720, s2.SDL_WINDOW_RESIZABLE);
}
extern fn nx_docked() callconv(.c) bool;

pub fn SDL_CreateWindow(title: [*c]const u8, w: c_int, h: c_int, flags: s3.SDL_WindowFlags) ?*SDL_Window {
    if (is_switch) return switchWindow(title);
    const undefined_pos = 0x1FFF0000;
    return s2.SDL_CreateWindow(title, undefined_pos, undefined_pos, w, h, windowFlagsTo2(flags));
}

pub fn SDL_CreateWindowWithProperties(props: s3.SDL_PropertiesID) ?*SDL_Window {
    const num = struct {
        fn f(id: s3.SDL_PropertiesID, name: []const u8, default: i64) i64 {
            return if (prop(id, name)) |p| p.number else default;
        }
    }.f;
    const centered = 0x2FFF0000;
    const title: [*c]const u8 = if (prop(props, s3.SDL_PROP_WINDOW_CREATE_TITLE_STRING)) |p| @ptrCast(p.pointer) else "";
    if (is_switch) return switchWindow(title);
    return s2.SDL_CreateWindow(
        title,
        @intCast(num(props, s3.SDL_PROP_WINDOW_CREATE_X_NUMBER, centered)),
        @intCast(num(props, s3.SDL_PROP_WINDOW_CREATE_Y_NUMBER, centered)),
        @intCast(num(props, s3.SDL_PROP_WINDOW_CREATE_WIDTH_NUMBER, 0)),
        @intCast(num(props, s3.SDL_PROP_WINDOW_CREATE_HEIGHT_NUMBER, 0)),
        windowFlagsTo2(@intCast(num(props, s3.SDL_PROP_WINDOW_CREATE_FLAGS_NUMBER, 0))),
    );
}

pub fn SDL_ShowWindow(window: ?*SDL_Window) bool {
    s2.SDL_ShowWindow(window);
    return true;
}

pub fn SDL_RaiseWindow(window: ?*SDL_Window) bool {
    s2.SDL_RaiseWindow(window);
    return true;
}

pub fn SDL_RestoreWindow(window: ?*SDL_Window) bool {
    s2.SDL_RestoreWindow(window);
    return true;
}

pub fn SDL_SetWindowMinimumSize(window: ?*SDL_Window, w: c_int, h: c_int) bool {
    if (is_switch) return true;
    s2.SDL_SetWindowMinimumSize(window, w, h);
    return true;
}

pub fn SDL_SetWindowResizable(window: ?*SDL_Window, resizable: bool) bool {
    if (is_switch) return true;
    s2.SDL_SetWindowResizable(window, @intFromBool(resizable));
    return true;
}

pub fn SDL_GetWindowPosition(window: ?*SDL_Window, x: [*c]c_int, y: [*c]c_int) bool {
    s2.SDL_GetWindowPosition(window, x, y);
    return true;
}

pub fn SDL_GetWindowPixelDensity(window: ?*SDL_Window) f32 {
    var w: c_int = 0;
    var pw: c_int = 0;
    s2.SDL_GetWindowSize(window, &w, null);
    s2.SDL_GetWindowSizeInPixels(window, &pw, null);
    if (w <= 0 or pw <= 0) return 1;
    return @as(f32, @floatFromInt(pw)) / @as(f32, @floatFromInt(w));
}

/// SDL2 has no say on how big things should be on a display, so they're the
/// size they are.
pub fn SDL_GetDisplayContentScale(display: s3.SDL_DisplayID) f32 {
    _ = display;
    return 1;
}

pub fn SDL_GetWindowDisplayScale(window: ?*SDL_Window) f32 {
    return SDL_GetWindowPixelDensity(window);
}

pub fn SDL_DestroyWindow(window: ?*SDL_Window) void {
    s2.SDL_DestroyWindow(window);
}

pub fn SDL_GetWindowFlags(window: ?*SDL_Window) s3.SDL_WindowFlags {
    const flags = s2.SDL_GetWindowFlags(window);
    // Both fullscreen kinds include SDL2's 0x1 bit.
    var out: u64 = if (flags & s2.SDL_WINDOW_FULLSCREEN != 0) SDL_WINDOW_FULLSCREEN else 0;
    for (window_flag_map) |m| {
        if (flags & m[1] != 0) out |= m[0];
    }
    return out;
}

pub fn SDL_GetWindowID(window: ?*SDL_Window) s3.SDL_WindowID {
    return s2.SDL_GetWindowID(window);
}

pub fn SDL_SetWindowTitle(window: ?*SDL_Window, title: [*c]const u8) bool {
    s2.SDL_SetWindowTitle(window, title);
    return true;
}

pub fn SDL_SetWindowSize(window: ?*SDL_Window, w: c_int, h: c_int) bool {
    if (is_switch) return true;
    s2.SDL_SetWindowSize(window, w, h);
    return true;
}

pub fn SDL_SetWindowPosition(window: ?*SDL_Window, x: c_int, y: c_int) bool {
    s2.SDL_SetWindowPosition(window, x, y);
    return true;
}

pub fn SDL_GetWindowSize(window: ?*SDL_Window, w: [*c]c_int, h: [*c]c_int) bool {
    s2.SDL_GetWindowSize(window, w, h);
    return true;
}

pub fn SDL_GetWindowSizeInPixels(window: ?*SDL_Window, w: [*c]c_int, h: [*c]c_int) bool {
    s2.SDL_GetWindowSizeInPixels(window, w, h);
    return true;
}

pub fn SDL_GetWindowBordersSize(window: ?*SDL_Window, top: [*c]c_int, left: [*c]c_int, bottom: [*c]c_int, right: [*c]c_int) bool {
    return ok(s2.SDL_GetWindowBordersSize(window, top, left, bottom, right));
}

pub fn SDL_SetWindowBordered(window: ?*SDL_Window, bordered: bool) bool {
    s2.SDL_SetWindowBordered(window, @intFromBool(bordered));
    return true;
}

pub fn SDL_SetWindowFullscreen(window: ?*SDL_Window, fullscreen: bool) bool {
    if (is_switch) return true;
    return ok(s2.SDL_SetWindowFullscreen(window, if (fullscreen) fullscreenFlag() else 0));
}

pub fn SDL_SetWindowFullscreenMode(window: ?*SDL_Window, mode: [*c]const s3.SDL_DisplayMode) bool {
    if (mode == null) {
        g_exclusive_fullscreen = false;
        return true;
    }
    const m2 = s2.SDL_DisplayMode{
        .format = mode.*.format,
        .w = mode.*.w,
        .h = mode.*.h,
        .refresh_rate = @intFromFloat(@round(mode.*.refresh_rate)),
    };
    g_exclusive_fullscreen = true;
    return ok(s2.SDL_SetWindowDisplayMode(window, &m2));
}

pub const SDL_HitTest = ?*const fn (win: ?*SDL_Window, area: [*c]const s3.SDL_Point, data: ?*anyopaque) callconv(.c) s3.SDL_HitTestResult;

/// The callback's arguments and results line up with SDL2's, value for value.
pub fn SDL_SetWindowHitTest(window: ?*SDL_Window, callback: SDL_HitTest, callback_data: ?*anyopaque) bool {
    return ok(s2.SDL_SetWindowHitTest(window, @ptrCast(callback), callback_data));
}

pub fn SDL_GetDisplayForWindow(window: ?*SDL_Window) s3.SDL_DisplayID {
    const index = s2.SDL_GetWindowDisplayIndex(window);
    return if (index < 0) 0 else @intCast(index + 1);
}

pub fn SDL_GetPrimaryDisplay() s3.SDL_DisplayID {
    return 1;
}

pub fn SDL_GetDisplays(count: [*c]c_int) [*c]s3.SDL_DisplayID {
    const n: usize = @intCast(@max(s2.SDL_GetNumVideoDisplays(), 0));
    const list: [*]s3.SDL_DisplayID = @ptrCast(@alignCast(s2.SDL_malloc((n + 1) * @sizeOf(s3.SDL_DisplayID)) orelse return null));
    for (0..n) |i| list[i] = @intCast(i + 1);
    list[n] = 0;
    if (count != null) count.* = @intCast(n);
    return list;
}

pub fn SDL_GetDisplayUsableBounds(display: s3.SDL_DisplayID, rect: [*c]s3.SDL_Rect) bool {
    if (display == 0) return false;
    return ok(s2.SDL_GetDisplayUsableBounds(@intCast(display - 1), @ptrCast(rect)));
}

pub fn SDL_GetClosestFullscreenDisplayMode(
    display: s3.SDL_DisplayID,
    w: c_int,
    h: c_int,
    refresh_rate: f32,
    include_high_density_modes: bool,
    closest: [*c]s3.SDL_DisplayMode,
) bool {
    _ = include_high_density_modes;
    if (display == 0) return false;
    const want = s2.SDL_DisplayMode{ .w = w, .h = h, .refresh_rate = @intFromFloat(@round(refresh_rate)) };
    var got: s2.SDL_DisplayMode = .{};
    if (s2.SDL_GetClosestDisplayMode(@intCast(display - 1), &want, &got) == null) return false;
    closest.* = .{
        .displayID = display,
        .format = got.format,
        .w = got.w,
        .h = got.h,
        .pixel_density = 1,
        .refresh_rate = @floatFromInt(got.refresh_rate),
    };
    return true;
}

// ------------------------------------------------------------------- input

pub fn SDL_GetGlobalMouseState(x: [*c]f32, y: [*c]f32) s3.SDL_MouseButtonFlags {
    var ix: c_int = 0;
    var iy: c_int = 0;
    const state = s2.SDL_GetGlobalMouseState(&ix, &iy);
    if (x != null) x.* = @floatFromInt(ix);
    if (y != null) y.* = @floatFromInt(iy);
    return state;
}

pub fn SDL_ShowCursor() bool {
    return s2.SDL_ShowCursor(s2.SDL_ENABLE) >= 0;
}

pub fn SDL_HideCursor() bool {
    return s2.SDL_ShowCursor(s2.SDL_DISABLE) >= 0;
}

pub const SDL_Cursor = s2.SDL_Cursor;

/// The two the game asks for.
pub fn SDL_CreateSystemCursor(id: s3.SDL_SystemCursor) ?*SDL_Cursor {
    return s2.SDL_CreateSystemCursor(if (id == s3.SDL_SYSTEM_CURSOR_POINTER) s2.SDL_SYSTEM_CURSOR_HAND else s2.SDL_SYSTEM_CURSOR_ARROW);
}

pub fn SDL_GetDefaultCursor() ?*SDL_Cursor {
    return s2.SDL_GetDefaultCursor();
}

pub fn SDL_SetCursor(cursor: ?*SDL_Cursor) bool {
    s2.SDL_SetCursor(cursor);
    return true;
}

pub fn SDL_DestroyCursor(cursor: ?*SDL_Cursor) void {
    s2.SDL_FreeCursor(cursor);
}

pub fn SDL_StartTextInput(window: ?*SDL_Window) bool {
    _ = window;
    s2.SDL_StartTextInput();
    return true;
}

pub fn SDL_StopTextInput(window: ?*SDL_Window) bool {
    _ = window;
    s2.SDL_StopTextInput();
    return true;
}

/// Modifier bits are the same in both; SDL3 just stores them in a u16.
pub fn SDL_GetModState() s3.SDL_Keymod {
    return @truncate(s2.SDL_GetModState());
}

/// Keycodes are the same numbers in both (lowercase ASCII, or the scancode
/// with bit 30 set); SDL2 merely keeps them signed.
pub fn SDL_GetKeyFromName(name: [*c]const u8) s3.SDL_Keycode {
    return @bitCast(s2.SDL_GetKeyFromName(name));
}

pub fn SDL_GetKeyName(key: s3.SDL_Keycode) [*c]const u8 {
    return s2.SDL_GetKeyName(@bitCast(key));
}

// ---------------------------------------------------------------- gamepads

fn idFrom2(instance: s2.SDL_JoystickID) s3.SDL_JoystickID {
    return if (instance < 0) 0 else @intCast(instance + 1);
}

/// The device index SDL2 wants for opening, from an SDL3 instance ID.
fn deviceIndex(id: s3.SDL_JoystickID) ?c_int {
    var i: c_int = 0;
    while (i < s2.SDL_NumJoysticks()) : (i += 1) {
        if (idFrom2(s2.SDL_JoystickGetDeviceInstanceID(i)) == id) return i;
    }
    return null;
}

/// SDL3's zero-terminated, SDL_free'd ID list.
fn joystickList(count: [*c]c_int, gamepads_only: bool) [*c]s3.SDL_JoystickID {
    const n: usize = @intCast(@max(s2.SDL_NumJoysticks(), 0));
    const list: [*]s3.SDL_JoystickID = @ptrCast(@alignCast(s2.SDL_malloc((n + 1) * @sizeOf(s3.SDL_JoystickID)) orelse return null));
    var len: usize = 0;
    for (0..n) |i| {
        if (gamepads_only and s2.SDL_IsGameController(@intCast(i)) == 0) continue;
        list[len] = idFrom2(s2.SDL_JoystickGetDeviceInstanceID(@intCast(i)));
        len += 1;
    }
    list[len] = 0;
    if (count != null) count.* = @intCast(len);
    return list;
}

pub fn SDL_GetJoysticks(count: [*c]c_int) [*c]s3.SDL_JoystickID {
    return joystickList(count, false);
}

pub fn SDL_GetGamepads(count: [*c]c_int) [*c]s3.SDL_JoystickID {
    return joystickList(count, true);
}

pub fn SDL_IsGamepad(id: s3.SDL_JoystickID) bool {
    const index = deviceIndex(id) orelse return false;
    return s2.SDL_IsGameController(index) != 0;
}

pub fn SDL_OpenGamepad(id: s3.SDL_JoystickID) ?*SDL_Gamepad {
    const index = deviceIndex(id) orelse return null;
    return s2.SDL_GameControllerOpen(index);
}

pub fn SDL_CloseGamepad(gamepad: ?*SDL_Gamepad) void {
    for (&g_prop_pads) |*slot| {
        if (slot.* == gamepad) slot.* = null;
    }
    s2.SDL_GameControllerClose(gamepad);
}

pub fn SDL_GetGamepadID(gamepad: ?*SDL_Gamepad) s3.SDL_JoystickID {
    return idFrom2(s2.SDL_JoystickInstanceID(s2.SDL_GameControllerGetJoystick(gamepad)));
}

pub fn SDL_GetGamepadFromID(id: s3.SDL_JoystickID) ?*SDL_Gamepad {
    if (id == 0) return null;
    return s2.SDL_GameControllerFromInstanceID(@intCast(id - 1));
}

pub fn SDL_GetGamepadName(gamepad: ?*SDL_Gamepad) [*c]const u8 {
    return s2.SDL_GameControllerName(gamepad);
}

pub fn SDL_GetGamepadType(gamepad: ?*SDL_Gamepad) s3.SDL_GamepadType {
    // The Switch calls them all "Switch Controller" and leaves the type out.
    if (is_switch) return s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_PRO;
    return switch (s2.SDL_GameControllerGetType(gamepad)) {
        s2.SDL_CONTROLLER_TYPE_XBOX360 => s3.SDL_GAMEPAD_TYPE_XBOX360,
        s2.SDL_CONTROLLER_TYPE_XBOXONE => s3.SDL_GAMEPAD_TYPE_XBOXONE,
        s2.SDL_CONTROLLER_TYPE_PS3 => s3.SDL_GAMEPAD_TYPE_PS3,
        s2.SDL_CONTROLLER_TYPE_PS4 => s3.SDL_GAMEPAD_TYPE_PS4,
        s2.SDL_CONTROLLER_TYPE_PS5 => s3.SDL_GAMEPAD_TYPE_PS5,
        s2.SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_PRO => s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_PRO,
        s2.SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_JOYCON_LEFT => s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_LEFT,
        s2.SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_JOYCON_RIGHT => s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_RIGHT,
        s2.SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_JOYCON_PAIR => s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_PAIR,
        // SDL3 calls any other mapped gamepad standard.
        else => s3.SDL_GAMEPAD_TYPE_STANDARD,
    };
}

/// SDL2 has no separate "real" type that this SDL2 exposes, so it is the same.
pub fn SDL_GetRealGamepadType(gamepad: ?*SDL_Gamepad) s3.SDL_GamepadType {
    return SDL_GetGamepadType(gamepad);
}

/// What's printed on the face buttons, from the controller family, since
/// SDL2 has no call for it. Buttons are positional (see SDL_Init).
pub fn SDL_GetGamepadButtonLabel(gamepad: ?*SDL_Gamepad, button: s3.SDL_GamepadButton) s3.SDL_GamepadButtonLabel {
    const face: usize = switch (button) {
        s3.SDL_GAMEPAD_BUTTON_SOUTH => 0,
        s3.SDL_GAMEPAD_BUTTON_EAST => 1,
        s3.SDL_GAMEPAD_BUTTON_WEST => 2,
        s3.SDL_GAMEPAD_BUTTON_NORTH => 3,
        else => return s3.SDL_GAMEPAD_BUTTON_LABEL_UNKNOWN,
    };
    const labels: [4]c_int = switch (SDL_GetGamepadType(gamepad)) {
        s3.SDL_GAMEPAD_TYPE_PS3, s3.SDL_GAMEPAD_TYPE_PS4, s3.SDL_GAMEPAD_TYPE_PS5 => .{
            s3.SDL_GAMEPAD_BUTTON_LABEL_CROSS,  s3.SDL_GAMEPAD_BUTTON_LABEL_CIRCLE,
            s3.SDL_GAMEPAD_BUTTON_LABEL_SQUARE, s3.SDL_GAMEPAD_BUTTON_LABEL_TRIANGLE,
        },
        s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_PRO,
        s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_LEFT,
        s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_RIGHT,
        s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_PAIR,
        => .{
            s3.SDL_GAMEPAD_BUTTON_LABEL_B, s3.SDL_GAMEPAD_BUTTON_LABEL_A,
            s3.SDL_GAMEPAD_BUTTON_LABEL_Y, s3.SDL_GAMEPAD_BUTTON_LABEL_X,
        },
        else => .{
            s3.SDL_GAMEPAD_BUTTON_LABEL_A, s3.SDL_GAMEPAD_BUTTON_LABEL_B,
            s3.SDL_GAMEPAD_BUTTON_LABEL_X, s3.SDL_GAMEPAD_BUTTON_LABEL_Y,
        },
    };
    return @intCast(labels[face]);
}

/// Axis and button numbers match between the two, so they pass straight on.
pub fn SDL_GamepadHasAxis(gamepad: ?*SDL_Gamepad, axis: s3.SDL_GamepadAxis) bool {
    return s2.SDL_GameControllerHasAxis(gamepad, @intCast(axis)) != 0;
}

pub fn SDL_GetGamepadAxis(gamepad: ?*SDL_Gamepad, axis: s3.SDL_GamepadAxis) i16 {
    return s2.SDL_GameControllerGetAxis(gamepad, @intCast(axis));
}

/// SDL2's Switch driver never finds the first player's motors, so they're
/// asked for straight from the system (platform/switch/system.c).
extern fn nx_rumble(pad: c_int, low: u16, high: u16) void;
var g_rumble_ends: [8]u64 = @splat(0);

/// Stops the ones that have gone on long enough.
fn stepRumble(all: bool) void {
    for (&g_rumble_ends, 0..) |*end, i| {
        if (end.* == 0 or (!all and SDL_GetTicks() < end.*)) continue;
        end.* = 0;
        nx_rumble(@intCast(i), 0, 0);
    }
}

pub fn SDL_RumbleGamepad(gamepad: ?*SDL_Gamepad, low: u16, high: u16, duration_ms: u32) bool {
    if (is_switch) {
        const pad = s2.SDL_JoystickInstanceID(s2.SDL_GameControllerGetJoystick(gamepad));
        if (pad < 0 or pad >= g_rumble_ends.len) return false;
        nx_rumble(pad, low, high);
        g_rumble_ends[@intCast(pad)] = SDL_GetTicks() + duration_ms;
        return true;
    }
    return ok(s2.SDL_GameControllerRumble(gamepad, low, high, duration_ms));
}

// ------------------------------------------------------------------ events

/// SDL2 hands the dropped path over to be freed; SDL3 keeps it until the next
/// poll. This is that "until the next poll".
var g_drop_file: [*c]u8 = null;

pub fn SDL_PollEvent(event: [*c]s3.SDL_Event) bool {
    if (g_drop_file != null) {
        s2.SDL_free(g_drop_file);
        g_drop_file = null;
    }
    if (is_switch) stepRumble(false);
    var e: s2.SDL_Event = undefined;
    while (s2.SDL_PollEvent(&e) != 0) {
        if (translateEvent(&e, event)) return true;
    }
    return false;
}

/// What was typed last, which SDL2 keeps in the event and SDL3 points to.
var g_typed: [33]u8 = @splat(0);

/// SDL2's event as SDL3's, or false for one the game never asks about.
fn translateEvent(e: *const s2.SDL_Event, out: *s3.SDL_Event) bool {
    out.* = std.mem.zeroes(s3.SDL_Event);
    switch (e.type) {
        s2.SDL_QUIT => out.quit.type = s3.SDL_EVENT_QUIT,
        s2.SDL_WINDOWEVENT => {
            out.window.type = switch (e.window.event) {
                s2.SDL_WINDOWEVENT_CLOSE => s3.SDL_EVENT_WINDOW_CLOSE_REQUESTED,
                s2.SDL_WINDOWEVENT_FOCUS_LOST => s3.SDL_EVENT_WINDOW_FOCUS_LOST,
                s2.SDL_WINDOWEVENT_LEAVE => s3.SDL_EVENT_WINDOW_MOUSE_LEAVE,
                s2.SDL_WINDOWEVENT_SHOWN => s3.SDL_EVENT_WINDOW_SHOWN,
                s2.SDL_WINDOWEVENT_EXPOSED => s3.SDL_EVENT_WINDOW_EXPOSED,
                s2.SDL_WINDOWEVENT_RESTORED => s3.SDL_EVENT_WINDOW_RESTORED,
                s2.SDL_WINDOWEVENT_SIZE_CHANGED => s3.SDL_EVENT_WINDOW_RESIZED,
                s2.SDL_WINDOWEVENT_DISPLAY_CHANGED => s3.SDL_EVENT_WINDOW_DISPLAY_CHANGED,
                else => return false,
            };
            out.window.windowID = e.window.windowID;
        },
        s2.SDL_KEYDOWN, s2.SDL_KEYUP => out.key = .{
            .type = if (e.type == s2.SDL_KEYDOWN) s3.SDL_EVENT_KEY_DOWN else s3.SDL_EVENT_KEY_UP,
            .windowID = e.key.windowID,
            .scancode = @intCast(e.key.keysym.scancode),
            .key = @bitCast(e.key.keysym.sym),
            .mod = e.key.keysym.mod,
            .down = e.key.state == s2.SDL_PRESSED,
            .repeat = e.key.repeat != 0,
        },
        s2.SDL_TEXTINPUT => {
            g_typed = @splat(0);
            for (g_typed[0 .. g_typed.len - 1], e.text.text[0 .. g_typed.len - 1]) |*d, ch| {
                d.* = @bitCast(ch);
                if (ch == 0) break;
            }
            out.text = .{
                .type = s3.SDL_EVENT_TEXT_INPUT,
                .windowID = e.text.windowID,
                .text = &g_typed,
            };
        },
        s2.SDL_MOUSEMOTION => out.motion = .{
            .type = s3.SDL_EVENT_MOUSE_MOTION,
            .windowID = e.motion.windowID,
            .state = e.motion.state,
            .x = @floatFromInt(e.motion.x),
            .y = @floatFromInt(e.motion.y),
            .xrel = @floatFromInt(e.motion.xrel),
            .yrel = @floatFromInt(e.motion.yrel),
        },
        s2.SDL_MOUSEBUTTONDOWN, s2.SDL_MOUSEBUTTONUP => out.button = .{
            .type = if (e.type == s2.SDL_MOUSEBUTTONDOWN) s3.SDL_EVENT_MOUSE_BUTTON_DOWN else s3.SDL_EVENT_MOUSE_BUTTON_UP,
            .windowID = e.button.windowID,
            .button = e.button.button,
            .down = e.button.state == s2.SDL_PRESSED,
            .clicks = e.button.clicks,
            .x = @floatFromInt(e.button.x),
            .y = @floatFromInt(e.button.y),
        },
        s2.SDL_MOUSEWHEEL => out.wheel = .{
            .type = s3.SDL_EVENT_MOUSE_WHEEL,
            .windowID = e.wheel.windowID,
            .x = e.wheel.preciseX,
            .y = e.wheel.preciseY,
            .direction = @intCast(e.wheel.direction),
            .mouse_x = @floatFromInt(e.wheel.mouseX),
            .mouse_y = @floatFromInt(e.wheel.mouseY),
            .integer_x = e.wheel.x,
            .integer_y = e.wheel.y,
        },
        // SDL2 gives the device index when a controller arrives and the
        // instance ID everywhere else; SDL3 always gives the instance ID.
        s2.SDL_CONTROLLERDEVICEADDED => out.gdevice = .{
            .type = s3.SDL_EVENT_GAMEPAD_ADDED,
            .which = idFrom2(s2.SDL_JoystickGetDeviceInstanceID(e.cdevice.which)),
        },
        s2.SDL_CONTROLLERDEVICEREMOVED => out.gdevice = .{
            .type = s3.SDL_EVENT_GAMEPAD_REMOVED,
            .which = idFrom2(e.cdevice.which),
        },
        s2.SDL_CONTROLLERAXISMOTION => out.gaxis = .{
            .type = s3.SDL_EVENT_GAMEPAD_AXIS_MOTION,
            .which = idFrom2(e.caxis.which),
            .axis = e.caxis.axis,
            .value = e.caxis.value,
        },
        s2.SDL_CONTROLLERBUTTONDOWN, s2.SDL_CONTROLLERBUTTONUP => out.gbutton = .{
            .type = if (e.type == s2.SDL_CONTROLLERBUTTONDOWN) s3.SDL_EVENT_GAMEPAD_BUTTON_DOWN else s3.SDL_EVENT_GAMEPAD_BUTTON_UP,
            .which = idFrom2(e.cbutton.which),
            .button = e.cbutton.button,
            .down = e.cbutton.state == s2.SDL_PRESSED,
        },
        s2.SDL_DROPFILE => {
            g_drop_file = e.drop.file;
            out.drop = .{
                .type = s3.SDL_EVENT_DROP_FILE,
                .windowID = e.drop.windowID,
                .data = e.drop.file,
            };
        },
        else => return false,
    }
    return true;
}

// ---------------------------------------------------------------- graphics

pub fn SDL_CreateRenderer(window: ?*SDL_Window, name: [*c]const u8) ?*SDL_Renderer {
    const software = name != null and std.mem.eql(u8, std.mem.span(name), s3.SDL_SOFTWARE_RENDERER);
    return s2.SDL_CreateRenderer(window, -1, if (software) s2.SDL_RENDERER_SOFTWARE else 0);
}

/// The game's way of asking for SDL3's GPU renderer. It gets the usual one if
/// its shaders can run on that. Told no, it asks for the usual one anyway.
pub fn SDL_CreateRendererWithProperties(props: s3.SDL_PropertiesID) ?*SDL_Renderer {
    const window = prop(props, s3.SDL_PROP_RENDERER_CREATE_WINDOW_POINTER) orelse return null;
    const r = SDL_CreateRenderer(@ptrCast(window.pointer), null) orelse return null;
    if (gles.device(r) != null) return r;
    SDL_DestroyRenderer(r);
    _ = s2.SDL_SetError("This renderer can't run the game's shaders");
    return null;
}

pub fn SDL_GetRendererName(renderer: ?*SDL_Renderer) [*c]const u8 {
    var info: s2.SDL_RendererInfo = undefined;
    if (!ok(s2.SDL_GetRendererInfo(renderer, &info))) return null;
    return info.name;
}

pub fn SDL_CreateSoftwareRenderer(surface: [*c]SDL_Surface) ?*SDL_Renderer {
    return s2.SDL_CreateSoftwareRenderer(surface);
}

pub fn SDL_DestroyRenderer(renderer: ?*SDL_Renderer) void {
    // The renderer takes its textures with it, the debug font's included.
    for (&g_font_atlases) |*a| {
        if (a.renderer == renderer) a.* = .{};
    }
    gles.forget(renderer);
    s2.SDL_DestroyRenderer(renderer);
}

pub fn SDL_SetRenderVSync(renderer: ?*SDL_Renderer, vsync: c_int) bool {
    return ok(s2.SDL_RenderSetVSync(renderer, vsync));
}

/// SDL2's logical size letterboxes, which is the only mode the game uses.
pub fn SDL_SetRenderLogicalPresentation(renderer: ?*SDL_Renderer, w: c_int, h: c_int, mode: s3.SDL_RendererLogicalPresentation) bool {
    if (mode == s3.SDL_LOGICAL_PRESENTATION_DISABLED) return ok(s2.SDL_RenderSetLogicalSize(renderer, 0, 0));
    return ok(s2.SDL_RenderSetLogicalSize(renderer, w, h));
}

pub fn SDL_GetRenderLogicalPresentation(renderer: ?*SDL_Renderer, w: [*c]c_int, h: [*c]c_int, mode: [*c]s3.SDL_RendererLogicalPresentation) bool {
    s2.SDL_RenderGetLogicalSize(renderer, w, h);
    mode.* = if (w.* != 0 and h.* != 0) s3.SDL_LOGICAL_PRESENTATION_LETTERBOX else s3.SDL_LOGICAL_PRESENTATION_DISABLED;
    return true;
}

/// The size of what's being drawn to, in pixels.
pub fn SDL_GetCurrentRenderOutputSize(renderer: ?*SDL_Renderer, w: [*c]c_int, h: [*c]c_int) bool {
    return ok(s2.SDL_GetRendererOutputSize(renderer, w, h));
}

/// The window's size in pixels, whatever's being drawn to.
pub fn SDL_GetRenderOutputSize(renderer: ?*SDL_Renderer, w: [*c]c_int, h: [*c]c_int) bool {
    if (s2.SDL_RenderGetWindow(renderer)) |window| {
        s2.SDL_GetWindowSizeInPixels(window, w, h);
        return true;
    }
    return SDL_GetCurrentRenderOutputSize(renderer, w, h);
}

/// Where the letterboxed picture sits, in pixels, worked out the way SDL2
/// does it.
pub fn SDL_GetRenderLogicalPresentationRect(renderer: ?*SDL_Renderer, rect: [*c]s3.SDL_FRect) bool {
    var w: c_int = 0;
    var h: c_int = 0;
    if (!SDL_GetRenderOutputSize(renderer, &w, &h)) return false;
    const fw: f32 = @floatFromInt(w);
    const fh: f32 = @floatFromInt(h);
    var lw: c_int = 0;
    var lh: c_int = 0;
    s2.SDL_RenderGetLogicalSize(renderer, &lw, &lh);
    rect.* = .{ .x = 0, .y = 0, .w = fw, .h = fh };
    if (lw == 0 or lh == 0) return true;
    const k = @min(fw / @as(f32, @floatFromInt(lw)), fh / @as(f32, @floatFromInt(lh)));
    const pw = @floor(@as(f32, @floatFromInt(lw)) * k);
    const ph = @floor(@as(f32, @floatFromInt(lh)) * k);
    rect.* = .{ .x = @floor((fw - pw) / 2), .y = @floor((fh - ph) / 2), .w = pw, .h = ph };
    return true;
}

/// SDL2 puts the mouse in a logical size's units by itself, before the event
/// arrives. Without one, it's the window's, to be turned into the renderer's.
pub fn SDL_ConvertEventToRenderCoordinates(renderer: ?*SDL_Renderer, event: [*c]s3.SDL_Event) bool {
    var lw: c_int = 0;
    var lh: c_int = 0;
    s2.SDL_RenderGetLogicalSize(renderer, &lw, &lh);
    if (lw != 0 and lh != 0) return true;
    const d = SDL_GetWindowPixelDensity(s2.SDL_RenderGetWindow(renderer) orelse return true);
    var sx: f32 = 1;
    var sy: f32 = 1;
    s2.SDL_RenderGetScale(renderer, &sx, &sy);
    const kx = d / sx;
    const ky = d / sy;
    switch (event.*.type) {
        s3.SDL_EVENT_MOUSE_MOTION => {
            event.*.motion.x *= kx;
            event.*.motion.y *= ky;
            event.*.motion.xrel *= kx;
            event.*.motion.yrel *= ky;
        },
        s3.SDL_EVENT_MOUSE_BUTTON_DOWN, s3.SDL_EVENT_MOUSE_BUTTON_UP => {
            event.*.button.x *= kx;
            event.*.button.y *= ky;
        },
        s3.SDL_EVENT_MOUSE_WHEEL => {
            event.*.wheel.mouse_x *= kx;
            event.*.wheel.mouse_y *= ky;
        },
        s3.SDL_EVENT_DROP_FILE => {
            event.*.drop.x *= kx;
            event.*.drop.y *= ky;
        },
        else => {},
    }
    return true;
}

pub fn SDL_GetRenderScale(renderer: ?*SDL_Renderer, x: [*c]f32, y: [*c]f32) bool {
    s2.SDL_RenderGetScale(renderer, x, y);
    return true;
}

pub fn SDL_SetRenderTarget(renderer: ?*SDL_Renderer, texture: ?*SDL_Texture) bool {
    return ok(s2.SDL_SetRenderTarget(renderer, texture));
}

pub fn SDL_GetRenderTarget(renderer: ?*SDL_Renderer) ?*SDL_Texture {
    return s2.SDL_GetRenderTarget(renderer);
}

pub fn SDL_SetRenderClipRect(renderer: ?*SDL_Renderer, rect: [*c]const s3.SDL_Rect) bool {
    return ok(s2.SDL_RenderSetClipRect(renderer, @ptrCast(rect)));
}

pub fn SDL_GetRenderClipRect(renderer: ?*SDL_Renderer, rect: [*c]s3.SDL_Rect) bool {
    s2.SDL_RenderGetClipRect(renderer, @ptrCast(rect));
    return true;
}

pub fn SDL_RenderClipEnabled(renderer: ?*SDL_Renderer) bool {
    return s2.SDL_RenderIsClipEnabled(renderer) != 0;
}

pub fn SDL_SetRenderDrawBlendMode(renderer: ?*SDL_Renderer, mode: s3.SDL_BlendMode) bool {
    return ok(s2.SDL_SetRenderDrawBlendMode(renderer, @intCast(mode)));
}

/// SDL3 hands back a surface; SDL2 fills in one it's given.
pub fn SDL_RenderReadPixels(renderer: ?*SDL_Renderer, rect: [*c]const s3.SDL_Rect) [*c]SDL_Surface {
    var w: c_int = 0;
    var h: c_int = 0;
    if (rect != null) {
        w = rect.*.w;
        h = rect.*.h;
    } else if (!SDL_GetCurrentRenderOutputSize(renderer, &w, &h)) return null;
    const surface = SDL_CreateSurface(w, h, s3.SDL_PIXELFORMAT_ARGB8888);
    if (surface == null) return null;
    if (!ok(s2.SDL_RenderReadPixels(renderer, @ptrCast(rect), s2.SDL_PIXELFORMAT_ARGB8888, surface.*.pixels, surface.*.pitch))) {
        s2.SDL_FreeSurface(surface);
        return null;
    }
    return surface;
}

/// SDL3's colors are floats and SDL2's bytes.
pub fn SDL_RenderGeometry(renderer: ?*SDL_Renderer, texture: ?*SDL_Texture, vertices: [*c]const s3.SDL_Vertex, num_vertices: c_int, indices: [*c]const c_int, num_indices: c_int) bool {
    var small: [768]s2.SDL_Vertex = undefined;
    const n: usize = @intCast(num_vertices);
    const alloc = std.heap.c_allocator;
    const verts = if (n <= small.len) small[0..n] else alloc.alloc(s2.SDL_Vertex, n) catch return false;
    defer if (n > small.len) alloc.free(verts);
    for (verts, vertices[0..n]) |*to, from| to.* = .{
        .position = .{ .x = from.position.x, .y = from.position.y },
        .color = .{ .r = byte(from.color.r), .g = byte(from.color.g), .b = byte(from.color.b), .a = byte(from.color.a) },
        .tex_coord = .{ .x = from.tex_coord.x, .y = from.tex_coord.y },
    };
    return ok(s2.SDL_RenderGeometry(renderer, texture, verts.ptr, num_vertices, indices, num_indices));
}

fn byte(v: f32) u8 {
    return @intFromFloat(@round(std.math.clamp(v, 0, 1) * 255));
}

pub fn SDL_SetRenderScale(renderer: ?*SDL_Renderer, x: f32, y: f32) bool {
    return ok(s2.SDL_RenderSetScale(renderer, x, y));
}

pub fn SDL_SetRenderDrawColor(renderer: ?*SDL_Renderer, r: u8, g: u8, b: u8, a: u8) bool {
    return ok(s2.SDL_SetRenderDrawColor(renderer, r, g, b, a));
}

pub fn SDL_RenderClear(renderer: ?*SDL_Renderer) bool {
    return ok(s2.SDL_RenderClear(renderer));
}

pub fn SDL_RenderPresent(renderer: ?*SDL_Renderer) bool {
    s2.SDL_RenderPresent(renderer);
    return true;
}

pub fn SDL_RenderFillRect(renderer: ?*SDL_Renderer, rect: [*c]const s3.SDL_FRect) bool {
    return ok(s2.SDL_RenderFillRectF(renderer, @ptrCast(rect)));
}

/// SDL2 only takes a whole-pixel source rectangle.
pub fn SDL_RenderTexture(renderer: ?*SDL_Renderer, texture: ?*SDL_Texture, src: [*c]const s3.SDL_FRect, dst: [*c]const s3.SDL_FRect) bool {
    if (gles.active() and dst == null) return gles.draw(renderer.?, texture orelse return false, src);
    var isrc: s2.SDL_Rect = undefined;
    if (src != null) isrc = .{
        .x = @intFromFloat(src.*.x),
        .y = @intFromFloat(src.*.y),
        .w = @intFromFloat(src.*.w),
        .h = @intFromFloat(src.*.h),
    };
    return ok(s2.SDL_RenderCopyF(renderer, texture, if (src != null) &isrc else null, @ptrCast(dst)));
}

/// Pixel format, texture access, scale mode and blend mode numbers are all
/// the same in both, so those pass straight on.
pub fn SDL_CreateTexture(renderer: ?*SDL_Renderer, format: s3.SDL_PixelFormat, access: s3.SDL_TextureAccess, w: c_int, h: c_int) ?*SDL_Texture {
    if (format == s3.SDL_PIXELFORMAT_RGBA64_FLOAT) return gles.createFloatTexture(renderer orelse return null, w, h);
    return s2.SDL_CreateTexture(renderer, format, @intCast(access), w, h);
}

pub fn SDL_DestroyTexture(texture: ?*SDL_Texture) void {
    gles.textureGone(texture);
    s2.SDL_DestroyTexture(texture);
}

pub fn SDL_SetTextureScaleMode(texture: ?*SDL_Texture, mode: s3.SDL_ScaleMode) bool {
    return ok(s2.SDL_SetTextureScaleMode(texture, @intCast(mode)));
}

pub fn SDL_SetTextureBlendMode(texture: ?*SDL_Texture, mode: s3.SDL_BlendMode) bool {
    return ok(s2.SDL_SetTextureBlendMode(texture, @intCast(mode)));
}

pub fn SDL_SetTextureAlphaMod(texture: ?*SDL_Texture, alpha: u8) bool {
    return ok(s2.SDL_SetTextureAlphaMod(texture, alpha));
}

pub fn SDL_SetTextureColorMod(texture: ?*SDL_Texture, red: u8, green: u8, blue: u8) bool {
    return ok(s2.SDL_SetTextureColorMod(texture, red, green, blue));
}

pub fn SDL_SetTextureAlphaModFloat(texture: ?*SDL_Texture, alpha: f32) bool {
    return ok(s2.SDL_SetTextureAlphaMod(texture, byte(alpha)));
}

pub fn SDL_SetTextureColorModFloat(texture: ?*SDL_Texture, red: f32, green: f32, blue: f32) bool {
    return ok(s2.SDL_SetTextureColorMod(texture, byte(red), byte(green), byte(blue)));
}

pub fn SDL_GetTextureSize(texture: ?*SDL_Texture, w: [*c]f32, h: [*c]f32) bool {
    var iw: c_int = 0;
    var ih: c_int = 0;
    if (!ok(s2.SDL_QueryTexture(texture, null, null, &iw, &ih))) return false;
    if (w != null) w.* = @floatFromInt(iw);
    if (h != null) h.* = @floatFromInt(ih);
    return true;
}

pub fn SDL_CreateTextureFromSurface(renderer: ?*SDL_Renderer, surface: [*c]SDL_Surface) ?*SDL_Texture {
    return s2.SDL_CreateTextureFromSurface(renderer, surface);
}

pub fn SDL_GetTextureProperties(texture: ?*SDL_Texture) s3.SDL_PropertiesID {
    g_prop_texture = texture;
    return kTextureSet;
}

pub fn SDL_LockTexture(texture: ?*SDL_Texture, rect: [*c]const s3.SDL_Rect, pixels: [*c]?*anyopaque, pitch: [*c]c_int) bool {
    return ok(s2.SDL_LockTexture(texture, @ptrCast(rect), pixels, pitch));
}

pub fn SDL_UnlockTexture(texture: ?*SDL_Texture) void {
    s2.SDL_UnlockTexture(texture);
}

pub fn SDL_UpdateTexture(texture: ?*SDL_Texture, rect: [*c]const s3.SDL_Rect, pixels: ?*const anyopaque, pitch: c_int) bool {
    return ok(s2.SDL_UpdateTexture(texture, @ptrCast(rect), pixels, pitch));
}

pub fn SDL_GetPixelFormatName(format: s3.SDL_PixelFormat) [*c]const u8 {
    return s2.SDL_GetPixelFormatName(format);
}

pub fn SDL_CreateSurface(w: c_int, h: c_int, format: s3.SDL_PixelFormat) [*c]SDL_Surface {
    return s2.SDL_CreateRGBSurfaceWithFormat(0, w, h, 32, format);
}

pub fn SDL_DestroySurface(surface: [*c]SDL_Surface) void {
    s2.SDL_FreeSurface(surface);
}

pub fn SDL_SaveBMP(surface: [*c]SDL_Surface, file: [*c]const u8) bool {
    return ok(s2.SDL_SaveBMP_RW(surface, s2.SDL_RWFromFile(file, "wb"), 1));
}

pub fn SDL_LoadBMP(file: [*c]const u8) [*c]SDL_Surface {
    return s2.SDL_LoadBMP_RW(s2.SDL_RWFromFile(file, "rb"), 1);
}

pub fn SDL_ConvertSurface(surface: [*c]SDL_Surface, format: s3.SDL_PixelFormat) [*c]SDL_Surface {
    return s2.SDL_ConvertSurfaceFormat(surface, format, 0);
}

// SDL3's debug text, drawn the way SDL3 draws it: one white-on-clear atlas
// of the 8x8 glyphs per renderer, tinted with the current draw color.

const FontAtlas = struct {
    renderer: ?*SDL_Renderer = null,
    texture: ?*SDL_Texture = null,
};

var g_font_atlases: [4]FontAtlas = @splat(.{});

fn fontAtlas(renderer: ?*SDL_Renderer) ?*SDL_Texture {
    for (g_font_atlases) |a| {
        if (a.renderer == renderer) return a.texture;
    }
    const w = debug_font.glyph_count * 8;
    var pixels: [8][w]u32 = undefined;
    for (0..debug_font.glyph_count) |g| {
        for (0..8) |row| {
            const bits = debug_font.data[g * 8 + row];
            for (0..8) |col| {
                pixels[row][g * 8 + col] = if (bits & (@as(u8, 1) << @intCast(col)) != 0) 0xffffffff else 0;
            }
        }
    }
    const texture = s2.SDL_CreateTexture(renderer, s2.SDL_PIXELFORMAT_ARGB8888, s2.SDL_TEXTUREACCESS_STATIC, w, 8) orelse return null;
    _ = s2.SDL_UpdateTexture(texture, null, &pixels, w * 4);
    _ = s2.SDL_SetTextureBlendMode(texture, s2.SDL_BLENDMODE_BLEND);
    for (&g_font_atlases) |*a| {
        if (a.renderer == null) {
            a.* = .{ .renderer = renderer, .texture = texture };
            break;
        }
    }
    return texture;
}

pub fn SDL_RenderDebugText(renderer: ?*SDL_Renderer, x: f32, y: f32, str: [*c]const u8) bool {
    const atlas = fontAtlas(renderer) orelse return false;
    var r: u8 = 0;
    var g: u8 = 0;
    var b: u8 = 0;
    var a: u8 = 0;
    _ = s2.SDL_GetRenderDrawColor(renderer, &r, &g, &b, &a);
    _ = s2.SDL_SetTextureColorMod(atlas, r, g, b);
    _ = s2.SDL_SetTextureAlphaMod(atlas, a);

    var curx = x;
    const text = std.mem.span(str);
    var it = (std.unicode.Utf8View.init(text) catch return false).iterator();
    while (it.nextCodepoint()) |cp| : (curx += 8) {
        const glyph = debug_font.glyphIndex(cp) orelse continue;
        const src = s2.SDL_Rect{ .x = @intCast(glyph * 8), .y = 0, .w = 8, .h = 8 };
        const dst = s2.SDL_FRect{ .x = curx, .y = y, .w = 8, .h = 8 };
        if (!ok(s2.SDL_RenderCopyF(renderer, atlas, &src, &dst))) return false;
    }
    return true;
}

// --------------------------------------------------------------------- gpu

// What the game uses of SDL3's GPU side is its own shaders, which gles.zig
// runs in OpenGL ES. On any other renderer there's no device, and none of
// these are reached.

/// Says the game's shaders are wanted in OpenGL ES's language, as
/// SDL_GPU_SHADERFORMAT_PRIVATE.
pub const kShadersInEs = true;
pub const gpuTimeBegin = gles.timeBegin;
pub const gpuTimeEnd = gles.timeEnd;
pub const gpuTimeTaken = gles.timeTaken;

pub fn SDL_GetGPUDeviceDriver(device: ?*s3.SDL_GPUDevice) [*c]const u8 {
    _ = device;
    return "OpenGL ES";
}

pub fn SDL_GetGPUShaderFormats(device: ?*s3.SDL_GPUDevice) s3.SDL_GPUShaderFormat {
    _ = device;
    return s3.SDL_GPU_SHADERFORMAT_PRIVATE;
}

pub fn SDL_CreateGPUShader(device: ?*s3.SDL_GPUDevice, info: [*c]const s3.SDL_GPUShaderCreateInfo) ?*s3.SDL_GPUShader {
    _ = device;
    return gles.createShader(info);
}

pub fn SDL_ReleaseGPUShader(device: ?*s3.SDL_GPUDevice, shader: ?*s3.SDL_GPUShader) void {
    _ = device;
    gles.releaseShader(shader);
}

pub fn SDL_CreateGPUSampler(device: ?*s3.SDL_GPUDevice, info: [*c]const s3.SDL_GPUSamplerCreateInfo) ?*s3.SDL_GPUSampler {
    _ = device;
    return gles.createSampler(info);
}

/// They're the device's, and go with it.
pub fn SDL_ReleaseGPUSampler(device: ?*s3.SDL_GPUDevice, sampler: ?*s3.SDL_GPUSampler) void {
    _ = .{ device, sampler };
}

pub fn SDL_CreateGPURenderState(renderer: ?*SDL_Renderer, info: [*c]const s3.SDL_GPURenderStateCreateInfo) ?*s3.SDL_GPURenderState {
    const state = gles.createState(renderer orelse return null, info);
    if (state == null) _ = s2.SDL_SetError("The shader can't be used");
    return state;
}

pub fn SDL_DestroyGPURenderState(state: ?*s3.SDL_GPURenderState) void {
    gles.destroyState(state);
}

pub fn SDL_SetGPURenderState(renderer: ?*SDL_Renderer, state: ?*s3.SDL_GPURenderState) bool {
    _ = renderer;
    return gles.setState(state);
}

pub fn SDL_SetGPURenderStateFragmentUniforms(state: ?*s3.SDL_GPURenderState, slot: u32, data: ?*const anyopaque, length: u32) bool {
    _ = slot; // Only ever the first.
    return gles.setUniforms(state, data, length);
}

// ------------------------------------------------------------------- files

// SDL2 only opens files. Folders are files.c's.

const Stat = extern struct { size: i64, modified: i64, is_dir: c_int };
extern fn files_stat(path: [*c]const u8, out: *Stat) c_int;
extern fn files_open_dir(path: [*c]const u8) ?*anyopaque;
extern fn files_next(d: *anyopaque) ?[*:0]const u8;
extern fn files_close_dir(d: *anyopaque) void;
extern fn files_make_dir(path: [*c]const u8) c_int;
extern fn files_remove(path: [*c]const u8) c_int;
extern fn files_rename(from: [*c]const u8, to: [*c]const u8) c_int;

pub fn SDL_GetPathInfo(path: [*c]const u8, info: [*c]s3.SDL_PathInfo) bool {
    var st: Stat = undefined;
    if (files_stat(path, &st) != 0) return false;
    if (info != null) {
        info.* = std.mem.zeroes(s3.SDL_PathInfo);
        info.*.type = if (st.is_dir != 0) s3.SDL_PATHTYPE_DIRECTORY else s3.SDL_PATHTYPE_FILE;
        info.*.size = @intCast(@max(st.size, 0));
        info.*.modify_time = st.modified *| std.time.ns_per_s;
    }
    return true;
}

/// The callback gets the folder with a slash on the end, as SDL3 gives it.
/// The names are read before any are handed over, since callbacks delete.
pub fn SDL_EnumerateDirectory(path: [*c]const u8, callback: s3.SDL_EnumerateDirectoryCallback, userdata: ?*anyopaque) bool {
    var arena_state = std.heap.ArenaAllocator.init(std.heap.c_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const given = std.mem.span(path);
    const slash = if (given.len != 0 and given[given.len - 1] == '/') "" else "/";
    const dir = std.fmt.allocPrintSentinel(arena, "{s}{s}", .{ given, slash }, 0) catch return false;
    var names: std.ArrayList([:0]const u8) = .empty;
    const d = files_open_dir(path) orelse return false;
    while (files_next(d)) |name| {
        const copy = arena.dupeSentinel(u8, std.mem.span(name), 0) catch break;
        names.append(arena, copy) catch break;
    }
    files_close_dir(d);
    for (names.items) |name| {
        switch (callback.?(userdata, dir.ptr, name.ptr)) {
            s3.SDL_ENUM_CONTINUE => {},
            s3.SDL_ENUM_SUCCESS => return true,
            else => return false,
        }
    }
    return true;
}

pub fn SDL_CreateDirectory(path: [*c]const u8) bool {
    return files_make_dir(path) == 0;
}

pub fn SDL_RemovePath(path: [*c]const u8) bool {
    return files_remove(path) == 0;
}

pub fn SDL_RenamePath(from: [*c]const u8, to: [*c]const u8) bool {
    return files_rename(from, to) == 0;
}

pub fn SDL_CopyFile(from: [*c]const u8, to: [*c]const u8) bool {
    const in = s2.SDL_RWFromFile(from, "rb") orelse return false;
    defer _ = s2.SDL_RWclose(in);
    const out = s2.SDL_RWFromFile(to, "wb") orelse return false;
    const buf = std.heap.c_allocator.alloc(u8, 256 * 1024) catch {
        _ = s2.SDL_RWclose(out);
        return false;
    };
    defer std.heap.c_allocator.free(buf);
    var fine = true;
    while (true) {
        const n = s2.SDL_RWread(in, buf.ptr, 1, buf.len);
        if (n == 0) break;
        if (s2.SDL_RWwrite(out, buf.ptr, 1, n) != n) {
            fine = false;
            break;
        }
    }
    return s2.SDL_RWclose(out) == 0 and fine;
}

// SDL2 has no dialogs, so a question gets the answer SDL3 gives when one
// couldn't be shown.

pub const SDL_DialogFileCallback = s3.SDL_DialogFileCallback;

fn noDialog(callback: SDL_DialogFileCallback, userdata: ?*anyopaque) void {
    _ = s2.SDL_SetError("There are no file dialogs here");
    if (callback) |cb| cb(userdata, null, -1);
}

pub fn SDL_ShowOpenFileDialog(callback: SDL_DialogFileCallback, userdata: ?*anyopaque, window: ?*SDL_Window, filters: [*c]const s3.SDL_DialogFileFilter, nfilters: c_int, default_location: [*c]const u8, allow_many: bool) void {
    _ = .{ window, filters, nfilters, default_location, allow_many };
    noDialog(callback, userdata);
}

pub fn SDL_ShowSaveFileDialog(callback: SDL_DialogFileCallback, userdata: ?*anyopaque, window: ?*SDL_Window, filters: [*c]const s3.SDL_DialogFileFilter, nfilters: c_int, default_location: [*c]const u8) void {
    _ = .{ window, filters, nfilters, default_location };
    noDialog(callback, userdata);
}

pub fn SDL_ShowOpenFolderDialog(callback: SDL_DialogFileCallback, userdata: ?*anyopaque, window: ?*SDL_Window, default_location: [*c]const u8, allow_many: bool) void {
    _ = .{ window, default_location, allow_many };
    noDialog(callback, userdata);
}

// Nor can it start programs.

pub fn SDL_CreateProcess(args: [*c]const [*c]const u8, pipe_stdio: bool) ?*s3.SDL_Process {
    _ = .{ args, pipe_stdio };
    return null;
}

pub fn SDL_CreateProcessWithProperties(props: s3.SDL_PropertiesID) ?*s3.SDL_Process {
    _ = props;
    return null;
}

pub fn SDL_WaitProcess(process: ?*s3.SDL_Process, block: bool, exitcode: [*c]c_int) bool {
    _ = .{ process, block, exitcode };
    return false;
}

pub fn SDL_KillProcess(process: ?*s3.SDL_Process, force: bool) bool {
    _ = .{ process, force };
    return false;
}

pub fn SDL_DestroyProcess(process: ?*s3.SDL_Process) void {
    _ = process;
}

// ------------------------------------------------------------------- audio

/// SDL3's push-style stream on top of SDL2's pull-style callback. The game
/// asks for the format the device plays, so there's nothing to convert: when
/// SDL2 wants a buffer filled, the game's callback is run and whatever it
/// puts goes straight into that buffer, with the gain applied. The menu's
/// music comes a 60th of a second at a time whatever was asked for, so what
/// doesn't fit is kept for the next buffer, as SDL3's streams keep it.
pub const SDL_AudioStream = struct {
    device: s2.SDL_AudioDeviceID = 0,
    callback: SDL_AudioStreamCallback,
    userdata: ?*anyopaque,
    gain: f32 = 1,
    out: [*]u8 = undefined,
    out_left: usize = 0,
    /// What didn't fit last time, its gain not applied yet.
    over: [16 * 1024]u8 = undefined,
    over_len: usize = 0,
    /// Whether the audio thread's been told it's in a hurry.
    hurried: bool = false,
};

pub const SDL_AudioStreamCallback = ?*const fn (userdata: ?*anyopaque, stream: ?*SDL_AudioStream, additional_amount: c_int, total_amount: c_int) callconv(.c) void;

extern fn nx_other_core() callconv(.c) void;

fn audioCallback(userdata: ?*anyopaque, buf: [*c]u8, len: c_int) callconv(.c) void {
    const stream: *SDL_AudioStream = @ptrCast(@alignCast(userdata));
    const n: usize = @intCast(len);
    stream.out = buf;
    stream.out_left = n;
    // SDL2 means to do this itself, but the Switch's takes the priority it
    // asks for as the lowest there is, under the game drawing.
    if (is_switch and !stream.hurried) {
        _ = s2.SDL_SetThreadPriority(s2.SDL_THREAD_PRIORITY_HIGH);
        // And off the core the game's on, where it'd start out.
        nx_other_core();
        stream.hurried = true;
    }
    const kept = @min(stream.over_len, n);
    fill(stream, stream.over[0..kept]);
    stream.over_len -= kept;
    std.mem.copyForwards(u8, stream.over[0..stream.over_len], stream.over[kept..][0..stream.over_len]);
    const wanted: c_int = @intCast(stream.out_left);
    if (wanted > 0) if (stream.callback) |cb| cb(stream.userdata, stream, wanted, len);
    @memset(stream.out[0..stream.out_left], 0);
    stream.out_left = 0;
}

pub fn SDL_OpenAudioDeviceStream(
    devid: s3.SDL_AudioDeviceID,
    spec: [*c]const s3.SDL_AudioSpec,
    callback: SDL_AudioStreamCallback,
    userdata: ?*anyopaque,
) ?*SDL_AudioStream {
    _ = devid; // Only ever the default playback device.
    if (spec.*.format != s3.SDL_AUDIO_S16) {
        _ = s2.SDL_SetError("SDL2 compat: only S16 audio is supported");
        return null;
    }
    const stream = std.heap.c_allocator.create(SDL_AudioStream) catch return null;
    stream.* = .{ .callback = callback, .userdata = userdata };
    const want = s2.SDL_AudioSpec{
        .freq = spec.*.freq,
        .format = s2.AUDIO_S16SYS,
        .channels = @intCast(spec.*.channels),
        // The Switch's only looks for an empty buffer every 5 ms, which
        // leaves the game's usual 512 too little time.
        .samples = if (g_audio_sample_frames == 0) 1024 else if (is_switch) @max(g_audio_sample_frames, 1024) else g_audio_sample_frames,
        .callback = audioCallback,
        .userdata = stream,
    };
    var have: s2.SDL_AudioSpec = undefined;
    stream.device = s2.SDL_OpenAudioDevice(null, 0, &want, &have, 0);
    if (stream.device == 0) {
        std.heap.c_allocator.destroy(stream);
        return null;
    }
    // Opened paused, like SDL3's.
    return stream;
}

pub fn SDL_DestroyAudioStream(stream: ?*SDL_AudioStream) void {
    const s = stream orelse return;
    s2.SDL_CloseAudioDevice(s.device);
    std.heap.c_allocator.destroy(s);
}

pub fn SDL_PauseAudioStreamDevice(stream: ?*SDL_AudioStream) bool {
    s2.SDL_PauseAudioDevice((stream orelse return false).device, 1);
    return true;
}

pub fn SDL_ResumeAudioStreamDevice(stream: ?*SDL_AudioStream) bool {
    s2.SDL_PauseAudioDevice((stream orelse return false).device, 0);
    return true;
}

pub fn SDL_SetAudioStreamGain(stream: ?*SDL_AudioStream, gain: f32) bool {
    s2.SDL_LockAudioDevice((stream orelse return false).device);
    defer s2.SDL_UnlockAudioDevice(stream.?.device);
    stream.?.gain = gain;
    return true;
}

pub fn SDL_LockAudioStream(stream: ?*SDL_AudioStream) bool {
    s2.SDL_LockAudioDevice((stream orelse return false).device);
    return true;
}

pub fn SDL_UnlockAudioStream(stream: ?*SDL_AudioStream) bool {
    s2.SDL_UnlockAudioDevice((stream orelse return false).device);
    return true;
}

pub fn SDL_ClearAudioStream(stream: ?*SDL_AudioStream) bool {
    const s = stream orelse return false;
    s2.SDL_LockAudioDevice(s.device);
    defer s2.SDL_UnlockAudioDevice(s.device);
    s.over_len = 0;
    return true;
}

/// Samples into the device's buffer, with the gain. There has to be room.
fn fill(s: *SDL_AudioStream, src: []const u8) void {
    if (s.gain == 1) {
        @memcpy(s.out[0..src.len], src);
    } else {
        for (0..src.len / 2) |i| {
            const sample = std.mem.readInt(i16, src[i * 2 ..][0..2], .native);
            const scaled: i16 = @intFromFloat(std.math.clamp(@as(f32, @floatFromInt(sample)) * s.gain, -32768, 32767));
            std.mem.writeInt(i16, s.out[i * 2 ..][0..2], scaled, .native);
        }
    }
    s.out += src.len;
    s.out_left -= src.len;
}

/// Only called from inside the stream's own callback, which is the only time
/// there is a buffer to put into.
pub fn SDL_PutAudioStreamData(stream: ?*SDL_AudioStream, buf: ?*const anyopaque, len: c_int) bool {
    const s = stream orelse return false;
    const src = @as([*]const u8, @ptrCast(buf orelse return false))[0..@intCast(len)];
    const n = @min(src.len, s.out_left);
    fill(s, src[0..n]);
    const rest = src[n..];
    if (rest.len > s.over.len - s.over_len) return false;
    @memcpy(s.over[s.over_len..][0..rest.len], rest);
    s.over_len += rest.len;
    return true;
}

// --------------------------------------------------- SDL3's own definitions
// Generated from the names the game uses: types, constants and keycodes,
// all of which are the same whichever SDL is underneath.

pub const SDLK_A = s3.SDLK_A;
pub const SDLK_B = s3.SDLK_B;
pub const SDLK_BACKSPACE = s3.SDLK_BACKSPACE;
pub const SDLK_C = s3.SDLK_C;
pub const SDLK_COMMA = s3.SDLK_COMMA;
pub const SDLK_DELETE = s3.SDLK_DELETE;
pub const SDLK_DOWN = s3.SDLK_DOWN;
pub const SDLK_E = s3.SDLK_E;
pub const SDLK_ESCAPE = s3.SDLK_ESCAPE;
pub const SDLK_F = s3.SDLK_F;
pub const SDLK_F1 = s3.SDLK_F1;
pub const SDLK_F10 = s3.SDLK_F10;
pub const SDLK_F11 = s3.SDLK_F11;
pub const SDLK_F2 = s3.SDLK_F2;
pub const SDLK_F3 = s3.SDLK_F3;
pub const SDLK_F4 = s3.SDLK_F4;
pub const SDLK_F5 = s3.SDLK_F5;
pub const SDLK_F6 = s3.SDLK_F6;
pub const SDLK_F7 = s3.SDLK_F7;
pub const SDLK_F8 = s3.SDLK_F8;
pub const SDLK_F9 = s3.SDLK_F9;
pub const SDLK_I = s3.SDLK_I;
pub const SDLK_K = s3.SDLK_K;
pub const SDLK_KP_ENTER = s3.SDLK_KP_ENTER;
pub const SDLK_L = s3.SDLK_L;
pub const SDLK_LALT = s3.SDLK_LALT;
pub const SDLK_LCTRL = s3.SDLK_LCTRL;
pub const SDLK_LEFT = s3.SDLK_LEFT;
pub const SDLK_LEFTBRACKET = s3.SDLK_LEFTBRACKET;
pub const SDLK_LSHIFT = s3.SDLK_LSHIFT;
pub const SDLK_O = s3.SDLK_O;
pub const SDLK_P = s3.SDLK_P;
pub const SDLK_PAGEDOWN = s3.SDLK_PAGEDOWN;
pub const SDLK_PAGEUP = s3.SDLK_PAGEUP;
pub const SDLK_PERIOD = s3.SDLK_PERIOD;
pub const SDLK_R = s3.SDLK_R;
pub const SDLK_RALT = s3.SDLK_RALT;
pub const SDLK_RCTRL = s3.SDLK_RCTRL;
pub const SDLK_RETURN = s3.SDLK_RETURN;
pub const SDLK_RIGHT = s3.SDLK_RIGHT;
pub const SDLK_RIGHTBRACKET = s3.SDLK_RIGHTBRACKET;
pub const SDLK_RSHIFT = s3.SDLK_RSHIFT;
pub const SDLK_S = s3.SDLK_S;
pub const SDLK_SCANCODE_MASK = s3.SDLK_SCANCODE_MASK;
pub const SDLK_SPACE = s3.SDLK_SPACE;
pub const SDLK_T = s3.SDLK_T;
pub const SDLK_TAB = s3.SDLK_TAB;
pub const SDLK_UNKNOWN = s3.SDLK_UNKNOWN;
pub const SDLK_UP = s3.SDLK_UP;
pub const SDLK_V = s3.SDLK_V;
pub const SDLK_W = s3.SDLK_W;
pub const SDLK_X = s3.SDLK_X;
pub const SDLK_Z = s3.SDLK_Z;
pub const SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK = s3.SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK;
pub const SDL_AUDIO_S16 = s3.SDL_AUDIO_S16;
pub const SDL_AudioSpec = s3.SDL_AudioSpec;
pub const SDL_BLENDMODE_ADD = s3.SDL_BLENDMODE_ADD;
pub const SDL_BLENDMODE_BLEND = s3.SDL_BLENDMODE_BLEND;
pub const SDL_BLENDMODE_MOD = s3.SDL_BLENDMODE_MOD;
pub const SDL_BLENDMODE_NONE = s3.SDL_BLENDMODE_NONE;
pub const SDL_BUTTON_LEFT = s3.SDL_BUTTON_LEFT;
pub const SDL_BUTTON_RIGHT = s3.SDL_BUTTON_RIGHT;
pub const SDL_BlendMode = s3.SDL_BlendMode;
pub const SDL_COLORSPACE_SRGB = s3.SDL_COLORSPACE_SRGB;
pub const SDL_COLORSPACE_SRGB_LINEAR = s3.SDL_COLORSPACE_SRGB_LINEAR;
pub const SDL_DialogFileFilter = s3.SDL_DialogFileFilter;
pub const SDL_DisplayID = s3.SDL_DisplayID;
pub const SDL_DisplayMode = s3.SDL_DisplayMode;
pub const SDL_ENUM_CONTINUE = s3.SDL_ENUM_CONTINUE;
pub const SDL_ENUM_FAILURE = s3.SDL_ENUM_FAILURE;
pub const SDL_EVENT_DROP_FILE = s3.SDL_EVENT_DROP_FILE;
pub const SDL_EVENT_GAMEPAD_ADDED = s3.SDL_EVENT_GAMEPAD_ADDED;
pub const SDL_EVENT_GAMEPAD_AXIS_MOTION = s3.SDL_EVENT_GAMEPAD_AXIS_MOTION;
pub const SDL_EVENT_GAMEPAD_BUTTON_DOWN = s3.SDL_EVENT_GAMEPAD_BUTTON_DOWN;
pub const SDL_EVENT_GAMEPAD_BUTTON_UP = s3.SDL_EVENT_GAMEPAD_BUTTON_UP;
pub const SDL_EVENT_GAMEPAD_REMOVED = s3.SDL_EVENT_GAMEPAD_REMOVED;
pub const SDL_EVENT_KEY_DOWN = s3.SDL_EVENT_KEY_DOWN;
pub const SDL_EVENT_KEY_UP = s3.SDL_EVENT_KEY_UP;
pub const SDL_EVENT_MOUSE_BUTTON_DOWN = s3.SDL_EVENT_MOUSE_BUTTON_DOWN;
pub const SDL_EVENT_MOUSE_BUTTON_UP = s3.SDL_EVENT_MOUSE_BUTTON_UP;
pub const SDL_EVENT_MOUSE_MOTION = s3.SDL_EVENT_MOUSE_MOTION;
pub const SDL_EVENT_MOUSE_WHEEL = s3.SDL_EVENT_MOUSE_WHEEL;
pub const SDL_EVENT_QUIT = s3.SDL_EVENT_QUIT;
pub const SDL_EVENT_TEXT_INPUT = s3.SDL_EVENT_TEXT_INPUT;
pub const SDL_EVENT_WINDOW_CLOSE_REQUESTED = s3.SDL_EVENT_WINDOW_CLOSE_REQUESTED;
pub const SDL_EVENT_WINDOW_DISPLAY_CHANGED = s3.SDL_EVENT_WINDOW_DISPLAY_CHANGED;
pub const SDL_EVENT_WINDOW_EXPOSED = s3.SDL_EVENT_WINDOW_EXPOSED;
pub const SDL_EVENT_WINDOW_FIRST = s3.SDL_EVENT_WINDOW_FIRST;
pub const SDL_EVENT_WINDOW_FOCUS_LOST = s3.SDL_EVENT_WINDOW_FOCUS_LOST;
pub const SDL_EVENT_WINDOW_LAST = s3.SDL_EVENT_WINDOW_LAST;
pub const SDL_EVENT_WINDOW_MOUSE_LEAVE = s3.SDL_EVENT_WINDOW_MOUSE_LEAVE;
pub const SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED = s3.SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED;
pub const SDL_EVENT_WINDOW_RESIZED = s3.SDL_EVENT_WINDOW_RESIZED;
pub const SDL_EVENT_WINDOW_RESTORED = s3.SDL_EVENT_WINDOW_RESTORED;
pub const SDL_EVENT_WINDOW_SHOWN = s3.SDL_EVENT_WINDOW_SHOWN;
pub const SDL_EnumerationResult = s3.SDL_EnumerationResult;
pub const SDL_Event = s3.SDL_Event;
pub const SDL_FColor = s3.SDL_FColor;
pub const SDL_FPoint = s3.SDL_FPoint;
pub const SDL_FRect = s3.SDL_FRect;
pub const SDL_GAMEPAD_AXIS_LEFTX = s3.SDL_GAMEPAD_AXIS_LEFTX;
pub const SDL_GAMEPAD_AXIS_LEFTY = s3.SDL_GAMEPAD_AXIS_LEFTY;
pub const SDL_GAMEPAD_AXIS_LEFT_TRIGGER = s3.SDL_GAMEPAD_AXIS_LEFT_TRIGGER;
pub const SDL_GAMEPAD_AXIS_RIGHTX = s3.SDL_GAMEPAD_AXIS_RIGHTX;
pub const SDL_GAMEPAD_AXIS_RIGHTY = s3.SDL_GAMEPAD_AXIS_RIGHTY;
pub const SDL_GAMEPAD_AXIS_RIGHT_TRIGGER = s3.SDL_GAMEPAD_AXIS_RIGHT_TRIGGER;
pub const SDL_GAMEPAD_BUTTON_BACK = s3.SDL_GAMEPAD_BUTTON_BACK;
pub const SDL_GAMEPAD_BUTTON_DPAD_DOWN = s3.SDL_GAMEPAD_BUTTON_DPAD_DOWN;
pub const SDL_GAMEPAD_BUTTON_DPAD_LEFT = s3.SDL_GAMEPAD_BUTTON_DPAD_LEFT;
pub const SDL_GAMEPAD_BUTTON_DPAD_RIGHT = s3.SDL_GAMEPAD_BUTTON_DPAD_RIGHT;
pub const SDL_GAMEPAD_BUTTON_DPAD_UP = s3.SDL_GAMEPAD_BUTTON_DPAD_UP;
pub const SDL_GAMEPAD_BUTTON_EAST = s3.SDL_GAMEPAD_BUTTON_EAST;
pub const SDL_GAMEPAD_BUTTON_GUIDE = s3.SDL_GAMEPAD_BUTTON_GUIDE;
pub const SDL_GAMEPAD_BUTTON_LABEL_A = s3.SDL_GAMEPAD_BUTTON_LABEL_A;
pub const SDL_GAMEPAD_BUTTON_LABEL_B = s3.SDL_GAMEPAD_BUTTON_LABEL_B;
pub const SDL_GAMEPAD_BUTTON_LABEL_CIRCLE = s3.SDL_GAMEPAD_BUTTON_LABEL_CIRCLE;
pub const SDL_GAMEPAD_BUTTON_LABEL_CROSS = s3.SDL_GAMEPAD_BUTTON_LABEL_CROSS;
pub const SDL_GAMEPAD_BUTTON_LABEL_SQUARE = s3.SDL_GAMEPAD_BUTTON_LABEL_SQUARE;
pub const SDL_GAMEPAD_BUTTON_LABEL_TRIANGLE = s3.SDL_GAMEPAD_BUTTON_LABEL_TRIANGLE;
pub const SDL_GAMEPAD_BUTTON_LABEL_UNKNOWN = s3.SDL_GAMEPAD_BUTTON_LABEL_UNKNOWN;
pub const SDL_GAMEPAD_BUTTON_LABEL_X = s3.SDL_GAMEPAD_BUTTON_LABEL_X;
pub const SDL_GAMEPAD_BUTTON_LABEL_Y = s3.SDL_GAMEPAD_BUTTON_LABEL_Y;
pub const SDL_GAMEPAD_BUTTON_LEFT_SHOULDER = s3.SDL_GAMEPAD_BUTTON_LEFT_SHOULDER;
pub const SDL_GAMEPAD_BUTTON_LEFT_STICK = s3.SDL_GAMEPAD_BUTTON_LEFT_STICK;
pub const SDL_GAMEPAD_BUTTON_NORTH = s3.SDL_GAMEPAD_BUTTON_NORTH;
pub const SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER = s3.SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER;
pub const SDL_GAMEPAD_BUTTON_RIGHT_STICK = s3.SDL_GAMEPAD_BUTTON_RIGHT_STICK;
pub const SDL_GAMEPAD_BUTTON_SOUTH = s3.SDL_GAMEPAD_BUTTON_SOUTH;
pub const SDL_GAMEPAD_BUTTON_START = s3.SDL_GAMEPAD_BUTTON_START;
pub const SDL_GAMEPAD_BUTTON_WEST = s3.SDL_GAMEPAD_BUTTON_WEST;
pub const SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_LEFT = s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_LEFT;
pub const SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_PAIR = s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_PAIR;
pub const SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_RIGHT = s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_RIGHT;
pub const SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_PRO = s3.SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_PRO;
pub const SDL_GAMEPAD_TYPE_PS3 = s3.SDL_GAMEPAD_TYPE_PS3;
pub const SDL_GAMEPAD_TYPE_PS4 = s3.SDL_GAMEPAD_TYPE_PS4;
pub const SDL_GAMEPAD_TYPE_PS5 = s3.SDL_GAMEPAD_TYPE_PS5;
pub const SDL_GAMEPAD_TYPE_XBOX360 = s3.SDL_GAMEPAD_TYPE_XBOX360;
pub const SDL_GAMEPAD_TYPE_XBOXONE = s3.SDL_GAMEPAD_TYPE_XBOXONE;
pub const SDL_GPUDevice = s3.SDL_GPUDevice;
pub const SDL_GPUFilter = s3.SDL_GPUFilter;
pub const SDL_GPURenderState = s3.SDL_GPURenderState;
pub const SDL_GPURenderStateCreateInfo = s3.SDL_GPURenderStateCreateInfo;
pub const SDL_GPUSampler = s3.SDL_GPUSampler;
pub const SDL_GPUSamplerCreateInfo = s3.SDL_GPUSamplerCreateInfo;
pub const SDL_GPUShader = s3.SDL_GPUShader;
pub const SDL_GPUShaderCreateInfo = s3.SDL_GPUShaderCreateInfo;
pub const SDL_GPUShaderFormat = s3.SDL_GPUShaderFormat;
pub const SDL_GPUTexture = s3.SDL_GPUTexture;
pub const SDL_GPUTextureSamplerBinding = s3.SDL_GPUTextureSamplerBinding;
pub const SDL_GPU_FILTER_LINEAR = s3.SDL_GPU_FILTER_LINEAR;
pub const SDL_GPU_FILTER_NEAREST = s3.SDL_GPU_FILTER_NEAREST;
pub const SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE = s3.SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE;
pub const SDL_GPU_SAMPLERMIPMAPMODE_NEAREST = s3.SDL_GPU_SAMPLERMIPMAPMODE_NEAREST;
pub const SDL_GPU_SHADERFORMAT_PRIVATE = s3.SDL_GPU_SHADERFORMAT_PRIVATE;
pub const SDL_GPU_SHADERFORMAT_MSL = s3.SDL_GPU_SHADERFORMAT_MSL;
pub const SDL_GPU_SHADERFORMAT_SPIRV = s3.SDL_GPU_SHADERFORMAT_SPIRV;
pub const SDL_GPU_SHADERSTAGE_FRAGMENT = s3.SDL_GPU_SHADERSTAGE_FRAGMENT;
pub const SDL_HINT_AUDIO_DEVICE_SAMPLE_FRAMES = s3.SDL_HINT_AUDIO_DEVICE_SAMPLE_FRAMES;
pub const SDL_HINT_JOYSTICK_MFI = s3.SDL_HINT_JOYSTICK_MFI;
pub const SDL_HINT_MAC_BACKGROUND_APP = s3.SDL_HINT_MAC_BACKGROUND_APP;
pub const SDL_HINT_WINDOW_ACTIVATE_WHEN_SHOWN = s3.SDL_HINT_WINDOW_ACTIVATE_WHEN_SHOWN;
pub const SDL_HITTEST_DRAGGABLE = s3.SDL_HITTEST_DRAGGABLE;
pub const SDL_HITTEST_NORMAL = s3.SDL_HITTEST_NORMAL;
pub const SDL_HITTEST_RESIZE_BOTTOM = s3.SDL_HITTEST_RESIZE_BOTTOM;
pub const SDL_HITTEST_RESIZE_BOTTOMLEFT = s3.SDL_HITTEST_RESIZE_BOTTOMLEFT;
pub const SDL_HITTEST_RESIZE_BOTTOMRIGHT = s3.SDL_HITTEST_RESIZE_BOTTOMRIGHT;
pub const SDL_HITTEST_RESIZE_LEFT = s3.SDL_HITTEST_RESIZE_LEFT;
pub const SDL_HITTEST_RESIZE_RIGHT = s3.SDL_HITTEST_RESIZE_RIGHT;
pub const SDL_HITTEST_RESIZE_TOP = s3.SDL_HITTEST_RESIZE_TOP;
pub const SDL_HITTEST_RESIZE_TOPLEFT = s3.SDL_HITTEST_RESIZE_TOPLEFT;
pub const SDL_HITTEST_RESIZE_TOPRIGHT = s3.SDL_HITTEST_RESIZE_TOPRIGHT;
pub const SDL_HitTestResult = s3.SDL_HitTestResult;
pub const SDL_INIT_AUDIO = s3.SDL_INIT_AUDIO;
pub const SDL_INIT_GAMEPAD = s3.SDL_INIT_GAMEPAD;
pub const SDL_INIT_VIDEO = s3.SDL_INIT_VIDEO;
pub const SDL_JoystickID = s3.SDL_JoystickID;
pub const SDL_KMOD_ALT = s3.SDL_KMOD_ALT;
pub const SDL_KMOD_CTRL = s3.SDL_KMOD_CTRL;
pub const SDL_KMOD_GUI = s3.SDL_KMOD_GUI;
pub const SDL_KMOD_SHIFT = s3.SDL_KMOD_SHIFT;
pub const SDL_Keycode = s3.SDL_Keycode;
pub const SDL_Keymod = s3.SDL_Keymod;
pub const SDL_LOGICAL_PRESENTATION_DISABLED = s3.SDL_LOGICAL_PRESENTATION_DISABLED;
pub const SDL_LOGICAL_PRESENTATION_LETTERBOX = s3.SDL_LOGICAL_PRESENTATION_LETTERBOX;
pub const SDL_PATHTYPE_DIRECTORY = s3.SDL_PATHTYPE_DIRECTORY;
pub const SDL_PATHTYPE_FILE = s3.SDL_PATHTYPE_FILE;
pub const SDL_PIXELFORMAT_ARGB8888 = s3.SDL_PIXELFORMAT_ARGB8888;
pub const SDL_PIXELFORMAT_RGBA32 = s3.SDL_PIXELFORMAT_RGBA32;
pub const SDL_PIXELFORMAT_RGBA64_FLOAT = s3.SDL_PIXELFORMAT_RGBA64_FLOAT;
pub const SDL_PIXELFORMAT_RGBA8888 = s3.SDL_PIXELFORMAT_RGBA8888;
pub const SDL_PIXELFORMAT_UNKNOWN = s3.SDL_PIXELFORMAT_UNKNOWN;
pub const SDL_PIXELFORMAT_XRGB8888 = s3.SDL_PIXELFORMAT_XRGB8888;
pub const SDL_PROCESS_STDIO_NULL = s3.SDL_PROCESS_STDIO_NULL;
pub const SDL_PROP_GAMEPAD_CAP_RUMBLE_BOOLEAN = s3.SDL_PROP_GAMEPAD_CAP_RUMBLE_BOOLEAN;
pub const SDL_PROP_PROCESS_CREATE_ARGS_POINTER = s3.SDL_PROP_PROCESS_CREATE_ARGS_POINTER;
pub const SDL_PROP_PROCESS_CREATE_STDERR_NUMBER = s3.SDL_PROP_PROCESS_CREATE_STDERR_NUMBER;
pub const SDL_PROP_PROCESS_CREATE_STDOUT_NUMBER = s3.SDL_PROP_PROCESS_CREATE_STDOUT_NUMBER;
pub const SDL_PROP_RENDERER_CREATE_GPU_SHADERS_MSL_BOOLEAN = s3.SDL_PROP_RENDERER_CREATE_GPU_SHADERS_MSL_BOOLEAN;
pub const SDL_PROP_RENDERER_CREATE_GPU_SHADERS_SPIRV_BOOLEAN = s3.SDL_PROP_RENDERER_CREATE_GPU_SHADERS_SPIRV_BOOLEAN;
pub const SDL_PROP_RENDERER_CREATE_NAME_STRING = s3.SDL_PROP_RENDERER_CREATE_NAME_STRING;
pub const SDL_PROP_RENDERER_CREATE_OUTPUT_COLORSPACE_NUMBER = s3.SDL_PROP_RENDERER_CREATE_OUTPUT_COLORSPACE_NUMBER;
pub const SDL_PROP_RENDERER_CREATE_WINDOW_POINTER = s3.SDL_PROP_RENDERER_CREATE_WINDOW_POINTER;
pub const SDL_PROP_RENDERER_GPU_DEVICE_POINTER = s3.SDL_PROP_RENDERER_GPU_DEVICE_POINTER;
pub const SDL_PROP_RENDERER_HDR_ENABLED_BOOLEAN = s3.SDL_PROP_RENDERER_HDR_ENABLED_BOOLEAN;
pub const SDL_PROP_RENDERER_HDR_HEADROOM_FLOAT = s3.SDL_PROP_RENDERER_HDR_HEADROOM_FLOAT;
pub const SDL_PROP_RENDERER_SDR_WHITE_POINT_FLOAT = s3.SDL_PROP_RENDERER_SDR_WHITE_POINT_FLOAT;
pub const SDL_PROP_RENDERER_TEXTURE_FORMATS_POINTER = s3.SDL_PROP_RENDERER_TEXTURE_FORMATS_POINTER;
pub const SDL_PROP_TEXTURE_GPU_TEXTURE_POINTER = s3.SDL_PROP_TEXTURE_GPU_TEXTURE_POINTER;
pub const SDL_PROP_WINDOW_CREATE_FLAGS_NUMBER = s3.SDL_PROP_WINDOW_CREATE_FLAGS_NUMBER;
pub const SDL_PROP_WINDOW_CREATE_HEIGHT_NUMBER = s3.SDL_PROP_WINDOW_CREATE_HEIGHT_NUMBER;
pub const SDL_PROP_WINDOW_CREATE_TITLE_STRING = s3.SDL_PROP_WINDOW_CREATE_TITLE_STRING;
pub const SDL_PROP_WINDOW_CREATE_WIDTH_NUMBER = s3.SDL_PROP_WINDOW_CREATE_WIDTH_NUMBER;
pub const SDL_PROP_WINDOW_CREATE_X_NUMBER = s3.SDL_PROP_WINDOW_CREATE_X_NUMBER;
pub const SDL_PROP_WINDOW_CREATE_Y_NUMBER = s3.SDL_PROP_WINDOW_CREATE_Y_NUMBER;
pub const SDL_PathInfo = s3.SDL_PathInfo;
pub const SDL_PixelFormat = s3.SDL_PixelFormat;
pub const SDL_Point = s3.SDL_Point;
pub const SDL_Rect = s3.SDL_Rect;
pub const SDL_RendererLogicalPresentation = s3.SDL_RendererLogicalPresentation;
pub const SDL_SCALEMODE_LINEAR = s3.SDL_SCALEMODE_LINEAR;
pub const SDL_SCALEMODE_NEAREST = s3.SDL_SCALEMODE_NEAREST;
pub const SDL_SCANCODE_UP = s3.SDL_SCANCODE_UP;
pub const SDL_SOFTWARE_RENDERER = s3.SDL_SOFTWARE_RENDERER;
pub const SDL_SYSTEM_CURSOR_DEFAULT = s3.SDL_SYSTEM_CURSOR_DEFAULT;
pub const SDL_SYSTEM_CURSOR_POINTER = s3.SDL_SYSTEM_CURSOR_POINTER;
pub const SDL_ScaleMode = s3.SDL_ScaleMode;
pub const SDL_TEXTUREACCESS_STATIC = s3.SDL_TEXTUREACCESS_STATIC;
pub const SDL_TEXTUREACCESS_STREAMING = s3.SDL_TEXTUREACCESS_STREAMING;
pub const SDL_TEXTUREACCESS_TARGET = s3.SDL_TEXTUREACCESS_TARGET;
pub const SDL_TextureAccess = s3.SDL_TextureAccess;
pub const SDL_Vertex = s3.SDL_Vertex;
pub const SDL_WINDOWPOS_CENTERED = s3.SDL_WINDOWPOS_CENTERED;
pub const SDL_WindowFlags = s3.SDL_WindowFlags;
pub const SDL_WindowID = s3.SDL_WindowID;
