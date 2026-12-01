class_name Satellite
extends Node2D
## Circles the astronaut for a while and sweeps a blade from the astronaut out past its orbit.

const RADIUS := 30.0
## rad/s
const SPEED := 5.5
## Half the width of the blade, and how far it reaches past the orbit.
const HIT_RANGE := 10.0
const BODY_RADIUS := 6.0
const DAMAGE := 1.0
## px/s
const PUSH := 230.0
const HIT_COOLDOWN := 0.5

var anchor: Node2D
var time_left := 10.0
var angle := 0.0

static var _alive := 0

## instance id -> seconds until it may be hit again.
var _cooldowns := {}
var _light: PointLight2D


static func launch(parent: Node, around: Node2D, seconds: float, phase: float = 0.0) -> Satellite:
    var satellite := Satellite.new()
    satellite.anchor = around
    satellite.time_left = seconds
    satellite.angle = phase
    parent.add_child(satellite)
    satellite.global_position = around.global_position + Vector2.from_angle(phase) * RADIUS
    return satellite


func _enter_tree() -> void:
    _alive += 1
    Sfx.loop(&"orbit", true)


func _exit_tree() -> void:
    _alive -= 1
    if _alive == 0:
        Sfx.loop(&"orbit", false)


func _ready() -> void:
    _light = PointLight2D.new()
    _light.texture = Art.texture(&"light")
    _light.texture_scale = 0.25
    _light.color = Palette.LIGHT
    _light.energy = 0.8
    add_child(_light)


func _physics_process(delta: float) -> void:
    time_left -= delta
    if time_left <= 0.0 or anchor == null or not is_instance_valid(anchor):
        Fx.burst(get_parent(), global_position, &"sparkle")
        queue_free()
        return
    angle = wrapf(angle + SPEED * delta, -PI, PI)
    global_position = anchor.global_position + Vector2.from_angle(angle) * RADIUS
    for id: int in _cooldowns.keys():
        _cooldowns[id] -= delta
        if _cooldowns[id] <= 0.0:
            _cooldowns.erase(id)
    var arm := Vector2.from_angle(angle)
    for node in get_tree().get_nodes_in_group("props") + get_tree().get_nodes_in_group("enemies"):
        var body := node as RigidBody2D
        if body == null or _cooldowns.has(body.get_instance_id()) or not in_blade(body.global_position - anchor.global_position, arm):
            continue
        _cooldowns[body.get_instance_id()] = HIT_COOLDOWN
        var away := (body.global_position - anchor.global_position).normalized()
        var spin := Vector2.from_angle(angle + PI / 2.0)
        body.apply_central_impulse((away + spin * 0.6).normalized() * PUSH * body.mass)
        if body is Mine:
            (body as Mine).arm(0.0)
        else:
            (body.get_node("Health") as Health).damage(DAMAGE)
        Fx.burst(get_parent(), body.global_position, &"sparks")
        Sfx.play(&"hit")
        WorldView.shake_from(global_position, 2.0)
    queue_redraw()


## True when a body at this offset from the astronaut lies in the blade.
static func in_blade(offset: Vector2, arm: Vector2) -> bool:
    var along := offset.dot(arm)
    return along >= 0.0 and along <= RADIUS + HIT_RANGE + BODY_RADIUS and absf(offset.cross(arm)) <= HIT_RANGE + BODY_RADIUS


func _draw() -> void:
    if anchor != null and is_instance_valid(anchor):
        var center := to_local(anchor.global_position)
        draw_arc(center, RADIUS, 0.0, TAU, 40, Color(Palette.LIGHT, 0.18), 1.0)
        draw_line(center, Vector2.from_angle(angle) * HIT_RANGE, Color(Palette.LIGHT, 0.3), 1.0)
    if time_left < 2.0 and fmod(time_left, 0.3) < 0.1:
        return
    Art.draw_frame(self, &"satellite", 0)
