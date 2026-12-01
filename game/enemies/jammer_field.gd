class_name JammerField
extends Node2D
## The range of a jammer, drawn as a disc with a shader per effect.

const SHADERS := {
    Jamming.Effect.REVERSE_CONTROLS: preload("res://game/enemies/jammer_static.gdshader"),
    Jamming.Effect.INVERT_FIELD: preload("res://game/enemies/jammer_waves.gdshader"),
}
const TINTS := {
    Jamming.Effect.REVERSE_CONTROLS: Palette.MAGENTA,
    Jamming.Effect.INVERT_FIELD: Palette.MID,
}
## Seconds.
const FADE_TIME := 0.25
## Rings per second.
const WAVE_SPEED_IDLE := 0.25
const WAVE_SPEED_JAMMING := 0.9

var active := false
## 0..1, follows active.
var strength := 0.0

var _radius := 0.0
var _phase := 0.0
var _shader_material := ShaderMaterial.new()


func setup(effect: Jamming.Effect, radius: float) -> void:
    _radius = radius
    show_behind_parent = true
    _shader_material.shader = SHADERS[effect]
    _shader_material.set_shader_parameter(&"radius", radius)
    _shader_material.set_shader_parameter(&"tint", TINTS[effect])
    material = _shader_material
    queue_redraw()


func _process(delta: float) -> void:
    strength = move_toward(strength, 1.0 if active else 0.0, delta / FADE_TIME)
    _phase = fmod(_phase + delta * lerpf(WAVE_SPEED_IDLE, WAVE_SPEED_JAMMING, strength), 1.0)
    _shader_material.set_shader_parameter(&"strength", strength)
    _shader_material.set_shader_parameter(&"phase", _phase)


## A square around the range; the shader cuts the disc out of it.
func _draw() -> void:
    var reach := ceilf(_radius) + 1.0
    draw_rect(Rect2(-reach, -reach, reach * 2.0, reach * 2.0), Color.WHITE)
