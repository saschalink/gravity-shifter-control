extends Node2D
## Marks the exit cell.

var _time := 0.0


func _process(delta: float) -> void:
    _time += delta
    queue_redraw()


func _draw() -> void:
    Art.draw_frame(self, &"exit", int(_time * 6.0) % 4)
    PixelFont.draw_centered(self, 0.0, -24.0, "EXIT", Palette.ACCENT)
