class_name Seeker
extends Node2D
## A missile that turns towards the nearest creature in sight and blows up on it.

const SPEED := 190.0
## rad/s
const TURN := 7.0
const LIFE := 3.0
## Distance at which it goes off on its target.
const HIT := 9.0
const SEARCH := 240.0
const THROW := 260.0
const DAMAGE := 2.0

var direction := Vector2.RIGHT
var radius := 40.0

var _age := 0.0
var _exhaust := 0.0
var _light: PointLight2D


static func launch(parent: Node, from: Vector2, towards: Vector2, blast_radius: float) -> Seeker:
    var seeker := Seeker.new()
    seeker.direction = towards.normalized() if towards != Vector2.ZERO else Vector2.RIGHT
    seeker.radius = blast_radius
    parent.add_child(seeker)
    seeker.global_position = from + seeker.direction * 8.0
    return seeker


func _ready() -> void:
    _light = PointLight2D.new()
    _light.texture = Art.texture(&"light")
    _light.texture_scale = 0.3
    _light.color = Palette.ORANGE
    _light.energy = 1.0
    add_child(_light)


func target() -> Enemy:
    var space := get_world_2d().direct_space_state
    var best: Enemy = null
    var best_distance := SEARCH
    for node in get_tree().get_nodes_in_group("enemies"):
        var enemy := node as Enemy
        if enemy == null:
            continue
        var distance := global_position.distance_to(enemy.global_position)
        if distance < best_distance and Explosion.clear_line(space, global_position, enemy.global_position):
            best = enemy
            best_distance = distance
    return best


func _physics_process(delta: float) -> void:
    _age += delta
    var prey := target()
    if prey != null:
        var wanted := (prey.global_position - global_position).normalized()
        direction = direction.rotated(clampf(direction.angle_to(wanted), -TURN * delta, TURN * delta))
    var space := get_world_2d().direct_space_state
    var wanted_pos := global_position + direction * SPEED * delta
    var hit := Explosion.wall_hit(space, global_position, wanted_pos + direction * 4.0)
    if hit != wanted_pos + direction * 4.0:
        global_position = hit - direction * 3.0
        explode()
        return
    global_position = wanted_pos
    if prey != null and global_position.distance_to(prey.global_position) <= HIT:
        explode()
        return
    if _age >= LIFE:
        explode()
        return
    _exhaust -= delta
    if _exhaust <= 0.0:
        _exhaust = 0.05
        Fx.burst(get_parent(), global_position - direction * 5.0, &"sparks")
    queue_redraw()


func explode() -> void:
    Explosion.blast(self, global_position, radius, THROW, DAMAGE, false)
    Sfx.play(&"explosion")
    queue_free()


func _draw() -> void:
    draw_set_transform(Vector2.ZERO, direction.angle())
    Art.draw_frame(self, &"seeker", int(_age * 20.0) % 2)
    draw_set_transform(Vector2.ZERO, 0.0)
