class_name HighscoreScreen
extends Node2D
## The leaderboard, and the entry of a name after a run that reached Earth.

signal closed

enum Mode { ENTRY, BOARD }

const SCREEN := Vector2(640, 400)
## Picked with up / down, in this order.
const LETTERS := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-."
## Seconds a direction is held before it repeats, and between repeats.
const REPEAT_DELAY := 0.35
const REPEAT_RATE := 0.08
const ENTRY_CARD := Rect2(90, 72, 460, 222)
const CELL_WIDTH := 22.0
const ROWS_SHOWN := 10
const ROW_HEIGHT := 12.0
const TABLE_LEFT := 24.0
const TABLE_RIGHT := 616.0
const TABLE_TOP := 36.0
## The columns: "x" is where the text starts, with "right" where it ends.
const COLUMNS := [
    {"title": "", "x": 60.0, "right": true},
    {"title": "NAME", "x": 72.0},
    {"title": "SCORE", "x": 216.0, "right": true},
    {"title": "FROM", "x": 232.0},
    {"title": "RUNS", "x": 336.0, "right": true},
    {"title": "DEATHS", "x": 400.0, "right": true},
    {"title": "METRES", "x": 464.0, "right": true},
    {"title": "COMBOS", "x": 528.0, "right": true},
    {"title": "", "x": 544.0},
]
const CUSTOM_TAG := "CUSTOM"
const DETAILS_TOP := 186.0
const DETAILS_ROW := 10.0
const NOTE_LINES := 5
## The details under the table; RUN_X and CAREER_X are right edges.
const STATS_X := 40.0
const RUN_X := 264.0
const CAREER_X := 344.0
const FACTS_X := 376.0
const FACT_VALUES_X := 504.0

var mode := Mode.BOARD
var cursor := 0
var top := 0
## The run being entered, or just entered; null when opened from the title.
var entry: ScoreEntry
## One letter per box, " " = empty.
var letters: Array[String] = []
var cell := 0

var _time := 0.0
var _held := &""
var _held_time := 0.0


func _ready() -> void:
    Highscores.changed.connect(_on_board_changed)


func open_entry(new_entry: ScoreEntry) -> void:
    entry = new_entry
    mode = Mode.ENTRY
    letters = []
    for i in ScoreEntry.NAME_LENGTH:
        letters.append(SaveGame.last_name[i] if i < SaveGame.last_name.length() else " ")
    cell = mini(SaveGame.last_name.length(), ScoreEntry.NAME_LENGTH - 1)
    _open()


func open_board() -> void:
    entry = null
    mode = Mode.BOARD
    cursor = 0
    top = 0
    _open()
    Highscores.refresh()


func close() -> void:
    visible = false


func _open() -> void:
    _held = &""
    _time = 0.0
    visible = true
    queue_redraw()


func typed_name() -> String:
    return "".join(letters).strip_edges()


static func custom_note(shown: ScoreEntry) -> String:
    if not shown.is_tuned():
        return ""
    return "CUSTOM SETTINGS: " + ", ".join(shown.tuned)


func handle_input(event: InputEvent) -> bool:
    return _handle_entry(event) if mode == Mode.ENTRY else _handle_board(event)


func _handle_board(event: InputEvent) -> bool:
    if event.is_action_pressed(&"decide_up"):
        _hold(&"decide_up")
        _move_cursor(-1)
    elif event.is_action_pressed(&"decide_down"):
        _hold(&"decide_down")
        _move_cursor(1)
    elif event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"pause"):
        Sfx.play(&"menu_back")
        closed.emit()
    else:
        return false
    return true


## A key types its letter first, whatever action it is bound to (W A S D).
func _handle_entry(event: InputEvent) -> bool:
    var key := event as InputEventKey
    if key != null and key.pressed:
        if key.physical_keycode == KEY_BACKSPACE:
            _erase()
            return true
        if not key.is_echo():
            if key.physical_keycode == KEY_ENTER or key.physical_keycode == KEY_KP_ENTER:
                _finish_entry()
                return true
            var typed := String.chr(key.unicode).to_upper() if key.unicode > 32 else ""
            if typed != "" and LETTERS.contains(typed):
                letters[cell] = typed
                _move_cell(1)
                return true
    if event.is_action_pressed(&"decide_up"):
        _hold(&"decide_up")
        _change_letter(1)
    elif event.is_action_pressed(&"decide_down"):
        _hold(&"decide_down")
        _change_letter(-1)
    elif event.is_action_pressed(&"decide_left") or event.is_action_pressed(&"shield"):
        _move_cell(-1)
    elif event.is_action_pressed(&"decide_right"):
        _move_cell(1)
    elif event.is_action_pressed(&"gs_activate"):
        if letters[cell] == " " or cell == letters.size() - 1:
            _finish_entry()
        else:
            _move_cell(1)
    elif event.is_action_pressed(&"pause"):
        _finish_entry()
    else:
        return false
    return true


func _change_letter(step: int) -> void:
    var at := LETTERS.find(letters[cell])
    letters[cell] = LETTERS[posmod(at + step, LETTERS.length())]
    Sfx.play(&"menu_move")


func _move_cell(step: int) -> void:
    cell = clampi(cell + step, 0, letters.size() - 1)
    Sfx.play(&"menu_move")


func _erase() -> void:
    if letters[cell] == " ":
        cell = maxi(cell - 1, 0)
    letters[cell] = " "
    Sfx.play(&"menu_back")


func _finish_entry() -> void:
    var typed := typed_name()
    entry.player = typed if typed != "" else ScoreEntry.NO_NAME
    SaveGame.set_last_name(typed)
    Sfx.play(&"menu_okay")
    mode = Mode.BOARD
    Highscores.submit(entry)
    # The points end with the run.
    SaveGame.clear_points()


func _move_cursor(step: int) -> void:
    if Highscores.entries.is_empty():
        return
    cursor = posmod(cursor + step, Highscores.entries.size())
    _keep_in_view()
    Sfx.play(&"menu_move")


func _keep_in_view() -> void:
    top = clampi(top, maxi(cursor - ROWS_SHOWN + 1, 0), cursor)


## The run just entered stays selected, wherever it went.
func _on_board_changed() -> void:
    if mode != Mode.BOARD:
        return
    var place := Highscores.index_of(entry) if entry != null else -1
    cursor = place if place >= 0 else clampi(cursor, 0, maxi(Highscores.entries.size() - 1, 0))
    _keep_in_view()
    queue_redraw()


func _hold(action: StringName) -> void:
    _held = action
    _held_time = 0.0


func _repeat_held(delta: float) -> void:
    if _held == &"":
        return
    if not Input.is_action_pressed(_held):
        _held = &""
        return
    var before := _held_time
    _held_time += delta
    if _held_time < REPEAT_DELAY or int((_held_time - REPEAT_DELAY) / REPEAT_RATE) <= int((before - REPEAT_DELAY) / REPEAT_RATE):
        return
    var step := -1 if _held == &"decide_up" else 1
    if mode == Mode.ENTRY:
        _change_letter(-step)
    else:
        _move_cursor(step)


func _process(delta: float) -> void:
    if not visible:
        return
    _time += delta
    _repeat_held(delta)
    queue_redraw()


func _blink_on() -> bool:
    return fmod(_time, 0.9) < 0.6


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Palette.VOID)
    if mode == Mode.ENTRY:
        _draw_entry()
    else:
        _draw_board()


# --- entering a name ---

func _draw_entry() -> void:
    var card := ENTRY_CARD
    var center := SCREEN.x / 2.0
    var earth: Dictionary = Planets.info(Planets.last())
    PixelArt.frame(self, card, earth["color"])
    PixelFont.draw_centered(self, center, card.position.y + 16.0, "NEW HIGH SCORE", earth["color"], 2)
    PixelFont.draw_centered(self, center, card.position.y + 42.0, str(entry.score), Palette.WHITE, 3)
    PixelFont.draw_centered(self, center, card.position.y + 76.0, "RANK %d" % (Highscores.place_for(entry) + 1), Palette.LIGHT, 2)
    PixelFont.draw_centered(self, center, card.position.y + 104.0, "ENTER YOUR NAME", Palette.MID)

    var y := card.position.y + 128.0
    var x := roundf(center - CELL_WIDTH * letters.size() / 2.0)
    for i in letters.size():
        var selected := i == cell
        var color := Palette.ACCENT if selected else Palette.LIGHT
        var cell_left := x + i * CELL_WIDTH
        if letters[i] != " ":
            PixelFont.draw_centered(self, cell_left + CELL_WIDTH / 2.0, y, letters[i], color, 2)
        if not selected or _blink_on():
            draw_rect(Rect2(cell_left + 3.0, y + 17.0, CELL_WIDTH - 6.0, 2.0), color if selected else Palette.DIM)
        if selected:
            _draw_arrow(Vector2(cell_left + CELL_WIDTH / 2.0, y - 9.0), -1.0)
            _draw_arrow(Vector2(cell_left + CELL_WIDTH / 2.0, y + 26.0), 1.0)

    var note := custom_note(entry)
    y = card.position.y + 178.0
    if note != "":
        for row in _wrapped(note, card.size.x - 40.0, 2):
            PixelFont.draw_centered(self, center, y, row, Palette.ORANGE)
            y += 10.0
    KeyHints.draw_table(self, entry_hints())


static func entry_hints() -> Array[String]:
    return [
        KeyHints.line([["A-Z" + KeyHints.DEVICES + KeyHints.UP_DOWN, "LETTER"], [KeyHints.LEFT_RIGHT, "MOVE"], ["BACKSPACE", "DELETE"]]),
        KeyHints.line([KeyHints.confirm("NEXT BOX"), ["ENTER|START", "DONE"]]),
    ]


## direction: -1 points up, 1 down.
func _draw_arrow(tip: Vector2, direction: float) -> void:
    for row in 3:
        draw_rect(Rect2(tip.x - row, tip.y - direction * row, row * 2 + 1, 1), Palette.ACCENT)


# --- the board ---

func _draw_board() -> void:
    var center := SCREEN.x / 2.0
    PixelFont.draw_centered(self, center, 12.0, "LEADERBOARD", Palette.WHITE, 2)
    if Highscores.entries.is_empty():
        PixelFont.draw_centered(self, center, 170.0, "NOBODY HAS MADE IT HOME YET.", Palette.LIGHT, 2)
        if _blink_on():
            PixelFont.draw_centered(self, center, 200.0, hint_text(), Palette.ACCENT)
        KeyHints.draw(self, KeyHints.line([KeyHints.confirm("BACK")]))
        return
    _draw_table()
    var selected := Highscores.entries[clampi(cursor, 0, Highscores.entries.size() - 1)]
    _draw_details(selected)
    KeyHints.draw(self, KeyHints.line([KeyHints.up_down(), KeyHints.confirm("BACK")]))


static func hint_text() -> String:
    return "FINISH YOUR RUN ON %s TO ENTER A HIGH SCORE." % Planets.info(Planets.last())["name"]


func _draw_table() -> void:
    var y := TABLE_TOP
    for column: Dictionary in COLUMNS:
        _draw_cell(column, y, column["title"], Palette.MID)
    y += 10.0
    draw_rect(Rect2(TABLE_LEFT, y, TABLE_RIGHT - TABLE_LEFT, 1), Palette.DIM)
    y += 6.0
    var entries := Highscores.entries
    for i in range(top, mini(top + ROWS_SHOWN, entries.size())):
        var shown := entries[i]
        var selected := i == cursor
        if selected:
            draw_rect(Rect2(TABLE_LEFT, y - 2.0, TABLE_RIGHT - TABLE_LEFT, ROW_HEIGHT - 1.0), Palette.FLOOR)
            PixelFont.draw(self, Vector2(TABLE_LEFT + 4.0, y), ">", Palette.ACCENT)
        var fresh := entry != null and shown.id == entry.id
        var color := Palette.ACCENT if fresh else (Palette.WHITE if selected else Palette.LIGHT)
        var cells := row_cells(i, shown)
        for c in cells.size():
            var column: Dictionary = COLUMNS[c]
            _draw_cell(column, y, cells[c], Palette.ORANGE if cells[c] == CUSTOM_TAG else color)
        y += ROW_HEIGHT
    if entries.size() > ROWS_SHOWN:
        PixelFont.draw_right(self, TABLE_RIGHT, TABLE_TOP, "%d-%d OF %d" % [top + 1, mini(top + ROWS_SHOWN, entries.size()), entries.size()], Palette.DIM)


static func row_cells(index: int, shown: ScoreEntry) -> Array[String]:
    return [
        str(index + 1),
        shown.player,
        str(shown.score),
        shown.departed,
        str(shown.runs),
        str(int(shown.career.get("deaths", 0))),
        str(int(shown.career.get("metres", 0))),
        str(int(shown.career.get("combos", 0))),
        CUSTOM_TAG if shown.is_tuned() else "",
    ]


func _draw_cell(column: Dictionary, y: float, text: String, color: Color) -> void:
    if column.get("right", false):
        PixelFont.draw_right(self, column["x"], y, text, color)
    else:
        PixelFont.draw(self, Vector2(column["x"], y), text, color)


func _draw_details(shown: ScoreEntry) -> void:
    var y := DETAILS_TOP - 8.0
    draw_rect(Rect2(TABLE_LEFT, y, TABLE_RIGHT - TABLE_LEFT, 1), Palette.DIM)
    y += 8.0
    PixelFont.draw_right(self, RUN_X, y, "THIS RUN", Palette.MID)
    PixelFont.draw_right(self, CAREER_X, y, "ALL RUNS", Palette.MID)
    y += DETAILS_ROW + 2.0
    for stat: Dictionary in ScoreEntry.STATS:
        PixelFont.draw(self, Vector2(STATS_X, y), stat["title"], Palette.LIGHT)
        PixelFont.draw_right(self, RUN_X, y, _stat_text(stat, shown.run), Palette.WHITE)
        PixelFont.draw_right(self, CAREER_X, y, _stat_text(stat, shown.career), Palette.LIGHT)
        y += DETAILS_ROW

    var facts := [
        ["DEPARTED FROM", shown.departed],
        ["LEVELS CLEARED", str(shown.levels)],
        ["RUNS", str(shown.runs)],
        ["DEATHS", str(int(shown.career.get("deaths", 0)))],
        ["DATE", Time.get_date_string_from_unix_time(shown.created)],
        ["SEED", str(shown.run_seed)],
    ]
    var fact_y := DETAILS_TOP
    for fact: Array in facts:
        PixelFont.draw(self, Vector2(FACTS_X, fact_y), fact[0], Palette.MID)
        var value_x := FACT_VALUES_X
        # A value too long for its column goes on a line of its own.
        if value_x + PixelFont.width(fact[1]) > TABLE_RIGHT:
            value_x = FACTS_X
            fact_y += DETAILS_ROW
        PixelFont.draw(self, Vector2(value_x, fact_y), fact[1], Palette.LIGHT)
        fact_y += DETAILS_ROW

    var note := custom_note(shown)
    if note != "":
        y += 6.0
        for row in _wrapped(note, TABLE_RIGHT - STATS_X, NOTE_LINES):
            PixelFont.draw(self, Vector2(STATS_X, y), row, Palette.ORANGE)
            y += DETAILS_ROW


func _stat_text(stat: Dictionary, counters: Dictionary) -> String:
    var amount := int(counters.get(stat["key"], 0))
    return ScoreEntry.clock(amount) if stat.get("clock", false) else str(amount)


## Breaks a text at spaces; what does not fit into max_lines is cut off with dots.
static func _wrapped(text: String, max_width: float, max_lines: int) -> Array[String]:
    var rows: Array[String] = []
    var row := ""
    for word in text.split(" "):
        var longer := word if row == "" else row + " " + word
        if PixelFont.width(longer) <= max_width:
            row = longer
            continue
        if rows.size() == max_lines - 1:
            rows.append(row + " ...")
            return rows
        rows.append(row)
        row = word
    rows.append(row)
    return rows
