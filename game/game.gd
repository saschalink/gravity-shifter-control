class_name Game
extends Node2D
## One run through one level.

signal finished(result: LevelResult)

enum State { PLAYING, WON, LOST }

@export var level_data: LevelData

## The lesson of the tutorial this level is the scene of; null in a run.
var lesson: Lesson
var state := State.PLAYING
## Seconds, for the rating; running out does not end the run.
var time_left := 0.0
var lost_cause := ""
## Seconds; INF until the button takes the tip away.
var briefing_left := 0.0

@onready var ambient: CanvasModulate = $Ambient
@onready var level: Level = $Level
@onready var fog: Fog = $Fog
@onready var navigator: Navigator = $Navigator
@onready var astronaut: Astronaut = $Astronaut
@onready var field: GravityField = $GravityField
@onready var view: WorldView = $WorldView
@onready var jamming: Jamming = $Jamming
@onready var controls: TurnControls = $Controls
@onready var shifter: GravityShifter = $DomeLayer/GravityShifter
@onready var hud: Hud = $HudLayer/Hud


func _ready() -> void:
    # Run on its own (without Main) the scene has no level yet.
    if level_data == null:
        level_data = LevelGenerator.generate(RunState.level_seed(), 0)
    RunState.begin_level()
    RunState.artifacts_total = level_data.count_objects("a")
    RunState.enemies_total = 0
    for symbol in "dgji":
        RunState.enemies_total += level_data.count_objects(symbol)
    time_left = level_data.time_limit * (1.0 + RunState.astronaut_stats.time_bonus)
    _paint_planet(RunState.planet())
    level.build(level_data)
    fog.setup(level_data)
    navigator.setup(level_data, astronaut)
    shifter.field = field
    shifter.anchor = astronaut
    astronaut.shield.shifter = shifter
    view.camera = astronaut.get_node("Camera2D")
    field.modifiers.append(jamming)
    controls.setup(self)
    hud.game = self
    Events.exit_reached.connect(_on_exit_reached)
    Events.astronaut_died.connect(_on_astronaut_died)
    Events.decision_resolved.connect(_on_decision_resolved)
    astronaut.place(level_data)
    if lesson != null:
        $HudLayer.add_child(lesson)
        lesson.begin(self)
        _look()
        return
    briefing_left = hud.brief(Briefing.pick(level_data, RunState.astronaut_stats.map_level, RunState.level_index))
    if briefing_left > 0.0:
        hold_level(true)
    else:
        astronaut.start(level_data)
    _look()


func _physics_process(delta: float) -> void:
    if state == State.PLAYING and briefing_left > 0.0:
        briefing_left -= delta
        if briefing_left <= 0.0:
            hold_level(false)
            astronaut.start(level_data)
    elif state == State.PLAYING:
        time_left = maxf(time_left - delta, 0.0)
        RunState.elapsed += delta
        RunState.add_stat("time", delta)
    shifter.control_sign = -1.0 if jamming.is_active(Jamming.Effect.REVERSE_CONTROLS) else 1.0
    _look()


func _unhandled_input(event: InputEvent) -> void:
    if lesson != null or not hud.brief_ready():
        return
    if event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept"):
        get_viewport().set_input_as_handled()
        briefing_left = hud.dismiss_brief()


func hold_level(held: bool) -> void:
    var mode := Node.PROCESS_MODE_DISABLED if held else Node.PROCESS_MODE_INHERIT
    for node: Node in [level.enemies, shifter, astronaut.weapon, astronaut.shield, navigator]:
        node.process_mode = mode


## Lasting sounds end here: nothing else switches them off behind a card.
func stand_still() -> void:
    shifter.deactivate()
    Sfx.breathe(&"")
    Sfx.hush()
    process_mode = Node.PROCESS_MODE_DISABLED


func _paint_planet(planet: int) -> void:
    ambient.color = Planets.info(planet)["ambient"]
    level.floor_tint = Planets.floor_tint(planet)
    level.rock_tint = Planets.rock_tint(planet)
    fog.rock_tint = level.rock_tint


## Lifts the fog where the lamp of the astronaut shines.
func _look() -> void:
    if RunState.world_stats.fog:
        fog.look(astronaut.global_position, RunState.astronaut_stats.sight_radius, astronaut.beam_direction())
    else:
        fog.reveal_all()


func _on_decision_resolved(decision: Decision, _by_player: bool) -> void:
    if state == State.PLAYING:
        time_left = maxf(time_left - RunState.astronaut_stats.decision_penalty(decision.outcome), 0.0)


func _on_exit_reached() -> void:
    if state == State.PLAYING:
        state = State.WON
        finished.emit(make_result())


func _on_astronaut_died(cause: String) -> void:
    if state == State.PLAYING:
        state = State.LOST
        lost_cause = cause
        finished.emit(make_result())


func make_result() -> LevelResult:
    var stats := RunState.astronaut_stats
    var result := LevelResult.new()
    result.level_index = RunState.level_index
    result.won = state == State.WON
    result.cause = lost_cause
    result.elapsed = RunState.elapsed
    result.time_left = time_left
    result.time_limit = level_data.time_limit
    result.points_per_second = RunState.world_stats.time_points
    result.hp = astronaut.health.hp
    result.max_hp = stats.max_hp
    result.heal_seconds = stats.heal_seconds
    result.rest_heal = stats.rest_heal
    result.oxygen = astronaut.oxygen
    result.battery = shifter.battery
    result.weapons = astronaut.weapon.stock()
    result.oxygen_ratio = clampf(astronaut.oxygen / stats.max_oxygen, 0.0, 1.0)
    result.artifacts_found = RunState.artifacts_found
    result.artifacts_total = RunState.artifacts_total
    result.enemies_killed = RunState.enemies_killed
    result.enemies_total = RunState.enemies_total
    result.shield_left = astronaut.shield.charges()
    result.shield_total = stats.shield_charges
    result.explored_ratio = fog.explored_ratio()
    return result
