class_name PauseMenu
extends Node2D
## The pause menu of a level.

signal chosen(id: StringName)

const SCREEN := Vector2(640, 400)
const CARD_WIDTH := 220.0
const ROW_HEIGHT := 18.0
const ITEMS := [
    {"id": &"resume", "title": "RESUME RUN"},
    {"id": &"retry", "title": "RETRY LEVEL"},
    {"id": &"controls", "title": "SEE CONTROLS"},
    {"id": &"end_run", "title": "END RUN"},
    {"id": &"quit", "title": "QUIT GAME"},
]
## Entries that only a second confirm chooses.
const ASKING := [&"end_run", &"quit"]
const SURE := "SURE?"

var cursor := 0
## The entry that waits for its second confirm; empty while none does.
var asking := &""


## "quit game" is left out in a browser: the game cannot close its page.
static func items() -> Array[Dictionary]:
    var shown: Array[Dictionary] = []
    for item: Dictionary in ITEMS:
        if item["id"] == &"retry" and not RunState.world_stats.retry_level:
            continue
        if item["id"] == &"quit" and OS.has_feature("web"):
            continue
        shown.append(item)
    return shown


func open() -> void:
    cursor = 0
    asking = &""
    visible = true
    queue_redraw()


func close() -> void:
    visible = false


func move(step: int) -> void:
    asking = &""
    cursor = posmod(cursor + step, items().size())
    Sfx.play(&"menu_move")
    queue_redraw()


func confirm() -> void:
    Sfx.play(&"menu_okay")
    var id: StringName = items()[cursor]["id"]
    if ASKING.has(id) and asking != id:
        asking = id
        queue_redraw()
        return
    asking = &""
    chosen.emit(id)


## True when the event was meant for the menu.
func handle_input(event: InputEvent) -> bool:
    if event.is_action_pressed(&"decide_up"):
        move(-1)
    elif event.is_action_pressed(&"decide_down"):
        move(1)
    elif event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept"):
        confirm()
    else:
        return false
    return true


func card() -> Rect2:
    var height := 46.0 + items().size() * ROW_HEIGHT + 10.0
    return Rect2(roundf((SCREEN.x - CARD_WIDTH) / 2.0), roundf((SCREEN.y - height) / 2.0), CARD_WIDTH, height)


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(Palette.VOID, 0.8))
    KeyHints.clear(self)
    var shown := items()
    var box := card()
    draw_rect(box, Palette.VOID)
    PixelArt.frame(self, box, Palette.LIGHT)
    PixelFont.draw_centered(self, SCREEN.x / 2.0, box.position.y + 16.0, "PAUSED", Palette.WHITE, 2)

    var left := box.position.x + 20.0
    var right := box.end.x - 20.0
    var y := box.position.y + 46.0
    for row in shown.size():
        var selected := row == cursor
        if selected:
            draw_rect(Rect2(left - 8.0, y - 5.0, right - left + 16.0, ROW_HEIGHT - 1.0), Palette.FLOOR)
            PixelFont.draw(self, Vector2(left - 2.0, y), ">", Palette.ACCENT)
        PixelFont.draw(self, Vector2(left + 12.0, y), shown[row]["title"], Palette.WHITE if selected else Palette.LIGHT)
        if selected and asking == shown[row]["id"]:
            PixelFont.draw(self, Vector2(right - PixelFont.width(SURE), y), SURE, Palette.ACCENT)
        y += ROW_HEIGHT

    KeyHints.draw(self, KeyHints.line([KeyHints.up_down(), KeyHints.confirm("OK"), KeyHints.back("BACK")]))
