shader_type canvas_item;
render_mode unshaded;
// The range of the jammer that inverts the field: rings running outwards, cut to a disc.

uniform float radius = 150.0;
// 0 = the astronaut is out of range, 1 = it jams.
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
// Opacity of a crest while it jams, and what is left of it at rest.
uniform float opacity = 0.36;
uniform float idle = 0.3;
// px
uniform float wavelength = 22.0;
// How far the rings have run, in wavelengths.
uniform float phase = 0.0;

// Edge ring: px wide, opacity at rest (x) and while it jams (y).
uniform float ring_width = 1.5;
uniform vec2 ring_opacity = vec2(0.45, 0.9);

varying vec2 local_pos;
varying vec2 level_pos;

void vertex() {
    local_pos = VERTEX;
    level_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
    vec2 pixel = floor(level_pos);
    vec2 center = level_pos - local_pos;
    float distance_px = length(pixel + 0.5 - center);
    if (distance_px > radius) {
        discard;
    }
    float wave = fract(distance_px / wavelength - phase);
    float level = wave > 0.86 ? 1.0 : (wave > 0.62 ? 0.4 : 0.0);
    float alpha = level * opacity * mix(idle, 1.0, strength);
    if (distance_px > radius - ring_width) {
        alpha = mix(ring_opacity.x, ring_opacity.y, strength);
    }
    COLOR = vec4(tint.rgb, alpha);
}
