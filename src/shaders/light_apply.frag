#version 450
// Dynamic lighting, second pass: the frame drawn at the screen's size with
// the light laid over it.
//
// Pixels the room's darkness covers (red in the mask) are darkened the way
// the SNES does it, a fixed amount taken off each channel (in a room that
// isn't dark, just dimmed a little), and then lit
// again from the light map (light_map.frag), read with smooth filtering so
// the light's edges are soft however big the pixels are. Close to a flame,
// where the light is more than the art's own, surfaces brighten a little
// past it. Every light glows, a soft halo over whatever's near it, except
// the HUD (0 in the mask). A touch of noise keeps the gradients from
// banding.
//
// HD Water/Lava: where the mask's blue says there's water or lava (and not a
// sprite over it), it's drawn afresh at the screen's own resolution (hdWater,
// hdLava), with what liquid.zig worked out about it to go by.
//
// And the air bends: rising in ripples off the desert's hot sand and off
// lava, which catch the light as they go, and in rings rushing out from
// blasts. The picture's read from a little way off where it does, never
// pulling the HUD into the scene.
//
// Compiled to SPIR-V and MSL by `zig build shaders`; the results are
// committed, so building the game needs neither tool.

layout(location = 0) in vec4 v_color;
layout(location = 1) in vec2 v_uv;
layout(location = 0) out vec4 o_color;

layout(set = 2, binding = 0) uniform sampler2D u_frame;
layout(set = 2, binding = 1) uniform sampler2D u_mask;
layout(set = 2, binding = 2) uniform sampler2D u_light;
// The water and lava, as liquid.zig has them: how far from a bank (red), and
// their colors blended smooth, with how deep the water is (alpha).
layout(set = 2, binding = 3) uniform sampler2D u_edge;
layout(set = 2, binding = 4) uniform sampler2D u_soft;
// How hot the air is, a pixel for each of the world's tiles.
layout(set = 2, binding = 5) uniform sampler2D u_air;

const int kMaxLights = 48;

layout(set = 3, binding = 0) uniform Params {
    // The frame and mask textures' width and height in SNES pixels, and one
    // over each.
    vec4 tex;
    // The light map's width and height, and one over each.
    vec4 map;
    // What the darkness takes off red, green and blue (0 to 1), and the
    // number of lights.
    vec4 dark;
    // How far surfaces may brighten past the art near a flame, how strong
    // the glows are, the frame number for the noise, and how much of the
    // room's light is left once the darkness is taken off (1 in a dark room,
    // less in one that's only dimmed).
    vec4 look;
    // The weather: how far a lightning flash washes the scene toward white.
    vec4 weather;
    // HD Water: when there's water in the mask to work on, 1 indoors and 2
    // out in the world; the game's frame count for it to move by, and where
    // the frame's left edge and top are in the world.
    vec4 water;
    // The desert's heat haze: 1 when it's shimmering; how far into u_air's
    // first tile the frame starts, there or over lava; and 1 for haze in
    // fine detail, 0 for less.
    vec4 heat;
    // 1 when the air over lava shimmers, how many shockwaves there are, how
    // many things are reflected in the water, and how many points of
    // Link's wake there are.
    vec4 fx;
    // Each blast's shockwave: where it went off in the world, how far its
    // ring has spread, and how many SNES pixels it pushes the picture.
    vec4 shocks[6];
    // What the water reflects: each one's left and right edges on the
    // frame, the line under its feet, and its top.
    vec4 mirrors[8];
    // 1 when there's lava to redraw (61 in the mask's blue), 1 when there's light from a window (the mask's alpha says
    // where), how strong the bloom is, and how many bright things bloom.
    vec4 air;
    // Each one that blooms: where it is on the frame, how far round it,
    // and how strongly.
    vec4 blooms[8];
    // Link's wake: each point he's left behind him swimming, where it is in
    // the world, how many frames ago, and how strong.
    vec4 wake[48];
    // How much of a light's own color shows on what it lights fully; in a
    // lit room, how dark the shadows of whoever's in it are, and how much
    // of the room's own light helps a flame's past the art's colors.
    vec4 tint;
    // u_soft's grid: what to add to a place on the frame before halving it
    // for its place there, and one over its width and height.
    vec4 soft;
    // The lava's dark red, red and orange. Beside the first, 1 when it glows
    // on what's round it; beside the second, 1 for water and lava in fine
    // detail, 0 for less.
    vec4 lava[3];
    // As in light_map.frag.
    vec4 lights[kMaxLights * 2];
};

float noise(vec2 p) {
    return fract(sin(dot(p, vec2(12.9898, 78.233)) + look.z * 0.618) * 43758.5453);
}

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(41.37, 289.13))) * 15731.743);
}

// p (in SNES pixels) kept on the frame: the textures can be bigger than it,
// and what's past its edges isn't the picture.
vec2 onFrame(vec2 p) {
    return clamp(p, vec2(0.5), map.xy - 0.5);
}

// The water's own clock, in game frames, and where the frame sits in the
// world, so what's drawn on the water stays put as the camera moves.
float waterTime() { return water.y; }
vec2 worldAt(vec2 p) { return p + water.zw; }

float vhash(vec2 i) {
    return fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 x) {
    vec2 i = floor(x);
    vec2 f = fract(x);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(vhash(i), vhash(i + vec2(1.0, 0.0)), u.x),
               mix(vhash(i + vec2(0.0, 1.0)), vhash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 x) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * vnoise(x);
        x = x * 2.03 + vec2(17.1, 9.3);
        a *= 0.5;
    }
    return v;
}

// Whether the mask says uv is lava (61), to be drawn afresh.
bool isLava(vec2 uv) {
    float b = texture(u_mask, uv).b * 255.0;
    return b > 60.5 && b < 61.5;
}

// Whether the mask says the water at uv is see-through (200 or 201): BG1
// blended in over a dungeon's floor, as Swamp Palace's is.
bool seeThrough(vec2 uv) {
    float b = texture(u_mask, uv).b * 255.0;
    return b > 198.5 && b < 201.5;
}

// How far from a bank the edges' texture tells, in SNES pixels.
const float kReach = 20.0;

// How wide a screen pixel is, in SNES pixels, for lines that stay whole
// however big the picture is.
float g_px = 0.25;

// How far p (in SNES pixels) is from the nearest bank, up to kReach.
float bankAt(vec2 p) {
    return texture(u_edge, onFrame(p) * tex.zw).r * kReach;
}

// The water's own colors round p, blended smooth, and how deep it is (or,
// in a room with lava, how much of it there is about).
vec4 softAt(vec2 p) {
    return texture(u_soft, (onFrame(p) + soft.xy) * 0.5 * soft.zw);
}

// Two numbers from 0 to 1 for a cell of a pattern, the same on every GPU.
vec2 rand2(vec2 cell) {
    uvec2 v = uvec2(ivec2(cell)) * 1664525u + 1013904223u;
    v.x += v.y * 1664525u;
    v.y += v.x * 1664525u;
    v ^= v >> 16u;
    v.x += v.y * 1664525u;
    v.y += v.x * 1664525u;
    v ^= v >> 16u;
    return vec2(v >> 8u) / 16777215.0;
}

// Smooth noise at x, 0 to 1, and which way it rises.
vec3 slopeNoise(vec2 x) {
    vec2 i = floor(x);
    vec2 f = x - i;
    vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    vec2 du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
    float a = rand2(i).x;
    float b = rand2(i + vec2(1.0, 0.0)).x;
    float c = rand2(i + vec2(0.0, 1.0)).x;
    float d = rand2(i + vec2(1.0, 1.0)).x;
    float k = a - b - c + d;
    return vec3(a + (b - a) * u.x + (c - a) * u.y + k * u.x * u.y,
                du * (vec2(b - a, c - a) + k * u.yx));
}

// A net of cells drifting about, each round a point that circles at its own
// pace: how far x is from the net's lines (0 on them), how far from its
// cell's middle, and a number for the cell.
vec3 net(vec2 x, float t) {
    vec2 i = floor(x);
    vec2 f = x - i;
    float near = 8.0;
    float next = 8.0;
    float id = 0.0;
    for (int k = 0; k < 9; k++) {
        vec2 g = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
        vec2 h = rand2(i + g);
        vec2 to = g + 0.5 + 0.4 * sin(t * (0.7 + 0.6 * h.yx) + 6.2831853 * h) - f;
        float d = dot(to, to);
        if (d < near) {
            next = near;
            near = d;
            id = h.x;
        } else if (d < next) next = d;
    }
    return vec3(sqrt(next) - sqrt(near), sqrt(near), id);
}

// The water's surface at wp (in the world) at time t: its height, 0 to 1,
// and its slope. Swells with chop riding on them, each size drifting its own
// way over the last so nothing slides along in one piece, and drawn out side
// to side, as water looks from above and a little in front.
vec3 surface(vec2 wp, float t, int sizes) {
    vec3 s = vec3(0.0);
    mat2 turn = mat2(1.0 / 30.0, 0.0, 0.0, 1.0 / 19.0);
    float amp = 0.5;
    float pace = 0.0055;
    for (int i = 0; i < sizes; i++) {
        float way = float(i) * 2.4 + 0.6;
        vec3 n = slopeNoise(turn * wp + vec2(cos(way), sin(way)) * t * pace + float(i) * 17.3);
        s.x += n.x * amp;
        // Back through the turn, for the slope in the world.
        s.yz += (n.yz * turn) * amp;
        turn = mat2(0.86, 0.5, -0.5, 0.86) * turn * 1.93;
        amp *= 0.43;
        pace *= 1.45;
    }
    return s;
}

// Link's wake at wp, as a boat leaves one: a short train of waves
// spreading out from each point he's swum through, slower than he swims,
// so they pile up into the V behind him (and follow him round a turn);
// wider and lower as they spread, settling as they age. Gives the slope
// they add to the surface, and how much white water's churned up right
// behind him.
vec2 wakeSlope(vec2 wp, out float churn) {
    vec2 grad = vec2(0.0);
    churn = 0.0;
    for (int i = 0; i < 48; i++) {
        if (float(i) >= fx.w) break;
        vec4 k = wake[i];
        vec2 off = wp - k.xy;
        float d = length(off);
        float age = k.z / 96.0;
        // Fresh, the churned white water along his path.
        if (d < 8.0) churn += k.w * exp(-d * d / 5.0) * max(1.0 - age * 3.0, 0.0) * 0.67;
        float r = 2.0 + k.z * 0.32;
        float x = d - r;
        if (abs(x) > 6.0 || d < 0.01) continue;
        float s = 1.0 - age;
        float amp = k.w * s * sqrt(s) * 0.36 * inversesqrt(1.0 + r * 0.15);
        // Uneven from ring to ring, so the waves inside the V don't line
        // up like the teeth of a comb.
        amp *= 0.6 + 0.8 * hash(k.xy);
        float e = exp(-x * x / 4.0);
        // A crest or two, leading the ring, the steepest at its front.
        float slope = (1.5 * cos(x * 1.5) - x / 2.0 * sin(x * 1.5)) * e;
        grad += amp * slope * off / d;
    }
    return grad;
}

// The water's slope at p, waves and wake, kept for its reflections.
vec2 g_slope = vec2(0.0);

// The water drawn afresh at p: the art's own colors blended smooth and seen
// through its moving surface, darker where it's deep; light dancing over the
// bottom in a bright net, as it does under any clear water; the sun on the
// waves out in the world, and its glints; the shade under a bank; and foam
// lapping at the shore.
vec3 hdWater(vec2 p, vec3 art, bool clear) {
    bool outdoors = water.x > 1.5;
    bool fine = lava[1].w > 0.5;
    float t = waterTime();
    vec2 wp = worldAt(p);
    vec3 sky = vec3(0.80, 0.92, 1.0);

    // Out in the world there's wind on it; indoors it's near still.
    vec3 s = surface(wp, outdoors ? t : t * 0.6, fine ? 4 : 3);
    float churn = 0.0;
    vec2 wake = vec2(0.0);
    if (fx.w > 0.0) wake = wakeSlope(wp, churn);
    g_slope = s.yz * (outdoors ? 10.0 : 6.0) + wake * 1.6;
    float bank = bankAt(p);

    // What's seen through the surface is bent by it, less right at the bank
    // so it doesn't pull dry land in. The line between deep and shallow
    // wanders too, rather than follow the tiles.
    vec2 seen = p + g_slope * 1.6 * smoothstep(0.0, 4.0, bank);
    vec2 wander = (vec2(s.x, slopeNoise(wp / 13.0 + 31.0).x) - 0.5) * 9.0;
    vec4 under = softAt(seen + wander);
    float deep = outdoors ? smoothstep(0.12, 0.88, under.a) : 0.5;
    vec3 base = under.rgb;
    // See-through water: the floor under it (a switch, the steps going in)
    // shows, wavering.
    if (clear) {
        vec2 uv = onFrame(seen) * tex.zw;
        base = mix(base, seeThrough(uv) ? texture(u_frame, uv).rgb : art, 0.62);
    }

    // Broad stretches of it a little lighter and darker, drifting.
    float drift = slopeNoise(wp / 74.0 + vec2(t * 0.0011, -t * 0.0007)).x * 0.65 +
        slopeNoise(wp / 31.0 - vec2(t * 0.0013, t * 0.0009)).x * 0.35;
    vec3 col = base * (0.86 + 0.28 * drift);
    // Deep water richer and darker, shallow lighter, and lightest of all
    // where it thins out over the bank.
    if (outdoors) {
        float grey = dot(col, vec3(0.3, 0.59, 0.11));
        col = mix(col * 1.06, max(mix(vec3(grey), col, 1.18), 0.0) * 0.8, deep);
    }
    float thin = exp(-bank / 5.0) * (1.0 - 0.4 * deep);
    // What's added is added less where it's light already, so pale shallows
    // don't burn out to white.
    vec3 room = 1.0 - 0.75 * col;
    col += (col * 0.35 + sky * 0.05) * room * thin * (clear ? 0.4 : 1.0);

    // The net of light: where the surface gathers it into bright lines on
    // the bottom, moving as the surface does. Two of them crossing, bright
    // where they meet, stronger in some stretches than others, and lost in
    // the deep.
    vec2 on = wp + g_slope * 5.0 + wander * 0.35;
    vec3 a = net(on / vec2(25.0, 19.0), t * 0.021);
    float lines = pow(1.0 - min(a.x * 1.15, 1.0), 5.0);
    float light = lines * 0.75;
    if (fine) {
        vec3 b = net(mat2(0.8, 0.6, -0.6, 0.8) * on / vec2(17.0, 14.0) + 9.7, t * 0.027);
        float more = pow(1.0 - min(b.x * 1.15, 1.0), 5.0);
        light = lines * 0.55 + more * 0.3 + lines * more * 0.9;
    }
    float gather = 0.35 + 1.1 * smoothstep(0.3, 0.72, drift);
    float reach = outdoors ? mix(0.7, 0.3, deep) : clear ? 0.42 : 0.52;
    col += (col * 0.8 + sky * 0.24) * room * light * gather * reach;

    // The waves, lit from high to the top left: faces turned to the light
    // brighter, their backs darker.
    float facing = dot(g_slope, vec2(0.6, 0.8));
    col *= 1.0 + clamp(facing, -0.7, 0.7) * (outdoors ? 0.45 : 0.26);
    if (outdoors && fine) {
        // The sun caught on the steepest of the small waves: short dashes of
        // it, gathered where the swell leans its way.
        vec3 r = slopeNoise(wp / vec2(8.0, 2.3) + vec2(t * 0.013, t * 0.007) + g_slope * 0.8);
        vec3 q = slopeNoise(wp / vec2(11.0, 3.1) - vec2(t * 0.011, -t * 0.005) + 40.0);
        float lean = smoothstep(0.05, 0.6, facing + 0.55 * (drift - 0.35));
        float glint = smoothstep(0.78, 0.98, r.x * 0.62 + q.x * 0.38 + 0.16 * lean);
        col += vec3(1.0, 0.98, 0.93) * glint * lean * 0.42;
    }

    // The shade a bank or a cliff throws on the water at its foot.
    float over = bankAt(p - vec2(2.0, 6.0));
    col *= 1.0 - 0.3 * (1.0 - smoothstep(0.0, 4.5, over)) * smoothstep(0.0, 2.0, bank + 1.0);

    // The foam. Right along the bank, a thin edge of it that breathes in and
    // out; past that, lines of it rolling in one after another, thinning as
    // they go out, and all of it broken up into bubbles.
    float ragged = slopeNoise(wp / 7.0 + vec2(t * 0.004, -t * 0.003)).x;
    float out_ = bank + (ragged - 0.5) * 2.6 + sin(t * 0.022 + wp.x * 0.05 + wp.y * 0.037) * 0.45;
    float soften = max(g_px, 0.35);
    float edge = 1.0 - smoothstep(1.1 - soften, 1.1 + soften * 1.6, out_);
    float roll = fract(out_ / 5.5 + t * (outdoors ? 0.0042 : 0.0022));
    float line = smoothstep(0.62, 0.9, roll) * (1.0 - smoothstep(0.94, 1.0, roll));
    line *= smoothstep(9.5, 1.5, out_) * smoothstep(0.42, 0.66, ragged * 0.7 + drift * 0.3);
    float bubbles = 0.55 + 0.45 * lines + 0.3 * (ragged - 0.5);
    float foam = edge * 0.6 + line * 0.5 * bubbles;
    col = mix(col, vec3(0.93, 0.98, 1.0), clamp(foam, 0.0, 1.0) * (outdoors ? 0.8 : clear ? 0.3 : 0.4));
    // And white water churned up behind Link as he swims.
    float froth = clamp(churn * 0.36, 0.0, 0.55) * smoothstep(0.25, 0.7, ragged + lines * 0.4);
    col = mix(col, vec3(0.95, 0.98, 1.0), froth);
    return col;
}

// A color for how hot lava is, 0 to 1 and a little past it, from its own
// three: crust, near black; its dark red; its red; its orange; and on to
// yellow and nearly white.
vec3 heatColor(float h) {
    vec3 c = mix(lava[0].rgb * vec3(0.26, 0.24, 0.32), lava[0].rgb * 0.8, smoothstep(0.0, 0.28, h));
    c = mix(c, lava[1].rgb, smoothstep(0.24, 0.5, h));
    c = mix(c, lava[2].rgb * vec3(1.05, 1.0, 0.9), smoothstep(0.48, 0.74, h));
    c = mix(c, vec3(1.0, 0.80, 0.30), smoothstep(0.72, 0.92, h));
    return mix(c, vec3(1.0, 0.95, 0.74), smoothstep(0.92, 1.12, h));
}

// The lava drawn afresh at p: molten rock turning over slowly, with a crust
// cooling on it in plates that ride along, thick and rough where it's
// coolest and gone where it's hottest, the seams between them glowing;
// bubbles that swell and burst; and dark rims where it cools at its banks.
vec3 hdLava(vec2 p) {
    vec2 wp = worldAt(p);
    bool fine = lava[1].w > 0.5;
    // Lava's thick: everything on it moves at half the water's pace.
    float t = waterTime() * 0.5;
    float bank = bankAt(p);

    // How hot it is, broadly, drifting; and the way it flows, round the
    // edges of the hot stretches rather than in or out of them.
    vec3 broad = slopeNoise(wp / 58.0 + vec2(t * 0.0012, -t * 0.0008));
    vec3 lesser = slopeNoise(wp / 27.0 - vec2(t * 0.0010, t * 0.0014) + 13.0);
    vec2 flow = vec2(broad.z + lesser.z * 0.6, -broad.y - lesser.y * 0.6);
    float heat = broad.x * 0.62 + lesser.x * 0.38;
    heat += 0.05 * sin(t * 0.02 + broad.x * 9.0);
    heat = smoothstep(0.26, 0.84, heat);
    heat -= 0.4 * exp(-bank / 3.0);

    // Swirls in the melt, drawn out along the flow.
    vec2 m = wp + flow * 6.0;
    vec3 swirl = slopeNoise(m / vec2(15.0, 11.0) + flow * 1.1 + vec2(t * 0.003, t * 0.002));
    vec3 grain = slopeNoise(m / vec2(6.0, 4.6) - flow * 0.9 + vec2(-t * 0.004, t * 0.003) + 21.0);
    float melt = 0.35 + 0.20 * heat + 0.34 * (swirl.x - 0.5) + 0.14 * (grain.x - 0.5);

    // The plates of crust: a seam's width follows the heat, from hairlines
    // to open melt.
    vec3 plate = net((wp + flow * 5.0 + (swirl.yz + grain.yz * 0.35) * 1.5) / vec2(23.0, 18.0), t * 0.008);
    float open = mix(0.07, 0.95, smoothstep(0.15, 0.85, heat + (plate.z - 0.5) * 0.35));
    float crust = smoothstep(open * 0.55, open + 0.10, plate.x);
    // Rough, its bumps lit from the top left and its edges turned up.
    float rough = 0.0;
    float relief = dot(grain.yz, vec2(0.6, 0.8)) * 0.10 + dot(swirl.yz, vec2(0.6, 0.8)) * 0.05;
    if (fine) {
        vec3 pits = slopeNoise(wp / 2.7 + plate.z * 50.0);
        rough = pits.x - 0.5;
        relief += dot(pits.yz, vec2(0.6, 0.8)) * 0.07;
    }
    float cool = 0.17 + 0.10 * (grain.x - 0.5) + 0.07 * rough + 0.12 * heat;
    // The seams, hottest down their middles, light the crust beside them.
    float seam = exp(-plate.x * mix(17.0, 4.0, clamp(heat, 0.0, 1.0)));
    float h = mix(melt + seam * mix(0.42, 0.2, clamp(heat, 0.0, 1.0)), cool + seam * 0.5, crust);
    // The hottest melt, welling up here and there.
    h += 0.2 * smoothstep(0.7, 1.0, heat) * (1.0 - crust) * smoothstep(0.5, 0.85, swirl.x);

    // Now and then a bubble swells up and bursts.
    float ring = 0.0;
    float dome = 0.0;
    float shine = 0.0;
    vec2 cell = floor(wp / 22.0);
    vec2 r = rand2(cell + 5.0);
    if (r.x > 0.45) {
        vec2 r2 = rand2(cell + 71.0);
        float period = 260.0 + 340.0 * r.y;
        float cycle = t / period + r.x * 7.0;
        float phase = fract(cycle);
        // Somewhere else in its cell each time.
        vec2 r3 = rand2(cell + 131.0 + floor(cycle) * 3.0);
        vec2 at = (cell + 0.28 + 0.44 * r3) * 22.0;
        vec2 to = (wp - at) * vec2(1.0, 1.15);
        float d = length(to);
        float most = 2.2 + 2.0 * r2.y;
        float swell = smoothstep(0.0, 0.16, phase);
        float size = most * swell;
        if (phase < 0.16) {
            dome = 1.0 - smoothstep(size - max(g_px, 0.3), size + max(g_px, 0.3), d);
            // Round: brightest where it's thinnest at the top, darker to its
            // rim, with a glint toward the light.
            float up = sqrt(max(1.0 - d * d / max(size * size, 0.01), 0.0));
            h = mix(h, h - 0.14 + 0.34 * up * swell, dome);
            shine = dome * smoothstep(0.5, 0.0, length(to / max(size, 0.1) + vec2(0.35, 0.42)));
        } else {
            float since = (phase - 0.16) * period;
            float x = d - (most + since * 0.16);
            ring = exp(-x * x / 0.7) * exp(-since / 16.0);
            // The hole it leaves, glowing till it closes over.
            h += 0.45 * exp(-d * d / (most * most)) * exp(-since / 20.0);
        }
    }
    h += ring * 0.3;

    vec3 col = heatColor(h);
    col *= 1.0 + clamp(relief, -0.5, 0.5) * mix(0.35, 1.5, crust) * (1.0 - dome);
    col += vec3(1.0, 0.9, 0.7) * shine * 0.45;
    // Right at the bank, a thin bright line where the crust pulls away.
    float rim = 1.0 - smoothstep(0.4, 1.3, abs(bank - 1.0 + (grain.x - 0.5) * 1.6));
    col = mix(col, lava[2].rgb, rim * 0.4);
    return col;
}

// What's round lava, lit by it from below: its glow spilling over the pipes
// and the rock beside it, and whoever's crossing.
vec3 lavaGlow(vec2 p, vec3 c) {
    float about = softAt(p).a;
    if (about <= 0.004) return c;
    float t = waterTime();
    float flick = 0.88 + 0.12 * sin(t * 0.03 + worldAt(p).x * 0.03) * sin(t * 0.017 + worldAt(p).y * 0.04);
    vec3 glow = mix(lava[1].rgb, lava[2].rgb, 0.45) * about * flick;
    return c * (1.0 + glow * 0.8) + glow * 0.11 * (1.0 - c);
}

// The mask's alpha as a byte: its lowest bit clear for a sprite's pixel and
// the next for light from a window.
int maskAlpha(vec2 uv) {
    return int(texture(u_mask, uv).a * 255.0 + 0.5);
}

// The water at p, with whatever stands in it or at its edge reflected:
// each one mirrored about the line under its feet, wavering with the
// water, fading the deeper it goes and tinted by the water.
vec3 reflections(vec2 p, vec3 col) {
    float t = waterTime();
    for (int i = 0; i < 8; i++) {
        if (float(i) >= fx.z) break;
        vec4 m = mirrors[i];
        float depth = p.y - m.z;
        float height = m.z - m.w;
        if (p.x < m.x - 2.0 || p.x > m.y + 2.0 || depth < 0.0 || depth > height) continue;
        // Wavering more the deeper it goes, with the water's own waves.
        float far = 0.3 + depth / height;
        float wave = sin(p.y * 0.9 + t * 0.12) * 0.35 * far + g_slope.x * 2.2 * far;
        vec2 q = vec2(p.x + wave, m.z - depth - 1.0 + g_slope.y * 1.5 * far);
        vec2 uv = onFrame(q) * tex.zw;
        if ((maskAlpha(uv) & 1) != 0) continue;
        vec3 seen = texture(u_frame, uv).rgb;
        float fade = 0.42 * (1.0 - depth / height);
        col = mix(col, seen * mix(vec3(1.0), col * 1.6, 0.45), fade);
    }
    return col;
}

// Whether the mask says there's light from a window at uv.
float beamAt(vec2 uv) {
    return (maskAlpha(uv) & 2) == 0 ? 1.0 : 0.0;
}

// Light from a window, as the game draws it: hard-edged bands of it. Its
// edges softened into the room, and a slow shimmer through it.
vec3 windowLight(vec2 p, vec2 wp, vec3 c) {
    float cover = beamAt(onFrame(p) * tex.zw);
    vec3 around = c;
    for (int i = 0; i < 8; i++) {
        float a = float(i) * 0.7853982 + 0.3927;
        vec2 uv = onFrame(p + vec2(cos(a), sin(a)) * 2.5) * tex.zw;
        cover += beamAt(uv);
        around += texture(u_frame, uv).rgb;
    }
    cover /= 9.0;
    if (cover <= 0.0) return c;
    around /= 9.0;
    float edge = 1.0 - abs(cover * 2.0 - 1.0);
    c = mix(c, around, edge * 0.6);
    float t = waterTime();
    return c + vec3(1.0, 0.95, 0.8) * cover * (0.05 + 0.03 * sin(t * 0.025 + wp.y * 0.04 - wp.x * 0.02));
}

// Bloom: bright sprites (magic, a crystal, the Master Sword held up)
// bleeding their own colors softly out round them.
vec3 bloom(vec2 p, vec3 c, float near) {
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 12; i++) {
        float a = float(i) * 2.39996;
        float r = 1.0 + 4.5 * sqrt((float(i) + 0.5) / 12.0);
        vec2 uv = onFrame(p + vec2(cos(a), sin(a)) * r) * tex.zw;
        if ((maskAlpha(uv) & 1) != 0) continue;
        vec3 s = texture(u_frame, uv).rgb;
        sum += s * smoothstep(0.55, 1.0, max(s.r, max(s.g, s.b)));
    }
    sum /= 12.0;
    return c + sum * (1.0 - c) * min(near, 1.0) * 2.0 * air.z;
}

// How hot the air is at p, 0 to 1: over lava, or the desert's sand.
float airHeat(vec2 p) {
    return texture(u_air, (onFrame(p) + heat.yz) / (8.0 * vec2(textureSize(u_air, 0)))).r;
}

// Hot air rising past wp: which way it bends what's seen through it, and
// (z) how it gathers the light, brighter where it draws together. Ripples
// broad from side to side and thin up and down, two sizes of them climbing
// at their own pace and swaying as they go, so none of it repeats.
vec3 risingAir(vec2 wp, float t, vec2 size) {
    wp.x += sin(wp.y * 0.045 + t * 0.023) * 3.0;
    vec3 a = slopeNoise(vec2(wp.x / (26.0 * size.x), wp.y / (8.0 * size.y) + t * 0.030));
    vec3 b = slopeNoise(vec2(wp.x / (14.0 * size.x) + 9.7, wp.y / (4.4 * size.y) + t * 0.057));
    vec3 c = slopeNoise(vec2(wp.x / (19.0 * size.x) + 41.0, wp.y / (11.0 * size.y) + t * 0.021));
    return vec3((a.x - 0.5) * 1.5 + (b.x - 0.5) * 0.8,
                (c.x - 0.5) * 1.1 + (b.y * 0.12),
                clamp(c.z * 0.55 + a.z * 0.25 + b.z * 0.12, -1.0, 1.0));
}

// The picture at p, unless that's the HUD, or water or lava yet to be drawn
// afresh.
vec3 pictureAt(vec2 p, vec3 other) {
    vec2 uv = onFrame(p) * tex.zw;
    vec4 there = texture(u_mask, uv);
    return there.r * 255.0 > 0.5 && there.b * 255.0 < 2.5 ? texture(u_frame, uv).rgb : other;
}

// The desert's ground at wp, drawn c: sand as it is under a high sun. `sand`
// is how much it's sand or rock, and `open` how much it's open ground, for
// the dunes.
vec3 desertGround(vec2 wp, vec3 c, float sand, float open) {
    // Tanner than the art's olive, as bright as it was.
    float light = dot(c, vec3(0.3, 0.59, 0.11));
    c = mix(c, light * vec3(1.32, 1.0, 0.64), 0.48 * sand);
    // Low dunes, their sides to the sun, high to the left, lighter.
    vec3 dune = slopeNoise(wp / vec2(58.0, 34.0) + 7.0);
    vec3 lesser = slopeNoise(wp / vec2(23.0, 13.0) + 19.0);
    c *= 1.0 + dot(dune.yz * 0.055 + lesser.yz * 0.022, vec2(0.6, 0.8)) * open;
    if (heat.w > 0.5) {
        // The grain of it, finer than the art's pixels, and here and there
        // one that catches the sun.
        vec2 grain = rand2(floor(wp * 2.0));
        float speck = slopeNoise(wp * 0.9 + 3.0).x;
        c *= 1.0 + ((grain.x - 0.5) * 0.075 + (speck - 0.5) * 0.05) * sand;
        float wink = step(0.9965, grain.y) * pow(0.5 + 0.5 * sin(waterTime() * 0.03 + grain.x * 40.0), 12.0);
        c += (1.0 - c) * wink * 0.5 * open;
    }
    return c;
}

void main() {
    vec2 p = v_uv * tex.xy;
    g_px = fwidth(p.x);
    vec4 here = texture(u_mask, v_uv);
    vec2 uv = v_uv;
    // Where the picture's read from, once the air's bent it.
    vec2 from = p;
    vec2 wp = worldAt(p);
    float t = waterTime();
    vec2 bend = vec2(0.0);
    float front = 0.0;
    // The hot air here: how hot, how it gathers the light, how strong it is
    // in this stretch, and what it does to the picture on its own.
    float hot = 0.0;
    float gathers = 0.0;
    float gust = 0.0;
    float far = 1.0;
    vec2 waver = vec2(0.0);
    if (here.r * 255.0 > 0.5) {
        // The desert's heat, off its sand and bare rock; the grass keeps the
        // air over it cool. It comes and goes in slow gusts, and the further
        // off, up the screen, the more of it there is to look through.
        if (heat.x > 0.0 || fx.x > 0.0) hot = airHeat(p);
        if (hot > 0.02) {
            vec3 air_;
            if (heat.x > 0.0) {
                hot = smoothstep(0.1, 0.95, hot);
                far = mix(1.25, 0.5, smoothstep(0.0, 1.0, p.y * map.w));
                gust = smoothstep(0.25, 0.75, slopeNoise(wp / vec2(95.0, 60.0) + vec2(t * 0.0022, t * 0.0041)).x);
                // Fine and quick, as hot air is.
                air_ = risingAir(wp, t * 1.35, vec2(0.8, 0.6)) * hot * far;
                waver = air_.xy * (0.95 + 0.85 * gust);
                gathers = air_.z * (0.4 + 0.6 * gust);
            } else {
                // Off lava, tighter and quicker, in plumes.
                gust = slopeNoise(vec2(wp.x / 12.0 + sin(wp.y * 0.06 + t * 0.03) * 0.5, wp.y / 27.0 + t * 0.026)).x;
                air_ = risingAir(wp + 200.0, t * 1.45, vec2(0.62, 0.8)) * hot;
                waver = air_.xy * (1.0 + 1.0 * gust);
                gathers = air_.z * (0.4 + 0.6 * gust);
            }
            bend += waver;
        }
        // The shockwaves: each ring a bulge in the air, the picture pushed
        // outward ahead of it and drawn back in behind.
        for (int i = 0; i < 6; i++) {
            if (float(i) >= fx.y) break;
            vec4 s = shocks[i];
            vec2 d = wp - s.xy;
            float dist = length(d);
            float width = 5.0 + s.z * 0.1;
            float x = (dist - s.z) / width;
            float ring = exp(-x * x);
            // x e^(-x^2) peaks at 0.43; this makes s.w the push at its peak.
            bend -= d / max(dist, 0.001) * (x * ring * 2.33) * s.w;
            front += ring * s.w;
        }
        if (bend != vec2(0.0)) {
            vec2 moved = onFrame(p + bend) * tex.zw;
            if (texture(u_mask, moved).r * 255.0 > 0.5) {
                uv = moved;
                from = onFrame(p + bend);
            }
        }
    }
    // 2 in the mask is something over the water, a sprite or the HUD: not
    // drawn as water, though the shore's foam isn't drawn around it.
    float w = water.x > 0.0 && texture(u_mask, uv).b * 255.0 > 2.5 ? 1.0 : 0.0;
    vec3 c = texture(u_frame, uv).rgb;
    float m = here.r * 255.0;
    // Seen through a depth of hot air rather than one sheet of it: a little
    // of the picture from either side of where it's bent to, so its edges
    // melt as they waver.
    if (hot > 0.02 && heat.w > 0.5) c = c * 0.4 + (pictureAt(from + waver * 0.45, c) + pictureAt(from - waver * 0.45, c)) * 0.3;
    if (w > 0.0 && !isLava(uv)) c = reflections(from, hdWater(from, c, seeThrough(uv)));
    if (air.x > 0.0) {
        if (isLava(uv)) c = hdLava(from);
        else if (lava[0].w > 0.0 && here.r * 255.0 > 0.5) c = lavaGlow(from, c);
    }
    if (air.y > 0.0 && here.r * 255.0 > 0.5) c = windowLight(from, wp, c);

    if (m > 0.5 && m < 1.5) {
        // The light map's texels sit on SNES pixel centers.
        vec4 falling = texture(u_light, p * map.zw);
        // Everyone's shadow falls across the floor, not up over whoever's
        // standing on it (a sprite's pixels, the alpha's lowest bit clear).
        float past = (maskAlpha(uv) & 1) == 0 ? 1.0 : falling.a;
        vec3 light = falling.rgb * past;
        // What the flames don't reach goes a little cold beside them, as
        // far as the room's dimmed for them.
        vec3 shade = look.w * mix(vec3(1.0), vec3(0.9, 0.98, 1.1), 1.0 - look.w);
        vec3 base = max(c - dark.rgb, vec3(0.0)) * shade;
        // All the light there is, as a share of the art's own.
        vec3 all = base / max(c, vec3(0.004)) + light;
        float top = max(all.r, max(all.g, all.b));
        // Up to the art's own colors and a little past them, each channel
        // for itself, which loses the light's color the brighter it gets;
        // and the same with its color kept. Some of each.
        vec3 strong = light + tint.z;
        float strongest = max(strong.r, max(strong.g, strong.b));
        vec3 plain = min(all, vec3(1.0)) + max(strong - vec3(1.0), vec3(0.0)) * look.x;
        vec3 tinted = top > 1.0 ? all / top * (1.0 + max(strongest - 1.0, 0.0) * look.x) : all;
        c *= mix(plain, tinted, tint.x);
        // In a room that's lit there's so much light that the rest of it
        // would fill the shadows in: taken off what's there, as far as
        // there was light here to block.
        float full = max(falling.r, max(falling.g, falling.b));
        c *= 1.0 - tint.y * (1.0 - past) * full / (full + 0.25);
    }

    if (m > 0.5 && air.z > 0.0 && air.w > 0.0) {
        float near = 0.0;
        for (int i = 0; i < 8; i++) {
            if (float(i) >= air.w) break;
            vec2 d = p - blooms[i].xy;
            near += blooms[i].w * exp(-dot(d, d) / (2.0 * blooms[i].z * blooms[i].z));
        }
        if (near > 0.03) c = bloom(p, c, near);
    }

    if (m > 0.5 && look.y > 0.0) {
        vec3 glow = vec3(0.0);
        int n = int(dark.w);
        for (int i = 0; i < kMaxLights; i++) {
            if (i >= n) break;
            vec4 a = lights[i * 2];
            vec4 b = lights[i * 2 + 1];
            if (a.w <= 0.0 || b.w <= 0.0) continue;
            vec2 d = p - a.xy;
            float g = exp(-dot(d, d) / (2.0 * a.w * a.w));
            glow += normalize(b.rgb + 0.001) * b.w * g;
        }
        // Screen-blended, so it lifts the dark and never blows out white.
        glow *= look.y;
        c = c + glow * (1.0 - c);
    }

    // A shockwave's front catches the light a little.
    if (front > 0.0) c *= 1.0 + min(front, 5.0) * 0.03;

    // The hot air's own look: the light it gathers and spreads, faint bands
    // climbing the picture, and its color.
    if (hot > 0.02 && m > 0.5) {
        if (heat.x > 0.0) {
            // As much sand as it's yellow or brown, by its own color, so a
            // cactus or a stone face standing in it is left as it is; and
            // open ground rather than a cliff's redder rock.
            float ruddy = c.r / max(c.g, 0.01);
            float sand = hot * smoothstep(0.96, 1.03, ruddy) * smoothstep(0.1, 0.3, c.r - c.b) *
                ((maskAlpha(uv) & 1) == 0 ? 0.0 : 1.0);
            c = desertGround(worldAt(from), c, sand, sand * (1.0 - smoothstep(1.16, 1.23, ruddy)));
            // Thin bright lines where the air gathers the light, and the sun
            // glaring back off it all, more the further off.
            c *= 1.0 + smoothstep(0.1, 0.75, gathers) * 0.13 - smoothstep(0.1, 0.9, -gathers) * 0.05;
            c += (1.0 - c) * vec3(0.15, 0.125, 0.08) * hot * far * (0.55 + 0.45 * gust);
        } else {
            c *= 1.0 + gathers * 0.13;
            // Lit from under by the lava, a glow drifting up off it.
            float veil = hot * smoothstep(0.25, 0.8, gust) * (isLava(uv) ? 0.35 : 1.0);
            c += (1.0 - c) * vec3(0.42, 0.15, 0.035) * veil;
        }
    }

    // A lightning flash: the scene, not the HUD, washed toward a cold white.
    if (m > 0.5 && weather.x > 0.0)
        c = mix(c, max(c, vec3(0.85, 0.9, 1.0)), weather.x);

    c += (noise(floor(gl_FragCoord.xy)) - 0.5) / 255.0;
    o_color = vec4(clamp(c, 0.0, 1.0), 1.0);
}
