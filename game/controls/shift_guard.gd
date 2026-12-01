class_name ShiftGuard
## Keeps a Shift key from sticking on a Mac: Safari and Godot report the
## release of one Shift key as a press while the other one is still held.

const ACTIONS: Array[StringName] = [&"gs_rotate_ccw", &"gs_rotate_cw"]

static var enabled := OS.has_feature("web") or OS.has_feature("macos")

## {KeyLocation: true}
var _down := {}


## A press of a Shift key that is down already is taken as its release.
func feed(event: InputEvent) -> void:
    if not enabled:
        return
    var key := event as InputEventKey
    if key == null or key.physical_keycode != KEY_SHIFT or key.location == KEY_LOCATION_UNSPECIFIED or key.is_echo():
        return
    if not key.pressed:
        _down.erase(key.location)
    elif not _down.has(key.location):
        _down[key.location] = true
    else:
        _down.erase(key.location)
        var release := key.duplicate() as InputEventKey
        release.pressed = false
        Input.parse_input_event(release)


## A page that lost the focus lets go of all keys without an event.
func sync() -> void:
    if _down.is_empty():
        return
    for action in ACTIONS:
        if Input.is_action_pressed(action):
            return
    _down.clear()
