//! Renders game frames to an image without a window, for looking at screens
//! while working on them: `zelda3 --render <ref> <script> <out.bmp>`.
//!
//! <ref> picks one of the chapter snapshots in saves/ref (0 to 12). <script>
//! is a comma separated list of steps, each a number of frames and optionally
//! the buttons held for them: `60,1:start,20,1:select,30` waits a second, taps
//! Start, waits, taps Select and waits again. Buttons are a, b, x, y, l, r,
//! up, down, left, right, start and select, joined with +. The last frame is
//! written as a 24-bit BMP.
const std = @import("std");
const fileio = @import("fileio.zig");

/// Joypad bits in the order ZeldaRunFrame takes them.
const kButtons = [_]struct { name: []const u8, bit: u5 }{
    .{ .name = "b", .bit = 0 },     .{ .name = "y", .bit = 1 },
    .{ .name = "select", .bit = 2 }, .{ .name = "start", .bit = 3 },
    .{ .name = "up", .bit = 4 },    .{ .name = "down", .bit = 5 },
    .{ .name = "left", .bit = 6 },  .{ .name = "right", .bit = 7 },
    .{ .name = "a", .bit = 8 },     .{ .name = "x", .bit = 9 },
    .{ .name = "l", .bit = 10 },    .{ .name = "r", .bit = 11 },
};

pub const Step = struct { frames: u32, buttons: c_int };

/// Parses one step of a script, such as `20` or `1:start+a`.
pub fn parseStep(text: []const u8) !Step {
    const colon = std.mem.indexOfScalar(u8, text, ':');
    const frames = try std.fmt.parseInt(u32, if (colon) |p| text[0..p] else text, 10);
    var buttons: c_int = 0;
    if (colon) |p| {
        var it = std.mem.tokenizeScalar(u8, text[p + 1 ..], '+');
        while (it.next()) |name| {
            const b = for (kButtons) |k| {
                if (std.mem.eql(u8, k.name, name)) break k;
            } else return error.UnknownButton;
            buttons |= @as(c_int, 1) << b.bit;
        }
    }
    return .{ .frames = frames, .buttons = buttons };
}

/// Writes 0x00RRGGBB pixels as a bottom-up 24-bit BMP.
pub fn writeBmp(path: [*:0]const u8, pixels: []const u32, width: usize, height: usize) !void {
    const row = (width * 3 + 3) & ~@as(usize, 3);
    const size = 54 + row * height;
    const alloc = std.heap.c_allocator;
    const out = try alloc.alloc(u8, size);
    defer alloc.free(out);
    @memset(out, 0);
    out[0] = 'B';
    out[1] = 'M';
    std.mem.writeInt(u32, out[2..6], @intCast(size), .little);
    std.mem.writeInt(u32, out[10..14], 54, .little);
    std.mem.writeInt(u32, out[14..18], 40, .little);
    std.mem.writeInt(i32, out[18..22], @intCast(width), .little);
    std.mem.writeInt(i32, out[22..26], @intCast(height), .little);
    std.mem.writeInt(u16, out[26..28], 1, .little);
    std.mem.writeInt(u16, out[28..30], 24, .little);
    for (0..height) |y| {
        const dst = out[54 + (height - 1 - y) * row ..];
        for (0..width) |x| {
            const p = pixels[y * width + x];
            dst[x * 3 + 0] = @truncate(p);
            dst[x * 3 + 1] = @truncate(p >> 8);
            dst[x * 3 + 2] = @truncate(p >> 16);
        }
    }
    try fileio.writeWholeFile(path, out);
}

/// Every frame of a `--render` and the sound it made, for cutting into
/// video: VIDEO=<file> gets the frames one after another as raw 0x00RRGGBB
/// words (ffmpeg's bgr0), AUDIO=<file.wav> the sound at 48000 Hz, stereo,
/// one sixtieth of a second of it for each frame, so the two line up.
extern "c" fn fseek(f: *std.c.FILE, offset: c_long, whence: c_int) c_int;

pub const Recorder = struct {
    pub const sample_rate = 48000;
    pub const samples_per_frame = sample_rate / 60;

    video: ?*std.c.FILE = null,
    audio: ?*std.c.FILE = null,
    audio_bytes: u32 = 0,
    frames: u32 = 0,

    pub fn open(video_path: ?[]const u8, audio_path: ?[]const u8) !Recorder {
        var r: Recorder = .{};
        errdefer r.close();
        if (video_path) |p| r.video = try create(p);
        if (audio_path) |p| {
            r.audio = try create(p);
            // Its sizes are filled in on closing.
            const header: [44]u8 = @splat(0);
            _ = std.c.fwrite(&header, 1, header.len, r.audio.?);
        }
        return r;
    }

    fn create(path: []const u8) !*std.c.FILE {
        var z: [1024:0]u8 = undefined;
        if (path.len >= z.len) return error.NameTooLong;
        @memcpy(z[0..path.len], path);
        z[path.len] = 0;
        return std.c.fopen(&z, "wb") orelse error.CantWrite;
    }

    pub fn frame(r: *Recorder, pixels: []const u32) void {
        r.frames += 1;
        const f = r.video orelse return;
        _ = std.c.fwrite(std.mem.sliceAsBytes(pixels).ptr, 4, pixels.len, f);
    }

    /// A frame `pitch` bytes a row apart, as a surface holds it.
    pub fn frameRows(r: *Recorder, pixels: [*]const u8, width: usize, height: usize, pitch: usize) void {
        r.frames += 1;
        const f = r.video orelse return;
        for (0..height) |y| _ = std.c.fwrite(pixels + y * pitch, 4, width, f);
    }

    /// `samples` is interleaved left and right.
    pub fn sound(r: *Recorder, samples: []const i16) void {
        const f = r.audio orelse return;
        _ = std.c.fwrite(std.mem.sliceAsBytes(samples).ptr, 2, samples.len, f);
        r.audio_bytes += @intCast(samples.len * 2);
    }

    pub fn close(r: *Recorder) void {
        if (r.video) |f| _ = std.c.fclose(f);
        if (r.audio) |f| {
            const h = wavHeader(r.audio_bytes);
            _ = fseek(f, 0, 0); // SEEK_SET
            _ = std.c.fwrite(&h, 1, h.len, f);
            _ = std.c.fclose(f);
        }
        r.* = .{};
    }
};

/// A 16-bit stereo PCM WAV header at Recorder's rate for `data_bytes` of sound.
pub fn wavHeader(data_bytes: u32) [44]u8 {
    var h: [44]u8 = undefined;
    @memcpy(h[0..4], "RIFF");
    std.mem.writeInt(u32, h[4..8], 36 + data_bytes, .little);
    @memcpy(h[8..16], "WAVEfmt ");
    std.mem.writeInt(u32, h[16..20], 16, .little);
    std.mem.writeInt(u16, h[20..22], 1, .little); // PCM
    std.mem.writeInt(u16, h[22..24], 2, .little); // stereo
    std.mem.writeInt(u32, h[24..28], Recorder.sample_rate, .little);
    std.mem.writeInt(u32, h[28..32], Recorder.sample_rate * 4, .little);
    std.mem.writeInt(u16, h[32..34], 4, .little);
    std.mem.writeInt(u16, h[34..36], 16, .little);
    @memcpy(h[36..40], "data");
    std.mem.writeInt(u32, h[40..44], data_bytes, .little);
    return h;
}

test "a WAV header says 48000 Hz stereo and how much sound follows" {
    const h = wavHeader(3200);
    try std.testing.expectEqualSlices(u8, "RIFF", h[0..4]);
    try std.testing.expectEqual(@as(u32, 3236), std.mem.readInt(u32, h[4..8], .little));
    try std.testing.expectEqual(@as(u16, 2), std.mem.readInt(u16, h[22..24], .little));
    try std.testing.expectEqual(@as(u32, 48000), std.mem.readInt(u32, h[24..28], .little));
    try std.testing.expectEqual(@as(u32, 3200), std.mem.readInt(u32, h[40..44], .little));
}

test "script steps parse into frame counts and joypad bits" {
    try std.testing.expectEqual(Step{ .frames = 20, .buttons = 0 }, try parseStep("20"));
    try std.testing.expectEqual(Step{ .frames = 1, .buttons = 1 << 3 | 1 << 8 }, try parseStep("1:start+a"));
    try std.testing.expectError(error.UnknownButton, parseStep("1:turbo"));
}
