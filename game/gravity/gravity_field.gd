class_name GravityField
extends Node
## The force the GravityShifter creates; bodies ask it what acts on them.

static var current: GravityField

## Middle of the dome and position of the shifter, in world coordinates.
var center := Vector2.ZERO
var source := Vector2.ZERO
## 0 = off, 1 = full force.
var strength := 0.0
## Objects with modify_acceleration(acceleration, pos) -> Vector2.
var modifiers: Array = []


func _enter_tree() -> void:
    current = self


func _exit_tree() -> void:
    if current == self:
        current = null


func is_active() -> bool:
    return strength > 0.0


func direction_at(pos: Vector2) -> Vector2:
    var stats := RunState.gs_stats
    var towards := (source - center) if stats.uniform_field else (source - pos)
    var direction := towards.normalized()
    return -direction if stats.repel else direction


func acceleration_at(pos: Vector2) -> Vector2:
    if strength <= 0.0:
        return Vector2.ZERO
    var stats := RunState.gs_stats
    if stats.dome_only and pos.distance_to(center) > stats.dome_radius:
        return Vector2.ZERO
    var acceleration := direction_at(pos) * stats.force * strength
    for modifier: Object in modifiers:
        acceleration = modifier.call("modify_acceleration", acceleration, pos)
    return acceleration
