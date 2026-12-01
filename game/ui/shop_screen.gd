class_name ShopScreen
extends Node2D
## The shop between two runs and at every warp: one page of upgrades, one of slots.

signal launch_requested

enum Page { UPGRADES, SLOTS }
enum Mode { BETWEEN_RUNS, WARP }

const SCREEN := Vector2(640, 400)
const CARD := Rect2(20, 4, 600, 362)
const ROW_HEIGHT := 16.0
const PIP := Vector2(7, 7)
const PAGE_TITLES := ["UPGRADES", "SLOTS"]
## Columns of a row, from the left edge of the text area.
const TITLE_X := 12.0
const PIPS_X := 136.0
const SLOT_TITLE_X := 72.0
const SLOT_PIPS_X := 236.0
## The button that leaves the shop: its top from the bottom of the card, and its height.
const LAUNCH_BOTTOM := 90.0
const LAUNCH_HEIGHT := 24.0
## The line above the help and the first line of the help, from the bottom of the card.
const FOOTER_TOP := 56.0
const HELP_TOP := 48.0
const HELP_STEP := 11.0
const LAUNCH_BEAT := 1.2
## Seconds per blink.
const WARNING_BEAT := 0.8
const NEEDS_SCRAPER := "SELLING REQUIRES THE SCRAPER UPGRADE."

var upgrades := Upgrades.upgrades()
var page := Page.UPGRADES
var mode := Mode.BETWEEN_RUNS
## The back button was pressed at a warp; only a second press leaves.
var asking_leave := false
## Selected row of the page; the last one is always "start run".
var cursor := 0
## First row of the stash on screen.
var _scroll := 0

var _message := ""
var _message_time := 0.0
var _time := 0.0


func open(new_mode: Mode = Mode.BETWEEN_RUNS) -> void:
    mode = new_mode
    page = Page.UPGRADES
    cursor = launch_row()
    for i in upgrades.size():
        if affordable(i):
            cursor = i
            break
    _message_time = 0.0
    _scroll = 0
    asking_leave = false
    visible = true
    queue_redraw()


func close() -> void:
    visible = false


func stash_groups() -> Array[Dictionary]:
    return SaveGame.stash_groups()


func launch_row() -> int:
    if page == Page.SLOTS:
        return SaveGame.slot_count() + stash_groups().size()
    return upgrades.size()


func move(step: int) -> void:
    cursor = posmod(cursor + step, launch_row() + 1)
    Sfx.play(&"menu_move")


func turn_page(step: int) -> void:
    page = Tabs.turned(page, step, PAGE_TITLES.size()) as Page
    cursor = 0
    _scroll = 0
    _message_time = 0.0
    Sfx.play(&"menu_move")


func confirm() -> void:
    if cursor == launch_row():
        Sfx.play(&"menu_okay")
        launch_requested.emit()
    elif page == Page.SLOTS:
        _confirm_slot()
    else:
        _confirm_upgrade()


func _confirm_upgrade() -> void:
    var id: String = upgrades[cursor]["id"]
    if SaveGame.buy(id):
        _say("%s IMPROVED." % upgrades[cursor]["title"])
        Sfx.play(&"buy")
        return
    Sfx.play(&"deny")
    if _price(cursor) < 0:
        _say("ALREADY AT MAX LEVEL.")
    else:
        _say("NOT ENOUGH POINTS.")


## A slot hands its item back to the stash; an item of the stash goes into a slot.
func _confirm_slot() -> void:
    if cursor < SaveGame.slot_count():
        var title: String = Upgrades.find(SaveGame.slot_id(cursor)).get("title", "")
        if SaveGame.take_out(cursor):
            _say("%s TAKEN OUT." % title)
            Sfx.play(&"menu_back")
        else:
            _say("THIS SLOT IS EMPTY.")
            Sfx.play(&"deny")
        return
    var group := stash_groups()[cursor - SaveGame.slot_count()]
    var id: String = group["id"]
    var level: int = group["level"]
    var title: String = Upgrades.find(id)["title"]
    var stacked := SaveGame.stack_slot(id, level)
    var slot := SaveGame.place(SaveGame.stash.find(SaveGame.item(id, level)))
    if slot >= 0:
        if slot == stacked:
            _say("%s STACKED IN SLOT %d - LEVEL %d." % [title, slot + 1, SaveGame.slot_level(slot)])
        else:
            _say("%s PLACED IN SLOT %d." % [title, slot + 1])
        Sfx.play(&"buy")
        # The list may have lost this row.
        cursor = mini(cursor, launch_row())
        return
    Sfx.play(&"deny")
    if not SaveGame.has_room_for(id, level):
        _say("%s ALREADY AT MAX LEVEL." % title)
    elif SaveGame.slotted_level(id) > 0:
        _say("%s IS IN A SLOT ALREADY - SLOT EXTENSION STACKS IT." % title)
    else:
        _say("NO SLOT FREE - EMPTY ONE FIRST.")


## Right: buys a level of the upgrade, or puts an item of the stash into a slot.
func raise() -> void:
    if cursor == launch_row():
        return
    if page == Page.UPGRADES:
        _confirm_upgrade()
    elif cursor >= SaveGame.slot_count():
        _confirm_slot()
    else:
        Sfx.play(&"deny")


## Left: takes an item out of its slot, or sells a level or an item of the stash.
func lower() -> void:
    if cursor == launch_row():
        return
    if page == Page.SLOTS:
        if cursor < SaveGame.slot_count():
            _confirm_slot()
        else:
            _sell_item()
        return
    var upgrade: Dictionary = upgrades[cursor]
    var refund := SaveGame.refund_of(upgrade["id"])
    if SaveGame.sell(upgrade["id"]):
        _say("%s SOLD - %d POINTS." % [upgrade["title"], refund])
        Sfx.play(&"menu_back")
    else:
        _say(NEEDS_SCRAPER if SaveGame.scrap_share() <= 0.0 else "NOTHING TO SELL HERE.")
        Sfx.play(&"deny")


func _sell_item() -> void:
    var group := stash_groups()[cursor - SaveGame.slot_count()]
    var title: String = Upgrades.find(group["id"])["title"]
    var price := SaveGame.sell_item(group["id"], group["level"])
    if price <= 0:
        _say(NEEDS_SCRAPER)
        Sfx.play(&"deny")
        return
    _say("%s SOLD - %d POINTS." % [title, price])
    Sfx.play(&"buy")
    cursor = mini(cursor, launch_row())


## The back button: true when the shop may be left; at a warp it asks first.
func leave() -> bool:
    if mode != Mode.WARP or asking_leave:
        asking_leave = false
        return true
    asking_leave = true
    Sfx.play(&"menu_back")
    queue_redraw()
    return false


func leave_question() -> String:
    return "END THE RUN? %s AGAIN ENDS IT." % KeyHints.buttons(&"pause")


func handle_input(event: InputEvent) -> bool:
    if event.is_action_pressed(&"decide_up"):
        move(-1)
    elif event.is_action_pressed(&"decide_down"):
        move(1)
    elif event.is_action_pressed(&"gs_rotate_ccw"):
        turn_page(-1)
    elif event.is_action_pressed(&"gs_rotate_cw"):
        turn_page(1)
    elif event.is_action_pressed(&"decide_right"):
        raise()
    elif event.is_action_pressed(&"decide_left"):
        lower()
    elif event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept"):
        confirm()
    else:
        return false
    asking_leave = false
    return true


func _price(row: int) -> int:
    var id: String = upgrades[row]["id"]
    return Upgrades.cost(id, SaveGame.upgrade_level(id))


func affordable(row: int) -> bool:
    var price := _price(row)
    return price >= 0 and price <= SaveGame.points


func too_expensive(row: int) -> bool:
    return _price(row) >= 0 and not affordable(row)


func maxed(row: int) -> bool:
    return _price(row) < 0


func warning_text() -> String:
    if cursor >= launch_row() or page != Page.SLOTS:
        return ""
    var id := SaveGame.slot_id(cursor)
    if cursor >= SaveGame.slot_count():
        id = stash_groups()[cursor - SaveGame.slot_count()]["id"]
    return Upgrades.find(id).get("warning", "")


func _say(text: String) -> void:
    _message = text
    _message_time = 1.6


func _process(delta: float) -> void:
    if not visible:
        return
    _time += delta
    _message_time = maxf(_message_time - delta, 0.0)
    queue_redraw()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Palette.VOID)
    PixelArt.frame(self, CARD, Palette.LIGHT)
    var left := CARD.position.x + 20.0
    var right := CARD.end.x - 20.0
    Tabs.draw(self, CARD, PAGE_TITLES, page)
    var points := "%d" % SaveGame.points
    PixelFont.draw_right(self, right, CARD.position.y + 10.0, points, Palette.ACCENT, 2)
    PixelFont.draw_right(self, right - PixelFont.width(points, 2) - 8.0, CARD.position.y + 17.0, "POINTS", Palette.MID)

    var y := CARD.position.y + 38.0
    if page == Page.SLOTS:
        _draw_slots(y, left, right)
    else:
        _draw_upgrades(y, left, right)
    _draw_launch()
    _draw_footer(left, right)


func launch_text() -> String:
    if mode == Mode.WARP:
        return "WARP TO %s" % Planets.info(mini(RunState.planet() + 1, Planets.last()))["name"]
    return "START THE NEXT RUN"


static func launch_help() -> String:
    var world := RunState.world_stats
    if world.run_end_clears_slots and world.run_end_clears_stash:
        return "UPGRADES STAY - ALL FOUND ITEMS END WITH THE RUN."
    if world.run_end_clears_slots:
        return "UPGRADES STAY - SLOTTED ITEMS END WITH THE RUN."
    if world.run_end_clears_stash:
        return "UPGRADES STAY - UN-SLOTTED ITEMS END WITH THE RUN."
    return "UPGRADES AND FOUND ITEMS PERSIST AFTER THE RUN."


func launch_rect() -> Rect2:
    var width := PixelFont.width(launch_text(), 2) + 40.0
    return Rect2(roundf((SCREEN.x - width) / 2.0), CARD.end.y - LAUNCH_BOTTOM, width, LAUNCH_HEIGHT)


## 0..1 and back, once per beat.
func launch_pulse() -> float:
    return 0.5 + 0.5 * sin(_time * TAU / LAUNCH_BEAT)


func _draw_launch() -> void:
    var rect := launch_rect()
    var pulse := launch_pulse()
    var selected := cursor == launch_row()
    var ring := rect.grow(2.0 + roundf(pulse * 3.0))
    PixelArt.frame(self, ring, Color(Palette.ACCENT, 0.8 - pulse * 0.6))
    if selected:
        draw_rect(rect, Palette.ORANGE.lerp(Palette.ACCENT, pulse))
        PixelArt.frame(self, rect, Palette.WHITE, 2.0)
    else:
        draw_rect(rect, Palette.VOID)
        PixelArt.frame(self, rect, Palette.ACCENT.lerp(Palette.WHITE, pulse * 0.5), 2.0)
    var text_y := rect.position.y + roundf((rect.size.y - PixelFont.HEIGHT * 2.0) / 2.0)
    PixelFont.draw_centered(self, SCREEN.x / 2.0, text_y, launch_text(), Palette.VOID if selected else Palette.ACCENT, 2)


## The lowest y a row of a list may start at.
func _list_bottom() -> float:
    return CARD.end.y - LAUNCH_BOTTOM - 16.0


func _draw_group(title: String, y: float, left: float, right: float) -> float:
    y += 6.0
    PixelFont.draw(self, Vector2(left, y), title, Palette.MID)
    draw_rect(Rect2(left, y + 10.0, right - left, 1), Palette.DIM)
    return y + 17.0


func _draw_cursor(row: int, y: float, left: float, right: float) -> bool:
    if row != cursor:
        return false
    draw_rect(Rect2(left - 8.0, y - 4.0, right - left + 16.0, ROW_HEIGHT - 1.0), Palette.FLOOR)
    PixelFont.draw(self, Vector2(left - 2.0, y), ">", Palette.ACCENT)
    return true


func _draw_pips(x: float, y: float, level: int, levels: int, filled: Color, empty: Color) -> void:
    for i in levels:
        var pip := Rect2(x + i * (PIP.x + 3.0), y, PIP.x, PIP.y)
        if i < level:
            draw_rect(pip, filled)
        else:
            PixelArt.frame(self, pip, empty)


func _draw_entry(upgrade: Dictionary, level: int, y: float, title_x: float, pips_x: float, title_color: Color, pip_color: Color) -> void:
    PixelFont.draw(self, Vector2(title_x, y), upgrade["title"], title_color)
    _draw_pips(pips_x, y, level, int(upgrade["levels"]), pip_color, Palette.DIM)


func _draw_upgrades(y: float, left: float, right: float) -> void:
    y = _draw_group("ASTRONAUT", y, left, right)
    for row in upgrades.size():
        _draw_upgrade_row(row, upgrades[row], y, left, right)
        y += ROW_HEIGHT


func _draw_upgrade_row(row: int, upgrade: Dictionary, y: float, left: float, right: float) -> void:
    var selected := _draw_cursor(row, y, left, right)
    var level := SaveGame.upgrade_level(upgrade["id"])
    var price := _price(row)
    var greyed := not affordable(row)
    var title_color := Palette.WHITE if selected else Palette.LIGHT
    if greyed:
        title_color = Palette.MID if selected else Palette.DIM
    _draw_entry(upgrade, level, y, left + TITLE_X, left + PIPS_X, title_color, Palette.DIM if too_expensive(row) else Palette.ACCENT)
    if price < 0:
        PixelFont.draw_right(self, right, y, "MAX", Palette.DIM)
    else:
        PixelFont.draw_right(self, right, y, str(price), Palette.DIM if greyed else Palette.LIGHT)


## The slots, the locked ones greyed, then the stash, which scrolls with the cursor.
func _draw_slots(y: float, left: float, right: float) -> void:
    y = _draw_group("SLOTS - WHAT SITS HERE IS IN EFFECT", y, left, right)
    for slot in SaveGame.slot_count():
        var selected := _draw_cursor(slot, y, left, right)
        PixelFont.draw(self, Vector2(left + TITLE_X, y), "SLOT %d" % (slot + 1), Palette.MID)
        var id := SaveGame.slot_id(slot)
        if id == "":
            PixelFont.draw(self, Vector2(left + SLOT_TITLE_X, y), "EMPTY", Palette.DIM)
        else:
            _draw_entry(Upgrades.find(id), SaveGame.slot_level(slot), y, left + SLOT_TITLE_X, left + SLOT_PIPS_X,
                    Palette.WHITE if selected else Palette.ACCENT, Palette.ACCENT)
        y += ROW_HEIGHT
    for slot in range(SaveGame.slot_count(), SaveGame.BASE_SLOTS + Upgrades.levels_of(SaveGame.SLOTS_UPGRADE)):
        PixelFont.draw(self, Vector2(left + TITLE_X, y), "SLOT %d" % (slot + 1), Palette.DIM)
        PixelFont.draw(self, Vector2(left + SLOT_TITLE_X, y), "LOCKED - THE EXTRA SLOTS UPGRADE OPENS IT.", Palette.DIM)
        y += ROW_HEIGHT

    var groups := stash_groups()
    var room := maxi(int((_list_bottom() - (y + 23.0)) / ROW_HEIGHT) + 1, 1)
    var row := cursor - SaveGame.slot_count()
    if row >= 0 and row < groups.size():
        _scroll = clampi(_scroll, row - room + 1, row)
    _scroll = clampi(_scroll, 0, maxi(groups.size() - room, 0))
    var last := mini(_scroll + room, groups.size())
    var header := "FOUND IN LEVELS"
    if groups.size() > room:
        header += " - %d TO %d OF %d" % [_scroll + 1, last, groups.size()]
    y = _draw_group(header, y, left, right)
    if groups.is_empty():
        PixelFont.draw(self, Vector2(left + TITLE_X, y), "NOTHING IN STORE - LOOK FOR ITEMS IN DEAD ENDS.", Palette.DIM)
        y += ROW_HEIGHT
    for i in range(_scroll, last):
        var selected := _draw_cursor(SaveGame.slot_count() + i, y, left, right)
        var group := groups[i]
        _draw_entry(Upgrades.find(group["id"]), int(group["level"]), y, left + TITLE_X, left + SLOT_PIPS_X,
                Palette.WHITE if selected else Palette.LIGHT, Palette.LIGHT)
        PixelFont.draw_right(self, right, y, "X%d" % int(group["count"]), Palette.LIGHT)
        y += ROW_HEIGHT


func _draw_footer(left: float, right: float) -> void:
    draw_rect(Rect2(left, CARD.end.y - FOOTER_TOP, right - left, 1), Palette.DIM)
    var y := CARD.end.y - HELP_TOP
    if asking_leave:
        PixelFont.draw_centered(self, SCREEN.x / 2.0, y + HELP_STEP, leave_question(), Palette.ACCENT)
    elif _message_time > 0.0:
        PixelFont.draw_centered(self, SCREEN.x / 2.0, y + HELP_STEP, _message, Palette.ACCENT)
    else:
        var lines := help_lines()
        for i in lines.size():
            PixelFont.draw(self, Vector2(left, y + i * HELP_STEP), lines[i][0], lines[i][1])
        var warning := warning_text()
        if warning != "":
            var lit := fmod(_time, WARNING_BEAT) < WARNING_BEAT * 0.6
            PixelFont.draw(self, Vector2(left, y + lines.size() * HELP_STEP), warning, Palette.ACCENT if lit else Color(Palette.ACCENT, 0.3))
    KeyHints.draw_table(self, hint_lines())


## The two lines under the card: the buttons of the selected row, and those of every row.
func hint_lines() -> Array[String]:
    return [row_hints(), KeyHints.line([KeyHints.up_down(), Tabs.HINT, KeyHints.back("END RUN" if mode == Mode.WARP else "TITLE")])]


func row_hints() -> String:
    var sells := SaveGame.scrap_share() > 0.0
    if page == Page.SLOTS:
        return KeyHints.line([["RIGHT|A", "PLACE OR STACK"], ["LEFT", "TAKE OUT OR SELL" if sells else "TAKE OUT"]])
    var pairs := [["RIGHT|A", "BUY"]]
    if sells:
        pairs.append(["LEFT", "SELL FOR %d%%" % roundi(SaveGame.scrap_share() * 100.0)])
    return KeyHints.line(pairs)


## The help for the selected row, line by line: [text, colour].
func help_lines() -> Array[Array]:
    if cursor == launch_row():
        if mode == Mode.WARP:
            return [["THE RUN GOES ON WITH FULL HEARTS, OXYGEN, AND BATTERY.", Palette.LIGHT]]
        return [[launch_help(), Palette.LIGHT]]
    if page == Page.SLOTS:
        return _slot_help()
    return _upgrade_help()


func _upgrade_help() -> Array[Array]:
    var upgrade: Dictionary = upgrades[cursor]
    var level := SaveGame.upgrade_level(upgrade["id"])
    var lines: Array[Array] = [[upgrade["text"], Palette.LIGHT]]
    # "NOW ...   NEXT ...": one line each.
    for part in value_text(upgrade, level, _price(cursor) >= 0).split("   ", false):
        lines.append([part, Palette.LIGHT if part.begins_with("NEXT") else Palette.MID])
    var text := "LEVEL %d OF %d." % [level, int(upgrade["levels"])]
    var refund := SaveGame.refund_of(upgrade["id"])
    if refund >= 0:
        text += " LEFT SELLS IT FOR %d POINTS." % refund
    lines.append([text, Palette.MID])
    return lines


## What an entry is worth at a level and after one more: "NOW ...   NEXT ...".
func value_text(upgrade: Dictionary, level: int, has_next: bool) -> String:
    var effect := Upgrades.value_effect(upgrade)
    if not effect.is_empty() and not upgrade.has("steps"):
        var stats := Upgrades.stats_of(upgrade, RunState.astronaut_stats, RunState.gs_stats)
        var now: float = stats.get(effect["prop"])
        var unit: String = upgrade.get("unit", "")
        var text := "NOW %s %s" % [_number(now), unit]
        if has_next:
            text += "   NEXT %s %s" % [_number(Upgrades.value_at(effect, 1, now)), unit]
        return text
    var steps: Array = upgrade.get("steps", [])
    var text := ""
    if level > 0 and level <= steps.size():
        text = "NOW %s" % steps[level - 1]
    elif level == 0 and upgrade.has("start"):
        text = "NOW %s" % upgrade["start"]
    if has_next and level < steps.size():
        text += "   NEXT %s" % steps[level]
    return text.strip_edges()


func _slot_help() -> Array[Array]:
    var text := ""
    var value := ""
    var hint := ""
    if cursor < SaveGame.slot_count():
        var id := SaveGame.slot_id(cursor)
        if id == "":
            value = "PUT AN ITEM FROM THE LIST BELOW IN HERE."
        else:
            text = Upgrades.find(id)["text"]
            value = value_text(Upgrades.find(id), SaveGame.slotted_level(id), false)
            hint = "LEFT OR A TAKES IT OUT OF THE SLOT."
    else:
        var group := stash_groups()[cursor - SaveGame.slot_count()]
        var id: String = group["id"]
        var level: int = group["level"]
        var upgrade := Upgrades.find(id)
        var slot := SaveGame.fit(id, level)
        var effect := Upgrades.value_effect(upgrade)
        text = upgrade["text"]
        value = value_text(upgrade, SaveGame.slotted_level(id), false)
        if slot >= 0 and not effect.is_empty() and not upgrade.has("steps"):
            var stats := Upgrades.stats_of(upgrade, RunState.astronaut_stats, RunState.gs_stats)
            value += "   WITH IT %s %s" % [_number(Upgrades.value_at(effect, level, float(stats.get(effect["prop"])))), upgrade.get("unit", "")]
        var price := SaveGame.sale_price(id, level)
        if slot < 0 and SaveGame.slotted_level(id) > 0 and SaveGame.has_room_for(id, level):
            hint = "IN A SLOT ALREADY - SLOT EXTENSION STACKS IT."
        elif slot < 0:
            hint = "NO SLOT TAKES IT." if price > 0 else "NO SLOT TAKES IT: NONE FREE, OR AT MAX LEVEL."
        elif slot == SaveGame.stack_slot(id, level):
            hint = "RIGHT OR A STACKS IT ONTO SLOT %d - LEVEL %d." % [slot + 1, SaveGame.slot_level(slot) + level]
        else:
            hint = "RIGHT OR A PUTS IT INTO SLOT %d." % (slot + 1)
        if price > 0:
            hint += " LEFT SELLS IT FOR %d." % price
    var lines: Array[Array] = []
    for line: Array in [[text, Palette.LIGHT], [value, Palette.MID], [hint, Palette.MID]]:
        if line[0] != "":
            lines.append(line)
    return lines


func _number(value: float) -> String:
    if is_equal_approx(value, roundf(value)):
        return str(int(roundf(value)))
    return "%.2f" % value
