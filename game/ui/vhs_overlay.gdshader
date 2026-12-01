shader_type canvas_item;
// A worn tape over the whole picture: a rolling line, grain and colour drift.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 screen_size = vec2(640.0, 400.0);
// 0 = off, 1 = as meant, up to 2 = heavier wear.
uniform float strength = 1.0;
// Seconds one pass of the line takes.
uniform float line_period = 5.0;
// Steps per second.
uniform float grain_rate = 24.0;

// Without sin, which is uneven across GPUs; the counters it gets are wrapped.
float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
    vec2 pixel = floor(UV * screen_size);
    vec2 texel = 1.0 / screen_size;
    float wear = min(strength, 2.0);
    float frame = mod(floor(TIME * grain_rate), 4096.0);

    // The line: a 3 px core with a soft halo, in most passes.
    float pass_index = mod(floor(TIME / line_period), 1024.0);
    float phase = fract(TIME / line_period);
    float runs = step(0.3, hash(vec2(pass_index, 3.0)));
    float line_y = phase * (screen_size.y + 24.0) - 12.0;
    float from_line = pixel.y - line_y;
    float core = runs * step(abs(from_line), 1.5);
    float halo = runs * max(1.0 - abs(from_line) / 7.0, 0.0);

    float shift = floor(core * wear + 0.5);
    vec2 uv = SCREEN_UV + vec2(shift * texel.x, 0.0);

    // Colour drift: red and blue sample a pixel aside.
    float drift_slot = mod(floor(TIME / 0.8), 1024.0);
    float drift_on = step(0.8, hash(vec2(drift_slot, 11.0))) * step(fract(TIME / 0.8), 0.35);
    float drift = floor(max(drift_on, core) * wear + 0.5);
    vec3 color = vec3(
            texture(screen_texture, uv + vec2(drift * texel.x, 0.0)).r,
            texture(screen_texture, uv).g,
            texture(screen_texture, uv - vec2(drift * texel.x, 0.0)).b);

    float lift = (0.10 * core + 0.04 * halo) * wear;
    color = mix(color, vec3(0.85), lift);

    // Grain, every so often.
    float grain_slot = mod(floor(TIME / 0.6), 1024.0);
    float grain_on = step(0.78, hash(vec2(grain_slot, 17.0))) * step(fract(TIME / 0.6), 0.3);
    float grain = hash(vec2(pixel.x + frame * 3.0, pixel.y * 1.7 + frame));
    color = mix(color, vec3(0.3 + 0.5 * grain), grain_on * 0.07 * wear);

    COLOR = vec4(color, 1.0);
}
