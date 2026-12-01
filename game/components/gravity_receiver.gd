class_name GravityReceiver
extends Node
## Child of a RigidBody2D: lets the active gravity field push that body.

## 0 = immune, 1 = normal.
@export var factor := 1.0

## px/s²
var last_acceleration := Vector2.ZERO

@onready var body: RigidBody2D = get_parent()


func _physics_process(_delta: float) -> void:
    last_acceleration = Vector2.ZERO
    var field := GravityField.current
    if field == null or not field.is_active():
        return
    last_acceleration = field.acceleration_at(body.global_position) * factor
    if last_acceleration != Vector2.ZERO:
        body.apply_central_force(last_acceleration * body.mass)
