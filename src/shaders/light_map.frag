#version 450
// Dynamic lighting, first pass: the light falling on each SNES pixel of a
// dark room, drawn into a floating-point texture the size of the frame.
//
// It's drawn from the frame and the light mask (lighting.zig): the mask's
// green is the walls and anything else solid that light can't pass. Each
// light is a soft disc that eases out to nothing at its radius; walls
// between a pixel and a light shade it, and so does whoever's standing
// there. The art's own light and dark are taken for a surface, raised and
// sunken, that catches the light on the side it comes from. The second pass
// (light_apply.frag) reads this back smoothly at the screen's size.
//
// Compiled to SPIR-V and MSL by `zig build shaders`; the results are
// committed, so building the game needs neither tool.

layout(location = 0) in vec4 v_color;
layout(location = 1) in vec2 v_uv;
layout(location = 0) out vec4 o_color;

layout(set = 2, binding = 0) uniform sampler2D u_frame;
layout(set = 2, binding = 1) uniform sampler2D u_mask;

const int kMaxLights = 48;
const int kMaxCasters = 16;

layout(set = 3, binding = 0) uniform Params {
    // The textures' width and height in SNES pixels, and one over each.
    vec4 tex;
    // How dark the shadows are (0 none, 1 all the way), the number of
    // lights, how strongly the art's surface catches the light (0 not at
    // all), and the number of casters.
    vec4 look;
    // The frame's width and height, which the textures can be bigger than.
    vec4 frame;
    // Whoever throws a shadow: where their feet are, half their width
    // (negative for something on the wing), and how far off the ground they
    // are. The first is Link.
    vec4 casters[kMaxCasters];
    // Each light: x, y in SNES pixels, its radius (negative for one Link's
    // holding), and its glow's size; then its color at full strength (past 1
    // is brighter than the art), and how bright its glow is.
    vec4 lights[kMaxLights * 2];
};

// How high a flame is off the floor, and how tall whoever's standing on it.
const float kLightHeight = 26.0;
const float kBodyHeight = 20.0;

// The mask's green taken apart (lighting.zig's packSolid): up to a half is
// how solid; past it is solid all the way, and says how far onto the top of
// the walls, out of the light's reach.
float solidAt(vec2 p) {
    float g = texture(u_mask, p * tex.zw).g;
    return min(g + max(g - 0.5, 0.0) * 3.0, 1.0);
}
float topOfWall(ivec2 i) {
    float g = texelFetch(u_mask, i, 0).g;
    return g > 0.6 ? clamp((1.0 - g) * 2.684, 0.0, 1.0) : 0.0;
}

// How much of the light from `l` reaches `p`, what's solid in between
// taking its share. Solid ground the ray starts in (the pixel's own wall, so
// a wall's face is lit wherever the light can see it) or ends in (the wall
// a torch is set in, so it still shines out) doesn't count: only solid
// ground with open floor on both sides of it, a pillar, a block, the far
// side of a wall, casts a shadow.
float ray(vec2 p, vec2 l) {
    vec2 d = l - p;
    float len = length(d);
    if (len < 4.0) return 1.0;
    int steps = int(clamp(len * 0.5, 2.0, 64.0));
    vec2 step = d / float(steps);
    float through = 1.0;
    float run = 1.0;
    // Asked of p itself, not a step along: floor right up against a chest's
    // far side would step straight into it, and be taken for part of it.
    bool out_in_open = solidAt(p) <= 0.25;
    for (int s = 1; s < steps; s++) {
        float solid = solidAt(p + step * float(s));
        if (solid > 0.25) {
            if (out_in_open) run *= 1.0 - solid * 0.6;
        } else {
            out_in_open = true;
            through *= run;
            run = 1.0;
            if (through < 0.01) break;
        }
    }
    return through;
}

// A flame isn't a point: rays to either side of it and its middle, averaged,
// give its shadows soft edges. Where the first three agree the pixel's all
// in the light or all out of it; only along a shadow's edge are there more,
// for an edge that fades instead of going down in steps.
float reach(vec2 p, vec2 l) {
    if (look.x <= 0.0) return 1.0;
    vec2 d = l - p;
    float len = length(d);
    if (len < 4.0) return 1.0;
    vec2 side = vec2(-d.y, d.x) / len * 5.0;
    float a = ray(p, l - side);
    float b = ray(p, l);
    float c = ray(p, l + side);
    float through = (a + b + c) / 3.0;
    if (max(a, max(b, c)) - min(a, min(b, c)) > 0.02) {
        through = (a * 0.5 + b + c * 0.5
            + ray(p, l - side * 0.75) + ray(p, l - side * 0.5) + ray(p, l - side * 0.25)
            + ray(p, l + side * 0.25) + ray(p, l + side * 0.5) + ray(p, l + side * 0.75)) / 8.0;
    }
    return mix(1.0, through, look.x);
}

// How much of the light from `l` gets past whoever's standing between it
// and the floor at `p`: a shadow from their feet, away from the light,
// as wide as they are and wider the further it goes, its edge softening as
// it does, and ending where the light comes over their head.
float past(vec2 p, vec2 l, bool carried) {
    // The flame's drawn up off the floor; the light's worked out on it.
    vec2 g = l + vec2(0.0, 6.0);
    vec2 d = p - g;
    float len = length(d);
    if (len < 1.0) return 1.0;
    vec2 dir = d / len;
    float through = 1.0;
    for (int i = carried ? 1 : 0; i < kMaxCasters; i++) {
        if (float(i) >= look.w) break;
        vec4 k = casters[i];
        vec2 to = k.xy - g;
        if (k.z < 0.0) {
            // On the wing there's nothing of it down to the floor: just a
            // small soft shadow under it, a little off from the light. Any
            // further, as it truly would be, and it's lost behind whatever
            // threw it, or too far off to be anyone's.
            float away = length(to);
            vec2 at = to * (1.0 + min(away * 0.25, 5.0) / max(away, 1.0));
            float r = length((d - at) / vec2(-k.z, -k.z * 0.6));
            through *= 1.0 - 0.7 * (1.0 - smoothstep(0.3, 1.25, r));
            continue;
        }
        float along = dot(to, dir);
        if (along <= 0.0 || along >= len + k.z) continue;
        float off = abs(to.x * dir.y - to.y * dir.x);
        // How far past them, 0 at their feet to 1 a long way off.
        float beyond = clamp(1.0 - along / len, 0.0, 1.0);
        float soft = 1.0 + 4.0 * beyond;
        float cover = 1.0 - smoothstep(k.z - soft, k.z + soft, off);
        if (cover <= 0.0) continue;
        // The ray down to p goes by them this high up.
        float high = kLightHeight * beyond;
        cover *= smoothstep(k.w - 2.0, k.w + 1.0, high + 1.0) * (1.0 - smoothstep(k.w + kBodyHeight * 0.55, k.w + kBodyHeight, high));
        // From the near side of their feet on, and not from a light that's
        // on top of them: that's their own.
        cover *= smoothstep(-k.z, 1.0, len - along) * smoothstep(5.0, 13.0, length(to));
        through *= 1.0 - cover * 0.8;
    }
    return through;
}

float height(ivec2 i) {
    vec3 c = texelFetch(u_frame, clamp(i, ivec2(0), ivec2(frame.xy) - 1), 0).rgb;
    return dot(c, vec3(0.3, 0.55, 0.15));
}

// Which way the art's surface leans at a pixel: its light parts raised, its
// dark lines sunken.
vec2 lean(ivec2 i) {
    float a = height(i + ivec2(-1, -1));
    float b = height(i + ivec2(0, -1));
    float c = height(i + ivec2(1, -1));
    float d = height(i + ivec2(-1, 0));
    float e = height(i + ivec2(1, 0));
    float f = height(i + ivec2(-1, 1));
    float g = height(i + ivec2(0, 1));
    float h = height(i + ivec2(1, 1));
    return vec2(c + 2.0 * e + h - a - 2.0 * d - f, f + 2.0 * g + h - a - 2.0 * b - c) * 0.25;
}

void main() {
    vec2 p = v_uv * tex.xy;
    ivec2 i = ivec2(p);
    vec3 light = vec3(0.0);
    float all = 0.0;
    float got = 0.0;
    // A sprite's pixels (the alpha's lowest bit clear) are rounder than
    // they are rough.
    bool sprite = (int(texelFetch(u_mask, i, 0).a * 255.0 + 0.5) & 1) == 0;
    float below = 1.0 - topOfWall(i);
    vec2 slope = look.z > 0.0 ? lean(i) * look.z * (sprite ? 0.5 : 1.0) : vec2(0.0);
    int n = int(look.y);
    for (int j = 0; j < kMaxLights; j++) {
        if (j >= n) break;
        vec4 a = lights[j * 2];
        vec4 b = lights[j * 2 + 1];
        vec2 d = a.xy - p;
        float t = length(d) / abs(a.z);
        if (t >= 1.0) continue;
        float k = (1.0 - t * t * (3.0 - 2.0 * t)) * below;
        if (k <= 0.002) continue;
        // Toward the light up a slope is brighter, away from it darker, the
        // more so the lower the light comes in; level ground's as it was.
        float facing = clamp(1.0 - dot(slope, d) / kLightHeight, 0.6, 1.6);
        k *= facing * reach(p, a.xy);
        float bright = k * max(b.r, max(b.g, b.b));
        light += b.rgb * k;
        all += bright;
        got += look.x > 0.0 && bright > 0.002 ? bright * past(p, a.xy, a.z < 0.0) : bright;
    }
    // The share of it all that gets past whoever's standing about goes
    // apart from the light, for the second pass to leave off their own
    // pixels without a bright line round them.
    o_color = vec4(light, (got + 0.01) / (all + 0.01));
}
