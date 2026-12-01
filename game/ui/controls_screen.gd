class_name ControlsScreen
extends Node2D
## The table of all bindings; opened from the title, with a second page that
## lists the tutorials.

## An id of Tutorials.LIST.
signal tutorial_chosen(id: String)

enum Page { CONTROLS, TUTORIAL }

const SCREEN := Vector2(640, 400)
const CARD_WIDTH := 500.0
## Height of the card without its rows.
const CARD_FRAME := 104.0
const ROW_HEIGHT := 20.0
## x of the three columns, from the card's left edge.
const COLUMNS := [16.0, 136.0, 340.0]
## Between two prompts of a cell.
const GAP := 3.0
## "needs": the row is only there while that is switched on, see shows().
const ROWS := [
    {"title": "PULSE (HOLD)", "actions": [&"gs_activate"]},
    {"title": "SHIELD", "actions": [&"shield"]},
    {"title": "FIRE WEAPON", "actions": [&"weapon"]},
    {"title": "NEXT WEAPON", "actions": [&"weapon_next"]},
    {"title": "STEER SHIFTER", "actions": [&"gs_rotate_ccw", &"gs_rotate_cw"]},
    {"title": "SEND AN ORDER", "actions": [&"decide_up", &"decide_left", &"decide_down", &"decide_right"]},
    {"title": "PAUSE MENU", "actions": [&"pause"]},
    {"title": "RETRY LEVEL", "actions": [&"restart"], "needs": &"retry_level"},
]

const TAB_CARD := Rect2(20, 4, 600, 376)
const PAGE_TITLES := ["CONTROLS", "TUTORIAL"]
## Tutorial page: letters per line, px from line to line, px per list row.
const TEXT_LINE := 68
const TEXT_STEP := 11.0
const LIST_ROW := 18.0
const WARNING_WIDTH := 500.0

## A note comes up the first time the tutorial page is opened.
static var warns_first := true

## With the tutorial page.
var tabbed := false
var page := Page.CONTROLS
var cursor := 0

var _time := 0.0


func open(with_tutorial: bool = false, on_page: Page = Page.CONTROLS) -> void:
    tabbed = with_tutorial
    page = on_page if tabbed else Page.CONTROLS
    visible = true
    queue_redraw()


func close() -> void:
    visible = false


func warning_up() -> bool:
    return page == Page.TUTORIAL and warns_first and not SaveGame.tutorial_warned


func turn_page(step: int) -> void:
    if not tabbed:
        return
    page = Tabs.turned(page, step, PAGE_TITLES.size()) as Page
    Sfx.play(&"menu_move")


func move(step: int) -> void:
    cursor = posmod(cursor + step, Tutorials.LIST.size())
    Sfx.play(&"menu_move")


func select(id: String) -> void:
    cursor = maxi(Tutorials.ids().find(id), 0)


## True when the event was meant for the screen.
func handle_input(event: InputEvent) -> bool:
    var confirms := event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept")
    var backs := event.is_action_pressed(&"pause")
    if warning_up():
        if confirms:
            Sfx.play(&"menu_okay")
            SaveGame.set_tutorial_warned()
        elif backs:
            Sfx.play(&"menu_back")
            page = Page.CONTROLS
        else:
            return false
        return true
    if event.is_action_pressed(&"gs_rotate_ccw") and tabbed:
        turn_page(-1)
    elif event.is_action_pressed(&"gs_rotate_cw") and tabbed:
        turn_page(1)
    elif backs or (confirms and page == Page.CONTROLS):
        Sfx.play(&"menu_back")
        close()
    elif page == Page.TUTORIAL and event.is_action_pressed(&"decide_up"):
        move(-1)
    elif page == Page.TUTORIAL and event.is_action_pressed(&"decide_down"):
        move(1)
    elif confirms:
        Sfx.play(&"menu_okay")
        tutorial_chosen.emit(Tutorials.LIST[cursor]["id"])
    else:
        return false
    return true


func _process(delta: float) -> void:
    if visible:
        _time += delta
        queue_redraw()


## ROWS without those switched off.
func rows() -> Array[Dictionary]:
    var shown: Array[Dictionary] = []
    for row: Dictionary in ROWS:
        if shows(row.get("needs", &"")):
            shown.append(row)
    return shown


func shows(needs: StringName) -> bool:
    match needs:
        &"retry_level":
            return RunState.world_stats.retry_level
    return true


func card() -> Rect2:
    if tabbed:
        return TAB_CARD
    var size := Vector2(CARD_WIDTH, CARD_FRAME + rows().size() * ROW_HEIGHT)
    return Rect2(((SCREEN - size) / 2.0).round(), size)


func hints() -> String:
    if not tabbed:
        return KeyHints.line([KeyHints.confirm("BACK")])
    if warning_up():
        return KeyHints.line([KeyHints.confirm("READ ON"), KeyHints.back("BACK")])
    if page == Page.TUTORIAL:
        return KeyHints.line([KeyHints.up_down(), KeyHints.confirm("START"), Tabs.HINT, KeyHints.back("BACK")])
    return KeyHints.line([Tabs.HINT, KeyHints.confirm("BACK")])


## The first binding of every action before the second ones: left Shift,
## right Shift, Q, E.
static func row_prompts(actions: Array, of_joypad: bool) -> Array[Dictionary]:
    var lists: Array[Array] = []
    var longest := 0
    for action: StringName in actions:
        var found := ButtonPrompts.prompts(action, of_joypad)
        lists.append(found)
        longest = maxi(longest, found.size())
    var out: Array[Dictionary] = []
    for i in longest:
        for found in lists:
            if i < found.size() and not out.has(found[i]):
                out.append(found[i])
    return out


## The first key of every action.
static func main_keys(actions: Array) -> Array[Dictionary]:
    var out: Array[Dictionary] = []
    for action: StringName in actions:
        var found := ButtonPrompts.prompts(action, false)
        if not found.is_empty() and not out.has(found[0]):
            out.append(found[0])
    return out


## The other keys by name: "Q / E", "W A S D".
static func other_keys(actions: Array) -> String:
    var first := main_keys(actions)
    var names := PackedStringArray()
    for prompt in row_prompts(actions, false):
        if not first.has(prompt):
            names.append(prompt["text"])
    return (" / " if names.size() == 2 else " ").join(names)


func _draw() -> void:
    var frame := card()
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Palette.VOID)
    draw_rect(frame, Palette.VOID)
    PixelArt.frame(self, frame, Palette.LIGHT)
    if not tabbed:
        PixelFont.draw_centered(self, SCREEN.x / 2.0, frame.position.y + 14.0, "CONTROLS", Palette.WHITE, 2)
        _draw_table(frame.position.x, frame.position.y + 44.0)
    else:
        Tabs.draw(self, frame, PAGE_TITLES, page)
        if page == Page.TUTORIAL:
            _draw_tutorials(frame)
            if warning_up():
                _draw_warning(frame)
        else:
            var height := 18.0 + rows().size() * ROW_HEIGHT + 36.0
            var top := Tabs.rail(frame) + roundf((frame.end.y - Tabs.rail(frame) - height) / 2.0)
            _draw_table(roundf(frame.get_center().x - CARD_WIDTH / 2.0), top)
    KeyHints.draw(self, hints())


## x is the left edge, y the top of the head.
func _draw_table(x: float, y: float) -> void:
    var joypad := ButtonPrompts.joypad
    var right := x + CARD_WIDTH - COLUMNS[0]
    PixelFont.draw(self, Vector2(x + COLUMNS[1], y), "KEYBOARD", Palette.MID if joypad else Palette.ACCENT)
    PixelFont.draw(self, Vector2(x + COLUMNS[2], y), "CONTROLLER", Palette.ACCENT if joypad else Palette.MID)
    y += 10.0
    draw_rect(Rect2(x + COLUMNS[0], y, right - x - COLUMNS[0], 1), Palette.DIM)
    y += 8.0

    for row: Dictionary in rows():
        PixelFont.draw(self, Vector2(x + COLUMNS[0], y + 3.0), row["title"], Palette.LIGHT)
        var cell_end := _draw_cell(Vector2(x + COLUMNS[1], y), main_keys(row["actions"]), not joypad)
        PixelFont.draw(self, Vector2(cell_end + 3.0, y + 3.0), other_keys(row["actions"]), Palette.DIM if joypad else Palette.MID)
        _draw_cell(Vector2(x + COLUMNS[2], y), row_prompts(row["actions"], true), joypad)
        y += ROW_HEIGHT

    y += 4.0
    draw_rect(Rect2(x + COLUMNS[0], y, right - x - COLUMNS[0], 1), Palette.DIM)
    PixelFont.draw_centered(self, SCREEN.x / 2.0, y + 8.0, "UP / DOWN TO SELECT, CONFIRM WITH THE PULSE BUTTON.", Palette.MID)
    PixelFont.draw_centered(self, SCREEN.x / 2.0, y + 20.0, "THE PAUSE BUTTON GOES BACK.", Palette.MID)


func _draw_tutorials(frame: Rect2) -> void:
    var left := frame.position.x + 20.0
    var right := frame.end.x - 20.0
    var y := Tabs.rail(frame) + 14.0
    for paragraph in Tutorials.ABOUT:
        for line in Lesson.lines_of(paragraph, TEXT_LINE):
            PixelFont.draw(self, Vector2(left, y), line, Palette.LIGHT)
            y += TEXT_STEP
        y += 6.0
    y += 4.0
    PixelFont.draw(self, Vector2(left, y), "TUTORIALS", Palette.MID)
    draw_rect(Rect2(left, y + 10.0, right - left, 1.0), Palette.DIM)
    y += 19.0
    for row in Tutorials.LIST.size():
        var tutorial: Dictionary = Tutorials.LIST[row]
        var selected := row == cursor
        if selected:
            draw_rect(Rect2(left - 8.0, y - 5.0, right - left + 16.0, LIST_ROW - 1.0), Palette.FLOOR)
            PixelFont.draw(self, Vector2(left - 2.0, y), ">", Palette.ACCENT)
        PixelFont.draw(self, Vector2(left + 12.0, y), "%d  %s" % [row + 1, tutorial["title"]], Palette.WHITE if selected else Palette.LIGHT)
        if SaveGame.tutorials_done.has(tutorial["id"]):
            PixelFont.draw_right(self, right - 12.0, y, "DONE", Palette.GREEN)
            PixelArt.stamp(self, Vector2(right - 6.0, y + 1.0), Hud.CHECK, Palette.GREEN)
        y += LIST_ROW
    y += 2.0
    draw_rect(Rect2(left, y, right - left, 1.0), Palette.DIM)
    y += 9.0
    for line in Lesson.lines_of(Tutorials.LIST[cursor]["text"], TEXT_LINE):
        PixelFont.draw(self, Vector2(left, y), line, Palette.MID)
        y += TEXT_STEP


func warning_rect() -> Rect2:
    var size := Vector2(WARNING_WIDTH, 16.0 + 16.0 + 14.0 + Tutorials.WARNING.size() * 14.0 + 10.0)
    return Rect2(((SCREEN - size) / 2.0).round(), size)


func _draw_warning(frame: Rect2) -> void:
    var page_area := Rect2(frame.position.x + 1.0, Tabs.rail(frame) + 1.0, frame.size.x - 2.0, frame.end.y - Tabs.rail(frame) - 2.0)
    draw_rect(page_area, Color(Palette.VOID, 0.92))
    var box := warning_rect()
    draw_rect(box, Palette.VOID)
    PixelArt.frame(self, box, Palette.ACCENT)
    PixelFont.draw_centered(self, SCREEN.x / 2.0, box.position.y + 16.0, Tutorials.WARNING_TITLE, Palette.ACCENT, 2)
    var y := box.position.y + 16.0 + 16.0 + 14.0
    for line in Tutorials.WARNING:
        PixelFont.draw_centered(self, SCREEN.x / 2.0, y, line, Palette.LIGHT)
        y += 14.0


## Returns the x where the cell ends.
func _draw_cell(pos: Vector2, prompts: Array[Dictionary], in_use: bool) -> float:
    var x := pos.x
    if prompts.is_empty():
        PixelFont.draw(self, Vector2(x, pos.y + 3.0), "-", Palette.DIM)
        return x + 8.0
    for prompt in prompts:
        x += ButtonPrompts.draw(self, Vector2(x, pos.y), prompt, Palette.LIGHT if in_use else Palette.DIM, Palette.WHITE if in_use else Palette.MID) + GAP
    return x
