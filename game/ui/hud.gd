class_name Hud
extends Node2D
## Everything drawn on top of the game: status, timer, question, messages.

const SCREEN := Vector2(640, 400)
## px per level cell on the minimap.
const MAP_CELL := 4
const ARROWS := ButtonPrompts.ARROWS
## Middle of the button diamond and the distance of the buttons from it.
const DIAMOND := Vector2(557, 318)
const DIAMOND_STEP := 18.0
## Width of the boxes bottom left.
const LEFT_BOX := 190.0
## Letters per line of a radio message, and px between its lines.
const RADIO_LINE := 36
const RADIO_STEP := 10.0
## Letters per line.
const TOAST_LINE := 28

var game: Game

## Letters per second.
const RADIO_SPEED := 34.0
## Seconds.
const CRACKLE_INTERVAL := 0.11
## Seconds.
const BRIEF_SLIDE := 0.5
## Seconds the tip stays after the level started.
const BRIEF_AFTER := 2.0
const BRIEF_PROMPT := "START"
## Seconds.
const VERDICT_TIME := 1.4
## Seconds after a dead end in which a question still mentions it.
const DEAD_END_MEMORY := 3.5
const CHECK := ["....1", "...1.", "1.1..", ".1...", "....."]
const CROSS := ["1...1", ".1.1.", "..1..", ".1.1.", "1...1"]
## Signs a previewed arrow flickers through before it settles.
const SCRAMBLE := [
    ["1.1.1", ".....", "1.1.1", ".....", "1.1.1"],
    [".1.1.", "1.1.1", ".1.1.", "1.1.1", ".1.1."],
    ["1....", ".1...", "..1..", "...1.", "....1"],
    ["....1", "...1.", "..1..", ".1...", "1...."],
    ["11111", "1...1", "1...1", "1...1", "11111"],
    [".....", ".111.", ".1.1.", ".111.", "....."],
    ["1...1", ".1.1.", "..1..", ".1.1.", "1...1"],
    ["..1..", ".....", "1...1", ".....", "..1.."],
]

var _decision: Decision
var _radio := ""
## The message with the letters lost to static right now.
var _radio_shown := ""
var _radio_age := 0.0
## Seconds the message stays once it is complete.
var _radio_hold := 0.0
var _radio_from_control := false
## 0 = large in the middle of the screen, 1 = in the radio's corner.
var _brief_slide := 1.0
var _brief_tween: Tween
var _brief_waiting := false
var _crackle_in := 0.0
## Seconds.
var _chatter_in := 14.0
var _hurt_flash := 0.0
## Top edge of the button diamond; the warnings stack above it.
var _hints_top := 293.0
var _toast := ""
var _toast_time := 0.0
var _verdict := ""
var _verdict_color := Palette.LIGHT
var _verdict_time := 0.0
var _verdict_ok := false
## Seconds the clock still blinks.
var _clock_hit := 0.0
var _dead_end_time := 0.0


func _ready() -> void:
    Events.decision_requested.connect(_on_decision_requested)
    Events.decision_resolved.connect(_on_decision_resolved)
    Events.astronaut_hurt.connect(_on_astronaut_hurt)
    Events.item_found.connect(_on_item_found)
    Events.weapon_found.connect(_on_weapon_found)
    Events.dead_end_seen.connect(_on_dead_end_seen)


func _process(delta: float) -> void:
    _update_radio(delta)
    _hurt_flash = maxf(_hurt_flash - delta, 0.0)
    _toast_time = maxf(_toast_time - delta, 0.0)
    _verdict_time = maxf(_verdict_time - delta, 0.0)
    _clock_hit = maxf(_clock_hit - delta, 0.0)
    _dead_end_time = maxf(_dead_end_time - delta, 0.0)
    queue_redraw()


func _on_decision_requested(decision: Decision) -> void:
    _decision = decision
    say(Radio.line(Radio.wordings_of("dead_end_ask" if _dead_end_time > 0.0 else "ask")), 0.0)
    _dead_end_time = 0.0


func _on_dead_end_seen() -> void:
    _dead_end_time = DEAD_END_MEMORY
    say(Radio.line(Radio.wordings_of("dead_end")))


func _on_decision_resolved(decision: Decision, _by_player: bool) -> void:
    _decision = null
    var kind := "alone"
    var chosen := _screen_name(decision.chosen)
    _verdict_time = VERDICT_TIME
    _verdict_ok = false
    match decision.outcome:
        Decision.Outcome.PLAYER:
            kind = "understood"
            _verdict = "ORDER RECEIVED - %s" % chosen
            _verdict_color = Palette.GREEN
            _verdict_ok = true
        Decision.Outcome.MISHEARD:
            kind = "misheard"
            _verdict = "GARBLED - GOING %s" % chosen
            _verdict_color = Palette.RED
        _:
            _verdict = "NO ORDER - GOING %s" % chosen
            _verdict_color = Palette.MID
    var penalty := RunState.astronaut_stats.decision_penalty(decision.outcome)
    if penalty > 0.0:
        _verdict += "   -%s S" % (str(int(penalty)) if is_equal_approx(penalty, roundf(penalty)) else "%.1f" % penalty)
        _clock_hit = VERDICT_TIME
    if game != null and decision.outcome != Decision.Outcome.ALONE:
        Fx.burst(game.astronaut.get_parent(), game.astronaut.global_position, &"sparkle" if _verdict_ok else &"sparks", _verdict_color)
    say(Radio.line(Radio.wordings_of(kind), chosen), 3.0)


## Shows a radio message; it stays `hold` seconds once it is complete.
func say(text: String, hold: float = 2.5) -> void:
    _radio = text
    _radio_shown = ""
    _radio_age = 0.0
    _radio_hold = hold
    _radio_from_control = false
    _crackle_in = 0.0
    if _brief_tween != null and _brief_tween.is_valid():
        _brief_tween.kill()
    _brief_slide = 1.0
    _brief_waiting = false
    Events.radio_message.emit(text)


## The tip from control. Returns the seconds until the level goes, INF while it waits for the button.
func brief(text: String) -> float:
    var world := RunState.world_stats
    say(text, world.briefing_hold + BRIEF_AFTER)
    _radio_from_control = true
    if not world.briefing_wait:
        return world.briefing_hold
    _brief_waiting = true
    _brief_slide = 0.0
    return INF


func brief_ready() -> bool:
    return _brief_waiting and _radio_age >= _radio.length() / RADIO_SPEED


## Returns the seconds until the level goes.
func dismiss_brief() -> float:
    var lead: float = BRIEF_SLIDE + RunState.world_stats.briefing_hold
    _brief_waiting = false
    _radio_age = _radio.length() / RADIO_SPEED
    _radio_hold = lead + BRIEF_AFTER
    _brief_tween = create_tween()
    _brief_tween.tween_property(self, "_brief_slide", 1.0, BRIEF_SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    Sfx.play(&"menu_okay")
    return lead


func radio_visible() -> bool:
    return _radio != "" and (_decision != null or _brief_waiting or _radio_age < _radio.length() / RADIO_SPEED + _radio_hold)


func _update_radio(delta: float) -> void:
    if game == null or get_tree().paused:
        return
    _radio_age += delta
    _crackle_in -= delta
    if _crackle_in <= 0.0 and radio_visible():
        _crackle_in = CRACKLE_INTERVAL
        var arrived := _radio.substr(0, int(_radio_age * RADIO_SPEED))
        _radio_shown = Radio.crackle(arrived, 2 if arrived.length() < _radio.length() else 1)
    # Unprompted chatter; none in a lesson of the tutorial.
    if game.state != Game.State.PLAYING or radio_visible() or game.lesson != null:
        return
    _chatter_in -= delta
    if _chatter_in <= 0.0:
        _chatter_in = randf_range(16.0, 30.0)
        say(Radio.line(Radio.wordings_of("low_oxygen" if game.astronaut.is_short_of_air() else "chatter")))


func _on_astronaut_hurt(_amount: float, _cause: String) -> void:
    _hurt_flash = 0.25


func _on_item_found(id: String, slot: int) -> void:
    var upgrade := Upgrades.find(id)
    if slot >= 0 and SaveGame.slot_level(slot) > 1:
        _toast = "FOUND %s - STACKED IN SLOT %d, LEVEL %d - %s" % [upgrade["title"], slot + 1, SaveGame.slot_level(slot), upgrade["text"]]
    elif slot >= 0:
        _toast = "FOUND %s - SLOT %d - %s" % [upgrade["title"], slot + 1, upgrade["text"]]
    else:
        _toast = "FOUND %s - STORED, NO SLOT TAKES IT." % upgrade["title"]
    _toast_time = 4.0


## Deferred: the weapon slot takes the find only after this.
func _on_weapon_found(id: String) -> void:
    _toast_weapon.call_deferred(id)


func _toast_weapon(id: String) -> void:
    var weapon := Weapons.find(id)
    if game == null or weapon.is_empty():
        return
    var charges := int(weapon["charges"])
    if game.astronaut.weapon.id == id:
        _toast = "%s - %s FIRES IT - %d CHARGES." % [weapon["title"], ButtonPrompts.name_of(&"weapon"), charges]
    else:
        _toast = "%s PACKED - %s SWITCHES TO IT - %d CHARGES." % [weapon["title"], ButtonPrompts.name_of(&"weapon_next"), charges]
    _toast_time = 4.0


func _screen_name(dir: Vector2i) -> String:
    return Decision.NAMES[Decision.arrow_of(dir)]


func _draw() -> void:
    if game == null:
        return
    if _hurt_flash > 0.0:
        PixelArt.frame(self, Rect2(Vector2.ZERO, SCREEN), Palette.RED, 3.0)
    _draw_status()
    _draw_gear()
    _draw_shifter_status()
    # A lesson of the tutorial has its own panel in that corner.
    if game.lesson == null:
        _draw_timer()
    if RunState.astronaut_stats.map_level >= 1:
        _draw_minimap(RunState.astronaut_stats.map_level)
    _draw_buttons()
    if _decision != null and game.state == Game.State.PLAYING:
        _draw_choices(_decision, false)
    elif _preview() != null and _verdict_time <= 0.0 and game.state == Game.State.PLAYING:
        _draw_choices(_preview(), true)
    elif radio_visible() and game.state == Game.State.PLAYING and _radio_from_control and _brief_slide < 1.0:
        _draw_briefing()
    elif radio_visible() and game.state == Game.State.PLAYING:
        var rect := _radio_rect()
        _box(rect, Palette.LIGHT if _radio_from_control else Palette.MID)
        if not _radio_from_control:
            _draw_bubble_tail(rect, Palette.MID)
        _draw_radio_line(rect)
    if _verdict_time > 0.0 and game.state == Game.State.PLAYING:
        _draw_verdict()
    if game.state != Game.State.PLAYING:
        _draw_banner()
    elif _toast_time > 0.0:
        _draw_toast()
    _draw_warnings()


func _draw_toast() -> void:
    var lines := wrapped(_toast, TOAST_LINE)
    var width := 0.0
    for line in lines:
        width = maxf(width, PixelFont.width(_toast.substr(line.x, line.y)))
    var size := Vector2(width + 16.0, 8.0 + PixelFont.HEIGHT + (lines.size() - 1) * RADIO_STEP)
    var rect := Rect2(roundf(320.0 - size.x / 2.0), SCREEN.y - 6.0 - size.y, size.x, size.y)
    _box(rect, Palette.ACCENT)
    for i in lines.size():
        PixelFont.draw_centered(self, 320, rect.position.y + 4.0 + i * RADIO_STEP, _toast.substr(lines[i].x, lines[i].y), Palette.ACCENT)


## Lines of at most `letters` letters, broken at spaces and "\n": per line (first letter, length).
static func wrapped(text: String, letters: int) -> Array[Vector2i]:
    var lines: Array[Vector2i] = []
    var start := 0
    while true:
        var line_break := text.find("\n", start)
        var end := line_break if line_break >= 0 else text.length()
        while end - start > letters:
            var cut := text.rfind(" ", start + letters)
            if cut <= start:
                lines.append(Vector2i(start, letters))
                start += letters
            else:
                lines.append(Vector2i(start, cut - start))
                start = cut + 1
        lines.append(Vector2i(start, end - start))
        if line_break < 0:
            break
        start = line_break + 1
    return lines


func _draw_verdict() -> void:
    var color := _verdict_color
    if _verdict_time < 0.4:
        color.a = _verdict_time / 0.4
    var mark_size := 5.0
    var width := mark_size + 6.0 + PixelFont.width(_verdict) + 16.0
    var top := (_radio_rect().end.y if radio_visible() else 21.0) + 5.0
    var rect := Rect2(6, top, width, PixelFont.HEIGHT + 8.0)
    _box(rect, color)
    PixelArt.stamp(self, rect.position + Vector2(8, 5), CHECK if _verdict_ok else CROSS, color)
    PixelFont.draw(self, rect.position + Vector2(8.0 + mark_size + 6.0, 4.0), _verdict, color)


func _draw_warnings() -> void:
    if game.state != Game.State.PLAYING or fmod(Time.get_ticks_msec() / 1000.0, 0.7) > 0.45:
        return
    var right := SCREEN.x - 6.0
    var y := _hints_top - 20.0
    for text in game.jamming.warnings():
        var width := PixelFont.width(text) + 16.0
        _box(Rect2(right - width, y, width, 15), Palette.ACCENT)
        PixelFont.draw(self, Vector2(right - width + 8.0, y + 4.0), text, Palette.ACCENT)
        y -= 19.0


func _box(rect: Rect2, line: Color = Palette.MID) -> void:
    draw_rect(rect, Color(Palette.VOID, 0.88))
    PixelArt.frame(self, rect, line)
    for corner: Vector2 in [rect.position, Vector2(rect.end.x - 1, rect.position.y), Vector2(rect.position.x, rect.end.y - 1), rect.end - Vector2.ONE]:
        draw_rect(Rect2(corner, Vector2.ONE), Palette.VOID)


func _draw_status() -> void:
    var astronaut := game.astronaut
    var shifter := game.shifter
    var gs_stats := RunState.gs_stats
    var stats := RunState.astronaut_stats
    var box := Rect2(6, 340, LEFT_BOX, 54)
    _box(box)
    var y := box.position.y + 7.0
    var bars := 40.0
    var bars_end := box.end.x - 8.0

    # Battery: the bright part is what one pulse would use right now.
    var refused := shifter.power_denied > 0.0 and fmod(shifter.power_denied, 0.1) > 0.05
    PixelFont.draw(self, Vector2(12, y), "BAT", Palette.WHITE if refused else Palette.LIGHT)
    var bar := Rect2(bars, y, bars_end - bars, 7)
    PixelArt.frame(self, bar, Palette.WHITE if refused else Palette.DIM)
    var charge := clampf(shifter.battery / gs_stats.battery_capacity, 0.0, 1.0)
    var pulse := clampf(minf(shifter.battery, gs_stats.pulse_duration) / gs_stats.battery_capacity, 0.0, 1.0)
    var inner := bar.grow(-2.0)
    var low := shifter.battery < gs_stats.min_charge
    draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * charge), inner.size.y)), Palette.METAL_DARK if low else Palette.ORANGE)
    if not low:
        var pulse_width := roundf(inner.size.x * pulse)
        var pulse_color := Palette.WHITE if shifter.is_active() else Palette.ACCENT
        draw_rect(Rect2(inner.position.x + roundf(inner.size.x * charge) - pulse_width, inner.position.y, pulse_width, inner.size.y), pulse_color)

    y += 16.0
    PixelFont.draw(self, Vector2(12, y), "HP", Palette.LIGHT)
    Hearts.draw(self, Vector2(bars + 4.0, y + 3.0), astronaut.health.hp, stats.max_hp)

    y += 16.0
    PixelFont.draw(self, Vector2(12, y), "O2", Palette.LIGHT)
    var filled := astronaut.oxygen_boxes_left()
    var warn := astronaut.is_short_of_air() and fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.3
    for i in astronaut.oxygen_boxes():
        var color := Palette.METAL_DARK
        if i < filled:
            color = Palette.RED if warn else Palette.GREEN
        draw_rect(Rect2(bars + i * 9, y, 7, 7), color)


func _draw_gear() -> void:
    var astronaut := game.astronaut
    var shield := astronaut.shield
    var weapon := astronaut.weapon
    var stats := RunState.astronaut_stats
    var stock := weapon.stock()
    var box := Rect2(6, 340 - 4 - 38, LEFT_BOX, 38)
    box.position.y -= 16.0 * maxi(stock.size() - 1, 0)
    box.size.y += 16.0 * maxi(stock.size() - 1, 0)
    _box(box)
    var y := box.position.y + 7.0
    if shield.available():
        var color := Palette.LIGHT if shield.is_active() else (Palette.MID if shield.charges() > 0 else Palette.DIM)
        _draw_uses(y, "SHIELD", shield.charges(), stats.shield_charges, shield.denied, color, Palette.LIGHT)
    else:
        _draw_uses(y, "SHIELD", 0, 0, 0.0, Palette.DIM, Palette.DIM)
    y += 16.0
    if stock.is_empty():
        _draw_uses(y, "WEAPON", 0, 0, 0.0, Palette.DIM, Palette.DIM)
    for i in stock.size():
        var entry := stock[i]
        var color := Weapons.color(entry["id"])
        if i == 0:
            draw_rect(Rect2(8, y, 2, 7), color)
            _draw_uses(y, weapon.title(), weapon.charges, weapon.max_charges(), weapon.denied, color, color)
        else:
            _draw_uses(y, Weapons.find(entry["id"])["title"], int(entry["charges"]), Weapons.charges(entry["id"]), 0.0, Palette.MID, Palette.DIM)
        y += 16.0


## One row of the gear box: the label, a pip for every use and the count.
func _draw_uses(y: float, label: String, left: int, total: int, denied: float, label_color: Color, pip_color: Color) -> void:
    var refused := denied > 0.0 and fmod(denied, 0.1) > 0.05
    PixelFont.draw(self, Vector2(12, y), label, Palette.WHITE if refused else label_color)
    # Behind the longest name of a weapon.
    var pips := 108.0
    if total <= 0:
        PixelFont.draw(self, Vector2(pips, y), "NONE", Palette.DIM)
        return
    for i in total:
        var rect := Rect2(Vector2(pips + i * 10.0, y), Vector2(7, 7))
        if i < left:
            draw_rect(rect, pip_color)
        else:
            PixelArt.frame(self, rect, Palette.WHITE if refused else Palette.MID)
    PixelFont.draw_right(self, 6.0 + LEFT_BOX - 8.0, y, "%d/%d" % [left, total], Palette.WHITE if refused else label_color)


func _draw_shifter_status() -> void:
    var shifter := game.shifter
    var gs_stats := RunState.gs_stats
    var box := Rect2(SCREEN.x - 6 - 150, 356, 150, 38)
    _box(box)
    var x := box.position.x
    var y := box.position.y + 7.0

    var state_text := "READY"
    var color := Palette.LIGHT
    # 0..1; full means ready.
    var gauge := 1.0
    var note := ""
    match shifter.state:
        GravityShifter.State.ACTIVE:
            state_text = "PULSE"
            color = Palette.ACCENT
            gauge = clampf(shifter.pulse_left() / maxf(gs_stats.pulse_duration, 0.01), 0.0, 1.0)
        GravityShifter.State.COOLDOWN:
            state_text = "COOLDOWN"
            color = Palette.MID
            gauge = 1.0 - clampf(shifter.cooldown_left / maxf(gs_stats.cooldown, 0.01), 0.0, 1.0)
            note = "%.1fS" % shifter.cooldown_left
        _:
            if shifter.locked:
                state_text = "OFF"
                color = Palette.MID
                gauge = 0.0
            elif shifter.battery < gs_stats.min_charge:
                state_text = "NO POWER"
                color = Palette.MID
                gauge = 0.0
    PixelFont.draw(self, Vector2(x + 6.0, y), "GS", Palette.LIGHT)
    PixelFont.draw(self, Vector2(x + 28.0, y), state_text, color)
    if note != "":
        PixelFont.draw_right(self, x + 144.0, y, note, Palette.MID)

    y += 16.0
    var bar := Rect2(x + 6.0, y, 138, 7)
    PixelArt.frame(self, bar, Palette.DIM)
    var inner := bar.grow(-2.0)
    draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * gauge), inner.size.y)), color)


func _draw_timer() -> void:
    var seconds := int(ceilf(game.time_left))
    var text := "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
    var color := Palette.ACCENT if seconds <= 0 else Palette.LIGHT
    if _clock_hit > 0.0 and fmod(_clock_hit, 0.3) > 0.15:
        color = Palette.RED
    PixelFont.draw_right(self, SCREEN.x - 8, 8, text, color, 2)
    if RunState.artifacts_total > 0:
        var found := "ARTIFACTS %d/%d" % [RunState.artifacts_found, RunState.artifacts_total]
        PixelFont.draw_right(self, SCREEN.x - 8, 28, found, Palette.MID)
    var planet := Planets.info(RunState.planet())
    var run := "%s %d/%d   SCORE %d" % [planet["name"], Planets.level_in_planet(RunState.level_index) + 1, int(planet["levels"]), RunState.run_score]
    PixelFont.draw_right(self, SCREEN.x - 8, 40, run, Palette.MID)
    PixelFont.draw_right(self, SCREEN.x - 8, 52, "SEED %d" % RunState.run_seed, Palette.DIM)


## map_level: 1 shows what was explored, 2 also the exit, 3 also the finds and the walls.
func _draw_minimap(map_level: int) -> void:
    var data := game.level_data
    var fog := game.fog
    var cell_size := Vector2(MAP_CELL, MAP_CELL)
    var frame := Rect2(0, 66, data.width() * MAP_CELL + 4, data.height() * MAP_CELL + 4)
    frame.position.x = SCREEN.x - 8 - frame.size.x
    _box(frame, Palette.DIM)
    var origin := frame.position + Vector2(2, 2)
    for cell: Vector2i in fog.seen:
        if data.is_floor(cell):
            draw_rect(Rect2(origin + Vector2(cell) * MAP_CELL, cell_size), Palette.DIM)
    if map_level >= 3:
        for cell: Vector2i in fog.seen:
            if data.is_floor(cell):
                _draw_map_walls(cell, origin)
    var blink := fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.5
    var exit_cell := data.exit_cell()
    if map_level >= 2 or fog.is_seen(exit_cell):
        draw_rect(Rect2(origin + Vector2(exit_cell) * MAP_CELL, cell_size), Palette.ACCENT)
    if map_level >= 3:
        for node in game.level.pickups.get_children():
            var pickup := node as Pickup
            if pickup != null and (pickup.kind == Pickup.Kind.ARTIFACT or pickup.kind == Pickup.Kind.UPGRADE or pickup.kind == Pickup.Kind.WEAPON):
                var cell := data.world_to_cell(pickup.global_position)
                draw_rect(Rect2(origin + Vector2(cell) * MAP_CELL + Vector2(1, 1), Vector2(2, 2)), Palette.LIGHT)
    if blink:
        var here := data.world_to_cell(game.astronaut.global_position)
        draw_rect(Rect2(origin + Vector2(here) * MAP_CELL, cell_size), Palette.WHITE)


func _draw_map_walls(cell: Vector2i, origin: Vector2) -> void:
    var at := origin + Vector2(cell) * MAP_CELL
    for side in map_walls(cell, game.level_data):
        var line := Rect2(at, Vector2(MAP_CELL, MAP_CELL))
        if side.x != 0:
            line.position.x += MAP_CELL if side.x > 0 else -1
            line.size.x = 1
        else:
            line.position.y += MAP_CELL if side.y > 0 else -1
            line.size.y = 1
        draw_rect(line, Palette.MID)


## The sides of a floor cell, as directions, that end at a wall.
static func map_walls(cell: Vector2i, data: LevelData) -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
        if not data.is_floor(cell + side):
            result.append(side)
    return result


## The face buttons as a diamond: lit while usable, dimmed while not, filled while in use.
func _draw_buttons() -> void:
    var shifter := game.shifter
    var gs_stats := RunState.gs_stats
    var stats := RunState.astronaut_stats
    var shield := game.astronaut.shield
    var weapon := game.astronaut.weapon
    var joypad := ButtonPrompts.joypad
    _hints_top = DIAMOND.y - DIAMOND_STEP - 17.0

    var pulse_ready := not shifter.locked and shifter.state == GravityShifter.State.READY and shifter.battery >= gs_stats.min_charge
    # 0..1 of the pulse button's ring.
    var charge := 0.0
    match shifter.state:
        GravityShifter.State.ACTIVE:
            charge = clampf(shifter.pulse_left() / maxf(gs_stats.pulse_duration, 0.01), 0.0, 1.0)
        GravityShifter.State.COOLDOWN:
            charge = 1.0 - clampf(shifter.cooldown_left / maxf(gs_stats.cooldown, 0.01), 0.0, 1.0)
        _:
            if not pulse_ready:
                charge = clampf(shifter.battery / maxf(gs_stats.min_charge, 0.01), 0.0, 1.0)
    var shield_ready := shield.available() and shield.charges() > 0 and shifter.battery >= stats.shield_cost and not shield.is_active()
    var armed := weapon.has_weapon()
    var next := weapon.next_id()
    var slots: Array[Dictionary] = [
        {"at": Vector2(0, -DIAMOND_STEP), "action": &"weapon_next", "label": Weapons.find(next).get("title", "") if next != "" else "",
                "color": Weapons.color(next) if next != "" else Palette.MID, "ready": next != "", "refused": weapon.switch_denied},
        {"at": Vector2(-DIAMOND_STEP, 0), "action": &"weapon", "label": weapon.title() if armed else "WEAPON",
                "color": Weapons.color(weapon.id) if armed else Palette.MID, "ready": armed, "refused": weapon.denied},
        {"at": Vector2(DIAMOND_STEP, 0), "action": &"shield", "label": "SHIELD", "color": Palette.LIGHT,
                "ready": shield_ready, "active": shield.is_active(), "refused": shield.denied},
        {"at": Vector2(0, DIAMOND_STEP), "action": &"gs_activate", "label": "PULSE", "color": Palette.ACCENT,
                "ready": pulse_ready, "active": shifter.is_active(), "refused": shifter.denied, "charge": charge},
    ]
    for slot in slots:
        var center: Vector2 = DIAMOND + slot["at"]
        var prompts := ButtonPrompts.prompts(slot["action"], joypad)
        if prompts.is_empty():
            continue
        var prompt: Dictionary = prompts[0]
        var ready: bool = slot.get("ready", false)
        var active: bool = slot.get("active", false)
        var refused: bool = slot.get("refused", 0.0) > 0.0 and fmod(slot.get("refused", 0.0), 0.1) > 0.05
        var color: Color = slot.get("color", Palette.DIM)
        var line := color if ready or active else Palette.DIM
        var text := Palette.WHITE if ready else Palette.DIM
        var fill := Color(Palette.VOID, 0.88)
        if active:
            fill = color
            text = Palette.VOID
        if refused:
            line = Palette.WHITE
            text = Palette.WHITE
        var size := Vector2(ButtonPrompts.width(prompt), ButtonPrompts.SIZE)
        var pos := (center - size / 2.0).round()
        if ready or active:
            ButtonPrompts.draw_ring(self, pos, prompt, 1.0, Color(color, 0.35))
        elif slot.get("charge", 0.0) > 0.0:
            ButtonPrompts.draw_ring(self, pos, prompt, slot["charge"], Palette.ACCENT)
        ButtonPrompts.draw(self, pos, prompt, line, text, fill)
        if slot.get("label", "") == "":
            continue
        var label_color := color if ready or active else Palette.DIM
        if refused:
            label_color = Palette.WHITE
        if slot["at"].x < 0.0:
            PixelFont.draw_right(self, pos.x - 4.0, center.y - 3.0, slot["label"], label_color)
        elif slot["at"].x > 0.0:
            PixelFont.draw(self, Vector2(pos.x + size.x + 4.0, center.y - 3.0), slot["label"], label_color)
        elif slot["at"].y < 0.0:
            PixelFont.draw_centered(self, center.x, pos.y - 10.0, slot["label"], label_color)
        else:
            PixelFont.draw_centered(self, center.x, pos.y + size.y + 3.0, slot["label"], label_color)


## The question of the next junction; null without one or with the preview off.
func _preview() -> Decision:
    if not RunState.astronaut_stats.decision_preview:
        return null
    return game.astronaut.upcoming


## Seconds into the build-up of a preview at which one arrow settles.
static func settle_time(build: float, row: int, index: int) -> float:
    return build * (0.25 + 0.75 * float((row * 5 + index * 3) % 7) / 6.0)


## The question at a junction, or its preview: dimmer and without the clock.
func _draw_choices(decision: Decision, preview: bool) -> void:
    var longest := 0
    for option in decision.options:
        longest = maxi(longest, (option["sequence"] as Array).size())
    # Behind the longest name of a way.
    var keys_x := 58.0
    var spoken := not preview or radio_visible()
    var head := _radio_rect().size if spoken else Vector2(PixelFont.width("JUNCTION AHEAD") + 24.0, 15.0)
    var width := maxf(maxf(keys_x + longest * 13.0 + 4.0, 78.0), head.x)
    var rect := Rect2(6, 6, width, head.y + 8 + decision.options.size() * 14)
    var line := Palette.DIM if preview else Palette.LIGHT
    _box(rect, line)
    if not spoken:
        PixelFont.draw(self, Vector2(12, 10), "JUNCTION AHEAD", Palette.MID)
    else:
        if not _radio_from_control:
            _draw_bubble_tail(rect, Palette.MID if preview else line)
        _draw_radio_line(rect)
    if not preview:
        var time_bar := Rect2(12, 5 + head.y, rect.size.x - 12, 3)
        draw_rect(time_bar, Palette.DIM)
        var left := clampf(decision.time_left / decision.duration, 0.0, 1.0)
        draw_rect(Rect2(time_bar.position, Vector2(roundf(time_bar.size.x * left), 3)), Palette.ACCENT)
    var build := RunState.astronaut_stats.preview_build_ms / 1000.0

    for row in decision.options.size():
        var option: Dictionary = decision.options[row]
        var sequence: Array = option["sequence"]
        var alive := decision.is_alive(option)
        var y := 13.0 + head.y + row * 14.0
        var name_color := Palette.LIGHT if alive else Palette.DIM
        # A direction key pressed ahead of the question lights its row.
        var lit: bool = preview and decision.flash > 0.0 and option["dir"] == decision.flash_dir
        if preview:
            name_color = Palette.WHITE if lit else Palette.MID
        if lit:
            draw_rect(Rect2(8, y - 2, rect.size.x - 4, 15), Color(Palette.ACCENT, 0.25))
        PixelFont.draw(self, Vector2(12, y + 2), _screen_name(option["dir"]), name_color)
        for i in sequence.size():
            var key := Rect2(keys_x + i * 13.0, y, 11, 11)
            var entered := not preview and alive and i < decision.entered.size()
            if entered:
                draw_rect(key, Palette.ACCENT)
            else:
                PixelArt.frame(self, key, (Palette.ACCENT if lit else Palette.MID) if preview else (Palette.LIGHT if alive else Palette.DIM))
            var arrow_color := Palette.VOID if entered else (Palette.WHITE if alive else Palette.DIM)
            if preview:
                arrow_color = Palette.WHITE if lit else Palette.LIGHT
            var glyph: Array = ARROWS[sequence[i]]
            if preview and decision.preview_age < settle_time(build, row, i):
                # Not settled yet.
                glyph = SCRAMBLE[(int(decision.preview_age / CRACKLE_INTERVAL) + row * 3 + i * 5) % SCRAMBLE.size()]
                arrow_color = Palette.MID
            PixelArt.stamp(self, key.position + Vector2(3, 3), glyph, arrow_color)


func _draw_bubble_tail(rect: Rect2, line: Color) -> void:
    var tail := PackedVector2Array([rect.end + Vector2(-14, -1), rect.end + Vector2(2, 9), rect.end + Vector2(-6, 9), rect.end + Vector2(12, 22)])
    draw_polyline(tail, line, 1.0)


## Room for the whole message, so the bubble does not grow while it comes in.
func _radio_width() -> float:
    var longest := 0
    for line in wrapped(_radio, RADIO_LINE):
        longest = maxi(longest, line.y)
    return PixelFont.width("W".repeat(longest)) + 12.0


func _radio_rect() -> Rect2:
    return Rect2(6, 6, _radio_width() + 12.0, 15.0 + (wrapped(_radio, RADIO_LINE).size() - 1) * RADIO_STEP)


## The message behind a small signal meter, both inside `box`.
func _draw_radio_line(box: Rect2) -> void:
    var x := box.position.x + 6.0
    var y := box.position.y + 4.0
    for bar in 3:
        var height := 3 + bar * 2
        var on := randf() > 0.25 + bar * 0.2
        draw_rect(Rect2(x + bar * 3, y + 7 - height, 2, height), Palette.ACCENT if on else Palette.METAL_DARK)
    # As written: the static mixes upper and lower case.
    var lines := wrapped(_radio, RADIO_LINE)
    for i in lines.size():
        PixelFont.draw(self, Vector2(x + 12.0, y + i * RADIO_STEP), _radio_shown.substr(lines[i].x, lines[i].y), Palette.WHITE, 1.0, true)


## Letter scale the tip starts at: 2, or 1 if it does not fit the screen doubled.
func _brief_pixel() -> int:
    return 2 if _brief_size(2).x <= SCREEN.x - 16.0 else 1


## The radio's box grown with the letters; frame and margin stay as thin.
func _brief_size(scale: int) -> Vector2:
    var corner := _radio_rect().size
    return Vector2((corner.x - 6.0) * scale + 6.0, (corner.y - 5.0) * scale + 5.0)


func _brief_rect() -> Rect2:
    var size := _brief_size(_brief_pixel())
    var corner := _radio_rect()
    return Rect2(((SCREEN - size) / 2.0).round().lerp(corner.position, _brief_slide).round(), size.lerp(corner.size, _brief_slide).round())


## The margin before the words stays 6 px at any size.
func _draw_briefing() -> void:
    var rect := _brief_rect()
    _box(rect, Palette.LIGHT)
    var zoom := lerpf(_brief_pixel(), 1.0, _brief_slide)
    draw_set_transform(rect.position + Vector2(6.0 * (1.0 - zoom), 0.0), 0.0, Vector2(zoom, zoom))
    _draw_radio_line(Rect2(Vector2.ZERO, rect.size))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if brief_ready():
        _draw_brief_prompt(rect)


func _draw_brief_prompt(tip_box: Rect2) -> void:
    var prompts := ButtonPrompts.prompts(&"gs_activate", ButtonPrompts.joypad)
    if prompts.is_empty():
        return
    var prompt: Dictionary = prompts[0]
    var button_width := ButtonPrompts.width(prompt)
    var size := Vector2(button_width + PixelFont.width(BRIEF_PROMPT) + 12.0, ButtonPrompts.SIZE + 6.0)
    var rect := Rect2(Vector2(roundf(tip_box.get_center().x - size.x / 2.0), tip_box.end.y + 4.0), size)
    _box(rect, Palette.ACCENT)
    ButtonPrompts.draw(self, rect.position + Vector2(3, 3), prompt, Palette.ACCENT, Palette.WHITE)
    PixelFont.draw(self, rect.position + Vector2(button_width + 7.0, 6.0), BRIEF_PROMPT, Palette.ACCENT)


func _draw_banner() -> void:
    var won := game.state == Game.State.WON
    var text: String = "EXIT REACHED" if won else LevelResult.CAUSES.get(game.lost_cause, "ASTRONAUT LOST")
    var width := PixelFont.width(text, 2) + 24.0
    _box(Rect2(roundf(320.0 - width / 2.0), 138, width, 28), Palette.ACCENT if won else Palette.LIGHT)
    PixelFont.draw_centered(self, 320, 145, text, Palette.ACCENT if won else Palette.WHITE, 2)
