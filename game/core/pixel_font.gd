class_name PixelFont
## The font of the game: Press Start 2P, in upper case unless drawn as written.

const FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")
## px at scale 1: the square of a letter, 7 px of ink and 1 px of gap.
const SIZE := 8
## px of ink at scale 1.
const HEIGHT := 7


## Without the gap after the last letter.
static func width(text: String, scale: float = 1.0) -> int:
    return maxi(roundi((text.length() * SIZE - 1) * scale), 0)


## pos is the top left corner of the ink.
static func draw(item: CanvasItem, pos: Vector2, text: String, color: Color, scale: float = 1.0, as_written: bool = false) -> void:
    var size := roundi(SIZE * scale)
    # Godot wants the baseline: the bottom of the square.
    item.draw_string(FONT, Vector2(pos.x, pos.y + size), text if as_written else text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func draw_centered(item: CanvasItem, center_x: float, y: float, text: String, color: Color, scale: float = 1.0) -> void:
    draw(item, Vector2(roundf(center_x - width(text, scale) / 2.0), y), text, color, scale)


static func draw_right(item: CanvasItem, right_x: float, y: float, text: String, color: Color, scale: float = 1.0, as_written: bool = false) -> void:
    draw(item, Vector2(right_x - width(text, scale), y), text, color, scale, as_written)


static func has_glyph(symbol: String) -> bool:
    return symbol != "" and FONT.has_char(symbol.to_upper().unicode_at(0))
