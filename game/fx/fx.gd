class_name Fx
## One-shot particle bursts from presets.

## life (s), speed (px/s, min and max), size (px, min and max), colours from birth to death.
const PRESETS := {
    &"wood": {"amount": 10, "life": 0.5, "speed": [30.0, 120.0], "damping": 140.0, "size": [1.0, 3.0], "colors": [Palette.WOOD_LIGHT, Palette.WOOD_DARK]},
    &"rock": {"amount": 12, "life": 0.55, "speed": [30.0, 110.0], "damping": 140.0, "size": [1.0, 3.0], "colors": [Palette.ROCK_EDGE, Palette.ROCK]},
    &"flesh": {"amount": 12, "life": 0.5, "speed": [40.0, 130.0], "damping": 160.0, "size": [1.0, 2.0], "colors": [Palette.ORANGE, Palette.RED_DARK]},
    &"blast": {"amount": 36, "life": 0.7, "speed": [40.0, 220.0], "damping": 260.0, "size": [1.0, 4.0], "colors": [Palette.WHITE, Palette.ACCENT, Palette.ORANGE, Palette.RED_DARK]},
    &"sparks": {"amount": 3, "life": 0.25, "speed": [40.0, 110.0], "damping": 120.0, "size": [1.0, 1.0], "colors": [Palette.WHITE, Palette.ACCENT, Palette.ORANGE]},
    &"dust": {"amount": 2, "life": 0.45, "speed": [4.0, 14.0], "damping": 20.0, "size": [1.0, 2.0], "colors": [Palette.FLOOR_LIGHT, Palette.SPECK]},
    &"sparkle": {"amount": 10, "life": 0.45, "speed": [30.0, 90.0], "damping": 150.0, "size": [1.0, 2.0], "colors": [Palette.WHITE, Palette.LIGHT]},
}


## tint replaces the first colours of the preset.
static func burst(parent: Node, pos: Vector2, preset: StringName, tint: Color = Color(0, 0, 0, 0)) -> void:
    var spec: Dictionary = PRESETS[preset]
    var particles := CPUParticles2D.new()
    particles.one_shot = true
    particles.explosiveness = 0.95
    particles.amount = spec["amount"]
    particles.lifetime = spec["life"]
    particles.lifetime_randomness = 0.5
    particles.spread = 180.0
    particles.gravity = Vector2.ZERO
    particles.initial_velocity_min = spec["speed"][0]
    particles.initial_velocity_max = spec["speed"][1]
    particles.damping_min = spec["damping"]
    particles.damping_max = spec["damping"]
    particles.scale_amount_min = spec["size"][0]
    particles.scale_amount_max = spec["size"][1]
    var colors: Array = (spec["colors"] as Array).duplicate()
    if tint.a > 0.0:
        colors[0] = Color.WHITE
        colors[1] = tint
    var ramp := Gradient.new()
    ramp.offsets = PackedFloat32Array()
    ramp.colors = PackedColorArray()
    for i in colors.size():
        ramp.add_point(float(i) / colors.size(), colors[i])
    var last: Color = colors[-1]
    ramp.add_point(1.0, Color(last, 0.0))
    particles.color_ramp = ramp
    parent.add_child(particles)
    particles.global_position = pos
    particles.emitting = true
    particles.finished.connect(particles.queue_free)
