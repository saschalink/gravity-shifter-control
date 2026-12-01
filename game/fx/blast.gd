class_name Blast
extends Node2D
## The picture of an explosion: a flash, a ring, fire and smoke.

const LIFE := 0.35

var radius := 36.0
var color := Palette.ORANGE

var _age := 0.0
var _light: PointLight2D


static func spawn(parent: Node, pos: Vector2, blast_radius: float, blast_color: Color = Palette.ORANGE) -> void:
    var blast := Blast.new()
    blast.radius = blast_radius
    blast.color = blast_color
    parent.add_child(blast)
    blast.global_position = pos
    Fx.burst(parent, pos, &"blast", blast_color if blast_color != Palette.ORANGE else Color(0, 0, 0, 0))
    WorldView.shake_from(pos, 7.0)


func _ready() -> void:
    _light = PointLight2D.new()
    _light.texture = Art.texture(&"light")
    _light.texture_scale = radius * 5.0 / 256.0
    _light.color = color
    _light.energy = 2.0
    add_child(_light)


func _process(delta: float) -> void:
    _age += delta
    if _age >= LIFE:
        queue_free()
    _light.energy = 2.0 * (1.0 - clampf(_age / LIFE, 0.0, 1.0))
    queue_redraw()


func _draw() -> void:
    var progress := clampf(_age / LIFE, 0.0, 1.0)
    draw_circle(Vector2.ZERO, radius * 0.6 * (1.0 - progress), Color(Palette.WHITE, 1.0 - progress))
    var ring := Palette.ACCENT if color == Palette.ORANGE else color
    draw_arc(Vector2.ZERO, radius * (0.3 + 0.7 * progress), 0.0, TAU, 32, Color(ring, 1.0 - progress * 0.7), 2.0)
