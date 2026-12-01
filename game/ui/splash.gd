class_name Splash
extends Node2D
## The name of the game, first on screen in place of the engine's logo.

signal finished

const SCREEN := Vector2(640, 400)
const TEXT := "GRAVITY SHIFTER CONTROL"
## Size of a pixel of the letters.
const PIXEL := 3
## Seconds.
const FADE_TIME := 0.6
const HOLD_TIME := 1.4
## Godot Engine logo by Andrea Calabró, CC BY 4.0.
const LOGO := preload("res://assets/art/godot_logo.svg")
const MADE_WITH := "MADE WITH"
## px between the words and the logo, and under the logo.
const CREDIT_GAP := 6.0
const CREDIT_BOTTOM := 14.0
## px under the name.
const HINT_GAP := 24.0

## Off: Main starts with the intro or the title.
static var enabled := true
## True in a browser: the name stays until a click or the confirm button. A
## page is silent, and a framed one gets no keys, before the first click.
static var waits_for_press := OS.has_feature("web")

## 0 = dark, 1 = all there.
var light := 0.0:
    set(value):
        light = value
        queue_redraw()
var leaving := false

var _tween: Tween


func open() -> void:
    _stop()
    leaving = false
    light = 0.0
    visible = true
    _tween = create_tween()
    _tween.tween_property(self, "light", 1.0, FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    if waits_for_press:
        return
    _tween.tween_interval(HOLD_TIME)
    _tween.tween_callback(func() -> void: leaving = true)
    _tween.tween_property(self, "light", 0.0, FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _tween.tween_callback(_finish)


## At once, without emitting finished.
func close() -> void:
    _stop()
    visible = false


func leave() -> void:
    if leaving:
        return
    _stop()
    leaving = true
    _tween = create_tween()
    _tween.tween_property(self, "light", 0.0, FADE_TIME * light).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _tween.tween_callback(_finish)


## True when the event was meant for the splash. Where it waits for a press,
## a click counts and Esc does not: Esc is no press that lets a page sound.
func handle_input(event: InputEvent) -> bool:
    var sends_off := event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept")
    if waits_for_press:
        var click := event as InputEventMouseButton
        sends_off = sends_off or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT)
    else:
        sends_off = sends_off or event.is_action_pressed(&"pause")
    if sends_off:
        leave()
    return sends_off


static func hint() -> String:
    return KeyHints.line([KeyHints.confirm("START")])


func _finish() -> void:
    close()
    finished.emit()


func _stop() -> void:
    if _tween != null:
        _tween.kill()
    _tween = null


static func credit_rect() -> Rect2:
    var size := Vector2(PixelFont.width(MADE_WITH) + CREDIT_GAP + LOGO.get_width(), LOGO.get_height())
    return Rect2(roundf((SCREEN.x - size.x) / 2.0), SCREEN.y - CREDIT_BOTTOM - size.y, size.x, size.y)


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Palette.VOID)
    var y := roundf((SCREEN.y - PixelFont.HEIGHT * PIXEL) / 2.0)
    PixelFont.draw_centered(self, SCREEN.x / 2.0, y, TEXT, Color(Palette.WHITE, light), PIXEL)
    if waits_for_press:
        var text := hint()
        KeyHints.draw_at(self, Vector2(roundf((SCREEN.x - PixelFont.width(text)) / 2.0), y + PixelFont.HEIGHT * PIXEL + HINT_GAP), text, light)
    var credit := credit_rect()
    PixelFont.draw(self, Vector2(credit.position.x, credit.position.y + roundf((credit.size.y - PixelFont.HEIGHT) / 2.0)), MADE_WITH, Color(Palette.MID, light))
    draw_texture(LOGO, Vector2(credit.end.x - LOGO.get_width(), credit.position.y), Color(1, 1, 1, light))
