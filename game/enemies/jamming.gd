class_name Jamming
extends Node
## The effects of the jammers that are on right now.

enum Effect { REVERSE_CONTROLS, INVERT_FIELD }

const TEXTS := {
    Effect.REVERSE_CONTROLS: "CONTROLS REVERSED",
    Effect.INVERT_FIELD: "FIELD INVERTED",
}
const SOUNDS := {
    Effect.REVERSE_CONTROLS: &"jam_reverse",
    Effect.INVERT_FIELD: &"jam_invert",
}

static var current: Jamming

## Effect -> {instance id of the source: true}
var _sources := {}


func _enter_tree() -> void:
    current = self


func _exit_tree() -> void:
    silence()
    if current == self:
        current = null


func set_active(effect: Effect, source: Object, on: bool) -> void:
    var sources: Dictionary = _sources.get_or_add(effect, {})
    if on:
        sources[source.get_instance_id()] = true
    else:
        sources.erase(source.get_instance_id())
    Sfx.loop(SOUNDS[effect], is_active(effect))


func silence() -> void:
    for sound: StringName in SOUNDS.values():
        Sfx.loop(sound, false)


func is_active(effect: Effect) -> bool:
    return not (_sources.get(effect, {}) as Dictionary).is_empty()


static func active(effect: Effect) -> bool:
    return current != null and current.is_active(effect)


func warnings() -> Array[String]:
    var texts: Array[String] = []
    for effect: Effect in TEXTS:
        if is_active(effect):
            texts.append(TEXTS[effect])
    return texts


func modify_acceleration(acceleration: Vector2, _pos: Vector2) -> Vector2:
    return -acceleration if is_active(Effect.INVERT_FIELD) else acceleration
