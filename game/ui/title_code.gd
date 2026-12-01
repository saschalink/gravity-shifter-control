class_name TitleCode
extends RefCounted
## A sequence of presses on the title screen that opens the tuning panel.

enum Feed {
    ## The menu goes on as usual.
    NONE,
    ## Part of the code, and the menu must not see it.
    TAKEN,
    DONE,
}
enum Step { UP, DOWN, LEFT, RIGHT, B, A, START }

const SEQUENCE: Array[Step] = [Step.UP, Step.UP, Step.DOWN, Step.DOWN, Step.LEFT, Step.RIGHT, Step.LEFT, Step.RIGHT, Step.B, Step.A, Step.START]
## From here on the presses would confirm the menu.
const TAKEN_FROM := 9
const BUTTONS := {
    Step.UP: JOY_BUTTON_DPAD_UP, Step.DOWN: JOY_BUTTON_DPAD_DOWN, Step.LEFT: JOY_BUTTON_DPAD_LEFT, Step.RIGHT: JOY_BUTTON_DPAD_RIGHT,
    Step.B: JOY_BUTTON_B, Step.A: JOY_BUTTON_A, Step.START: JOY_BUTTON_START,
}
const KEYS := {
    Step.UP: [KEY_UP], Step.DOWN: [KEY_DOWN], Step.LEFT: [KEY_LEFT], Step.RIGHT: [KEY_RIGHT],
    Step.B: [KEY_B], Step.A: [KEY_A], Step.START: [KEY_ENTER, KEY_KP_ENTER],
}

var _at := 0


func feed(event: InputEvent) -> Feed:
    if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
        return Feed.NONE
    if not _matches(event, SEQUENCE[_at]):
        # Up up up down ... is still the code, the two last ups count.
        if _at != 2 or not _matches(event, Step.UP):
            _at = 1 if _matches(event, Step.UP) else 0
        return Feed.NONE
    _at += 1
    if _at == SEQUENCE.size():
        _at = 0
        return Feed.DONE
    return Feed.TAKEN if _at > TAKEN_FROM else Feed.NONE


## The input map has no say here: the keys themselves count.
func _matches(event: InputEvent, step: Step) -> bool:
    var button := event as InputEventJoypadButton
    if button != null:
        return button.button_index == BUTTONS[step]
    var key := event as InputEventKey
    if key == null:
        return false
    var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
    return (KEYS[step] as Array).has(code)
