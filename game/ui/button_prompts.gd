class_name ButtonPrompts
## The buttons and keys of the game as pictures, for the device used last.

static var joypad := false

## Side of a face button and of a square key, px.
const SIZE := 13
const RING := [
    "....11111....",
    "..11.....11..",
    ".1.........1.",
    ".1.........1.",
    "1...........1",
    "1...........1",
    "1...........1",
    "1...........1",
    "1...........1",
    ".1.........1.",
    ".1.........1.",
    "..11.....11..",
    "....11111....",
]
const DISC := [
    "....11111....",
    "..111111111..",
    ".11111111111.",
    ".11111111111.",
    "1111111111111",
    "1111111111111",
    "1111111111111",
    "1111111111111",
    "1111111111111",
    ".11111111111.",
    ".11111111111.",
    "..111111111..",
    "....11111....",
]
const HALO := [
    ".....11111.....",
    "...11.....11...",
    "..1.........1..",
    ".1...........1.",
    ".1...........1.",
    "1.............1",
    "1.............1",
    "1.............1",
    "1.............1",
    "1.............1",
    ".1...........1.",
    ".1...........1.",
    "..1.........1..",
    "...11.....11...",
    ".....11111.....",
]
const DPAD := [
    "....11111....",
    "....1...1....",
    "....1...1....",
    "....1...1....",
    "11111...11111",
    "1...........1",
    "1...........1",
    "1...........1",
    "11111...11111",
    "....1...1....",
    "....1...1....",
    "....1...1....",
    "....11111....",
]
## Up, right, down, left.
const ARROWS := [
    ["..1..", ".111.", "1.1.1", "..1..", "..1.."],
    ["..1..", "...1.", "11111", "...1.", "..1.."],
    ["..1..", "..1..", "1.1.1", ".111.", "..1.."],
    ["..1..", ".1...", "11111", ".1...", "..1.."],
]
## Keys drawn as an arrow instead of their name: index into ARROWS.
const ARROW_KEYS := {"UP": 0, "RIGHT": 1, "DOWN": 2, "LEFT": 3}
const KEY_NAMES := {KEY_ESCAPE: "ESC"}
const BUTTON_NAMES := {
    JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
    JOY_BUTTON_BACK: "SELECT", JOY_BUTTON_START: "START",
    JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
    JOY_BUTTON_DPAD_UP: "D-PAD", JOY_BUTTON_DPAD_DOWN: "D-PAD",
    JOY_BUTTON_DPAD_LEFT: "D-PAD", JOY_BUTTON_DPAD_RIGHT: "D-PAD",
}
const AXIS_NAMES := {JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2"}


static func note(event: InputEvent) -> void:
    var motion := event as InputEventJoypadMotion
    if event is InputEventJoypadButton or (motion != null and absf(motion.axis_value) > 0.5):
        joypad = true
    elif event is InputEventKey:
        joypad = false


## A prompt: {"kind": "key" | "face" | "pill" | "dpad", "text": String}.
static func prompts(action: StringName, of_joypad: bool) -> Array[Dictionary]:
    var found: Array[Dictionary] = []
    for event in InputMap.action_get_events(action):
        var prompt := _prompt(event)
        if not prompt.is_empty() and (prompt["kind"] != "key") == of_joypad and not found.has(prompt):
            found.append(prompt)
    return found


static func name_of(action: StringName) -> String:
    var found := prompts(action, joypad)
    return found[0]["text"] if not found.is_empty() else "?"


static func _prompt(event: InputEvent) -> Dictionary:
    var key := event as InputEventKey
    if key != null:
        var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
        var text: String = KEY_NAMES.get(code, OS.get_keycode_string(code).to_upper())
        if key.location == KEY_LOCATION_LEFT:
            text = "L " + text
        elif key.location == KEY_LOCATION_RIGHT:
            text = "R " + text
        return {"kind": "key", "text": text}
    var button := event as InputEventJoypadButton
    if button != null and BUTTON_NAMES.has(button.button_index):
        var text: String = BUTTON_NAMES[button.button_index]
        var kind := "pill"
        if button.button_index <= JOY_BUTTON_Y:
            kind = "face"
        elif text == "D-PAD":
            kind = "dpad"
        return {"kind": kind, "text": text}
    var motion := event as InputEventJoypadMotion
    if motion != null and AXIS_NAMES.has(motion.axis):
        return {"kind": "pill", "text": AXIS_NAMES[motion.axis]}
    return {}


static func width(prompt: Dictionary) -> float:
    if prompt["kind"] == "face" or prompt["kind"] == "dpad":
        return SIZE
    if prompt["kind"] == "key" and ARROW_KEYS.has(prompt["text"]):
        return SIZE
    return maxf(SIZE, PixelFont.width(prompt["text"]) + 6.0)


static func draw(item: CanvasItem, pos: Vector2, prompt: Dictionary, line: Color, text: Color, fill: Color = Color(Palette.VOID, 0.88)) -> float:
    var w := width(prompt)
    var cap := Rect2(pos, Vector2(w, SIZE))
    match prompt["kind"]:
        "face":
            PixelArt.stamp(item, pos, DISC, fill)
            PixelArt.stamp(item, pos, RING, line)
            PixelFont.draw_centered(item, pos.x + SIZE / 2.0, pos.y + 3.0, prompt["text"], text)
        "dpad":
            PixelArt.stamp(item, pos, DPAD, line)
        "key":
            item.draw_rect(cap, fill)
            PixelArt.frame(item, cap, line)
            if ARROW_KEYS.has(prompt["text"]):
                PixelArt.stamp(item, pos + Vector2(4, 4), ARROWS[ARROW_KEYS[prompt["text"]]], text)
            else:
                PixelFont.draw_centered(item, pos.x + w / 2.0, pos.y + 3.0, prompt["text"], text)
        _:
            # A pill: a frame without its corner pixels.
            item.draw_rect(cap.grow(-1.0), fill)
            item.draw_rect(Rect2(pos.x + 1.0, pos.y, w - 2.0, 1.0), line)
            item.draw_rect(Rect2(pos.x + 1.0, cap.end.y - 1.0, w - 2.0, 1.0), line)
            item.draw_rect(Rect2(pos.x, pos.y + 1.0, 1.0, SIZE - 2.0), line)
            item.draw_rect(Rect2(cap.end.x - 1.0, pos.y + 1.0, 1.0, SIZE - 2.0), line)
            PixelFont.draw_centered(item, pos.x + w / 2.0, pos.y + 3.0, prompt["text"], text)
    return w


## A line around a prompt, counter-clockwise from the top up to progress (0..1).
static func draw_ring(item: CanvasItem, pos: Vector2, prompt: Dictionary, progress: float, color: Color) -> void:
    var w := width(prompt)
    var pixels: Array[Vector2] = []
    if prompt["kind"] == "face":
        for y in HALO.size():
            var row: String = HALO[y]
            for x in row.length():
                if row[x] != ".":
                    pixels.append(pos + Vector2(x - 1, y - 1))
    else:
        var outer := Rect2(pos, Vector2(w, SIZE)).grow(2.0)
        for x in int(outer.size.x):
            pixels.append(outer.position + Vector2(x, 0))
            pixels.append(outer.position + Vector2(x, outer.size.y - 1))
        for y in range(1, int(outer.size.y) - 1):
            pixels.append(outer.position + Vector2(0, y))
            pixels.append(outer.position + Vector2(outer.size.x - 1, y))
    var center := pos + Vector2(w, SIZE) / 2.0
    pixels.sort_custom(func(a: Vector2, b: Vector2) -> bool: return _turn(a - center) < _turn(b - center))
    var count := ceili(pixels.size() * clampf(progress, 0.0, 1.0))
    for i in count:
        item.draw_rect(Rect2(pixels[i], Vector2.ONE), color)


## Counter-clockwise on screen from the top: 0..TAU.
static func _turn(offset: Vector2) -> float:
    return fposmod(-PI / 2.0 - offset.angle(), TAU)
