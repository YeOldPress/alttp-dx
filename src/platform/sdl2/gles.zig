//! SDL3's GPU render states on SDL2: the game's own fragment shaders (the
//! lighting, HD water and lava, and the CRT looks) run in SDL2's OpenGL ES
//! renderer. SDL2 has nothing for that itself, but it'll finish what it's
//! drawing and hand over a texture, and the rest is plain OpenGL: one quad
//! over the current target with the game's shader, and everything put back
//! the way SDL2 left it.
//!
//! Needs OpenGL ES 3, which the Switch's Mesa gives whoever asks for 2. On
//! any other renderer there's no device and the game draws without shaders.
const std = @import("std");
const s3 = @import("sdl3");
const s2 = @import("sdl2");

const GL_TRIANGLE_STRIP = 0x0005;
const GL_BLEND = 0x0BE2;
const GL_VIEWPORT = 0x0BA2;
const GL_SCISSOR_TEST = 0x0C11;
const GL_TEXTURE_2D = 0x0DE1;
const GL_UNSIGNED_BYTE = 0x1401;
const GL_HALF_FLOAT = 0x140B;
const GL_RED = 0x1903;
const GL_BLUE = 0x1905;
const GL_ALPHA = 0x1906;
const GL_RGBA = 0x1908;
const GL_VERSION = 0x1F02;
const GL_NEAREST = 0x2600;
const GL_LINEAR = 0x2601;
const GL_TEXTURE_MAG_FILTER = 0x2800;
const GL_TEXTURE_MIN_FILTER = 0x2801;
const GL_TEXTURE_WRAP_S = 0x2802;
const GL_TEXTURE_WRAP_T = 0x2803;
const GL_TEXTURE_BINDING_2D = 0x8069;
const GL_CLAMP_TO_EDGE = 0x812F;
const GL_TEXTURE0 = 0x84C0;
const GL_VERTEX_ARRAY_BINDING = 0x85B5;
const GL_RGBA16F = 0x881A;
const GL_STREAM_DRAW = 0x88E0;
const GL_UNIFORM_BUFFER = 0x8A11;
const GL_FRAGMENT_SHADER = 0x8B30;
const GL_VERTEX_SHADER = 0x8B31;
const GL_COMPILE_STATUS = 0x8B81;
const GL_LINK_STATUS = 0x8B82;
const GL_CURRENT_PROGRAM = 0x8B8D;
const GL_TEXTURE_SWIZZLE_R = 0x8E42;
const GL_TEXTURE_SWIZZLE_B = 0x8E44;
const GL_TEXTURE_SWIZZLE_A = 0x8E45;

/// The calls used, by name less the "gl".
const Gl = struct {
    ActiveTexture: *const fn (u32) callconv(.c) void,
    AttachShader: *const fn (u32, u32) callconv(.c) void,
    BindBuffer: *const fn (u32, u32) callconv(.c) void,
    BindBufferBase: *const fn (u32, u32, u32) callconv(.c) void,
    BindSampler: *const fn (u32, u32) callconv(.c) void,
    BindTexture: *const fn (u32, u32) callconv(.c) void,
    BindVertexArray: *const fn (u32) callconv(.c) void,
    BufferData: *const fn (u32, isize, ?*const anyopaque, u32) callconv(.c) void,
    CompileShader: *const fn (u32) callconv(.c) void,
    CreateProgram: *const fn () callconv(.c) u32,
    CreateShader: *const fn (u32) callconv(.c) u32,
    DeleteBuffers: *const fn (c_int, [*]const u32) callconv(.c) void,
    DeleteProgram: *const fn (u32) callconv(.c) void,
    DeleteShader: *const fn (u32) callconv(.c) void,
    Disable: *const fn (u32) callconv(.c) void,
    DrawArrays: *const fn (u32, c_int, c_int) callconv(.c) void,
    Enable: *const fn (u32) callconv(.c) void,
    GenBuffers: *const fn (c_int, [*]u32) callconv(.c) void,
    GenSamplers: *const fn (c_int, [*]u32) callconv(.c) void,
    GenVertexArrays: *const fn (c_int, [*]u32) callconv(.c) void,
    GetIntegerv: *const fn (u32, [*]c_int) callconv(.c) void,
    GetProgramInfoLog: *const fn (u32, c_int, ?*c_int, [*]u8) callconv(.c) void,
    GetProgramiv: *const fn (u32, u32, *c_int) callconv(.c) void,
    GetShaderInfoLog: *const fn (u32, c_int, ?*c_int, [*]u8) callconv(.c) void,
    GetShaderiv: *const fn (u32, u32, *c_int) callconv(.c) void,
    GetString: *const fn (u32) callconv(.c) ?[*:0]const u8,
    GetUniformBlockIndex: *const fn (u32, [*:0]const u8) callconv(.c) u32,
    GetUniformLocation: *const fn (u32, [*:0]const u8) callconv(.c) c_int,
    IsEnabled: *const fn (u32) callconv(.c) u8,
    LinkProgram: *const fn (u32) callconv(.c) void,
    ReadPixels: *const fn (c_int, c_int, c_int, c_int, u32, u32, *anyopaque) callconv(.c) void,
    SamplerParameteri: *const fn (u32, u32, c_int) callconv(.c) void,
    ShaderSource: *const fn (u32, c_int, [*]const [*]const u8, [*]const c_int) callconv(.c) void,
    TexImage2D: *const fn (u32, c_int, c_int, c_int, c_int, c_int, u32, u32, ?*const anyopaque) callconv(.c) void,
    TexParameteri: *const fn (u32, u32, c_int) callconv(.c) void,
    Uniform1f: *const fn (c_int, f32) callconv(.c) void,
    Uniform1i: *const fn (c_int, c_int) callconv(.c) void,
    Uniform4f: *const fn (c_int, f32, f32, f32, f32) callconv(.c) void,
    UniformBlockBinding: *const fn (u32, u32, u32) callconv(.c) void,
    UseProgram: *const fn (u32) callconv(.c) void,
    Viewport: *const fn (c_int, c_int, c_int, c_int) callconv(.c) void,

    fn load() ?Gl {
        var gl: Gl = undefined;
        inline for (@typeInfo(Gl).@"struct".field_names) |name| {
            @field(gl, name) = @ptrCast(@alignCast(s2.SDL_GL_GetProcAddress("gl" ++ name) orelse return null));
        }
        return gl;
    }
};

/// What the game takes for SDL3's GPU device: OpenGL on one renderer.
const Device = struct {
    renderer: *s2.SDL_Renderer,
    gl: Gl,
    /// Whether SDL2 keeps its textures' red and blue the other way round.
    /// Its ES renderer does, and swaps them in shaders of its own.
    swapped: bool,
    vao: u32,
    nearest: u32,
    linear: u32,
};

var g_device: ?Device = null;
/// The last renderer asked about that can't, so it's only looked into once.
var g_refused: ?*s2.SDL_Renderer = null;

/// The renderer's device, or null if the game's shaders can't run on it.
pub fn device(r: *s2.SDL_Renderer) ?*s3.SDL_GPUDevice {
    if (g_device) |*d| if (d.renderer == r) return @ptrCast(d);
    if (g_refused == r) return null;
    g_device = open(r);
    if (g_device) |*d| return @ptrCast(d);
    g_refused = r;
    return null;
}

/// The renderer's going, and everything made on it.
pub fn forget(r: ?*s2.SDL_Renderer) void {
    if (g_refused == r) g_refused = null;
    if (g_device) |d| if (d.renderer == r) {
        g_device = null;
        g_floats = @splat(null);
        g_kept = @splat(null);
        g_timer = null;
        g_active = null;
    };
}

fn open(r: *s2.SDL_Renderer) ?Device {
    var info: s2.SDL_RendererInfo = undefined;
    if (s2.SDL_GetRendererInfo(r, &info) != 0) return null;
    if (!std.mem.eql(u8, std.mem.span(info.name), "opengles2")) return null;
    _ = s2.SDL_RenderFlush(r);
    const gl = Gl.load() orelse {
        std.debug.print("Shaders: OpenGL ES 3's calls aren't all there\n", .{});
        return null;
    };
    const version = std.mem.span(gl.GetString(GL_VERSION) orelse return null);
    std.debug.print("Shaders: {s}\n", .{version});
    if (!std.mem.startsWith(u8, version, "OpenGL ES 3")) return null;
    var d = Device{ .renderer = r, .gl = gl, .swapped = undefined, .vao = 0, .nearest = 0, .linear = 0 };
    d.swapped = isSwapped(r, &gl) orelse return null;
    gl.GenVertexArrays(1, @ptrCast(&d.vao));
    for ([_]*u32{ &d.nearest, &d.linear }, [_]c_int{ GL_NEAREST, GL_LINEAR }) |s, filter| {
        gl.GenSamplers(1, @ptrCast(s));
        gl.SamplerParameteri(s.*, GL_TEXTURE_MIN_FILTER, filter);
        gl.SamplerParameteri(s.*, GL_TEXTURE_MAG_FILTER, filter);
        gl.SamplerParameteri(s.*, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
        gl.SamplerParameteri(s.*, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    }
    g_timer = openTimer(&gl);
    return d;
}

/// Paints a texture red through SDL2 and looks at what OpenGL has.
fn isSwapped(r: *s2.SDL_Renderer, gl: *const Gl) ?bool {
    const t = s2.SDL_CreateTexture(r, s2.SDL_PIXELFORMAT_ARGB8888, s2.SDL_TEXTUREACCESS_TARGET, 4, 4) orelse return null;
    defer s2.SDL_DestroyTexture(t);
    const before = s2.SDL_GetRenderTarget(r);
    if (s2.SDL_SetRenderTarget(r, t) != 0) return null;
    defer _ = s2.SDL_SetRenderTarget(r, before);
    _ = s2.SDL_SetRenderDrawBlendMode(r, s2.SDL_BLENDMODE_NONE);
    _ = s2.SDL_SetRenderDrawColor(r, 255, 0, 0, 255);
    // A filled rectangle and not a clear, which one SDL2 doesn't swap.
    _ = s2.SDL_RenderFillRect(r, null);
    _ = s2.SDL_RenderFlush(r);
    var px: [4]u8 = .{ 0, 0, 0, 0 };
    gl.ReadPixels(1, 1, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, &px);
    return px[2] > px[0];
}

// ---------------------------------------------------------------- textures

/// The floating-point textures made here, which SDL2 takes for its own kind.
var g_floats: [8]?*s2.SDL_Texture = @splat(null);

fn isFloat(t: *s2.SDL_Texture) bool {
    return std.mem.indexOfScalar(?*s2.SDL_Texture, &g_floats, t) != null;
}

/// A texture's name in OpenGL.
fn textureName(gl: *const Gl, t: *s2.SDL_Texture) u32 {
    var id: c_int = 0;
    gl.ActiveTexture(GL_TEXTURE0);
    _ = s2.SDL_GL_BindTexture(t, null, null);
    gl.GetIntegerv(GL_TEXTURE_BINDING_2D, @ptrCast(&id));
    // Has SDL2 forget what it thinks is bound, as well.
    _ = s2.SDL_GL_UnbindTexture(t);
    return @intCast(id);
}

/// A texture of half floats to draw light into. SDL2 has no such format, so
/// it makes one of its own and the pixels behind it are swapped for floats.
pub fn createFloatTexture(r: *s2.SDL_Renderer, w: c_int, h: c_int) ?*s2.SDL_Texture {
    if (device(r) == null) return null;
    const gl = &g_device.?.gl;
    const slot = std.mem.indexOfScalar(?*s2.SDL_Texture, &g_floats, null) orelse return null;
    const t = s2.SDL_CreateTexture(r, s2.SDL_PIXELFORMAT_ARGB8888, s2.SDL_TEXTUREACCESS_TARGET, w, h) orelse return null;
    const id = textureName(gl, t);
    gl.BindTexture(GL_TEXTURE_2D, id);
    gl.TexImage2D(GL_TEXTURE_2D, 0, GL_RGBA16F, w, h, 0, GL_RGBA, GL_HALF_FLOAT, null);
    gl.BindTexture(GL_TEXTURE_2D, 0);
    g_floats[slot] = t;
    const before = s2.SDL_GetRenderTarget(r);
    if (s2.SDL_SetRenderTarget(r, t) != 0) {
        // It can't draw into floats. Bytes will do: only light brighter than
        // the art is lost.
        std.debug.print("Shaders: no floating-point textures\n", .{});
        gl.BindTexture(GL_TEXTURE_2D, id);
        gl.TexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, w, h, 0, GL_RGBA, GL_UNSIGNED_BYTE, null);
        gl.BindTexture(GL_TEXTURE_2D, 0);
    }
    _ = s2.SDL_SetRenderTarget(r, before);
    return t;
}

pub fn textureGone(t: ?*s2.SDL_Texture) void {
    for (&g_floats) |*f| {
        if (f.* != null and f.* == t) f.* = null;
    }
    for (&g_kept) |*k| {
        if (k.* != null and k.* == t) k.* = null;
    }
}

// ----------------------------------------------------------------- shaders

/// The frame's corners, from nothing but their numbers.
const kVertex =
    \\#version 300 es
    \\uniform highp vec4 u_src;
    \\uniform highp float u_flip;
    \\out highp vec2 v_uv;
    \\out highp vec4 v_color;
    \\void main() {
    \\    highp vec2 c = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
    \\    v_uv = u_src.xy + c * u_src.zw;
    \\    v_color = vec4(1.0);
    \\    gl_Position = vec4(c.x * 2.0 - 1.0, (c.y * 2.0 - 1.0) * u_flip, 0.0, 1.0);
    \\}
    \\
;
/// Around the game's shader: what it gives out goes in whichever order the
/// target keeps its colors.
const kBefore = "#version 300 es\n#define main shade\n";
const kAfter =
    \\
    \\#undef main
    \\uniform bool u_swap;
    \\void main() {
    \\    shade();
    \\    if (u_swap) o_color = o_color.bgra;
    \\}
    \\
;

const Shader = struct { source: []const u8 };

pub fn createShader(info: *const s3.SDL_GPUShaderCreateInfo) ?*s3.SDL_GPUShader {
    if (info.format != s3.SDL_GPU_SHADERFORMAT_PRIVATE) return null;
    const sh = std.heap.c_allocator.create(Shader) catch return null;
    // The game's are all embedded, so they're kept by address.
    sh.* = .{ .source = info.code[0..info.code_size] };
    return @ptrCast(sh);
}

pub fn releaseShader(shader: ?*s3.SDL_GPUShader) void {
    const sh: *Shader = @ptrCast(@alignCast(shader orelse return));
    std.heap.c_allocator.destroy(sh);
}

/// A sampler is only ever nearest or linear, and those two are the device's.
pub fn createSampler(info: *const s3.SDL_GPUSamplerCreateInfo) ?*s3.SDL_GPUSampler {
    if (g_device) |*d| return @ptrCast(if (info.mag_filter == s3.SDL_GPU_FILTER_LINEAR) &d.linear else &d.nearest);
    return null;
}

/// The textures a shader reads besides the one it's drawn with.
const kMaxExtra = 7;

const State = struct {
    program: u32,
    u_src: c_int,
    u_flip: c_int,
    u_swap: c_int,
    uniforms: u32,
    extra: [kMaxExtra]u32,
    samplers: [kMaxExtra]u32,
    n: usize,
};

var g_active: ?*State = null;

fn compile(gl: *const Gl, kind: u32, parts: []const []const u8) ?u32 {
    var ptrs: [4][*]const u8 = undefined;
    var lens: [4]c_int = undefined;
    for (parts, 0..) |p, i| {
        ptrs[i] = p.ptr;
        lens[i] = @intCast(p.len);
    }
    const s = gl.CreateShader(kind);
    gl.ShaderSource(s, @intCast(parts.len), &ptrs, &lens);
    gl.CompileShader(s);
    var fine: c_int = 0;
    gl.GetShaderiv(s, GL_COMPILE_STATUS, &fine);
    if (fine != 0) return s;
    var text: [1024]u8 = @splat(0);
    gl.GetShaderInfoLog(s, text.len, null, &text);
    std.debug.print("Shaders: won't compile: {s}\n", .{std.mem.sliceTo(&text, 0)});
    gl.DeleteShader(s);
    return null;
}

pub fn createState(r: *s2.SDL_Renderer, info: *const s3.SDL_GPURenderStateCreateInfo) ?*s3.SDL_GPURenderState {
    if (device(r) == null) return null;
    const d = &g_device.?;
    const gl = &d.gl;
    const sh: *Shader = @ptrCast(@alignCast(info.fragment_shader orelse return null));
    const n: usize = @intCast(info.num_sampler_bindings);
    if (n > kMaxExtra) return null;
    _ = s2.SDL_RenderFlush(r);
    // spirv-cross puts the version on the first line, and it has to be first.
    const line = std.mem.indexOfScalar(u8, sh.source, '\n') orelse return null;
    const vs = compile(gl, GL_VERTEX_SHADER, &.{kVertex}) orelse return null;
    defer gl.DeleteShader(vs);
    const fs = compile(gl, GL_FRAGMENT_SHADER, &.{ kBefore, sh.source[line + 1 ..], kAfter }) orelse return null;
    defer gl.DeleteShader(fs);
    const program = gl.CreateProgram();
    gl.AttachShader(program, vs);
    gl.AttachShader(program, fs);
    gl.LinkProgram(program);
    var fine: c_int = 0;
    gl.GetProgramiv(program, GL_LINK_STATUS, &fine);
    if (fine == 0) {
        var text: [1024]u8 = @splat(0);
        gl.GetProgramInfoLog(program, text.len, null, &text);
        std.debug.print("Shaders: won't link: {s}\n", .{std.mem.sliceTo(&text, 0)});
        gl.DeleteProgram(program);
        return null;
    }
    const st = std.heap.c_allocator.create(State) catch {
        gl.DeleteProgram(program);
        return null;
    };
    st.* = .{
        .program = program,
        .u_src = gl.GetUniformLocation(program, "u_src"),
        .u_flip = gl.GetUniformLocation(program, "u_flip"),
        .u_swap = gl.GetUniformLocation(program, "u_swap"),
        .uniforms = 0,
        .extra = undefined,
        .samplers = undefined,
        .n = n,
    };
    for (0..n) |i| {
        const t: *s2.SDL_Texture = @ptrCast(@alignCast(info.sampler_bindings[i].texture.?));
        st.extra[i] = textureName(gl, t);
        keepOrder(d, t, st.extra[i]);
        st.samplers[i] = @as(*const u32, @ptrCast(@alignCast(info.sampler_bindings[i].sampler.?))).*;
    }
    gl.GenBuffers(1, @ptrCast(&st.uniforms));

    var was: c_int = 0;
    gl.GetIntegerv(GL_CURRENT_PROGRAM, @ptrCast(&was));
    gl.UseProgram(program);
    // The order each shader's source binds them in. The mask is what
    // light_map.frag is drawn with, and the second of light_apply.frag's.
    const lit = gl.GetUniformLocation(program, "u_frame") >= 0;
    for ([_]struct { [*:0]const u8, c_int }{
        .{ "u_texture", 0 },
        .{ "u_frame", 0 },
        .{ "u_mask", if (lit) 1 else 0 },
        .{ "u_light", 2 },
        .{ "u_noise", 3 },
        .{ "u_soft", 4 },
        .{ "u_wide", 5 },
        .{ "u_slope", 6 },
        .{ "u_glow", 7 },
    }) |s| {
        const at = gl.GetUniformLocation(program, s[0]);
        if (at >= 0) gl.Uniform1i(at, s[1]);
    }
    const block = gl.GetUniformBlockIndex(program, "Params");
    if (block != 0xffffffff) gl.UniformBlockBinding(program, block, 0);
    gl.UseProgram(@intCast(was));
    return @ptrCast(st);
}

pub fn destroyState(state: ?*s3.SDL_GPURenderState) void {
    const st: *State = @ptrCast(@alignCast(state orelse return));
    if (g_active == st) g_active = null;
    if (g_device) |*d| {
        d.gl.DeleteProgram(st.program);
        d.gl.DeleteBuffers(1, @ptrCast(&st.uniforms));
    }
    std.heap.c_allocator.destroy(st);
}

pub fn setUniforms(state: ?*s3.SDL_GPURenderState, data: ?*const anyopaque, length: u32) bool {
    const st: *State = @ptrCast(@alignCast(state orelse return false));
    const gl = &(g_device orelse return false).gl;
    gl.BindBuffer(GL_UNIFORM_BUFFER, st.uniforms);
    gl.BufferData(GL_UNIFORM_BUFFER, length, data, GL_STREAM_DRAW);
    gl.BindBuffer(GL_UNIFORM_BUFFER, 0);
    return true;
}

pub fn setState(state: ?*s3.SDL_GPURenderState) bool {
    g_active = if (state) |s| @ptrCast(@alignCast(s)) else null;
    return true;
}

pub fn active() bool {
    return g_active != null;
}

/// Draws `tex`'s `src` part over the whole of the current target through the
/// active shader, replacing what's there: the only way the game uses one.
pub fn draw(r: *s2.SDL_Renderer, tex: *s2.SDL_Texture, src: ?*const s3.SDL_FRect) bool {
    const st = g_active orelse return false;
    if (g_device == null or g_device.?.renderer != r) return false;
    const d = &g_device.?;
    const gl = &d.gl;
    _ = s2.SDL_RenderFlush(r);

    const target = s2.SDL_GetRenderTarget(r);
    var w: c_int = 0;
    var h: c_int = 0;
    if (target) |t| {
        _ = s2.SDL_QueryTexture(t, null, null, &w, &h);
    } else {
        _ = s2.SDL_GetRendererOutputSize(r, &w, &h);
    }
    var tw: c_int = 0;
    var th: c_int = 0;
    if (s2.SDL_QueryTexture(tex, null, null, &tw, &th) != 0) return false;
    const fw: f32 = @floatFromInt(@max(tw, 1));
    const fh: f32 = @floatFromInt(@max(th, 1));
    const uv: [4]f32 = if (src) |s| .{ s.x / fw, s.y / fh, s.w / fw, s.h / fh } else .{ 0, 0, 1, 1 };

    // What SDL2 remembers setting.
    var program: c_int = 0;
    var vao: c_int = 0;
    var view: [4]c_int = undefined;
    gl.GetIntegerv(GL_CURRENT_PROGRAM, @ptrCast(&program));
    gl.GetIntegerv(GL_VERTEX_ARRAY_BINDING, @ptrCast(&vao));
    gl.GetIntegerv(GL_VIEWPORT, &view);
    const blend = gl.IsEnabled(GL_BLEND) != 0;
    const scissor = gl.IsEnabled(GL_SCISSOR_TEST) != 0;

    const name = textureName(gl, tex);
    const kept = isKept(tex);
    for (st.extra[0..st.n], st.samplers[0..st.n], 1..) |id, sampler, i| {
        gl.ActiveTexture(GL_TEXTURE0 + @as(u32, @intCast(i)));
        gl.BindTexture(GL_TEXTURE_2D, id);
        gl.BindSampler(@intCast(i), sampler);
    }
    gl.ActiveTexture(GL_TEXTURE0);
    gl.BindTexture(GL_TEXTURE_2D, name);
    if (!kept) setOrder(d, tex, true);
    gl.BindSampler(0, scaleSampler(d, tex));

    gl.UseProgram(st.program);
    gl.Uniform4f(st.u_src, uv[0], uv[1], uv[2], uv[3]);
    // A texture's first row is the top of the picture, and the window's is
    // the bottom.
    gl.Uniform1f(st.u_flip, if (target == null) -1 else 1);
    gl.Uniform1i(st.u_swap, @intFromBool(d.swapped and target != null and !isFloat(target.?)));
    gl.BindBufferBase(GL_UNIFORM_BUFFER, 0, st.uniforms);
    gl.BindVertexArray(d.vao);
    gl.Viewport(0, 0, w, h);
    gl.Disable(GL_BLEND);
    gl.Disable(GL_SCISSOR_TEST);
    gl.DrawArrays(GL_TRIANGLE_STRIP, 0, 4);

    if (!kept) setOrder(d, tex, false);
    var i = 1 + st.n;
    while (i > 0) {
        i -= 1;
        gl.ActiveTexture(GL_TEXTURE0 + @as(u32, @intCast(i)));
        gl.BindTexture(GL_TEXTURE_2D, 0);
        gl.BindSampler(@intCast(i), 0);
    }
    gl.BindBufferBase(GL_UNIFORM_BUFFER, 0, 0);
    gl.BindVertexArray(@intCast(vao));
    gl.UseProgram(@intCast(program));
    gl.Viewport(view[0], view[1], view[2], view[3]);
    if (blend) gl.Enable(GL_BLEND);
    if (scissor) gl.Enable(GL_SCISSOR_TEST);
    return true;
}

/// The textures only the game's shaders read, never SDL2's own, and so left
/// in the shaders' order for good.
var g_kept: [16]?*s2.SDL_Texture = @splat(null);

fn isKept(t: *s2.SDL_Texture) bool {
    return std.mem.indexOfScalar(?*s2.SDL_Texture, &g_kept, t) != null;
}

fn keepOrder(d: *const Device, t: *s2.SDL_Texture, id: u32) void {
    if (isKept(t)) return;
    const slot = std.mem.indexOfScalar(?*s2.SDL_Texture, &g_kept, null) orelse return;
    g_kept[slot] = t;
    d.gl.BindTexture(GL_TEXTURE_2D, id);
    setOrder(d, t, true);
    d.gl.BindTexture(GL_TEXTURE_2D, 0);
}

// ------------------------------------------------------------------ timing

const GL_EXTENSIONS = 0x1F03;
const GL_QUERY_RESULT = 0x8866;
const GL_QUERY_RESULT_AVAILABLE = 0x8867;
const GL_TIME_ELAPSED = 0x88BF;

/// How long the GPU takes over a frame, asked for a few frames ahead so as
/// never to wait for the answer. Not every GPU will say.
const Timer = struct {
    Begin: *const fn (u32, u32) callconv(.c) void,
    End: *const fn (u32) callconv(.c) void,
    Get: *const fn (u32, u32, *u32) callconv(.c) void,
    queries: [4]u32,
    asked: [4]bool = @splat(false),
    next: usize = 0,
    running: bool = false,
};
var g_timer: ?Timer = null;

fn openTimer(gl: *const Gl) ?Timer {
    const list = std.mem.span(gl.GetString(GL_EXTENSIONS) orelse return null);
    if (std.mem.indexOf(u8, list, "GL_EXT_disjoint_timer_query") == null) return null;
    const gen: *const fn (c_int, [*]u32) callconv(.c) void = @ptrCast(@alignCast(s2.SDL_GL_GetProcAddress("glGenQueriesEXT") orelse return null));
    var t = Timer{
        .Begin = @ptrCast(@alignCast(s2.SDL_GL_GetProcAddress("glBeginQueryEXT") orelse return null)),
        .End = @ptrCast(@alignCast(s2.SDL_GL_GetProcAddress("glEndQueryEXT") orelse return null)),
        .Get = @ptrCast(@alignCast(s2.SDL_GL_GetProcAddress("glGetQueryObjectuivEXT") orelse return null)),
        .queries = undefined,
    };
    gen(t.queries.len, &t.queries);
    return t;
}

/// From here to timeEnd is what's timed.
pub fn timeBegin() void {
    const t = if (g_timer) |*t| t else return;
    if (t.running or t.asked[t.next]) return;
    _ = s2.SDL_RenderFlush((g_device orelse return).renderer);
    t.Begin(GL_TIME_ELAPSED, t.queries[t.next]);
    t.running = true;
}

pub fn timeEnd() void {
    const t = if (g_timer) |*t| t else return;
    if (!t.running) return;
    _ = s2.SDL_RenderFlush((g_device orelse return).renderer);
    t.End(GL_TIME_ELAPSED);
    t.running = false;
    t.asked[t.next] = true;
    t.next = (t.next + 1) % t.queries.len;
}

/// A frame's time on the GPU in milliseconds, once it's known, or null.
pub fn timeTaken() ?f32 {
    const t = if (g_timer) |*t| t else return null;
    if (t.running) return null;
    // The one asked longest ago is the next to be asked again.
    for (0..t.queries.len) |i| {
        const k = (t.next + i) % t.queries.len;
        if (!t.asked[k]) continue;
        var v: u32 = 0;
        t.Get(t.queries[k], GL_QUERY_RESULT_AVAILABLE, &v);
        if (v == 0) return null;
        t.Get(t.queries[k], GL_QUERY_RESULT, &v);
        t.asked[k] = false;
        return @as(f32, @floatFromInt(v)) / 1e6;
    }
    return null;
}

/// How the texture it's drawn with is read: as its scale mode says, which
/// some SDL2s only pass on to OpenGL when they draw it themselves.
fn scaleSampler(d: *const Device, t: *s2.SDL_Texture) u32 {
    var mode: s2.SDL_ScaleMode = s2.SDL_ScaleModeNearest;
    _ = s2.SDL_GetTextureScaleMode(t, &mode);
    return if (mode == s2.SDL_ScaleModeNearest) d.nearest else d.linear;
}

/// Has the bound texture read as red, green, blue, with anything without an
/// alpha opaque; or puts it back for SDL2, whose shaders see to that.
fn setOrder(d: *const Device, t: *s2.SDL_Texture, on: bool) void {
    if (isFloat(t)) return;
    var format: u32 = 0;
    _ = s2.SDL_QueryTexture(t, &format, null, null, null);
    const swap = on and d.swapped;
    d.gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_R, if (swap) GL_BLUE else GL_RED);
    d.gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_B, if (swap) GL_RED else GL_BLUE);
    if (format == s2.SDL_PIXELFORMAT_RGB888)
        d.gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_A, if (on) 1 else GL_ALPHA);
}
