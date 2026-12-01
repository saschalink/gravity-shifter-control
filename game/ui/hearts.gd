class_name Hearts
## Draws hit points as a row of hearts ("icons" sheet: 0 full, 1 empty).

const SPACING := 10.0
## Columns of the frame the heart shape takes up.
const WIDTH := 7


## pos is the centre of the first heart.
static func draw(item: CanvasItem, pos: Vector2, hp: float, max_hp: int, spacing: float = SPACING) -> void:
    var size := Vector2(Art.frame_size(&"icons"))
    var texture := Art.texture(&"icons")
    for i in max_hp:
        var corner := (pos + Vector2(i * spacing, 0) - size / 2.0).round()
        item.draw_texture_rect_region(texture, Rect2(corner, size), Art.region(&"icons", 1))
        var fill := clampf(hp - i, 0.0, 1.0)
        if fill <= 0.0:
            continue
        var columns := WIDTH if fill >= 1.0 else maxi(roundi(fill * WIDTH), 1)
        var region := Art.region(&"icons", 0)
        region.size.x = columns
        item.draw_texture_rect_region(texture, Rect2(corner, Vector2(columns, size.y)), region)


static func width(max_hp: int, spacing: float = SPACING) -> float:
    return (max_hp - 1) * spacing + Art.frame_size(&"icons").x
