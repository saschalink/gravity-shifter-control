class_name Main
extends Node
## The frame around the levels: story, title, results, warp, shop, tutorials
## and the screens that outlive a level.

enum State { TITLE, PLAYING, LEVEL_RESULT, RUN_OVER, SHOP, WARP, JOURNEY_END, HIGHSCORES, INTRO, SPLASH, PROLOGUE, TUTORIAL, TUTORIAL_END }

const GAME_SCENE := preload("res://game/game.tscn")
## Letters of a line on the warp card, and the most lines it may take.
const WARP_LINE := 50
const WARP_LINES := 3
const START_CHOICE := "START"
const HIGHSCORES_CHOICE := "LEADERBOARD"
const CONTROLS_CHOICE := "CONTROLS | TUTORIAL"
const INTRO_CHOICE := "INTRO"
const QUIT_CHOICE := "QUIT GAME"
const RESET_CHOICE := "RESET ASTRONAUT"
const RESET_SURE := "SURE?"
const DEPART_CHOICE := "DEPART FROM"
## Seconds.
const FADE_TIME := 0.3
## Seconds between the end of a level and its result screen.
const RESULT_DELAY := 1.0
## The refill on the result card: seconds it waits, then seconds it takes.
const HEAL_DELAY := 0.4
const HEAL_TIME := 1.2

static var story_at_start := true

## Levels played in turn instead of generated ones.
var fixed_levels: Array[LevelData] = []
var state := State.TITLE
var game: Game

var _new_entry: ScoreEntry
var _title_code := TitleCode.new()
var _shift_guard := ShiftGuard.new()
var _reset_asked := false
## An id of Tutorials.LIST.
var _tutorial := ""
var _lesson_index := 0
var _result: LevelResult
var _result_delay := 0.0
## Below 0 the refill waits, 0..1 it runs, 1 it is done.
var _heal_phase := -1.0
var _heal_result: LevelResult
var _heal_ticks := 0
## Lines of the result card that change during the refill.
var _time_line := {}
var _hp_line := {}

@onready var screen: MenuScreen = $ScreenLayer/MenuScreen
@onready var shop: ShopScreen = $ScreenLayer/ShopScreen
@onready var pause_menu: PauseMenu = $ScreenLayer/PauseMenu
@onready var controls_screen: ControlsScreen = $ScreenLayer/ControlsScreen
@onready var field_guide: FieldGuide = $ScreenLayer/FieldGuide
@onready var highscore_screen: HighscoreScreen = $ScreenLayer/HighscoreScreen
@onready var prologue: Prologue = $ScreenLayer/Prologue
@onready var intro: ComicIntro = $ScreenLayer/ComicIntro
@onready var splash: Splash = $ScreenLayer/Splash
@onready var tuning_panel: TuningPanel = $TuningLayer/TuningPanel
@onready var fade: ColorRect = $FadeLayer/Fade

var _fade_tween: Tween


func _ready() -> void:
    shop.launch_requested.connect(_on_shop_launch)
    pause_menu.chosen.connect(_on_pause_chosen)
    pause_menu.visibility_changed.connect(_sync_pause)
    tuning_panel.visibility_changed.connect(_sync_pause)
    highscore_screen.closed.connect(show_title)
    controls_screen.tutorial_chosen.connect(start_tutorial)
    prologue.finished.connect(show_comic)
    prologue.skipped.connect(show_title)
    intro.finished.connect(show_title)
    splash.finished.connect(_on_splash_finished)
    ButtonPrompts.joypad = not Input.get_connected_joypads().is_empty()
    if Splash.enabled:
        state = State.SPLASH
        splash.open()
    else:
        _on_splash_finished()


func _on_splash_finished() -> void:
    if story_at_start:
        show_intro()
    else:
        show_title()


## At exit the static cache would be reported as leaked objects.
func _exit_tree() -> void:
    Art.clear()


## The index is also the difficulty.
func level_for(index: int) -> LevelData:
    if not fixed_levels.is_empty():
        return fixed_levels[index % fixed_levels.size()]
    var generated := LevelGenerator.generate(RunState.level_seed(), index, RunState.pace())
    # Should not happen; an easier level of the same seed then stands in.
    var easier := index
    while generated == null and easier > 0:
        easier -= 1
        push_warning("Level generation failed for seed %d, trying difficulty %d." % [RunState.level_seed(), easier])
        generated = LevelGenerator.generate(RunState.level_seed(), easier, RunState.pace())
    if generated != null:
        generated.title = Planets.title(index)
    return generated


func _fade_in() -> void:
    if _fade_tween != null:
        _fade_tween.kill()
    fade.color.a = 1.0
    _fade_tween = create_tween()
    _fade_tween.tween_property(fade, "color:a", 0.0, FADE_TIME)


## The story: the words on the monitor, then the comic.
func show_intro() -> void:
    if prologue.paragraphs().is_empty():
        show_comic()
        return
    _leave_for_story()
    intro.close()
    state = State.PROLOGUE
    prologue.open()


func show_comic() -> void:
    _leave_for_story()
    prologue.close()
    state = State.INTRO
    intro.open()


func _leave_for_story() -> void:
    _remove_game()
    shop.close()
    highscore_screen.close()
    screen.close()


func show_title() -> void:
    _remove_game()
    shop.close()
    highscore_screen.close()
    prologue.close()
    intro.close()
    _fade_in()
    state = State.TITLE
    _reset_asked = false
    var lines: Array[Dictionary] = []
    if SaveGame.runs > 0:
        lines.append(MenuScreen.line("BEST SCORE", str(SaveGame.best_score)))
        var furthest := "EARTH" if SaveGame.planet_reached >= Planets.last() else Planets.title(maxi(SaveGame.best_level - 1, 0))
        lines.append(MenuScreen.line("FURTHEST", furthest))
        lines.append(MenuScreen.line("POINTS", str(SaveGame.points)))
    screen.open(MenuScreen.Style.TITLE, "GRAVITY SHIFTER\nCONTROL", lines, KeyHints.line([KeyHints.up_down(), KeyHints.confirm("OK")]), Palette.WHITE)
    _show_title_choices()
    screen.cursor = screen.choices.find(START_CHOICE)


## No QUIT GAME in a browser: the game cannot close its page.
func _title_choices() -> Array[String]:
    var choices: Array[String] = [INTRO_CHOICE, START_CHOICE]
    if SaveGame.planet_reached > 0:
        choices.append(DEPART_CHOICE)
    choices.append(CONTROLS_CHOICE)
    choices.append(HIGHSCORES_CHOICE)
    if SaveGame.has_gear():
        choices.append(RESET_CHOICE)
    if not OS.has_feature("web"):
        choices.append(QUIT_CHOICE)
    return choices


func _show_title_choices() -> void:
    screen.choices = _title_choices()
    screen.values = {}
    if _reset_asked:
        screen.values[RESET_CHOICE] = MenuScreen.value(RESET_SURE, false, false)
    if screen.choices.has(DEPART_CHOICE):
        var at := SaveGame.departure
        screen.values[DEPART_CHOICE] = MenuScreen.value(Planets.info(at)["name"], at > 0, at < _last_departure())


## The last planet reached, but not Earth.
func _last_departure() -> int:
    return mini(SaveGame.planet_reached, Planets.last() - 1)


## The first confirm asks, the second one resets.
func _confirm_reset() -> void:
    if not _reset_asked:
        _reset_asked = true
        _show_title_choices()
        return
    SaveGame.reset_astronaut()
    show_title()


func _take_back_reset() -> void:
    if _reset_asked:
        _reset_asked = false
        _show_title_choices()


func show_highscores() -> void:
    _show_highscore_screen()
    highscore_screen.open_board()


func _show_name_entry() -> void:
    _show_highscore_screen()
    highscore_screen.open_entry(_new_entry)
    _new_entry = null


func _show_highscore_screen() -> void:
    _remove_game()
    screen.close()
    state = State.HIGHSCORES
    _fade_in()


func show_shop(mode: ShopScreen.Mode = ShopScreen.Mode.BETWEEN_RUNS) -> void:
    _remove_game()
    screen.close()
    state = State.SHOP
    shop.open(mode)
    _fade_in()


func _on_shop_launch() -> void:
    if shop.mode == ShopScreen.Mode.WARP:
        RunState.advance_level()
        start_level()
    else:
        start_run()


func start_run() -> void:
    RunState.begin_run()
    start_level()


func retry_level() -> void:
    RunState.add_stat("retries")
    start_level()


func start_level() -> void:
    _remove_game()
    _result = null
    game = GAME_SCENE.instantiate()
    game.level_data = level_for(RunState.level_index)
    game.finished.connect(_on_game_finished)
    add_child(game)
    move_child(game, 0)
    screen.close()
    shop.close()
    state = State.PLAYING
    _fade_in()


func _remove_game() -> void:
    pause_menu.close()
    if game != null:
        remove_child(game)
        game.queue_free()
        game = null
    # The level may have been a lesson of the tutorial.
    RunState.end_lesson()


# --- tutorials ---

## A tutorial without lessons opens the field guide.
func start_tutorial(id: String) -> void:
    if Tutorials.find(id).is_empty():
        return
    if Tutorials.lesson_count(id) == 0:
        field_guide.open()
        SaveGame.note_tutorial_done(id)
        return
    _tutorial = id
    _start_lesson(0)


func _start_lesson(index: int) -> void:
    var lesson := Tutorials.lesson(_tutorial, index)
    if lesson == null:
        show_tutorials()
        return
    _lesson_index = index
    _remove_game()
    controls_screen.close()
    field_guide.close()
    screen.close()
    RunState.begin_lesson(lesson.upgrades(), lesson.values())
    game = GAME_SCENE.instantiate()
    game.level_data = lesson.level()
    game.lesson = lesson
    lesson.done.connect(_on_lesson_done)
    add_child(game)
    move_child(game, 0)
    state = State.TUTORIAL
    _fade_in()


func _on_lesson_done() -> void:
    var lesson := game.lesson
    var last := _lesson_index + 1 >= Tutorials.lesson_count(_tutorial)
    game.stand_still()
    state = State.TUTORIAL_END
    if last:
        SaveGame.note_tutorial_done(_tutorial)
    Sfx.play(&"buy")
    screen.open(MenuScreen.Style.CARD, "%s - DONE" % lesson.title(), lesson.outro(),
            KeyHints.line([KeyHints.confirm("TUTORIALS" if last else "NEXT PART")]), Palette.ACCENT)


## Back to the tutorial page, with the title under it.
func show_tutorials() -> void:
    show_title()
    screen.cursor = screen.choices.find(CONTROLS_CHOICE)
    controls_screen.open(true, ControlsScreen.Page.TUTORIAL)
    controls_screen.select(_tutorial)


func _on_game_finished(result: LevelResult) -> void:
    _result = result
    _result_delay = RESULT_DELAY


func _process(delta: float) -> void:
    _shift_guard.sync()
    if state == State.PLAYING and _result != null and not get_tree().paused:
        _result_delay -= delta
        if _result_delay <= 0.0:
            _show_result()
    elif state == State.LEVEL_RESULT and _heal_running() and screen.is_complete():
        _heal_phase = minf(_heal_phase + delta / HEAL_TIME, 1.0)
        _show_heal(clampf(_heal_phase, 0.0, 1.0))


func _heal_running() -> bool:
    return _heal_result != null and _heal_phase < 1.0


## The card at one moment of the refill, with a tick for every quarter heart.
func _show_heal(phase: float) -> void:
    var result := _heal_result
    var shown_time := lerpf(result.time_left, result.time_kept(), phase)
    var healed := result.healed() * phase
    _time_line["left"] = "TIME LEFT %s" % _clock(shown_time)
    _time_line["right"] = "+%d" % result.points_for_time(shown_time)
    _hp_line["hearts"] = result.hp + healed
    var quarters := int(healed * 4.0)
    if quarters > _heal_ticks:
        _heal_ticks = quarters
        Sfx.play(&"buy")


func _finish_heal() -> void:
    if _heal_running():
        _heal_phase = 1.0
        _show_heal(1.0)


static func _clock(seconds: float) -> String:
    var whole := int(seconds)
    return "%d:%02d" % [floori(whole / 60.0), whole % 60]


func _show_result() -> void:
    var result := _result
    _result = null
    RunState.record(result)
    game.stand_still()
    if result.won:
        state = State.LEVEL_RESULT
        _heal_result = result if result.healed() > 0.0 else null
        _heal_phase = -HEAL_DELAY / HEAL_TIME
        _heal_ticks = 0
        var last := Planets.is_last_in_planet(result.level_index)
        screen.open(MenuScreen.Style.CARD, "%s CLEAR" % Planets.title(result.level_index),
                _result_lines(result), KeyHints.line([KeyHints.confirm("WARP" if last else "NEXT LEVEL")]), Palette.ACCENT)
    else:
        _show_run_over(result, "ASTRONAUT LOST")


func _show_warp() -> void:
    var here := RunState.planet()
    var next := here + 1
    SaveGame.reach_planet(next)
    RunState.bank()
    state = State.WARP
    Sfx.play(&"warp")
    var info := Planets.info(next)
    var pace_now := Planets.pace_of(Planets.first_level(here))
    var pace_next := Planets.pace_of(Planets.first_level(next))
    var said: Variant = RunState.warp_lines.pick(Radio.wordings_of("warp", Planets.first_level(next)))
    var lines: Array[Dictionary] = [
        MenuScreen.line("%s CLEARED" % Planets.info(here)["name"], "", Palette.LIGHT),
        MenuScreen.line("NEXT STOP", info["name"], Palette.WHITE, 2, 8),
        MenuScreen.line("%d LEVELS" % int(info["levels"]), "PACE +%d%%" % roundi((pace_next / pace_now - 1.0) * 100.0), Palette.LIGHT, 1, 8),
    ]
    var said_lines := warp_lines_of(said if said != null else "")
    for i in said_lines.size():
        lines.append(MenuScreen.line(said_lines[i], "", Palette.MID, 1, 8 if i == 0 else 0))
    lines.append_array([
        MenuScreen.line("CHECKPOINT SAVED", "", Palette.ACCENT, 1, 8),
        MenuScreen.line("RUNS MAY DEPART FROM %s" % info["name"], "", Palette.MID),
        MenuScreen.line("POINTS BANKED", str(SaveGame.points), Palette.LIGHT, 1, 8),
    ])
    screen.open(MenuScreen.Style.CARD, "WARP TO %s" % info["name"], lines, KeyHints.line([KeyHints.confirm("WARP")]), info["color"])
    screen.show_journey(here, next)


static func warp_lines_of(text: String) -> PackedStringArray:
    return Lesson.lines_of(text, WARP_LINE)


func _show_journey_complete() -> void:
    SaveGame.reach_planet(Planets.last())
    state = State.JOURNEY_END
    Sfx.play(&"warp")
    var new_best := RunState.end_run()
    _new_entry = RunState.score_entry()
    var info := Planets.info(Planets.last())
    var lines: Array[Dictionary] = [
        MenuScreen.line("JOURNEY COMPLETE", "", Palette.LIGHT),
        MenuScreen.line("LEVELS CLEARED", str(RunState.levels_cleared), Palette.LIGHT, 1, 8),
        MenuScreen.line("RUN SCORE", str(RunState.run_score), Palette.WHITE, 2, 8),
    ]
    if new_best:
        lines.append(MenuScreen.line("NEW BEST!", "", Palette.ACCENT, 2, 4))
    # No "points banked" here: they end with the line on the board.
    _add_items_lost(lines)
    lines.append(MenuScreen.line("TO BE CONTINUED...", "", Palette.MID, 1, 8))
    screen.open(MenuScreen.Style.CARD, "%s REACHED" % info["name"], lines, KeyHints.line([KeyHints.confirm("ENTER YOUR NAME")]), info["color"])
    screen.show_journey(Planets.last(), Planets.last())


func _show_run_over(result: LevelResult, title: String) -> void:
    state = State.RUN_OVER
    var new_best := RunState.end_run()
    screen.open(MenuScreen.Style.CARD, title, _run_over_lines(result, new_best), KeyHints.line([KeyHints.confirm("CONTINUE")]), Palette.WHITE)


# --- pause menu ---

## Only while the level is undecided.
func can_pause() -> bool:
    return state == State.PLAYING and game != null and game.state == Game.State.PLAYING and _result == null


func open_pause() -> void:
    if can_pause():
        Sfx.play(&"menu_back")
        pause_menu.open()


func close_pause() -> void:
    pause_menu.close()
    if game != null:
        # The button that closed the menu must not fire a pulse.
        game.shifter.lock_input()


func _sync_pause() -> void:
    get_tree().paused = tuning_panel.visible or pause_menu.visible


func _on_pause_chosen(id: StringName) -> void:
    match id:
        &"resume":
            close_pause()
        &"controls":
            controls_screen.open()
        &"retry":
            retry_level()
        &"end_run":
            var result := _abandon_level()
            pause_menu.close()
            game.stand_still()
            _show_run_over(result, "RUN ENDED")
        &"quit":
            _abandon_level()
            RunState.end_run()
            get_tree().quit()


## Books the level as given up: it earns no points.
func _abandon_level() -> LevelResult:
    var result := game.make_result()
    result.cause = "abandoned"
    RunState.record(result)
    return result


## The time line and the hearts line are kept: the refill changes them.
func _result_lines(result: LevelResult) -> Array[Dictionary]:
    _time_line = MenuScreen.line("TIME LEFT %s" % _clock(result.time_left), "+%d" % result.points_for_time(result.time_left))
    _hp_line = MenuScreen.hearts_line("HP", result.hp, result.max_hp, "+%d" % result.hp_points())
    var lines: Array[Dictionary] = [
        MenuScreen.line("LEVEL CLEAR", "+%d" % result.clear_points()),
        _time_line,
        _hp_line,
        MenuScreen.line("OXYGEN %d%%" % roundi(result.oxygen_ratio * 100.0), "+%d" % result.oxygen_points()),
        MenuScreen.line("ARTIFACTS %d/%d" % [result.artifacts_found, result.artifacts_total], "+%d" % result.artifact_points()),
        MenuScreen.line("EXPLORED %d%%" % roundi(result.explored_ratio * 100.0), "+%d" % result.explore_points()),
    ]
    if result.enemies_total > 0:
        lines.append(MenuScreen.line("ENEMIES %d/%d" % [result.enemies_killed, result.enemies_total], "+%d" % result.kill_points()))
    if result.shield_total > 0:
        lines.append(MenuScreen.line("SHIELD LEFT %d/%d" % [result.shield_left, result.shield_total], "+%d" % result.shield_points()))
    lines.append(MenuScreen.line("LEVEL SCORE", str(result.total()), Palette.WHITE, 2, 8))
    lines.append(MenuScreen.line("GRADE", result.grade(), Palette.ACCENT, 3, 4))
    lines.append(MenuScreen.line("RUN SCORE", str(RunState.run_score), Palette.MID, 1, 8))
    return lines


func _run_over_lines(result: LevelResult, new_best: bool) -> Array[Dictionary]:
    var lines: Array[Dictionary] = [
        MenuScreen.line(result.cause_text(), "", Palette.LIGHT),
        MenuScreen.line("REACHED", Planets.title(result.level_index), Palette.LIGHT, 1, 8),
        MenuScreen.line("LEVELS CLEARED", str(RunState.levels_cleared)),
        MenuScreen.line("ARTIFACTS AND KILLS THIS LEVEL", "+%d" % result.total()),
        MenuScreen.line("RUN SCORE", str(RunState.run_score), Palette.WHITE, 2, 8),
    ]
    if new_best:
        lines.append(MenuScreen.line("NEW BEST!", "", Palette.ACCENT, 2, 4))
    lines.append(MenuScreen.line("POINTS BANKED", str(SaveGame.points), Palette.MID, 1, 8))
    _add_items_lost(lines)
    lines.append(MenuScreen.blinking_line(HighscoreScreen.hint_text(), Palette.ACCENT, 8))
    return lines


func _add_items_lost(lines: Array[Dictionary]) -> void:
    if RunState.items_lost > 0:
        lines.append(MenuScreen.line("FOUND ITEMS LOST", str(RunState.items_lost)))


func _toggle_tuning() -> void:
    tuning_panel.toggle()
    if state == State.TITLE and not tuning_panel.visible:
        # The save game may have been changed in the panel.
        show_title()
    get_viewport().set_input_as_handled()


## True when the menu must not see this event.
func _feed_title_code(event: InputEvent) -> bool:
    if state != State.TITLE or tuning_panel.visible or controls_screen.visible or field_guide.visible:
        return false
    match _title_code.feed(event):
        TitleCode.Feed.DONE:
            Sfx.play(&"menu_okay")
            _toggle_tuning()
            return true
        TitleCode.Feed.TAKEN:
            get_viewport().set_input_as_handled()
            return true
    return false


func _input(event: InputEvent) -> void:
    _shift_guard.feed(event)
    ButtonPrompts.note(event)
    if _feed_title_code(event):
        return
    if tuning_panel.visible and event.is_action_pressed(&"pause"):
        _toggle_tuning()
    elif tuning_panel.visible:
        return
    elif field_guide.visible:
        # Over the controls screen.
        if field_guide.handle_input(event):
            get_viewport().set_input_as_handled()
    elif controls_screen.visible:
        # Over the pause menu or the title.
        if controls_screen.handle_input(event):
            get_viewport().set_input_as_handled()
            if game != null:
                game.shifter.lock_input()
    elif pause_menu.visible:
        if event.is_action_pressed(&"pause"):
            close_pause()
            get_viewport().set_input_as_handled()
        elif pause_menu.handle_input(event):
            get_viewport().set_input_as_handled()
    elif state == State.HIGHSCORES:
        if highscore_screen.handle_input(event):
            get_viewport().set_input_as_handled()
    elif state == State.PROLOGUE:
        if prologue.handle_input(event):
            get_viewport().set_input_as_handled()
    elif state == State.INTRO:
        if intro.handle_input(event):
            get_viewport().set_input_as_handled()
    elif state == State.SPLASH:
        if splash.handle_input(event):
            get_viewport().set_input_as_handled()
    elif (state == State.TUTORIAL or state == State.TUTORIAL_END) and event.is_action_pressed(&"pause"):
        # A lesson has no pause menu: the pause button leaves it.
        get_viewport().set_input_as_handled()
        Sfx.play(&"menu_back")
        show_tutorials()
    elif state == State.TUTORIAL:
        # Everything else is the lesson's and the level's.
        pass
    elif event.is_action_pressed(&"pause"):
        get_viewport().set_input_as_handled()
        if state == State.SHOP:
            # Leaving the shop of a warp ends the run: it asks first.
            if shop.leave():
                if shop.mode == ShopScreen.Mode.WARP:
                    RunState.end_run()
                show_title()
        else:
            open_pause()
    elif state == State.SHOP:
        if shop.handle_input(event):
            get_viewport().set_input_as_handled()
    elif event.is_action_pressed(&"restart") and state == State.PLAYING and RunState.world_stats.retry_level:
        retry_level()
    elif state == State.TITLE and (event.is_action_pressed(&"decide_up") or event.is_action_pressed(&"decide_down")):
        _take_back_reset()
        get_viewport().set_input_as_handled()
        screen.move(-1 if event.is_action_pressed(&"decide_up") else 1)
    elif state == State.TITLE and _on_departure() and (event.is_action_pressed(&"decide_left") or event.is_action_pressed(&"decide_right")):
        get_viewport().set_input_as_handled()
        _step_departure(-1 if event.is_action_pressed(&"decide_left") else 1)
    elif state != State.PLAYING and (event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept")):
        get_viewport().set_input_as_handled()
        # A press during the reveal shows everything at once, the refill too.
        if screen.confirm():
            _leave_screen()
        else:
            _finish_heal()


func _on_departure() -> bool:
    return screen.choices[screen.cursor] == DEPART_CHOICE


func _step_departure(step: int) -> void:
    var next := clampi(SaveGame.departure + step, 0, _last_departure())
    if next == SaveGame.departure:
        Sfx.play(&"deny")
        return
    SaveGame.set_departure(next)
    _show_title_choices()
    Sfx.play(&"menu_move")


func _leave_screen() -> void:
    # Confirm on the planet to depart from picks the next one.
    if state == State.TITLE and _on_departure():
        _step_departure(1)
        return
    Sfx.play(&"menu_okay")
    _heal_result = null
    match state:
        State.TITLE:
            if screen.choices[screen.cursor] == QUIT_CHOICE:
                get_tree().quit()
            elif screen.choices[screen.cursor] == CONTROLS_CHOICE:
                controls_screen.open(true)
            elif screen.choices[screen.cursor] == HIGHSCORES_CHOICE:
                show_highscores()
            elif screen.choices[screen.cursor] == INTRO_CHOICE:
                show_intro()
            elif screen.choices[screen.cursor] == RESET_CHOICE:
                _confirm_reset()
            # Nothing to spend before the first run.
            elif SaveGame.runs > 0:
                show_shop()
            else:
                start_run()
        State.LEVEL_RESULT:
            if not Planets.is_last_in_planet(RunState.level_index):
                RunState.advance_level()
                start_level()
            elif Planets.is_journey_complete(RunState.level_index + 1):
                _show_journey_complete()
            else:
                _show_warp()
        State.WARP:
            RunState.refill()
            show_shop(ShopScreen.Mode.WARP)
        State.RUN_OVER:
            show_title()
        State.JOURNEY_END:
            _show_name_entry()
        State.TUTORIAL_END:
            if _lesson_index + 1 < Tutorials.lesson_count(_tutorial):
                _start_lesson(_lesson_index + 1)
            else:
                show_tutorials()
