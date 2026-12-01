class_name LessonWalk
extends Lesson
## Tutorial about the walk, in a corridor that runs round a square.

const RIGHT := Vector2i(1, 0)
const TERRAIN := [
    "#########",
    "#.S.....#",
    "#.#####.#",
    "#.#####.#",
    "#.#####.#",
    "#.#####.#",
    "#.#####.#",
    "#.......#",
    "#########",
]
const CRATE := preload("res://game/props/crate.tscn")
## Cells ahead of the astronaut.
const EXIT_AHEAD := 3
## Factor on the walk speed that counts as sped up, and seconds of it.
const BOOST := 1.15
const BOOST_TIME := 1.5
const CRATE_ROW := 3
## px beside the middle of the corridor.
const JAMMER_ASIDE := 16.0
## The weapon, and the cells ahead at which the two jammers wait for it.
const WEAPON := "seeker"
const TARGETS_AHEAD: Array[int] = [3, 5]
## Levels of the shield upgrade, one charge each.
const SHIELDS := 3
## Aggro radius of the drifter in px: the whole square.
const HUNTS_FROM := 2000.0
## Seconds.
const DRILL_WORTH_A_WORD := 0.5
## kind:
##   "pass"   get `beyond` cells past what is spawned `ahead` cells ahead,
##            unharmed unless "rough", without drilling if "no_drill"
##   "boost"  speed the astronaut up
##   "fend"   keep a creature off for `time` seconds
##   "shield" defeat the creature within `time` seconds
##   "jam"    walk past a jammer, which stays
##   "shoot"  destroy the jammers within `time` seconds
## no_pulse: the shifter is locked. spawn: see _spawn. harm: said after a
## failed try. button: the action whose button stands for %s in the text.
const STEPS := [
    {"kind": "pass", "spawn": "crate", "ahead": 3, "rough": true, "no_pulse": true,
            "text": "A CRATE BLOCKS THE PATH. THE ASTRONAUT CAN DRILL THROUGH, BUT IT SLOWS THEM DOWN.\nJUST WATCH THIS ONE."},
    {"kind": "pass", "spawn": "crates", "ahead": 5, "rough": true, "no_drill": true,
            "text": "MORE CRATES. PULL THEM ASIDE OR SMASH THEM. THAT IS FASTER THAN DRILLING.\nCLEAR THE PATH BEFORE THE ASTRONAUT GETS THERE.",
            "harm": "DRILLING COSTS TIME. CLEAR THE PATH EARLIER."},
    {"kind": "pass", "spawn": "mine", "ahead": 4,
            "text": "A MINE. ITS FUSE TRIGGERS ON PROXIMITY OR MOVEMENT.\nPULL IT AWAY EARLY AND KEEP YOUR DISTANCE.",
            "harm": "TOO CLOSE TO THE BLAST. MOVE MINES EARLIER AND AWAY FROM THE ASTRONAUT."},
    {"kind": "boost",
            "text": "PULSES DO NOT MOVE THE ASTRONAUT, BUT PULLING ALONG THE PATH ADDS UP TO +40% SPEED.\nACCELERATE THE ASTRONAUT."},
    {"kind": "pass", "spawn": "guard", "ahead": 5, "beyond": 4,
            "text": "A GUARD PATROLS THIS AREA. IT BITES. IT IS HEAVY AND RESISTS PULSES.\nDRAG IT TO A WALL AND SLIP PAST.",
            "harm": "BITTEN. KEEP PULLING THE GUARD AWAY UNTIL THE ASTRONAUT HAS PASSED."},
    {"kind": "fend", "spawn": "drifter", "ahead": 4, "time": 20.0,
            "text": "A RED DRIFTER HUNTS AND BITES. YOU CAN SMASH IT INTO A WALL.\nKEEP IT AWAY USING THE SHIFTER.",
            "harm": "BITTEN. PULL THE DRIFTER AWAY FROM THE ASTRONAUT."},
    {"kind": "shield", "spawn": "drifter", "ahead": 4, "time": 60.0, "button": &"shield",
            "text": "YOU HAVE A SHIELD WITH THREE CHARGES. {%s} RAISES IT TO REPEL AND HURT NEARBY ENEMIES.\nLET THE DRIFTER COME AND DEFEAT IT.",
            "harm": "THAT'S ENOUGH FOR NOW. TIME TWO SHIELDS TO FINISH IT."},
    {"kind": "jam", "spawn": "jammer_reverse", "ahead": 4,
            "text": "A JAMMER JAMS YOUR SIGNAL. INSIDE ITS RING, SHIFTER CONTROLS ARE REVERSED.\nTEST IT AS THE ASTRONAUT PASSES."},
    {"kind": "jam", "spawn": "jammer_invert", "ahead": 4,
            "text": "A DIFFERENT JAMMER INVERTS THE PULSE. IT PUSHES INSTEAD OF PULLING.\nTEST THIS ONE TOO."},
    {"kind": "shoot", "time": 90.0, "button": &"weapon",
            "text": "BOTH JAMMERS RETURN, PLUS A SEEKER — THAT'S A HOMING MISSILE. {%s} FIRES IT.\nDESTROY BOTH JAMMERS.",
            "harm": "THAT'S ENOUGH. LEAVE THE RINGS AND THE JAMMING STOPS."},
]
const CLOSING := "WELL DONE. THE EXIT OPENS AHEAD."
const DRILLED := "DRILLING TIME: %d SECONDS."
const SMASHED := "SMASHED! ANOTHER ONE INCOMING."
const HELD_OFF := "KEPT CLEAR. NOW ELIMINATE IT."
const SHIELDS_AGAIN := "THREE MORE. WAIT UNTIL IT'S CLOSE."

## What the exercise in hand put into the level. Not typed, like jammers:
## freed nodes stay in the list, so ask _there before touching one.
var subjects: Array = []
## They outlast their exercise.
var jammers: Array = []
## The cell at which the astronaut is past the exercise.
var goal := Vector2i(-1, -1)

var _hurt := false
var _drilled := 0.0
var _boosted := 0.0
var _exit := Vector2i(-1, -1)

## The first of subjects that is still there, or null.
var subject: Node2D:
    get:
        for thing: Variant in subjects:
            if _there(thing):
                return thing as Node2D
        return null


func title() -> String:
    return "THE WALK"


func intro() -> Array[String]:
    return [
        "THE ASTRONAUT LOOPS THROUGH A SQUARE CORRIDOR. THE DOME FOLLOWS.",
        "CONTROL ANNOUNCES WHAT'S AHEAD. CLEAR THE PATH WITH THE SHIFTER.",
        "NOTHING IS PERMANENT. FAIL AND TRY AGAIN.",
    ]


func outro() -> Array[Dictionary]:
    return [
        MenuScreen.line("CRATES, MINES, CREATURES, JAMMERS"),
        MenuScreen.line("LEVELS COMBINE ALL THREATS. THE CLOCK IS RUNNING."),
        MenuScreen.line("WEAPONS ARE FOUND IN LEVELS — SEE THE FIELD GUIDE.", "", Palette.MID, 1, 8),
    ]


func level() -> LevelData:
    return make_level(TERRAIN, [], RIGHT)


func upgrades() -> Dictionary:
    var gear := {"lamp": 2}
    if step >= 0 and step < STEPS.size() and STEPS[step]["kind"] == "shield":
        gear["shield"] = SHIELDS
    return gear


func values() -> Dictionary:
    return {"world": {"fog": false}}


func step_count() -> int:
    return STEPS.size()


func closing() -> String:
    return CLOSING


func exit_cell() -> Vector2i:
    if _exit.x < 0:
        _exit = cell_ahead(EXIT_AHEAD)
    return _exit


func _setup() -> void:
    Events.astronaut_hurt.connect(func(_amount: float, _cause: String) -> void: _hurt = true)


func _enter_step() -> void:
    _set_scene()
    var spec: Dictionary = STEPS[step]
    var text: String = spec["text"]
    if spec.has("button"):
        text = text.replace("%s", ButtonPrompts.name_of(spec["button"]))
    say(text)


func _set_scene() -> void:
    var spec: Dictionary = STEPS[step]
    _hurt = false
    _drilled = 0.0
    _boosted = 0.0
    game.shifter.locked = spec.get("no_pulse", false)
    if game.shifter.locked:
        game.shifter.deactivate()
    # The creature that was kept off stays for the shield.
    var stays: Node2D = subject if spec["kind"] == "shield" else null
    if stays != null:
        subjects.erase(stays)
    _clear(subjects)
    goal = Vector2i(-1, -1)
    match spec["kind"]:
        "pass", "fend":
            _set_obstacle(spec)
        "shield":
            if stays != null:
                subjects.append(stays)
            else:
                _set_obstacle(spec)
            game.astronaut.shield.used = 0
        "jam":
            var spot := _straight_spot(spec["ahead"], 1)
            jammers.append(_spawn(spec["spawn"], _beside(spot)))
            goal = cell_ahead(spot + 2)
        "shoot":
            _clear(jammers, true)
            var kinds := ["jammer_reverse", "jammer_invert"]
            var spot := _straight_spot(TARGETS_AHEAD[0] + 1, 2) - 1
            for i in kinds.size():
                jammers.append(_spawn(kinds[i], _beside(spot + TARGETS_AHEAD[i] - TARGETS_AHEAD[0])))
            game.astronaut.weapon.take(WEAPON)


func _set_obstacle(spec: Dictionary) -> void:
    var what: String = spec["spawn"]
    var data := game.level_data
    var last := 0
    if what == "crates":
        var middle := _straight_spot(int(spec["ahead"]) + 1, 2)
        for offset in CRATE_ROW:
            last = middle - 1 + offset
            subjects.append(_spawn("crate", data.cell_center(cell_ahead(last))))
    else:
        last = _straight_spot(spec["ahead"], 2 if what == "guard" else 1)
        subjects.append(_spawn(what, data.cell_center(cell_ahead(last))))
        var guard := subjects[0] as Guard
        if guard != null:
            guard.patrol.assign([data.cell_center(cell_ahead(last - 2)), data.cell_center(cell_ahead(last + 2))])
    goal = cell_ahead(last + int(spec.get("beyond", 2)))


## Cells ahead, at least `ahead`, at which the corridor runs straight for
## `span` cells to either side.
func _straight_spot(ahead: int, span: int) -> int:
    for further in 8:
        var spot := ahead + further
        var before := cell_ahead(spot - span)
        var after := cell_ahead(spot + span)
        if before.x == after.x or before.y == after.y:
            return spot
    return ahead


## A point `ahead` cells ahead, on the inner side of the corridor.
func _beside(ahead: int) -> Vector2:
    var cell := cell_ahead(ahead)
    var along := Vector2(cell_ahead(ahead + 1) - cell)
    return game.level_data.cell_center(cell) + Vector2(-along.y, along.x) * JAMMER_ASIDE


func _spawn(what: String, at: Vector2) -> Node2D:
    var level := game.level
    match what:
        "crate":
            return level.spawn_prop(CRATE, at)
        "mine":
            return level.spawn_enemy(Level.MINE, at)
        "guard":
            return level.spawn_enemy(Level.GUARD, at)
        "drifter":
            var drifter := level.spawn_enemy(Level.DRIFTER, at) as Drifter
            drifter.aggro_radius = HUNTS_FROM
            return drifter
        "jammer_reverse":
            return level.spawn_enemy(Level.JAMMER_REVERSE, at)
        "jammer_invert":
            return level.spawn_enemy(Level.JAMMER_INVERT, at)
    return null


func _there(thing: Variant) -> bool:
    return is_instance_valid(thing) and not (thing as Node).is_queued_for_deletion()


func _all_gone(things: Array) -> bool:
    return not things.any(_there)


func _clear(things: Array, with_puff: bool = false) -> void:
    for thing: Variant in things:
        if not _there(thing):
            continue
        var body := thing as Node2D
        if with_puff:
            Fx.burst(body.get_parent(), body.global_position, &"sparkle", Palette.ACCENT)
        body.queue_free()
    things.clear()


func _poll(delta: float) -> bool:
    var spec: Dictionary = STEPS[step]
    var astronaut := game.astronaut
    match spec["kind"]:
        "pass":
            if astronaut.state == Astronaut.State.DRILL:
                _drilled += delta
            if astronaut.cell != goal:
                return false
            var drilled: bool = _drilled > 0.0 and spec.get("no_drill", false)
            var harmed: bool = _hurt and not spec.get("rough", false)
            if drilled or harmed:
                return _again(spec["harm"])
            if _drilled >= DRILL_WORTH_A_WORD:
                note(DRILLED % roundi(_drilled))
            return true
        "boost":
            if walk_factor() >= BOOST:
                _boosted += delta
            return _boosted >= BOOST_TIME
        "fend":
            if _all_gone(subjects):
                note(SMASHED, Palette.GREEN)
                return true
            if _hurt:
                _hurt = false
                note(spec["harm"], Palette.RED)
            if step_time() >= float(spec["time"]):
                note(HELD_OFF)
                return true
        "shield":
            if _all_gone(subjects):
                return true
            # Neither the charges nor the battery for them run out.
            var shield := astronaut.shield
            if shield.charges() == 0 and not shield.is_active():
                shield.used = 0
                note(SHIELDS_AGAIN)
            game.shifter.battery = maxf(game.shifter.battery, RunState.astronaut_stats.shield_cost)
            if step_time() >= float(spec["time"]):
                note(spec["harm"])
                _clear(subjects, true)
                skip()
        "jam":
            # Past it; or it is gone, and its jamming with it.
            return astronaut.cell == goal or jammers.is_empty() or not _there(jammers.back())
        "shoot":
            if _all_gone(jammers):
                return true
            if not astronaut.weapon.has_weapon():
                astronaut.weapon.take(WEAPON)
            if step_time() >= float(spec["time"]):
                note(spec["harm"])
                _clear(jammers, true)
                skip()
    return false


## Always false: the exercise is set again or skipped.
func _again(why: String) -> bool:
    if failed(why):
        _clear(subjects)
        skip()
    else:
        _set_scene()
    return false


## Factor of the field on the walk speed: above 1 faster, below 1 slower.
func walk_factor() -> float:
    var astronaut := game.astronaut
    var field := GravityField.current
    if field == null or not field.is_active() or astronaut.heading == Vector2i.ZERO:
        return 1.0
    var pull := field.acceleration_at(astronaut.global_position) / maxf(RunState.gs_stats.force, 1.0)
    return 1.0 + RunState.astronaut_stats.field_walk_bonus * pull.dot(Vector2(astronaut.heading))


## An arrow at the astronaut during "boost", green while the pulse helps.
func _draw_marks() -> void:
    if phase != Phase.RUNNING or step >= STEPS.size() or STEPS[step]["kind"] != "boost":
        return
    var heading := game.astronaut.heading
    if heading == Vector2i.ZERO:
        return
    var color := Palette.GREEN if walk_factor() >= BOOST else Palette.ACCENT
    var at := SCREEN / 2.0 + Vector2(heading) * 22.0 - Vector2(2, 2)
    PixelArt.stamp(self, at.round(), ButtonPrompts.ARROWS[Decision.arrow_of(heading)], color)
