class_name Drifter
extends Enemy
## Enemy that hunts the astronaut through the corridors once it is close.

## px/s².
@export var thrust := 70.0
@export var aggro_radius := 150.0

var hunting := false

var _target := Vector2.ZERO
var _repath := 0.0


func _sheet() -> StringName:
    return &"drifter"


func _think(delta: float) -> void:
    sprite.position.y = roundf(sin(_time * 5.0))
    var target := prey()
    if target == null or level == null:
        hunting = false
        return
    _repath -= delta
    if _repath <= 0.0:
        _repath = 0.25
        var distance := global_position.distance_to(target.global_position)
        hunting = distance < aggro_radius * (1.6 if hunting else 1.0)
        if hunting:
            var here := level.world_to_cell(global_position)
            var there := level.world_to_cell(target.global_position)
            var next := level.next_step(here, there)
            _target = target.global_position if next == there or here == there else level.cell_center(next)
    if hunting:
        var direction := (_target - global_position).normalized()
        apply_central_force(direction * thrust * RunState.world_stats.enemy_speed * mass)
