class_name StasisWave
extends Node2D
## A ring that runs out from the astronaut and freezes every creature it reaches.

const LIFE := 0.45

var radius := 170.0

var _age := 0.0


static func fire(parent: Node, from: Vector2, reach: float, seconds: float) -> int:
    var wave := StasisWave.new()
    wave.radius = reach
    parent.add_child(wave)
    wave.global_position = from
    var space := wave.get_world_2d().direct_space_state
    var frozen := 0
    for node in wave.get_tree().get_nodes_in_group("enemies"):
        var enemy := node as Enemy
        if enemy == null or not Explosion.reaches(space, from, enemy.global_position, reach):
            continue
        enemy.freeze(seconds)
        Fx.burst(parent, enemy.global_position, &"sparkle", Palette.VISOR_SHINE)
        frozen += 1
    WorldView.shake_from(from, 3.0)
    Sfx.loop_for(&"stasis", seconds)
    return frozen


func _process(delta: float) -> void:
    _age += delta
    if _age >= LIFE:
        queue_free()
    queue_redraw()


func _draw() -> void:
    var progress := clampf(_age / LIFE, 0.0, 1.0)
    draw_arc(Vector2.ZERO, radius * progress, 0.0, TAU, 48, Color(Palette.VISOR_SHINE, 1.0 - progress), 3.0)
    draw_arc(Vector2.ZERO, radius * progress * 0.8, 0.0, TAU, 48, Color(Palette.WHITE, (1.0 - progress) * 0.5), 1.0)
