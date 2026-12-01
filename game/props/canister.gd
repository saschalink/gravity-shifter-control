class_name Canister
extends Prop
## A fuel canister: blows up when slammed into something, blasted or drilled.

var _exploded := false


func explode() -> void:
    if _exploded:
        return
    _exploded = true
    var world := RunState.world_stats
    Explosion.blast(self, global_position, world.canister_blast_radius, world.canister_blast_speed, world.mine_blast_damage, true, 0.4, self)
    Sfx.play(&"explosion")
    Debris.burst(get_parent(), global_position, &"rock")
    queue_free()


func _on_hard_impact(_other: Node, speed_change: float) -> void:
    if speed_change >= RunState.world_stats.mine_impact_speed:
        explode()


func _on_body_entered(other: Node) -> void:
    super(other)
    if other is Enemy and not other is Mine and (other as RigidBody2D).linear_velocity.length() > 40.0:
        explode()


func _on_died() -> void:
    explode()
