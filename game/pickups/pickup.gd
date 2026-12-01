class_name Pickup
extends Area2D
## Collected when the astronaut walks over it.

enum Kind { OXYGEN, ARTIFACT, UPGRADE, WEAPON, MEDKIT, MEDKIT_LARGE }

const ANIMATIONS := {
    Kind.OXYGEN: &"oxygen",
    Kind.ARTIFACT: &"artifact",
    Kind.UPGRADE: &"upgrade",
    Kind.MEDKIT: &"medkit",
    Kind.MEDKIT_LARGE: &"medkit_large",
}

const GLOW := {
    Kind.OXYGEN: Palette.GREEN,
    Kind.ARTIFACT: Palette.LIGHT,
    Kind.UPGRADE: Palette.ORANGE,
    Kind.MEDKIT: Palette.RED,
    Kind.MEDKIT_LARGE: Palette.RED,
}

## Hearts.
const HEAL := {
    Kind.MEDKIT: 0.5,
    Kind.MEDKIT_LARGE: 1.0,
}

## px/s
const MAGNET_SPEED := 150.0

@export var kind := Kind.OXYGEN
## For Kind.WEAPON: the id from Weapons.LIST.
@export var weapon_id := ""

var _time := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite2D


func _ready() -> void:
    if kind == Kind.WEAPON:
        sprite.sprite_frames = Art.frames(&"weapons")
        sprite.play(StringName(weapon_id))
    else:
        sprite.sprite_frames = Art.frames(&"pickups")
        sprite.play(ANIMATIONS[kind])
    _add_glow()
    _time = randf() * TAU
    body_entered.connect(_on_body_entered)


func _add_glow() -> void:
    var glow := PointLight2D.new()
    glow.texture = Art.texture(&"light")
    glow.texture_scale = 0.3
    glow.energy = 0.7
    glow.color = glow_color()
    add_child(glow)


func glow_color() -> Color:
    return Weapons.color(weapon_id) if kind == Kind.WEAPON else GLOW[kind]


func _process(delta: float) -> void:
    _time += delta * 3.0
    sprite.position = Vector2(0, roundf(sin(_time) * 1.5))


func _physics_process(delta: float) -> void:
    var reach: float = RunState.astronaut_stats.magnet_reach
    if reach <= 0.0:
        return
    var astronauts := get_tree().get_nodes_in_group("astronaut")
    var astronaut := astronauts[0] as Astronaut if not astronauts.is_empty() else null
    if astronaut == null or not astronaut.is_alive() or (HEAL.has(kind) and not astronaut.can_heal()):
        return
    var target := astronaut.global_position
    if global_position.distance_to(target) > reach:
        return
    if not Explosion.clear_line(get_world_2d().direct_space_state, global_position, target):
        return
    global_position = global_position.move_toward(target, MAGNET_SPEED * delta)


func _on_body_entered(body: Node) -> void:
    if body is Astronaut:
        if HEAL.has(kind) and not (body as Astronaut).can_heal():
            return
        if kind == Kind.WEAPON:
            Events.weapon_found.emit(weapon_id)
        Events.pickup_collected.emit(kind)
        Fx.burst(get_parent(), global_position, &"sparkle", glow_color())
        queue_free()
