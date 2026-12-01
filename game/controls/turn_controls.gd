class_name TurnControls
extends Node
## The turn inputs steer the shifter around the dome.

var game: Game


func setup(new_game: Game) -> void:
    game = new_game


func _physics_process(_delta: float) -> void:
    if game == null:
        return
    game.shifter.turn_input = Input.get_axis(&"gs_rotate_ccw", &"gs_rotate_cw")
