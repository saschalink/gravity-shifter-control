class_name PixelArt
## Draws frames and one-colour ASCII bitmaps.

## In the rows "." is transparent, every other character a pixel.
static func stamp(item: CanvasItem, pos: Vector2, rows: Array, color: Color, pixel: int = 1) -> void:
    for y in rows.size():
        var line: String = rows[y]
        var run_start := -1
        for x in line.length() + 1:
            var on := x < line.length() and line[x] != "."
            if on and run_start < 0:
                run_start = x
            elif not on and run_start >= 0:
                item.draw_rect(Rect2(pos.x + run_start * pixel, pos.y + y * pixel, (x - run_start) * pixel, pixel), color)
                run_start = -1


## Outline inside the rectangle.
static func frame(item: CanvasItem, rect: Rect2, color: Color, thickness: float = 1.0) -> void:
    item.draw_rect(Rect2(rect.position, Vector2(rect.size.x, thickness)), color)
    item.draw_rect(Rect2(rect.position.x, rect.end.y - thickness, rect.size.x, thickness), color)
    item.draw_rect(Rect2(rect.position, Vector2(thickness, rect.size.y)), color)
    item.draw_rect(Rect2(rect.end.x - thickness, rect.position.y, thickness, rect.size.y), color)
