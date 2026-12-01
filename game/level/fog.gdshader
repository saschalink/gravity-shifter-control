shader_type canvas_item;
// Paints the rock wherever the mask of Fog is dark, dithered between dark_at and clear_at.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 level_size = vec2(1.0, 1.0);
uniform float dark_at = 0.05;
uniform float clear_at = 0.3;

varying vec2 level_pos;

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

void vertex() {
    level_pos = VERTEX;
}

void fragment() {
    float lit = texture(mask, level_pos / level_size).r;
    float fog = 1.0 - smoothstep(dark_at, clear_at, lit);
    ivec2 pixel = ivec2(floor(level_pos));
    float threshold = (BAYER[(pixel.x & 3) + (pixel.y & 3) * 4] + 0.5) / 16.0;
    COLOR.a *= fog >= threshold ? 1.0 : 0.0;
}
