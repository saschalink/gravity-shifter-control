class_name Shield
extends Node2D
## The astronaut's electric shield: throws back and hurts creatures that come close.

var shifter: GravityShifter
## Activations used up in this level.
var used := 0
## Seconds.
var time_left := 0.0
var denied := 0.0

## Creatures this activation has hurt already: {instance id: true}.
var _hurt := {}
var _time := 0.0
var _light: PointLight2D

@onready var astronaut: Astronaut = get_parent()


func _ready() -> void:
    _light = PointLight2D.new()
    _light.texture = Art.texture(&"light")
    _light.color = Palette.LIGHT
    _light.energy = 0.0
    add_child(_light)


func available() -> bool:
    return RunState.astronaut_stats.shield_charges > 0


func charges() -> int:
    return maxi(RunState.astronaut_stats.shield_charges - used, 0)


func is_active() -> bool:
    return time_left > 0.0


func activate() -> bool:
    var stats := RunState.astronaut_stats
    if not available():
        return false
    var powered := shifter != null and shifter.battery >= stats.shield_cost
    if charges() <= 0 or not powered or is_active() or not astronaut.is_alive():
        denied = 0.3
        if shifter != null and not powered and charges() > 0 and not is_active() and astronaut.is_alive():
            shifter.power_denied = 0.3
        Sfx.play(&"deny")
        return false
    used += 1
    shifter.battery -= stats.shield_cost
    time_left = stats.shield_duration
    _hurt.clear()
    Sfx.play(&"shield")
    WorldView.shake_from(global_position, 2.5)
    return true


func _physics_process(delta: float) -> void:
    _time += delta
    denied = maxf(denied - delta, 0.0)
    if Input.is_action_just_pressed(&"shield") and astronaut.state != Astronaut.State.DONE:
        activate()
    if not is_active():
        _light.energy = 0.0
        queue_redraw()
        return
    time_left = maxf(time_left - delta, 0.0)
    var stats := RunState.astronaut_stats
    _light.energy = 1.2
    _light.texture_scale = stats.shield_radius * 4.0 / 256.0
    for node in get_tree().get_nodes_in_group("enemies"):
        var enemy := node as Enemy
        if enemy == null or enemy.global_position.distance_to(global_position) > stats.shield_radius + 5.0:
            continue
        enemy.repel(global_position, stats.shield_push, 0.6)
        # A mine is thrown instead of going off next to the astronaut.
        if enemy is Mine:
            (enemy as Mine).fling()
        elif not _hurt.has(enemy.get_instance_id()):
            _hurt[enemy.get_instance_id()] = true
            enemy.health.damage(stats.shield_damage)
    queue_redraw()


func _draw() -> void:
    if not is_active():
        return
    var radius := RunState.astronaut_stats.shield_radius
    var segments := 18
    var points := PackedVector2Array()
    for i in segments + 1:
        var jitter := randf_range(-2.5, 2.5)
        points.append(Vector2.from_angle(TAU * i / segments + _time * 2.0) * (radius + jitter))
    draw_polyline(points, Palette.LIGHT, 1.0)
    for i in 4:
        var angle := randf() * TAU
        var from := Vector2.from_angle(angle) * (radius - randf_range(2.0, 9.0))
        draw_line(from, Vector2.from_angle(angle + randf_range(-0.2, 0.2)) * (radius + 2.0), Palette.WHITE, 1.0)
