class_name MenuScreen
extends Node2D
## Full-screen text card for title, level result and run end.

enum Style { TITLE, CARD }

const SCREEN := Vector2(640, 400)
const CARD_WIDTH := 440.0
const REVEAL_INTERVAL := 0.16
const MAP_GAP := 6.0
## Room under the last line of a card.
const CARD_FOOT := 8.0
## Least room between the button hint and the build label on the title.
const FOOT_GAP := 16.0
const DOME_RADIUS := 180.0
const TITLE_Y := 102.0
const TITLE_SCALE := 2
const TITLE_STEP := 22.0
const LINES_Y := 150.0
const CHOICES_Y := 204.0
const CHOICE_STEP := 18.0
const CHOICE_SCALE := 1.5
const CURSOR_GAP := 18.0
## The arrows beside a value: their width, the room between them and the
## value, and between the choice and the first of them.
const ARROW_WIDTH := 6
const ARROW_GAP := 6.0
const VALUE_GAP := 12.0

var style := Style.CARD
var title := ""
var title_color := Palette.WHITE
var lines: Array[Dictionary] = []
var prompt := ""
## Entries to pick from with up / down; empty = only confirm.
var choices: Array[String] = []
var cursor := 0
## {choice: value()} where left / right pick among several.
var values := {}
## Planets of the journey map above a card; -1 = no map.
var journey_from := -1
var journey_to := -1

var _revealed := 0.0
var _time := 0.0


## scale: the size of the letters, gap: extra room above the line.
static func line(left: String, right: String = "", color: Color = Palette.LIGHT, scale: int = 1, gap: int = 0) -> Dictionary:
    return {"left": left, "right": right, "color": color, "scale": scale, "gap": gap}


static func blinking_line(text: String, color: Color = Palette.ACCENT, gap: int = 0) -> Dictionary:
    var entry := line(text, "", color, 1, gap)
    entry["blink"] = true
    return entry


## For `values`: the text, and whether there is another one before and after it.
static func value(text: String, has_before: bool, has_after: bool) -> Dictionary:
    return {"text": text, "before": has_before, "after": has_after}


static func hearts_line(left: String, hp: float, max_hp: int, right: String = "", color: Color = Palette.LIGHT) -> Dictionary:
    var entry := line(left, right, color)
    entry["hearts"] = hp
    entry["max_hearts"] = max_hp
    return entry


func open(new_style: Style, new_title: String, new_lines: Array[Dictionary], new_prompt: String, new_title_color: Color = Palette.WHITE) -> void:
    style = new_style
    title = new_title
    title_color = new_title_color
    lines = new_lines
    prompt = new_prompt
    choices = []
    values = {}
    cursor = 0
    journey_from = -1
    journey_to = -1
    _revealed = float(lines.size()) if style == Style.TITLE else 0.0
    _time = 0.0
    visible = true
    queue_redraw()


func close() -> void:
    visible = false


func show_journey(from: int, to: int) -> void:
    journey_from = from
    journey_to = to


func move(step: int) -> void:
    if choices.is_empty():
        return
    cursor = posmod(cursor + step, choices.size())
    Sfx.play(&"menu_move")


func is_complete() -> bool:
    return _revealed >= lines.size()


## The first press only finishes the reveal. True when the screen may be left.
func confirm() -> bool:
    if not is_complete():
        _revealed = lines.size()
        return false
    return true


func _process(delta: float) -> void:
    if not visible:
        return
    _time += delta
    _revealed = minf(_revealed + delta / REVEAL_INTERVAL, lines.size())
    queue_redraw()


func _draw() -> void:
    if style == Style.TITLE:
        _draw_title_screen()
    else:
        _draw_card()


func _draw_title_screen() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Palette.VOID)
    var rng := RandomNumberGenerator.new()
    rng.seed = 11
    for i in 90:
        var star := Vector2(rng.randi_range(0, int(SCREEN.x)), rng.randi_range(0, int(SCREEN.y)))
        var phase := rng.randf() * TAU
        var bright := sin(_time * (0.6 + rng.randf()) + phase) > 0.2
        draw_rect(Rect2(star, Vector2.ONE), Palette.LIGHT if bright and i % 3 == 0 else Palette.ROCK_LIGHT)
    # The dome with a shifter circling it.
    var center := SCREEN / 2.0
    var angle := _time * 0.6
    draw_arc(center, DOME_RADIUS, 0.0, TAU, 96, Palette.DIM, 1.0)
    draw_arc(center, DOME_RADIUS, angle - 0.3, angle + 0.3, 16, Palette.LIGHT, 2.0)
    draw_set_transform(center + Vector2.from_angle(angle) * (DOME_RADIUS + 3.0), angle, Vector2(2, 2))
    Art.draw_frame(self, &"shifter", 0)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    var title_y := TITLE_Y
    for part in title.split("\n"):
        PixelFont.draw_centered(self, center.x, title_y, part, title_color, TITLE_SCALE)
        title_y += TITLE_STEP
    var y := LINES_Y
    for entry in lines:
        y += entry["gap"]
        var text: String = entry["left"] if entry["right"] == "" else "%s  %s" % [entry["left"], entry["right"]]
        PixelFont.draw_centered(self, center.x, y, text, entry["color"], entry["scale"])
        y += PixelFont.HEIGHT * int(entry["scale"]) + 6.0
    y = CHOICES_Y
    for i in choices.size():
        _draw_choice(center.x, y, choices[i], i == cursor)
        y += CHOICE_STEP
    # The button hint in the middle, version and build on the right.
    var build := BuildInfo.label()
    var build_left := SCREEN.x - 10.0 - PixelFont.width(build)
    var hint_x := minf(roundf(center.x - PixelFont.width(prompt) / 2.0), build_left - FOOT_GAP - PixelFont.width(prompt))
    KeyHints.draw_at(self, Vector2(hint_x, KeyHints.Y), prompt)
    PixelFont.draw_right(self, SCREEN.x - 10.0, KeyHints.Y, build, KeyHints.KEY_COLOR, 1.0, true)


## With a value, the value and its arrows are lit instead of the choice.
func _draw_choice(center_x: float, y: float, choice: String, selected: bool) -> void:
    var lit := Palette.ACCENT if selected else Palette.MID
    var value: Dictionary = values.get(choice, {})
    var picked: String = value.get("text", "")
    var choice_width := PixelFont.width(choice, CHOICE_SCALE)
    var value_width := PixelFont.width(picked, CHOICE_SCALE)
    var width := choice_width
    if picked != "":
        width += VALUE_GAP + 2.0 * (ARROW_WIDTH + ARROW_GAP) + value_width
    var x := roundf(center_x - width / 2.0)
    if selected:
        PixelFont.draw(self, Vector2(x - CURSOR_GAP, y), ">", Palette.ACCENT, CHOICE_SCALE)
    PixelFont.draw(self, Vector2(x, y), choice, lit if picked == "" else Palette.MID, CHOICE_SCALE)
    if picked == "":
        return
    var apart := 2.0 if selected and fmod(_time, 0.9) >= 0.6 else 0.0
    x += choice_width + VALUE_GAP
    if value["before"]:
        _draw_arrow(x - apart, y, -1, lit)
    x += ARROW_WIDTH + ARROW_GAP
    PixelFont.draw(self, Vector2(x, y), picked, lit, CHOICE_SCALE)
    x += value_width + ARROW_GAP
    if value["after"]:
        _draw_arrow(x + apart, y, 1, lit)


## A filled triangle from x to the right, pointing left (-1) or right (1).
func _draw_arrow(x: float, y: float, direction: int, color: Color) -> void:
    for i in ARROW_WIDTH:
        var column := x + (i if direction < 0 else ARROW_WIDTH - 1 - i)
        draw_rect(Rect2(column, y + ARROW_WIDTH - 1 - i, 1.0, 2.0 * i + 1.0), color)


func _draw_card() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(Palette.VOID, 0.8))
    KeyHints.clear(self)
    var height := 16.0 + 15.0 + 12.0 + CARD_FOOT
    for entry in lines:
        height += entry["gap"] + PixelFont.HEIGHT * int(entry["scale"]) + 6.0
    # Map and card together stand in the middle above the button hint.
    var map_height := JourneyMap.PANEL_SIZE.y + MAP_GAP if journey_from >= 0 else 0.0
    var top := roundf((KeyHints.TOP - map_height - height) / 2.0)
    var card := Rect2(roundf((SCREEN.x - CARD_WIDTH) / 2.0), top + map_height, CARD_WIDTH, height)
    draw_rect(card, Palette.VOID)
    PixelArt.frame(self, card, title_color)
    if journey_from >= 0:
        JourneyMap.draw(self, top, journey_from, journey_to, _time, title_color)
    PixelFont.draw_centered(self, SCREEN.x / 2.0, card.position.y + 16.0, title, title_color, 2)

    var y := card.position.y + 16.0 + 15.0 + 12.0
    for i in lines.size():
        var entry := lines[i]
        y += entry["gap"]
        if i < int(_revealed) and (not entry.get("blink", false) or fmod(_time, 0.9) < 0.6):
            var scale: int = entry["scale"]
            if entry.has("hearts"):
                PixelFont.draw(self, Vector2(card.position.x + 20.0, y), entry["left"], entry["color"], scale)
                var x := card.position.x + 20.0 + PixelFont.width(entry["left"], scale) + 12.0
                Hearts.draw(self, Vector2(x, y + 3.0), float(entry["hearts"]), int(entry["max_hearts"]))
                PixelFont.draw_right(self, card.end.x - 20.0, y, entry["right"], entry["color"], scale)
            elif entry["right"] == "":
                PixelFont.draw_centered(self, SCREEN.x / 2.0, y, entry["left"], entry["color"], scale)
            else:
                PixelFont.draw(self, Vector2(card.position.x + 20.0, y), entry["left"], entry["color"], scale)
                PixelFont.draw_right(self, card.end.x - 20.0, y, entry["right"], entry["color"], scale)
        y += PixelFont.HEIGHT * int(entry["scale"]) + 6.0
    if is_complete():
        KeyHints.draw(self, prompt)
