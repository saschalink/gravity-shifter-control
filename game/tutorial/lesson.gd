class_name Lesson
extends Node2D
## One lesson of the tutorial: a small level played with the real game, with
## exercises that control talks the player through.

signal done

enum Phase { CARD, RUNNING, LEAVING, OVER }

const SCREEN := Vector2(640, 400)
## Panel: width in px, letters per line, px from line to line.
const PANEL_WIDTH := 316.0
const PANEL_LINE := 37
const LINE_STEP := 10.0
## Most lines an exercise may take in the panel.
const PANEL_LINES := 4
## Letters per second.
const TEXT_SPEED := 70.0
## Colour of a word in braces ("THE ORDER IS {LEFT}").
const STRESS := Palette.ACCENT
## Seconds.
const NOTE_TIME := 6.0
## Card: width in px, letters per line, seconds before its button counts.
const CARD_WIDTH := 520.0
const CARD_LINE := 60
const CARD_WAIT := 0.4
const CARD_PROMPT := "START"
## Seconds.
const LEAVE_DELAY := 1.4
## Tries an exercise gets before the lesson moves on without it.
const TRIES := 3
const LEAVE_WORD := "LEAVE"

var game: Game
var phase := Phase.CARD
## Counted from 0; -1 before the first, step_count() after the last.
var step := -1
## Failed tries of the exercise in hand.
var tries := 0

var _text := ""
var _text_age := 0.0
## Stressed words in letters of _text: x the first, y the one after the last.
var _stressed: Array[Vector2i] = []
var _note := ""
var _note_color := Palette.LIGHT
var _note_time := 0.0
var _card_age := 0.0
var _step_time := 0.0
var _leave_in := 0.0
var _time := 0.0
## Draws in the level, under its elements.
var _world: Node2D


# --- what a lesson is: the subclasses say ---------------------------------

func title() -> String:
    return ""


func intro() -> Array[String]:
    return []


## Lines of the card at the end (MenuScreen.line).
func outro() -> Array[Dictionary]:
    return []


func level() -> LevelData:
    return null


## {id: level} of the catalogue; may depend on the step.
func upgrades() -> Dictionary:
    return {}


## {"astronaut" | "gs" | "world": {property: value}}; may depend on the step.
func values() -> Dictionary:
    return {}


func step_count() -> int:
    return 0


## False: no astronaut and no exit to walk to.
func has_astronaut() -> bool:
    return true


## What control says after the last exercise.
func closing() -> String:
    return ""


func exit_cell() -> Vector2i:
    return Vector2i(-1, -1)


## Called once the level is built, before the card comes up.
func _setup() -> void:
    pass


## Sets the scene of the exercise `step` and says what to do.
func _enter_step() -> void:
    pass


## Called every physics frame of an exercise; true when it is done.
func _poll(_delta: float) -> bool:
    return false


## Draws on `canvas` in level coordinates, under the elements of the level.
func _draw_world(_canvas: Node2D) -> void:
    pass


## Draws on the screen, above the HUD.
func _draw_marks() -> void:
    pass


# --- for the subclasses ----------------------------------------------------

## A level from rows of text (LevelData).
static func make_level(terrain: Array, objects: Array = [], heading: Vector2i = Vector2i.ZERO) -> LevelData:
    var data := LevelData.new()
    data.title = "TUTORIAL"
    data.terrain = PackedStringArray(terrain)
    var rows := objects.duplicate()
    if rows.is_empty():
        for row: String in terrain:
            rows.append(".".repeat(row.length()))
    data.objects = PackedStringArray(rows)
    data.start_heading = heading
    return data


## A word in braces is stressed, "\n" starts a new line.
func say(text: String) -> void:
    _text = plain(text)
    _stressed = stressed_of(text)
    _text_age = 0.0
    Sfx.play(&"transmit")


func note(text: String, color: Color = Palette.LIGHT) -> void:
    _note = text
    _note_color = color
    _note_time = NOTE_TIME


## Says why a try failed and refills the hearts. True once TRIES are used up.
func failed(why: String) -> bool:
    tries += 1
    note(why, Palette.RED)
    Sfx.play(&"deny")
    game.astronaut.heal(game.astronaut.health.max_hp)
    return tries >= TRIES


## Seconds.
func step_time() -> float:
    return _step_time


## The cell `steps` cells along the astronaut's way; stops at a fork or an end.
func cell_ahead(steps: int) -> Vector2i:
    var astronaut := game.astronaut
    var data := game.level_data
    var here := astronaut.target_cell
    var dir := astronaut.heading
    for i in steps:
        var exits := data.nav_exits(here, -dir)
        if exits.size() != 1:
            break
        dir = exits[0]
        here += dir
    return here


# --- how a lesson runs -----------------------------------------------------

## Called by Game once its level is built.
func begin(new_game: Game) -> void:
    game = new_game
    game.astronaut.immortal = true
    game.astronaut.absent = not has_astronaut()
    game.hold_level(true)
    _world = Node2D.new()
    var unshaded := CanvasItemMaterial.new()
    unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    _world.material = unshaded
    game.level.add_child(_world)
    game.level.move_child(_world, 0)
    _world.draw.connect(func() -> void: _draw_world(_world))
    Events.exit_reached.connect(_on_exit_reached)
    _setup()


func card_ready() -> bool:
    return phase == Phase.CARD and _card_age >= CARD_WAIT


func _unhandled_input(event: InputEvent) -> void:
    if not card_ready():
        return
    if event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept"):
        get_viewport().set_input_as_handled()
        start()


func start() -> void:
    if phase != Phase.CARD:
        return
    Sfx.play(&"menu_okay")
    phase = Phase.RUNNING
    game.hold_level(false)
    # The button that sent the card away must not fire a pulse.
    game.shifter.lock_input()
    if has_astronaut():
        game.astronaut.start(game.level_data)
    _next()


func _physics_process(delta: float) -> void:
    if game == null:
        return
    match phase:
        Phase.CARD:
            _card_age += delta
        Phase.RUNNING:
            # The air never runs out in a lesson.
            game.astronaut.oxygen = RunState.astronaut_stats.max_oxygen
            if step < step_count():
                _step_time += delta
                if _poll(delta):
                    complete()
        Phase.LEAVING:
            _leave_in -= delta
            if _leave_in <= 0.0:
                phase = Phase.OVER
                done.emit()


func _process(delta: float) -> void:
    _time += delta
    _text_age += delta
    _note_time = maxf(_note_time - delta, 0.0)
    queue_redraw()
    if _world != null:
        _world.queue_redraw()


func complete() -> void:
    Sfx.play(&"buy")
    if has_astronaut():
        Fx.burst(game.astronaut.get_parent(), game.astronaut.global_position, &"sparkle", Palette.GREEN)
    _next()


## As complete, without the fanfare.
func skip() -> void:
    _next()


func _next() -> void:
    step += 1
    tries = 0
    _step_time = 0.0
    game.astronaut.heal(game.astronaut.health.max_hp)
    RunState.begin_lesson(upgrades(), values())
    if step < step_count():
        _enter_step()
        return
    say(closing())
    if has_astronaut() and exit_cell().x >= 0:
        game.level.open_exit(exit_cell())
    else:
        _leave()


func _on_exit_reached() -> void:
    if phase == Phase.RUNNING:
        _leave()


func _leave() -> void:
    phase = Phase.LEAVING
    _leave_in = LEAVE_DELAY


# --- what it shows ---------------------------------------------------------

static func panel_lines(text: String) -> PackedStringArray:
    return lines_of(plain(text), PANEL_LINE)


## The text without the braces around its stressed words.
static func plain(text: String) -> String:
    return text.replace("{", "").replace("}", "")


## The words in braces as spans of the plain text, as in _stressed.
static func stressed_of(text: String) -> Array[Vector2i]:
    var spans: Array[Vector2i] = []
    var open := -1
    var at := 0
    for letter in text:
        if letter == "{":
            open = at
        elif letter == "}":
            if open >= 0:
                spans.append(Vector2i(open, at))
            open = -1
        else:
            at += 1
    return spans


static func lines_of(text: String, letters: int) -> PackedStringArray:
    var lines := PackedStringArray()
    if text == "":
        return lines
    for part in Hud.wrapped(text, letters):
        lines.append(text.substr(part.x, part.y))
    return lines


static func hints() -> String:
    return KeyHints.line([KeyHints.back(LEAVE_WORD)])


func _draw() -> void:
    if game == null:
        return
    if phase == Phase.CARD:
        _draw_card()
    else:
        _draw_marks()
        _draw_panel()
    KeyHints.draw(self, hints())


func _draw_panel() -> void:
    var lines := panel_lines(_text)
    var notes := panel_lines(_note) if _note_time > 0.0 else PackedStringArray()
    var height := 8.0 + PixelFont.HEIGHT + 7.0 + lines.size() * LINE_STEP
    if not notes.is_empty():
        height += 4.0 + notes.size() * LINE_STEP
    var rect := Rect2(SCREEN.x - 6.0 - PANEL_WIDTH, 6.0, PANEL_WIDTH, height + 4.0)
    draw_rect(rect, Color(Palette.VOID, 0.88))
    PixelArt.frame(self, rect, Palette.LIGHT)
    var left := rect.position.x + 8.0
    var right := rect.end.x - 8.0
    var y := rect.position.y + 6.0
    PixelFont.draw(self, Vector2(left, y), title(), Palette.ACCENT)
    _draw_pips(right, y)
    y += PixelFont.HEIGHT + 4.0
    draw_rect(Rect2(left, y, right - left, 1.0), Palette.DIM)
    y += 5.0
    var arrived := int(_text_age * TEXT_SPEED)
    for part in Hud.wrapped(_text, PANEL_LINE):
        _draw_said(Vector2(left, y), part.x, clampi(arrived, 0, part.y))
        arrived -= part.y + 1
        y += LINE_STEP
    if notes.is_empty():
        return
    y += 4.0
    var color := _note_color
    if _note_time < 0.5:
        color.a = _note_time / 0.5
    for line in notes:
        PixelFont.draw(self, Vector2(left, y), line, color)
        y += LINE_STEP


## `count` letters of _text from letter `from` on, the stressed ones in STRESS.
func _draw_said(pos: Vector2, from: int, count: int) -> void:
    var end := from + count
    var at := from
    while at < end:
        var stressed := false
        var stop := end
        for span in _stressed:
            if at >= span.x and at < span.y:
                stressed = true
                stop = mini(end, span.y)
                break
            if span.x > at:
                stop = mini(stop, span.x)
        PixelFont.draw(self, pos + Vector2((at - from) * PixelFont.SIZE, 0.0), _text.substr(at, stop - at), STRESS if stressed else Palette.WHITE)
        at = stop


## A pip for every exercise: filled once done, blinking while in hand.
func _draw_pips(right: float, y: float) -> void:
    var count := step_count()
    for i in count:
        var pip := Rect2(right - (count - i) * 9.0 + 2.0, y, 7.0, 7.0)
        if i < step:
            draw_rect(pip, Palette.GREEN)
        elif i == step and fmod(_time, 0.8) < 0.5:
            draw_rect(pip, Palette.ACCENT)
        else:
            PixelArt.frame(self, pip, Palette.DIM)


func _draw_card() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(Palette.VOID, 0.7))
    var paragraphs: Array[PackedStringArray] = []
    var height := 16.0 + 16.0 + 14.0
    for paragraph in intro():
        var lines := lines_of(paragraph, CARD_LINE)
        paragraphs.append(lines)
        height += lines.size() * 11.0 + 7.0
    height += 5.0
    var card := Rect2(roundf((SCREEN.x - CARD_WIDTH) / 2.0), roundf((KeyHints.TOP - 28.0 - height) / 2.0), CARD_WIDTH, height)
    draw_rect(card, Palette.VOID)
    PixelArt.frame(self, card, Palette.LIGHT)
    PixelFont.draw_centered(self, SCREEN.x / 2.0, card.position.y + 16.0, title(), Palette.ACCENT, 2)
    var y := card.position.y + 16.0 + 16.0 + 14.0
    for lines in paragraphs:
        for line in lines:
            PixelFont.draw(self, Vector2(card.position.x + 20.0, y), line, Palette.LIGHT)
            y += 11.0
        y += 7.0
    if card_ready():
        _draw_card_prompt(card)


func _draw_card_prompt(card: Rect2) -> void:
    var prompts := ButtonPrompts.prompts(&"gs_activate", ButtonPrompts.joypad)
    if prompts.is_empty():
        return
    var prompt: Dictionary = prompts[0]
    var button_width := ButtonPrompts.width(prompt)
    var size := Vector2(button_width + PixelFont.width(CARD_PROMPT) + 12.0, ButtonPrompts.SIZE + 6.0)
    var rect := Rect2(Vector2(roundf(card.get_center().x - size.x / 2.0), card.end.y + 4.0), size)
    draw_rect(rect, Palette.VOID)
    PixelArt.frame(self, rect, Palette.ACCENT)
    ButtonPrompts.draw(self, rect.position + Vector2(3, 3), prompt, Palette.ACCENT, Palette.WHITE)
    PixelFont.draw(self, rect.position + Vector2(button_width + 7.0, 6.0), CARD_PROMPT, Palette.ACCENT)
