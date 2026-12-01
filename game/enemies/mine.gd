class_name Mine
extends Enemy
## Arms when the astronaut is close or anything moves it, and blows up after a short fuse.

@export var trigger_radius := 46.0
## Share of the throw that is left at the edge of the blast.
@export var edge_throw := 0.4
## px/s from which a mine counts as moved.
@export var move_speed := 25.0

## Seconds until the explosion; below 0 while not armed.
var fuse := -1.0
## Thrown by the shield.
var flung := false

var _exploded := false
var _flying := false


func _sheet() -> StringName:
    return &"mine"


func is_armed() -> bool:
    return fuse >= 0.0


func arm(time: float) -> void:
    if _exploded:
        return
    if fuse < 0.0:
        Sfx.play_on(self, &"arm")
    if fuse < 0.0 or time < fuse:
        fuse = maxf(time, 0.0)


func fling() -> void:
    flung = true
    arm(RunState.world_stats.mine_fuse_time)


func _think(delta: float) -> void:
    var target := prey()
    var speed := linear_velocity.length()
    if not is_armed() and target != null and global_position.distance_to(target.global_position) <= trigger_radius:
        arm(RunState.world_stats.mine_fuse_time)
    if not is_armed() and speed >= move_speed:
        arm(RunState.world_stats.mine_fuse_time)
    if flung:
        if speed >= move_speed * 2.0:
            _flying = true
        elif _flying and speed < move_speed:
            explode()
            return
    if not is_armed():
        return
    if sprite.animation != &"armed":
        sprite.play(&"armed")
    sprite.speed_scale = 1.0 if fuse > 0.5 else 2.5
    if fuse <= 0.0:
        explode()
        return
    fuse = maxf(fuse - delta, 0.0)


func _on_died() -> void:
    arm(0.15)


## The explosion itself waits for the next physics frame.
func _on_body_entered(other: Node) -> void:
    if other is Astronaut:
        return
    if other is Enemy and not other is Mine:
        arm(0.0)
    elif flung or impact_change() >= RunState.world_stats.mine_impact_speed:
        arm(0.0)


func explode() -> void:
    if _exploded:
        return
    _exploded = true
    _dead = true
    var world := RunState.world_stats
    Explosion.blast(self, global_position, world.mine_blast_radius, world.mine_blast_speed, world.mine_blast_damage, true, edge_throw, self)
    Events.enemy_killed.emit(kind)
    queue_free()
