class_name Singularity
extends Node2D
## A gravity bomb: pulls loose bodies and creatures towards itself, then collapses.

enum Phase { FLY, PULL, COLLAPSE }

const FLY_SPEED := 180.0
const FLY_TIME := 0.5
const PULL_TIME := 1.8
## Seconds before the blast at which the sound of the collapse begins.
const COLLAPSE_LEAD := 1.03
## px/s²
const PULL_ACCEL := 1100.0
const COLLAPSE_RADIUS := 38.0
const DAMAGE := 2.5
const THROW := 230.0
const STREAKS := 14

var direction := Vector2.RIGHT
var radius := 100.0
var phase := Phase.FLY

static var _alive := 0

var _time := 0.0
var _announced := false
var _streaks := PackedVector2Array()
var _light: PointLight2D


static func throw(parent: Node, from: Vector2, towards: Vector2, pull_radius: float) -> Singularity:
    var bomb := Singularity.new()
    bomb.direction = towards.normalized() if towards != Vector2.ZERO else Vector2.RIGHT
    bomb.radius = pull_radius
    parent.add_child(bomb)
    bomb.global_position = from
    return bomb


func _enter_tree() -> void:
    _alive += 1
    Sfx.loop(&"singularity", true)


func _exit_tree() -> void:
    _alive -= 1
    if _alive == 0:
        Sfx.loop(&"singularity", false)


func _ready() -> void:
    _light = PointLight2D.new()
    _light.texture = Art.texture(&"light")
    _light.texture_scale = radius * 2.5 / 256.0
    _light.color = Palette.MAGENTA
    _light.energy = 0.6
    add_child(_light)
    for i in STREAKS:
        _streaks.append(Vector2.from_angle(randf() * TAU) * randf_range(radius * 0.5, radius))


func _physics_process(delta: float) -> void:
    _time += delta
    match phase:
        Phase.FLY:
            _fly(delta)
        Phase.PULL:
            _pull(delta)
    queue_redraw()


func _fly(delta: float) -> void:
    var space := get_world_2d().direct_space_state
    var wanted := global_position + direction * FLY_SPEED * delta
    var hit := Explosion.wall_hit(space, global_position, wanted + direction * 6.0)
    if hit != wanted + direction * 6.0:
        global_position = hit - direction * 6.0
        _start_pull()
        return
    global_position = wanted
    if _time >= FLY_TIME:
        _start_pull()


func _start_pull() -> void:
    phase = Phase.PULL
    _time = 0.0
    _light.energy = 1.2


func _pull(delta: float) -> void:
    var space := get_world_2d().direct_space_state
    for node in get_tree().get_nodes_in_group("props") + get_tree().get_nodes_in_group("enemies"):
        var body := node as RigidBody2D
        if body == null or not Explosion.reaches(space, global_position, body.global_position, radius):
            continue
        var offset := global_position - body.global_position
        if offset.length() < 6.0:
            # Caught: hold it there instead of shaking it about.
            body.linear_velocity *= 0.6
            continue
        body.apply_central_force(offset.normalized() * PULL_ACCEL * body.mass)
    for i in _streaks.size():
        var point := _streaks[i]
        point -= point.normalized() * 220.0 * delta
        point = point.rotated(2.5 * delta)
        if point.length() < 4.0:
            point = Vector2.from_angle(randf() * TAU) * radius
        _streaks[i] = point
    if not _announced and _time >= PULL_TIME - COLLAPSE_LEAD:
        _announced = true
        Sfx.play(&"collapse")
    if _time >= PULL_TIME:
        _collapse()


func _collapse() -> void:
    phase = Phase.COLLAPSE
    Explosion.blast(self, global_position, COLLAPSE_RADIUS, THROW, DAMAGE, false, 0.5, null, Palette.MAGENTA)
    queue_free()


func _draw() -> void:
    var core := 4.0 if phase == Phase.FLY else 6.0 + sin(_time * 18.0) * 1.5
    if phase == Phase.PULL:
        draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(Palette.MAGENTA, 0.25), 1.0)
        for point in _streaks:
            var tail := point + point.normalized() * 6.0
            draw_line(tail.round(), point.round(), Color(Palette.MAGENTA, 0.8), 1.0)
    draw_circle(Vector2.ZERO, core + 2.0, Palette.MAGENTA)
    draw_circle(Vector2.ZERO, core, Palette.VOID)
