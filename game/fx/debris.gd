class_name Debris
## Pieces flying off when something breaks; a thin layer over Fx.


static func burst(parent: Node, pos: Vector2, preset: StringName = &"rock") -> void:
    Fx.burst(parent, pos, preset)
