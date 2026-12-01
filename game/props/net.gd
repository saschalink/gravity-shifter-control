class_name Net
extends Prop
## A tangle of wire: holds the first creature it touches in place for a while.


func _on_body_entered(other: Node) -> void:
    super(other)
    var enemy := other as Enemy
    if enemy == null or enemy is Mine:
        return
    enemy.freeze(RunState.world_stats.net_time)
    Fx.burst(get_parent(), enemy.global_position, &"sparkle", Palette.MID)
    queue_free()
