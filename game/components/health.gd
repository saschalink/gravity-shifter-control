class_name Health
extends Node
## Hit points for anything that can be damaged or destroyed.

signal damaged(amount: float)
signal died

@export var max_hp := 3.0

var hp := 0.0


func _ready() -> void:
    hp = max_hp


func reset(new_max: float) -> void:
    max_hp = new_max
    hp = new_max


func damage(amount: float) -> void:
    if hp <= 0.0 or amount <= 0.0:
        return
    hp = maxf(hp - amount, 0.0)
    damaged.emit(amount)
    if hp == 0.0:
        died.emit()


func is_dead() -> bool:
    return hp <= 0.0
