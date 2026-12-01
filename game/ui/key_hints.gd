class_name KeyHints
## The line at the bottom edge of a screen that says what the buttons do, as
## in "UP|DOWN  SELECT    SPACE|A  OK" or "Q|E / L1|R1  PAGE".

const SCREEN := Vector2(640, 400)
## Top of the line, and px up to a second one.
const Y := SCREEN.y - 13.0
const STEP := 11.0
## Where the boxes of a screen end at the latest, above one line or two.
const TOP := Y - 7.0
const TOP_OF_TWO := TOP - STEP
## The names of the buttons, and everything else in the line.
const KEY_COLOR := Palette.DIM
const WORD_COLOR := Palette.MID
## Between two buttons, and between the keys and the controller's buttons.
const OR := "|"
const DEVICES := " / "
## Between the buttons and what they do, and between two of these pairs.
const WORD_GAP := "  "
const PAIR_GAP := "    "
const UP_DOWN := "UP|DOWN"
const LEFT_RIGHT := "LEFT|RIGHT"


## "SPACE|A": the first binding of the action on either device.
static func buttons(action: StringName) -> String:
    var names := PackedStringArray()
    for of_joypad: bool in [false, true]:
        var found := ButtonPrompts.prompts(action, of_joypad)
        if not found.is_empty():
            names.append(found[0]["text"])
    return OR.join(names)


## A line of hints from pairs of [buttons, what they do].
static func line(pairs: Array) -> String:
    var parts := PackedStringArray()
    for pair: Array in pairs:
        parts.append(str(pair[0]) + WORD_GAP + str(pair[1]))
    return PAIR_GAP.join(parts)


static func confirm(word: String) -> Array:
    return [buttons(&"gs_activate"), word]


static func back(word: String) -> Array:
    return [buttons(&"pause"), word]


static func up_down(word: String = "SELECT") -> Array:
    return [UP_DOWN, word]


## Top of a line: row 0 is the one at the edge, row 1 the one above it.
static func y_of(row: int = 0) -> float:
    return Y - row * STEP


## Clears the bottom edge, for a screen that lies over the HUD.
static func clear(item: CanvasItem) -> void:
    item.draw_rect(Rect2(0.0, TOP, SCREEN.x, SCREEN.y - TOP), Palette.VOID)


## [the names of the buttons, the rest], each with spaces where the other has
## its letters: drawn on top of each other they give the line.
static func shades(text: String) -> Array[String]:
    var keys := ""
    var rest := ""
    var pairs := text.split(PAIR_GAP)
    for i in pairs.size():
        var pair := pairs[i]
        var word_at := pair.find(WORD_GAP)
        var buttons := pair if word_at < 0 else pair.left(word_at)
        for letter in buttons:
            var is_name := letter != OR and letter != "/"
            keys += letter if is_name else " "
            rest += " " if is_name else letter
        keys += " ".repeat(pair.length() - buttons.length())
        rest += pair.substr(buttons.length())
        if i < pairs.size() - 1:
            keys += PAIR_GAP
            rest += PAIR_GAP
    return [keys, rest]


static func draw(item: CanvasItem, text: String, alpha: float = 1.0) -> void:
    draw_at(item, Vector2(roundf((SCREEN.x - PixelFont.width(text)) / 2.0), Y), text, alpha)


## Where the columns of several lines start, in letters from the left edge.
static func columns(lines: Array[String]) -> Array[int]:
    var widths: Array[int] = []
    for text in lines:
        var hints := text.split(PAIR_GAP)
        for i in hints.size():
            if i >= widths.size():
                widths.append(0)
            widths[i] = maxi(widths[i], hints[i].length())
    var starts: Array[int] = []
    var at := 0
    for width in widths:
        starts.append(at)
        at += width + PAIR_GAP.length()
    return starts


## Letters.
static func table_width(lines: Array[String]) -> int:
    var longest := 0
    var starts := columns(lines)
    for text in lines:
        var hints := text.split(PAIR_GAP)
        for i in hints.size():
            longest = maxi(longest, starts[i] + hints[i].length())
    return longest


## Several lines as a table of left-aligned columns, the first line on top.
static func draw_table(item: CanvasItem, lines: Array[String], alpha: float = 1.0) -> void:
    var starts := columns(lines)
    var left := roundf((SCREEN.x - PixelFont.width(" ".repeat(table_width(lines)))) / 2.0)
    for row in lines.size():
        var hints := lines[row].split(PAIR_GAP)
        for i in hints.size():
            draw_at(item, Vector2(left + starts[i] * PixelFont.SIZE, y_of(lines.size() - 1 - row)), hints[i], alpha)


static func draw_at(item: CanvasItem, pos: Vector2, text: String, alpha: float = 1.0) -> void:
    var parts := shades(text)
    PixelFont.draw(item, pos, parts[0], Color(KEY_COLOR, alpha))
    PixelFont.draw(item, pos, parts[1], Color(WORD_COLOR, alpha))
