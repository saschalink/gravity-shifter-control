class_name WorldView
extends Node
## Shakes the camera on the level.

static var current: WorldView

var camera: Camera2D

var _shake := 0.0


func _enter_tree() -> void:
    current = self


func _ready() -> void:
    Events.astronaut_hurt.connect(func(_amount: float, _cause: String) -> void: shake(5.0))
    Events.enemy_killed.connect(func(_kind: String) -> void: shake(2.0))
    Events.gs_activated.connect(func() -> void: shake(1.5))


## Strength in px.
func shake(strength: float) -> void:
    _shake = maxf(_shake, strength)


static func shake_from(pos: Vector2, strength: float) -> void:
    if current == null or current.camera == null:
        return
    var distance := current.camera.global_position.distance_to(pos)
    current.shake(strength * clampf(1.0 - distance / 320.0, 0.0, 1.0))


func _process(delta: float) -> void:
    if camera == null:
        return
    _shake = move_toward(_shake, 0.0, 22.0 * delta)
    camera.offset = (Vector2.from_angle(randf() * TAU) * _shake).round() if _shake > 0.3 else Vector2.ZERO


func _exit_tree() -> void:
    if current == self:
        current = null
