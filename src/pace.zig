//! Keeps the Switch at 60 frames a second by giving up some of the lighting's
//! detail when its GPU can't manage it all: it's a fraction of a desktop's,
//! and slower again out of the dock.
//!
//! It goes by how long the GPU takes over a frame, looked at two seconds at a
//! time so a room loading doesn't set it off, and only while that's too long:
//! a frame that's late because of the game's own work wouldn't be any sooner
//! for a plainer picture. First to go are walls' shadows and the flames' glow,
//! then the light and the water are drawn a step coarser, then at twice the
//! SNES's size, and never less, so HD water's always that. Somewhere easier,
//! it all comes back. Docking it or undocking it starts over.
const std = @import("std");

/// Frames looked at before deciding, and how many to let settle after.
const kWindow = 120;
const kSettle = 30;
/// More of a frame's 16.7 ms than this on the GPU is too much to count on.
const kBusy: f32 = 14.5;
/// Little enough that the next step up is sure to fit: each costs about two
/// and a half times the one below at the very most.
const kIdle: f32 = 5.5;
/// Without a GPU that says, a frame slower than this on average isn't 60 a
/// second, in milliseconds.
const kSlow: f32 = 18.0;
/// One long frame counts for no more than this.
const kLongest: f32 = 40;

pub const kSteps = 4;

/// The average of a window's worth of something.
const Mean = struct {
    sum: f32 = 0,
    n: f32 = 0,

    fn add(self: *Mean, v: f32) void {
        self.sum += @min(v, kLongest);
        self.n += 1;
    }

    fn take(self: *Mean) f32 {
        defer self.* = .{};
        return if (self.n == 0) 0 else self.sum / self.n;
    }
};

pub const Pace = struct {
    /// How many steps down it is: 0 is everything.
    step: u8 = 0,
    n: i32 = -kSettle,
    frames: Mean = .{},
    cpus: Mean = .{},
    gpus: Mean = .{},
    /// The last window's averages in milliseconds: a whole frame, the
    /// game's own work in it, and the GPU's, 0 if it doesn't say.
    frame_ms: f32 = 0,
    cpu_ms: f32 = 0,
    gpu_ms: f32 = 0,

    /// Takes how long a frame took, how much of that was the game's own
    /// work, and how long one took the GPU, if that's just been heard. True
    /// when it's changed step.
    pub fn frame(self: *Pace, ms: f32, cpu: f32, gpu: ?f32) bool {
        self.n += 1;
        if (self.n <= 0) return false;
        self.frames.add(ms);
        self.cpus.add(cpu);
        if (gpu) |g| self.gpus.add(g);
        if (self.n < kWindow) return false;
        self.n = 0;
        const told = self.gpus.n >= kWindow / 4;
        self.frame_ms = self.frames.take();
        self.cpu_ms = self.cpus.take();
        self.gpu_ms = self.gpus.take();
        const busy = if (told) self.gpu_ms > kBusy else self.frame_ms > kSlow;
        if (busy and self.step + 1 < kSteps) {
            self.step += 1;
        } else if (told and self.gpu_ms < kIdle and self.step > 0) {
            self.step -= 1;
        } else return false;
        self.n = -kSettle;
        return true;
    }

    /// How many screen pixels to a SNES pixel the light's drawn at, where
    /// `fit` would be the screen's own.
    pub fn scale(self: Pace, fit: c_int) c_int {
        return switch (self.step) {
            0, 1 => fit,
            2 => @min(fit, @max(fit - 1, 2)),
            else => @min(fit, 2),
        };
    }

    /// Whether walls' shadows and the glows are left out.
    pub fn simple(self: Pace) bool {
        return self.step >= 1;
    }
};

test "a steady 60 keeps everything, and a slow room change costs nothing" {
    var p = Pace{};
    for (0..1000) |i| try std.testing.expect(!p.frame(if (i % 200 == 0) 900 else 16.7, 9, 8));
    try std.testing.expectEqual(@as(u8, 0), p.step);
    try std.testing.expectEqual(@as(c_int, 5), p.scale(5));
    // Without hearing from the GPU, the same.
    for (0..1000) |i| try std.testing.expect(!p.frame(if (i % 200 == 0) 900 else 16.7, 9, null));
}

test "a GPU that's too slow gives up detail a step at a time, and gets it back" {
    var p = Pace{};
    for (0..149) |_| try std.testing.expect(!p.frame(25, 9, 22));
    try std.testing.expect(p.frame(25, 9, 22));
    try std.testing.expect(p.simple());
    try std.testing.expectEqual(@as(c_int, 5), p.scale(5));
    for (0..2000) |_| _ = p.frame(25, 9, 22);
    try std.testing.expectEqual(@as(u8, kSteps - 1), p.step);
    try std.testing.expectEqual(@as(c_int, 2), p.scale(5));
    // Not while it's only just managing, only once there's room to spare.
    for (0..2000) |_| _ = p.frame(16.7, 9, 9);
    try std.testing.expectEqual(@as(u8, kSteps - 1), p.step);
    for (0..2000) |_| _ = p.frame(16.7, 9, 4);
    try std.testing.expectEqual(@as(u8, 0), p.step);
}

test "a plainer picture is no help when it's the game that's slow" {
    var p = Pace{};
    for (0..2000) |_| try std.testing.expect(!p.frame(25, 22, 8));
    // Unless the GPU won't say, when it's worth a try.
    for (0..2000) |_| _ = p.frame(25, 22, null);
    try std.testing.expectEqual(@as(u8, kSteps - 1), p.step);
}
