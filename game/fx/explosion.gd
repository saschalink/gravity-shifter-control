class_name Explosion
## A blast hurts and throws everything in reach that is not behind a wall.


## node gives the physics space and the groups; skip is the body that explodes.
static func blast(node: Node2D, pos: Vector2, radius: float, throw_speed: float, damage: float,
        hurt_astronaut: bool, edge_throw: float = 0.4, skip: Node = null, color: Color = Palette.ORANGE) -> void:
    var space := node.get_world_2d().direct_space_state
    var tree := node.get_tree()
    if hurt_astronaut:
        var astronaut := tree.get_first_node_in_group("astronaut") as Astronaut
        if astronaut != null and reaches(space, pos, astronaut.global_position, radius):
            var share := astronaut.global_position.distance_to(pos) / maxf(radius, 1.0)
            astronaut.hurt(damage * lerpf(1.0, 0.5, share), "explosion")
    for body in tree.get_nodes_in_group("props") + tree.get_nodes_in_group("enemies"):
        var rigid := body as RigidBody2D
        if rigid == null or rigid == skip or not reaches(space, pos, rigid.global_position, radius):
            continue
        var offset := rigid.global_position - pos
        var falloff := lerpf(1.0, edge_throw, offset.length() / maxf(radius, 1.0))
        rigid.apply_central_impulse(offset.normalized() * throw_speed * falloff * rigid.mass)
        if rigid is Mine:
            (rigid as Mine).arm(0.2)
        else:
            var health := rigid.get_node_or_null("Health") as Health
            if health != null:
                health.damage(damage)
    Blast.spawn(node.get_parent(), pos, radius, color)


static func reaches(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2, radius: float) -> bool:
    if from.distance_to(to) > radius:
        return false
    var query := PhysicsRayQueryParameters2D.create(from, to, 1)
    return space.intersect_ray(query).is_empty()


## Walls are on layer 1.
static func clear_line(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> bool:
    return space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1)).is_empty()


static func wall_hit(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> Vector2:
    var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1))
    return hit["position"] if not hit.is_empty() else to
