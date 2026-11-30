//! A picture the tracker draws (a file card, a seed's code) shown on the
//! modern menu: drawn in tracker units at four pixels each, kept as a
//! texture, and drawn again only when what it shows, or the renderer it's
//! on, changes.
const std = @import("std");
const c = @import("sdl.zig").c;
const tracker = @import("tracker.zig");

/// Painted behind the picture, and keyed out as it goes in the texture.
pub const kKey: u32 = 0xff00ff;

pub fn Picture(comptime w_units: usize, comptime h_units: usize) type {
    return struct {
        const Self = @This();
        const kScale = 4;
        const kW = w_units * kScale;
        const kH = h_units * kScale;

        px: [kW * kH]u32 = undefined,
        tex: ?*c.SDL_Texture = null,
        r: ?*c.SDL_Renderer = null,
        /// What it shows, as the caller tells one thing from another.
        shows: ?u64 = null,

        /// A canvas to draw it into, when it has to be drawn again for
        /// `shows` on `r`; null when the texture already has it.
        pub fn canvas(self: *Self, r: *c.SDL_Renderer, shows: u64) ?tracker.Canvas {
            if (self.tex != null and self.r == r and self.shows == shows) return null;
            self.shows = shows;
            return .{ .px = &self.px, .pitch = kW, .w = kW, .h = kH, .scale = kScale };
        }

        /// Sends what was drawn into canvas()'s canvas to the texture.
        pub fn upload(self: *Self, r: *c.SDL_Renderer) void {
            for (&self.px) |*p| p.* = if (p.* == kKey) 0 else p.* | 0xff000000;
            if (self.r != r) self.tex = null; // went with the renderer it was on
            if (self.tex == null) {
                self.tex = c.SDL_CreateTexture(r, c.SDL_PIXELFORMAT_ARGB8888, c.SDL_TEXTUREACCESS_STATIC, kW, kH);
                if (self.tex) |t| {
                    _ = c.SDL_SetTextureBlendMode(t, c.SDL_BLENDMODE_BLEND);
                    _ = c.SDL_SetTextureScaleMode(t, c.SDL_SCALEMODE_LINEAR);
                }
            }
            self.r = r;
            const t = self.tex orelse {
                self.shows = null;
                return;
            };
            _ = c.SDL_UpdateTexture(t, null, &self.px, kW * 4);
        }

        /// Draws it at `x`, `y`, `scale` layout units to a tracker unit.
        pub fn show(self: *const Self, r: *c.SDL_Renderer, x: f32, y: f32, scale: f32) void {
            const t = self.tex orelse return;
            _ = c.SDL_RenderTexture(r, t, null, &.{ .x = x, .y = y, .w = w_units * scale, .h = h_units * scale });
        }

        /// Draw it again next time, whatever it shows.
        pub fn forget(self: *Self) void {
            self.shows = null;
        }

        /// Lets go of the texture, before its renderer goes.
        pub fn release(self: *Self) void {
            if (self.tex) |t| c.SDL_DestroyTexture(t);
            self.tex = null;
            self.r = null;
            self.shows = null;
        }
    };
}

/// A seed's code as a picture's `shows`: its five pictures in one number.
pub fn codeKey(code: [5]u8) u64 {
    var k: u64 = 0;
    for (code) |v| k = k << 8 | v;
    return k;
}

/// A seed's code, drawn where `x`, `y` is its top left.
pub const CodeStrip = struct {
    pic: Picture(tracker.kCodeW, tracker.kCodeH) = .{},

    /// Its width at `scale`.
    pub fn width(scale: f32) f32 {
        return @as(f32, tracker.kCodeW) * scale;
    }

    pub fn height(scale: f32) f32 {
        return @as(f32, tracker.kCodeH) * scale;
    }

    pub fn draw(self: *CodeStrip, r: *c.SDL_Renderer, gfx: *const tracker.Gfx, code: [5]u8, x: f32, y: f32, scale: f32) void {
        if (self.pic.canvas(r, codeKey(code))) |cv| {
            tracker.drawCode(cv, gfx, code, kKey);
            self.pic.upload(r);
        }
        self.pic.show(r, x, y, scale);
    }

    pub fn release(self: *CodeStrip) void {
        self.pic.release();
    }
};

test "a code's key tells codes apart" {
    try std.testing.expect(codeKey(.{ 1, 2, 3, 4, 5 }) != codeKey(.{ 1, 2, 3, 5, 4 }));
}
