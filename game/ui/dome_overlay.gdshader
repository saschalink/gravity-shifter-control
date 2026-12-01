shader_type canvas_item;
// The dome as a pane of glass: bends the picture at its rim, dims it outside.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 screen_size = vec2(640.0, 400.0);
uniform vec2 center = vec2(320.0, 200.0);
uniform float radius = 170.0;
// Pixels on each side of the rim.
uniform float rim_width = 14.0;
// Pixels at most; 0 = off.
uniform float distortion = 7.0;
uniform vec4 shade_color : source_color = vec4(0.043, 0.039, 0.078, 1.0);
uniform vec4 rim_color : source_color = vec4(0.286, 0.69, 0.741, 1.0);

void fragment() {
    vec2 pixel = floor(UV * screen_size) + 0.5;
    vec2 from_center = pixel - center;
    float distance_to_center = length(from_center);
    vec2 outward = from_center / max(distance_to_center, 0.001);

    // bend: 0 at the edge of the band, 1 on the rim.
    float across = (distance_to_center - radius) / rim_width;
    float bend = max(1.0 - abs(across), 0.0);
    bend *= bend;
    float shimmer = 1.0 + 0.25 * sin(atan(from_center.y, from_center.x) * 18.0 + TIME * 1.3);
    vec2 shift = outward * sign(across) * bend * distortion * shimmer;
    vec2 texel = 1.0 / screen_size;
    vec3 color = vec3(
            texture(screen_texture, SCREEN_UV + floor(shift * 1.3 + 0.5) * texel).r,
            texture(screen_texture, SCREEN_UV + floor(shift + 0.5) * texel).g,
            texture(screen_texture, SCREEN_UV + floor(shift * 0.7 + 0.5) * texel).b);

    float checker = mod(pixel.x + pixel.y, 2.0);
    float outside = step(radius, distance_to_center);
    color = mix(color, shade_color.rgb, outside * mix(0.3, 0.5, checker));

    // The rim, and a faint second line for the thickness of the glass.
    float highlight = smoothstep(0.55, 1.0, dot(outward, normalize(vec2(-0.6, -0.8))));
    if (abs(distance_to_center - radius) < 0.75) {
        color = mix(rim_color.rgb, vec3(1.0), highlight * 0.8);
    } else if (abs(distance_to_center - radius + 4.0) < 0.5) {
        color += rim_color.rgb * (0.1 + 0.25 * highlight);
    }
    COLOR = vec4(color, 1.0);
}
