shader_type canvas_item;
render_mode unshaded;
// The range of the jammer that reverses the controls: TV snow cut to a disc.

uniform float radius = 150.0;
// 0 = the astronaut is out of range, 1 = it jams.
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
// Opacity of a bright grain while it jams, and what is left of it at rest.
uniform float opacity = 0.34;
uniform float idle = 0.3;
uniform float frames_per_second = 12.0;

// Edge ring: px wide, opacity at rest (x) and while it jams (y).
uniform float ring_width = 1.5;
uniform vec2 ring_opacity = vec2(0.45, 0.9);

varying vec2 local_pos;
varying vec2 level_pos;

float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
    local_pos = VERTEX;
    level_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
    vec2 pixel = floor(level_pos);
    vec2 center = level_pos - local_pos;
    vec2 offset = pixel + 0.5 - center;
    if (length(offset) > radius) {
        discard;
    }
    float frame = floor(TIME * frames_per_second);
    vec2 grain = vec2(floor(pixel.x / 2.0), pixel.y);
    float noise = hash(grain + vec2(frame * 37.0, frame * 17.0));
    float level = noise > 0.82 ? 1.0 : (noise > 0.55 ? 0.45 : 0.0);
    // A brighter bar that rolls down through the disc.
    float roll = fract((offset.y + radius) / (radius * 2.0) - TIME * 0.35);
    if (roll < 0.05) {
        level = noise > 0.4 ? 1.0 : 0.45;
    }
    float alpha = level * opacity * mix(idle, 1.0, strength);
    if (length(offset) > radius - ring_width) {
        alpha = mix(ring_opacity.x, ring_opacity.y, strength);
    }
    COLOR = vec4(tint.rgb, alpha);
}
