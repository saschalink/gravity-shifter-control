class_name Enemy
extends RigidBody2D
## Base of the enemies: a loose body that hurts the astronaut on contact.

@export var kind := "enemy"
## Hearts.
@export var contact_damage := 1.0
## Seconds.
@export var contact_cooldown := 1.5
## px/s
@export var knockback := 90.0
@export var recover_time := 0.6
@export var drag := 1.6
@export var counts_as_kill := true

var level: LevelData
var last_velocity := Vector2.ZERO

var _contact_timer := 0.0
var _stun := 0.0
## Seconds left.
var _frozen := 0.0
## Velocity a hit gave it while frozen.
var _frozen_hit := Vector2.ZERO
## Seconds.
var _pressure := 0.0
var _pressed := false
var _flash := 0.0
var _dead := false
var _time := 0.0
var _astronaut: Astronaut

@onready var health: Health = $Health
@onready var sprite: AnimatedSprite2D = $Sprite2D


func _ready() -> void:
    add_to_group("enemies")
    contact_monitor = true
    max_contacts_reported = 6
    can_sleep = false
    lock_rotation = true
    linear_damp = drag
    _time = randf() * 10.0
    sprite.sprite_frames = Art.frames(_sheet())
    sprite.play(&"idle")
    body_entered.connect(_on_body_entered)
    health.damaged.connect(_on_damaged)
    health.died.connect(_on_died)


func astronaut() -> Astronaut:
    if _astronaut == null or not is_instance_valid(_astronaut):
        _astronaut = get_tree().get_first_node_in_group("astronaut") as Astronaut
    return _astronaut


func prey() -> Astronaut:
    var target := astronaut()
    if target == null or target.state == Astronaut.State.DEAD or target.state == Astronaut.State.DONE:
        return null
    return target


func _physics_process(delta: float) -> void:
    _time += delta
    last_velocity = linear_velocity
    _contact_timer = maxf(_contact_timer - delta, 0.0)
    _stun = maxf(_stun - delta, 0.0)
    _frozen = maxf(_frozen - delta, 0.0)
    _flash = maxf(_flash - delta, 0.0)
    if not _pressed:
        _pressure = maxf(_pressure - delta, 0.0)
    _pressed = false
    sprite.modulate = Color(3, 3, 3) if _flash > 0.0 else (Color(0.55, 0.85, 1.3) if is_frozen() else Color.WHITE)
    queue_redraw()
    if _dead:
        return
    if is_frozen():
        return
    _touch_astronaut()
    if _stun <= 0.0:
        _think(delta)


## Frozen, it gives up the velocity of a hit but keeps it for _on_body_entered.
func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
    if _frozen > 0.0:
        _frozen_hit = state.linear_velocity
        state.linear_velocity = Vector2.ZERO
    state.linear_velocity = state.linear_velocity.limit_length(RunState.world_stats.prop_max_speed)


func impact_change() -> float:
    var now := _frozen_hit if is_frozen() else linear_velocity
    return (now - last_velocity).length()


func freeze(seconds: float) -> void:
    if _dead:
        return
    _frozen = maxf(_frozen, seconds)


func is_frozen() -> bool:
    return _frozen > 0.0


## 0..1
func pressure_ratio() -> float:
    return clampf(_pressure / maxf(RunState.world_stats.enemy_crush_time, 0.01), 0.0, 1.0)


func add_pressure(amount: float) -> void:
    if _dead:
        return
    _pressed = true
    _pressure += amount
    if _pressure >= RunState.world_stats.enemy_crush_time:
        _pressure = 0.0
        health.damage(1.0)
        Fx.burst(get_parent(), global_position, &"sparks")
        Sfx.play(&"hit")
        WorldView.shake_from(global_position, 2.0)


func repel(from: Vector2, speed: float, daze: float) -> void:
    var away := (global_position - from).normalized()
    if away == Vector2.ZERO:
        away = Vector2.RIGHT
    # Only what is missing to that speed, or the shield would speed it up without end.
    var missing := speed - linear_velocity.dot(away)
    if missing > 0.0:
        apply_central_impulse(away * missing * mass)
    _stun = maxf(_stun, daze)


func _think(_delta: float) -> void:
    pass


## Name of the sprite sheet in Art.SHEETS.
func _sheet() -> StringName:
    return &""


func _touch_astronaut() -> void:
    if contact_damage <= 0.0 or _contact_timer > 0.0:
        return
    for other in get_colliding_bodies():
        if other is Astronaut:
            _contact_timer = contact_cooldown
            other.hurt(contact_damage, "enemy")
            var away: Vector2 = (global_position - other.global_position).normalized()
            apply_central_impulse(away * knockback * mass)
            _stun = recover_time
            return


func _on_body_entered(_other: Node) -> void:
    var impulse := impact_change() * mass
    var threshold := RunState.world_stats.enemy_impact_impulse
    if impulse >= threshold:
        health.damage(impulse / threshold)


func _on_damaged(_amount: float) -> void:
    _flash = 0.1


func _on_died() -> void:
    _dead = true
    if counts_as_kill:
        RunState.enemies_killed += 1
    Events.enemy_killed.emit(kind)
    Debris.burst(get_parent(), global_position, &"flesh")
    queue_free()


func _draw() -> void:
    var pressure := pressure_ratio()
    if pressure > 0.0:
        draw_arc(Vector2.ZERO, 10.0, -PI / 2.0, -PI / 2.0 + TAU * pressure, 16, Palette.ACCENT, 1.0)
