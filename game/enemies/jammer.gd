class_name Jammer
extends Enemy
## Enemy that jams the controls while the astronaut is in its range.

@export var effect := Jamming.Effect.REVERSE_CONTROLS
@export var range_px := 150.0

var jamming := false
var field := JammerField.new()


func _ready() -> void:
    super()
    field.setup(effect, range_px)
    add_child(field)
    move_child(field, 0)


func _sheet() -> StringName:
    return &"jammer_invert" if effect == Jamming.Effect.INVERT_FIELD else &"jammer_reverse"


func _think(_delta: float) -> void:
    var target := prey()
    _set_jamming(target != null and global_position.distance_to(target.global_position) <= range_px)
    sprite.position.y = roundf(sin(_time * 2.5) * 1.5)


func _set_jamming(on: bool) -> void:
    if on != jamming and sprite != null:
        sprite.play(&"jam" if on else &"idle")
    jamming = on
    field.active = on
    if Jamming.current != null:
        Jamming.current.set_active(effect, self, on)


func _exit_tree() -> void:
    _set_jamming(false)


func freeze(seconds: float) -> void:
    super(seconds)
    _set_jamming(false)


func _draw() -> void:
    pass
