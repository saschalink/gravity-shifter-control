class_name Prop
extends RigidBody2D
## A loose element that the gravity field moves and that can be destroyed.

enum Look { BOX, ROUND }

@export var look := Look.BOX
## Key in Art.SHEETS: frame 0 intact, 1 damaged.
@export var sheet := &"crate"
@export var debris := &"wood"
## 1 = one HP per WorldStats.prop_impact_speed, 0 = never breaks from impacts.
@export var fragility := 1.0
@export var hit_damage := 0.0
@export var drag_scale := 1.0

## Velocity before a collision of the current physics step changed it.
var last_velocity := Vector2.ZERO

var _flash := 0.0

@onready var health: Health = $Health
@onready var receiver: GravityReceiver = $GravityReceiver


func _ready() -> void:
    add_to_group("props")
    contact_monitor = true
    max_contacts_reported = 6
    can_sleep = false
    body_entered.connect(_on_body_entered)
    health.damaged.connect(_on_damaged)
    health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
    var world := RunState.world_stats
    linear_damp = world.prop_linear_damp * drag_scale
    angular_damp = world.prop_angular_damp
    last_velocity = linear_velocity
    _press_on_bodies(delta)
    if _flash > 0.0:
        _flash = maxf(_flash - delta, 0.0)
        queue_redraw()


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
    state.linear_velocity = state.linear_velocity.limit_length(RunState.world_stats.prop_max_speed)


func _press_on_bodies(delta: float) -> void:
    var push := receiver.last_acceleration
    if push == Vector2.ZERO:
        return
    for other in get_colliding_bodies():
        var towards: Vector2 = (other.global_position - global_position).normalized()
        if push.normalized().dot(towards) <= 0.3:
            continue
        if other is Astronaut:
            other.add_pressure(delta * sqrt(mass))
        elif other is Enemy and (other as Enemy).linear_velocity.length() < 30.0:
            (other as Enemy).add_pressure(delta * sqrt(mass))


func _on_body_entered(other: Node) -> void:
    if other is Astronaut:
        var towards: Vector2 = (other.global_position - global_position).normalized()
        var stats := RunState.astronaut_stats
        var speed := last_velocity.dot(towards) * sqrt(mass)
        if speed > stats.impact_damage_speed:
            var harm := minf(stats.impact_damage * speed / stats.impact_damage_speed, 2.0)
            if stats.impact_deflection > 0.0:
                Fx.burst(get_parent(), other.global_position, &"sparks", Palette.LIGHT)
            if stats.impact_deflection < 1.0:
                other.hurt(harm * (1.0 - stats.impact_deflection), "impact")
        return
    var world := RunState.world_stats
    var change := (linear_velocity - last_velocity).length()
    if change < world.prop_impact_speed * 0.5:
        return
    var hard := change >= world.prop_impact_speed
    if hit_damage > 0.0 and other is Enemy and not other is Mine:
        (other as Enemy).health.damage(hit_damage)
        Fx.burst(get_parent(), (other as Node2D).global_position, &"sparks")
    if hard:
        Fx.burst(get_parent(), global_position, &"dust")
        Sfx.play(&"hit")
        WorldView.shake_from(global_position, 2.0)
        _on_hard_impact(other, change)
        if fragility > 0.0:
            health.damage(change / world.prop_impact_speed * fragility)


## What a kind does when it is slammed into something.
func _on_hard_impact(_other: Node, _speed_change: float) -> void:
    pass


func _on_damaged(_amount: float) -> void:
    _flash = 0.08
    queue_redraw()


func _on_died() -> void:
    Debris.burst(get_parent(), global_position, debris)
    Sfx.play(&"break")
    queue_free()


func _draw() -> void:
    var damaged := health != null and health.hp < health.max_hp * 0.5
    Art.draw_frame(self, sheet, 1 if damaged and Art.frame_count(sheet) > 1 else 0, Vector2.ZERO, Color(3, 3, 3) if _flash > 0.0 else Color.WHITE)
