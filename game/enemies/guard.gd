class_name Guard
extends Enemy
## Heavy, slow enemy that patrols its corridor.

## px/s².
@export var thrust := 55.0
## Cells in each direction from where it was placed.
@export var patrol_cells := 2

## The two ends of the patrol, in world coordinates.
var patrol: Array[Vector2] = []

var _heading_to := 0
var _leg_time := 0.0


func _ready() -> void:
    super()
    _plan_patrol()


func _sheet() -> StringName:
    return &"guard"


func _plan_patrol() -> void:
    if level == null:
        return
    var cell := level.world_to_cell(global_position)
    var axis := Vector2i(0, 1)
    if level.is_floor(cell + Vector2i(1, 0)) or level.is_floor(cell + Vector2i(-1, 0)):
        axis = Vector2i(1, 0)
    for direction: int in [-1, 1]:
        var end := cell
        for i in patrol_cells:
            if not level.is_floor(end + axis * direction):
                break
            end += axis * direction
        patrol.append(level.cell_center(end))


func _think(delta: float) -> void:
    if patrol.size() < 2:
        return
    _leg_time += delta
    var to_end := patrol[_heading_to] - global_position
    if to_end.length() < 6.0 or _leg_time > 8.0:
        _heading_to = 1 - _heading_to
        _leg_time = 0.0
        return
    apply_central_force(to_end.normalized() * thrust * RunState.world_stats.enemy_speed * mass)
