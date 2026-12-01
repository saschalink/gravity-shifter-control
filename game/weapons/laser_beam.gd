class_name LaserBeam
extends Node2D
## The laser: two beams from the astronaut, forwards and backwards, as far as the next wall.

const LIFE := 0.3
const REACH := 640.0
## Half the width of a beam.
const WIDTH := 7.0
## px/s
const PUSH := 170.0

## [from, to] pairs, in world coordinates.
var beams: Array[Array] = []
var color := Palette.RED

var _age := 0.0
var _light: PointLight2D


static func fire(parent: Node, from: Vector2, axis: Vector2, damage: float) -> LaserBeam:
    var beam := LaserBeam.new()
    parent.add_child(beam)
    beam.global_position = from
    var space := beam.get_world_2d().direct_space_state
    var hit := {}
    for direction: Vector2 in [axis.normalized(), -axis.normalized()]:
        var end := Explosion.wall_hit(space, from, from + direction * REACH)
        beam.beams.append([from, end])
        Fx.burst(parent, end, &"sparks")
        for node in beam.get_tree().get_nodes_in_group("props") + beam.get_tree().get_nodes_in_group("enemies"):
            var body := node as RigidBody2D
            if body == null or hit.has(body.get_instance_id()):
                continue
            var along := (body.global_position - from).dot(direction)
            var across := absf((body.global_position - from).cross(direction))
            if along < 0.0 or along > from.distance_to(end) + 4.0 or across > WIDTH + 8.0:
                continue
            hit[body.get_instance_id()] = true
            body.apply_central_impulse(direction * PUSH * body.mass)
            if body is Mine:
                (body as Mine).arm(0.0)
            else:
                (body.get_node("Health") as Health).damage(damage)
            Fx.burst(parent, body.global_position, &"sparks")
    WorldView.shake_from(from, 3.0)
    return beam


func _ready() -> void:
    _light = PointLight2D.new()
    _light.texture = Art.texture(&"light")
    _light.texture_scale = 0.8
    _light.color = color
    _light.energy = 1.5
    add_child(_light)


func _process(delta: float) -> void:
    _age += delta
    if _age >= LIFE:
        queue_free()
    _light.energy = 1.5 * (1.0 - clampf(_age / LIFE, 0.0, 1.0))
    queue_redraw()


func _draw() -> void:
    var fade := 1.0 - clampf(_age / LIFE, 0.0, 1.0)
    for beam in beams:
        var from: Vector2 = to_local(beam[0])
        var to: Vector2 = to_local(beam[1])
        draw_line(from, to, Color(color, fade * 0.6), 4.0)
        draw_line(from, to, Color(Palette.WHITE, fade), 1.0 if fade < 0.5 else 2.0)
