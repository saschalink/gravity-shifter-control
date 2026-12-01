class_name ComicIntro
extends Node2D
## The story before the game as a comic: one picture with all its panels,
## shown as a whole first, then panel by panel.

signal finished

const SCREEN := Vector2(640, 400)
const STAGE := Rect2(6, 6, 628, 370)
## step while the whole picture is on show.
const WHOLE := -1

## Seconds.
@export_range(0.0, 3.0, 0.05) var fade_time := 0.6
## Seconds from one panel to the next.
@export_range(0.0, 3.0, 0.05) var move_time := 0.7

## The part of the picture on show, in its pixels.
var view := Rect2():
    set(value):
        view = value
        queue_redraw()
## 0 = dark, 1 = all there.
var light := 0.0:
    set(value):
        light = value
        queue_redraw()
## The panel the view is on or on its way to; WHOLE = the whole picture.
var step := WHOLE
var leaving := false

var _whole_time := 0.0
var _texture: Texture2D
var _move: Tween
var _fade: Tween

@onready var board: Sprite2D = $Board


func _ready() -> void:
    # The board is there for the editor; the game draws the part on show.
    board.visible = false
    # Without this the fine lines of the large picture flicker while the view moves.
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func open() -> void:
    _stop()
    # Set scaling for smoother picture vs optimized resolution for pixel graphics
    get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    _texture = _with_mipmaps(board.texture)
    step = WHOLE
    leaving = false
    _whole_time = 0.0
    view = whole()
    light = 0.0
    visible = true
    Sfx.music(true)
    _fade = create_tween()
    _fade.tween_property(self, "light", 1.0, fade_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func close() -> void:
    _stop()
    Sfx.music(false)
    # Reset scaling as better pixel graphic setting
    get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
    visible = false


func whole() -> Rect2:
    return Rect2(Vector2.ZERO, board.texture.get_size()) if board.texture != null else Rect2()


## The panels in the order they are shown, in the pixels of the picture.
func regions() -> Array[Rect2]:
    var found: Array[Rect2] = []
    for child in board.get_children():
        var area := child as Control
        if area != null:
            found.append(Rect2(area.position, area.size))
    return found


## Where a part of the picture lands on the screen: as large as STAGE allows.
static func placed(part: Rect2) -> Rect2:
    if not part.has_area():
        return Rect2(STAGE.get_center(), Vector2.ZERO)
    var size := part.size * minf(STAGE.size.x / part.size.x, STAGE.size.y / part.size.y)
    return Rect2(STAGE.get_center() - size / 2.0, size)


func _process(delta: float) -> void:
    if not visible or leaving or step != WHOLE:
        return
    _whole_time += delta
    var hold := RunState.world_stats.intro_hold
    if hold > 0.0 and _whole_time >= hold and not regions().is_empty():
        advance(false)


func advance(pressed: bool = true) -> void:
    if leaving:
        return
    var panels := regions()
    if step + 1 >= panels.size():
        leave()
        return
    step += 1
    if pressed:
        Sfx.play(&"type")
    if _move != null:
        _move.kill()
    _move = create_tween()
    _move.tween_property(self, "view", panels[step], move_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func leave() -> void:
    if leaving:
        return
    leaving = true
    Sfx.music(false)
    Sfx.play(&"type")
    if _fade != null:
        _fade.kill()
    _fade = create_tween()
    _fade.tween_property(self, "light", 0.0, fade_time * light).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _fade.tween_callback(_finish)


static func hints() -> String:
    return KeyHints.line([KeyHints.confirm("NEXT"), KeyHints.back("SKIP")])


## True when the event was meant for the intro.
func handle_input(event: InputEvent) -> bool:
    if event.is_action_pressed(&"pause"):
        leave()
        return true
    if event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept"):
        advance()
        return true
    return false


func _finish() -> void:
    close()
    finished.emit()


func _stop() -> void:
    for tween: Tween in [_move, _fade]:
        if tween != null:
            tween.kill()
    _move = null
    _fade = null


## An import without mipmaps (the default) gets them here.
static func _with_mipmaps(texture: Texture2D) -> Texture2D:
    var image := texture.get_image() if texture != null else null
    # No picture data without a display.
    if image == null or image.is_empty() or image.has_mipmaps():
        return texture
    if image.is_compressed() and image.decompress() != OK:
        return texture
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Palette.VOID)
    if _texture == null:
        return
    var part := view.intersection(whole())
    if part.has_area():
        draw_texture_rect_region(_texture, placed(part), part, Color(1, 1, 1, light))
    KeyHints.draw(self, hints(), light)
