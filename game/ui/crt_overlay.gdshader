shader_type canvas_item;
// The glass of a tube monitor; it only darkens and lightens what is under it.

// Pixels of the game.
uniform vec2 size = vec2(628.0, 370.0);
// Rounding of the corners, px.
uniform float corner = 18.0;
// Rows of one line of the tube; the last one is dark.
uniform float line_period = 3.0;
// 0..1.
uniform float line_dark = 0.38;
// 0..1.
uniform float vignette = 0.62;
// 0..1, and the seconds the band takes down the tube.
uniform float hum = 0.07;
uniform float hum_period = 7.0;
// 0..1.
uniform float glare = 0.045;
// 0..1.
uniform float light = 1.0;

void fragment() {
    vec2 pixel = floor(UV * size);
    vec2 from_middle = pixel + 0.5 - size / 2.0;
    vec2 half_size = size / 2.0;

    // Nothing outside the rounded glass.
    vec2 out_of_box = abs(from_middle) - (half_size - corner);
    float inside = step(length(max(out_of_box, 0.0)), corner);

    float dark = line_dark * step(line_period - 1.0, mod(pixel.y, line_period));

    float along = fract(pixel.y / size.y - TIME / hum_period);
    dark += hum * smoothstep(0.0, 0.12, along) * (1.0 - smoothstep(0.12, 0.3, along));

    vec2 n = from_middle / half_size;
    float rim = dot(n * n, n * n);
    dark += vignette * clamp(rim * 0.5, 0.0, 1.0);
    dark = clamp(dark, 0.0, 1.0);

    vec2 to_spot = (n - vec2(-0.5, -0.62)) / vec2(0.55, 0.42);
    float shine = glare * max(1.0 - dot(to_spot, to_spot), 0.0);

    // Dark first, the shine over it.
    float alpha = shine + dark * (1.0 - shine);
    vec3 color = vec3(0.82, 1.0, 0.9) * shine / max(alpha, 0.0001);
    COLOR = vec4(color, alpha * inside * light);
}
