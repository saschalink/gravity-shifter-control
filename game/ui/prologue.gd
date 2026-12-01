class_name Prologue
extends Node2D
## The words before the comic: a text that a cursor prints on a tube
## monitor, one paragraph at a time.

signal finished
signal skipped

const SCREEN := Vector2(640, 400)
const GLASS := Rect2(6, 6, 628, 370)
## Left and right of the text, px.
const MARGIN := 40.0
## Corner radius of the glass, px.
const CORNER := 18
## Height of a line in pixels of a letter: 7 for the letter, 5 of room.
const LINE_ROWS := 12
## Seconds the waiting cursor is there, and gone.
const BLINK_TIME := 0.8

## The paragraphs, parted by an empty line.
@export_multiline var text := ""
@export_range(5.0, 200.0, 1.0) var letters_per_second := 40.0
## Size of a pixel of the letters.
@export_range(1, 4) var letter_size := 2
## Seconds.
@export_range(0.0, 3.0, 0.05) var fade_time := 0.6

## 0 = dark, 1 = all there.
var light := 0.0:
    set(value):
        light = value
        if tube != null:
            (tube.material as ShaderMaterial).set_shader_parameter(&"light", light)
        queue_redraw()
var paragraph := 0
var leaving := false

var _paragraphs: Array[String] = []
## The paragraph on the monitor, broken into lines.
var _lines: Array[String] = []
## Letters of it printed so far.
var _printed := 0.0
## Seconds the cursor has waited behind the finished paragraph.
var _waited := 0.0
var _fade: Tween
var _skipping := false

@onready var tube: ColorRect = $Tube


func _ready() -> void:
    var glass := tube.material as ShaderMaterial
    glass.set_shader_parameter(&"size", GLASS.size)
    glass.set_shader_parameter(&"corner", float(CORNER))
    glass.set_shader_parameter(&"light", light)
    tube.position = GLASS.position
    tube.size = GLASS.size


func open() -> void:
    _stop()
    _paragraphs = paragraphs()
    leaving = false
    _skipping = false
    light = 0.0
    visible = true
    (tube.material as ShaderMaterial).set_shader_parameter(&"line_period", float(maxi(letter_size, 2)))
    _show_paragraph(0)
    _fade = create_tween()
    _fade.tween_property(self, "light", 1.0, fade_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func close() -> void:
    _stop()
    visible = false


## Parted by empty lines, each one a single run of words in capitals.
func paragraphs() -> Array[String]:
    var found: Array[String] = []
    var words := PackedStringArray()
    for line in (text + "\n\n").split("\n"):
        var here := line.strip_edges().split(" ", false)
        if not here.is_empty():
            words.append_array(here)
        elif not words.is_empty():
            found.append(" ".join(words).to_upper())
            words.clear()
    return found


## Broken at the spaces into lines no wider than width.
static func wrapped(words: String, width: float, scale: int) -> Array[String]:
    var lines: Array[String] = []
    var line := ""
    for word in words.split(" ", false):
        var longer := word if line == "" else line + " " + word
        if line != "" and PixelFont.width(longer, scale) > width:
            lines.append(line)
            line = word
        else:
            line = longer
    if line != "":
        lines.append(line)
    return lines


func lines() -> Array[String]:
    return _lines


## Letters of the paragraph, the line breaks not counted.
func length() -> int:
    var total := 0
    for line in _lines:
        total += line.length()
    return total


func letter(index: int) -> String:
    for line in _lines:
        if index < line.length():
            return line[index]
        index -= line.length()
    return ""


func printed() -> int:
    return mini(int(_printed), length())


func is_printed() -> bool:
    return printed() >= length()


func _process(delta: float) -> void:
    if not visible or leaving or light < 1.0:
        return
    if is_printed():
        var shown := _cursor_shown()
        _waited += delta
        if shown != _cursor_shown():
            if not shown:
                Sfx.play(&"cursor")
            queue_redraw()
        return
    var before := printed()
    _printed += letters_per_second * delta
    if printed() != before:
        if letter(printed() - 1) != " ":
            Sfx.play(&"type")
        queue_redraw()


func advance() -> void:
    if leaving:
        return
    if not is_printed():
        _printed = length()
        _waited = 0.0
        Sfx.play(&"type")
        queue_redraw()
    elif paragraph + 1 < _paragraphs.size():
        Sfx.play(&"type")
        _show_paragraph(paragraph + 1)
    else:
        leave()


func leave(skip: bool = false) -> void:
    if leaving:
        return
    leaving = true
    _skipping = skip
    Sfx.play(&"type")
    if _fade != null:
        _fade.kill()
    _fade = create_tween()
    _fade.tween_property(self, "light", 0.0, fade_time * light).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _fade.tween_callback(_finish)


static func hints() -> String:
    return KeyHints.line([KeyHints.confirm("NEXT"), KeyHints.back("SKIP")])


## True when the event was meant for the monitor.
func handle_input(event: InputEvent) -> bool:
    if event.is_action_pressed(&"pause"):
        leave(true)
        return true
    if event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept"):
        advance()
        return true
    return false


## Vertically in the middle of the glass, on the grid of its dark lines.
func text_origin() -> Vector2:
    var height := (_lines.size() * LINE_ROWS - (LINE_ROWS - PixelFont.HEIGHT)) * letter_size
    var down := maxf(floorf((GLASS.size.y - height) / 2.0 / letter_size) * letter_size, 0.0)
    return GLASS.position + Vector2(MARGIN, down)


func _show_paragraph(index: int) -> void:
    paragraph = index
    var words := _paragraphs[index] if index < _paragraphs.size() else ""
    _lines = wrapped(words, GLASS.size.x - 2.0 * MARGIN, letter_size)
    _printed = 0.0
    _waited = 0.0
    queue_redraw()


func _cursor_shown() -> bool:
    return not is_printed() or fmod(_waited, 2.0 * BLINK_TIME) < BLINK_TIME


func _finish() -> void:
    close()
    if _skipping:
        skipped.emit()
    else:
        finished.emit()


func _stop() -> void:
    if _fade != null:
        _fade.kill()
    _fade = null


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Palette.VOID)
    var glass := StyleBoxFlat.new()
    glass.bg_color = Palette.VOID.lerp(Palette.CRT_GLASS, light)
    glass.border_color = Palette.VOID.lerp(Palette.CRT_RIM, light)
    glass.set_border_width_all(2)
    glass.set_corner_radius_all(CORNER)
    glass.anti_aliasing = false
    draw_style_box(glass, GLASS)
    var ink := Color(Palette.CRT_INK, light)
    # The letters bleed a pixel to each side.
    var bleed := Color(Palette.CRT_INK, 0.28 * light)
    var origin := text_origin()
    var left := printed()
    var cursor := origin
    for i in _lines.size():
        if left <= 0 and i > 0:
            break
        var part := _lines[i].left(left)
        left -= part.length()
        var pos := origin + Vector2(0, i * LINE_ROWS * letter_size)
        for aside: float in [-1.0, 1.0]:
            PixelFont.draw(self, pos + Vector2(aside, 0), part, bleed, letter_size)
        PixelFont.draw(self, pos, part, ink, letter_size)
        cursor = pos + Vector2(PixelFont.width(part, letter_size) + (letter_size if part != "" else 0), 0)
    if _cursor_shown():
        var block := Rect2(cursor, Vector2(PixelFont.HEIGHT, PixelFont.HEIGHT) * letter_size)
        draw_rect(block.grow_individual(1, 0, 1, 0), bleed)
        draw_rect(block, ink)
    KeyHints.draw(self, hints(), light)
