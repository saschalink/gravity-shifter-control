class_name GravityShifter
extends Node2D
## The device on the dome: is steered around it and fires a gravity pulse.

enum State { READY, ACTIVE, COOLDOWN }

const STREAK_COUNT := 30
## px between the dome and the emitter.
const MOUNT := 12.0
## px from the dome to the middle of the picture, and from there to its tip.
const SEAT := 2.5
const TIP := 16.0

var field: GravityField
var anchor: Node2D

## Radians; 0 = right, growing clockwise on screen.
var angle := -0.7
var angular_velocity := 0.0
var state := State.READY
var cooldown_left := 0.0
## Seconds of pulse left.
var battery := 0.0
## 0..1
var strength := 0.0
## -1..1
var turn_input := 0.0
## -1 flips the controls.
var control_sign := 1.0

var _active_time := 0.0
var denied := 0.0
## Seconds since the pulse or the shield was refused for lack of battery.
var power_denied := 0.0
## It turns, but gives no pulse.
var locked := false
var _input_lock := 0.25
var _streaks := PackedVector2Array()


func _ready() -> void:
    var stats := RunState.gs_stats
    battery = minf(stats.battery_start, stats.battery_capacity)
    if RunState.carried_battery >= 0.0:
        battery = minf(RunState.carried_battery + stats.battery_refill * stats.battery_capacity, stats.battery_capacity)
    for i in STREAK_COUNT:
        _streaks.append(_random_point_in_dome())


func _exit_tree() -> void:
    Sfx.loop(&"pulse", false)


func offset() -> Vector2:
    return Vector2.from_angle(angle) * (RunState.gs_stats.dome_radius + MOUNT)


func tip() -> Vector2:
    return Vector2.from_angle(angle) * (RunState.gs_stats.dome_radius + SEAT - TIP)


func is_active() -> bool:
    return state == State.ACTIVE


func pulse_left() -> float:
    if state != State.ACTIVE:
        return 0.0
    return maxf(minf(RunState.gs_stats.pulse_duration - _active_time, battery), 0.0)


## Ignores the pulse button for a moment, e.g. after a menu was closed with it.
func lock_input(seconds: float = 0.25) -> void:
    _input_lock = maxf(_input_lock, seconds)


func activate() -> bool:
    var stats := RunState.gs_stats
    if locked or state != State.READY or battery < stats.min_charge:
        denied = 0.25
        if not locked and state != State.ACTIVE and battery < stats.min_charge:
            power_denied = 0.3
        Sfx.play(&"deny")
        return false
    state = State.ACTIVE
    _active_time = 0.0
    Events.gs_activated.emit()
    return true


func deactivate() -> void:
    if state != State.ACTIVE:
        return
    state = State.COOLDOWN
    cooldown_left = RunState.gs_stats.cooldown
    Events.gs_deactivated.emit()


func _physics_process(delta: float) -> void:
    var stats := RunState.gs_stats
    var axis := turn_input * control_sign
    angular_velocity = move_toward(angular_velocity, axis * stats.rotate_speed, stats.rotate_accel * delta)
    angle = wrapf(angle + angular_velocity * delta, -PI, PI)
    denied = maxf(denied - delta, 0.0)
    power_denied = maxf(power_denied - delta, 0.0)

    _input_lock = maxf(_input_lock - delta, 0.0)
    if _input_lock <= 0.0 and Input.is_action_just_pressed(&"gs_activate"):
        activate()

    match state:
        State.READY:
            _recharge(delta, stats)
        State.ACTIVE:
            battery = maxf(battery - delta, 0.0)
            _active_time += delta
            var released := stats.hold_mode and _active_time >= 0.15 and not Input.is_action_pressed(&"gs_activate")
            if battery <= 0.0 or _active_time >= stats.pulse_duration or released:
                deactivate()
        State.COOLDOWN:
            _recharge(delta, stats)
            cooldown_left -= delta
            if cooldown_left <= 0.0:
                state = State.READY

    var goal := 1.0 if state == State.ACTIVE else 0.0
    strength = move_toward(strength, goal, delta / maxf(stats.ramp_time, 0.001))
    _update_field()


func _recharge(delta: float, stats: GravityShifterStats) -> void:
    battery = minf(battery + stats.recharge_rate * delta, stats.battery_capacity)


func _update_field() -> void:
    if field == null or anchor == null:
        return
    field.center = anchor.global_position
    field.source = field.center + offset()
    field.strength = strength


func _process(delta: float) -> void:
    if strength > 0.0:
        _move_streaks(delta)
    queue_redraw()


func _move_streaks(delta: float) -> void:
    var stats := RunState.gs_stats
    var emitter := tip()
    for i in _streaks.size():
        var point := _streaks[i]
        point += _flow_at(point, emitter, stats) * 260.0 * strength * delta
        if point.length() > stats.dome_radius - 2.0 or point.distance_to(emitter) < 5.0:
            point = _random_point_in_dome()
        _streaks[i] = point


func _flow_at(point: Vector2, emitter: Vector2, stats: GravityShifterStats) -> Vector2:
    var direction := emitter.normalized() if stats.uniform_field else (emitter - point).normalized()
    return -direction if stats.repel != Jamming.active(Jamming.Effect.INVERT_FIELD) else direction


func _random_point_in_dome() -> Vector2:
    return Vector2.from_angle(randf() * TAU) * sqrt(randf()) * (RunState.gs_stats.dome_radius - 6.0)


func _draw() -> void:
    var stats := RunState.gs_stats
    var radius := stats.dome_radius
    var direction := Vector2.from_angle(angle)
    var tired := locked or state == State.COOLDOWN or battery < stats.min_charge
    var color := Palette.LIGHT
    if state == State.ACTIVE:
        color = Palette.ACCENT
    elif tired:
        color = Palette.METAL
    if denied > 0.0 and fmod(denied, 0.1) > 0.05:
        color = Palette.WHITE

    if strength > 0.0:
        var emitter := tip()
        var streak_color := Color(Palette.ACCENT.lerp(Palette.ORANGE, 0.3), 0.25 + 0.6 * strength)
        for point in _streaks:
            var tail := point - _flow_at(point, emitter, stats) * 7.0
            draw_line(tail.round(), point.round(), streak_color, 1.0)
        draw_arc(Vector2.ZERO, radius, angle - 0.5, angle + 0.5, 20, Color(Palette.ACCENT, strength), 2.0)

    draw_arc(Vector2.ZERO, radius + 1.0, angle - 0.2, angle + 0.2, 10, color, 3.0)
    var frame := 0
    if state == State.ACTIVE:
        frame = 1
    elif tired:
        frame = 2
    draw_set_transform((direction * (radius + SEAT)).round(), angle)
    Art.draw_frame(self, &"shifter", frame, Vector2.ZERO, Color(3, 3, 3) if color == Palette.WHITE else Color.WHITE)
    draw_set_transform(Vector2.ZERO, 0.0)

    if state == State.COOLDOWN and stats.cooldown > 0.0:
        var done := 1.0 - clampf(cooldown_left / stats.cooldown, 0.0, 1.0)
        draw_arc(direction * (radius + MOUNT + 14.0), 5.0, -PI / 2.0, -PI / 2.0 + TAU * done, 12, Palette.LIGHT, 1.0)
