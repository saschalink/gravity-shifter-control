class_name LessonOrders
extends Lesson
## Tutorial about orders, at one junction of four dead ends.

const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)
const TERRAIN := [
    "#########",
    "####.####",
    "####.####",
    "##.....##",
    "####S####",
    "####.####",
    "#########",
]
const EXIT_CELL := Vector2i(4, 5)
## Seconds.
const NO_CLOCK := 600.0
## kind: "send" = an order for the way named in the text (%s), "garble" = a
## wrong arrow on purpose. time: seconds for a question. gear: upgrades.
const STEPS := [
    {"kind": "send", "time": NO_CLOCK,
            "text": "SEND YOUR FIRST ORDER. TAKE YOUR TIME, THE CLOCK IS PAUSED.\nSEND THE ASTRONAUT %s."},
    {"kind": "garble", "time": NO_CLOCK,
            "text": "SEE WHAT HAPPENS WHEN AN ORDER FAILS.\nSTART AN ORDER, THEN PRESS A WRONG KEY ON PURPOSE."},
    {"kind": "send", "time": NO_CLOCK, "gear": {"antenna": 1},
            "text": "GARBLED! NO RETRY — THE ASTRONAUT PICKS A RANDOM PATH.\nTHE ANTENNA UPGRADE SHORTENS ORDERS.\nSEND THE ASTRONAUT %s."},
    {"kind": "send", "time": NO_CLOCK, "gear": {"antenna": 2},
            "text": "IF FURTHER ENHANCED, THIS UPGRADE REDUCES ORDERS TO THREE KEYS.\nSEND THE ASTRONAUT %s."},
    {"kind": "send", "time": NO_CLOCK, "gear": {"antenna": 2, "foreshadowing": 1},
            "text": "THE FORESHADOWING UPGRADE REVEALS ORDERS BEFORE YOU REACH THE JUNCTION.\nSEND THE ASTRONAUT %s."},
    {"kind": "send", "gear": {"antenna": 2, "foreshadowing": 1},
            "text": "FINAL EXERCISE. THE CLOCK IS RUNNING. MISS THE WINDOW AND THE ASTRONAUT PICKS RANDOMLY.\nSEND THE ASTRONAUT %s."},
]
const AGAIN := "TRY AGAIN.\nSEND THE ASTRONAUT %s."
const CLOSING := "THAT'S ALL. THE EXIT IS OPEN.\nSEND THE ASTRONAUT {DOWN}."

var target := Vector2i.ZERO

var _passed := false


func title() -> String:
    return "RADIO ORDERS"


func intro() -> Array[String]:
    return [
        "THE ASTRONAUT WALKS ALONE. AT EACH JUNCTION, THE ASTRONAUT STOPS AND WAITS FOR YOUR RADIO ORDER.",
        "ORDERS ARE ROWS OF KEYS. THE FIRST IS ALWAYS THE DIRECTION, THE REST ARE RANDOM. ENTER ALL TO SEND.",
        "NO ORDER OR A WRONG KEY MEANS THE ASTRONAUT PICKS A PATH RANDOMLY.",
    ]


func outro() -> Array[Dictionary]:
    return [
        MenuScreen.line("IN A LEVEL, A FAILED ORDER COSTS TIME."),
        MenuScreen.line("NO ORDER", "-6 S", Palette.LIGHT, 1, 8),
        MenuScreen.line("GARBLED ORDER", "-3 S"),
        MenuScreen.line("ANTENNA AND FORESHADOWING ARE SOLD IN THE SHOP.", "", Palette.MID, 1, 8),
    ]


func level() -> LevelData:
    return make_level(TERRAIN, [], UP)


func upgrades() -> Dictionary:
    var gear := {"lamp": 2}
    if step >= 0 and step < STEPS.size():
        gear.merge(STEPS[step].get("gear", {}))
    elif step >= STEPS.size():
        gear.merge(STEPS[-1].get("gear", {}))
    return gear


func values() -> Dictionary:
    var astronaut := {"garbled_luck": 0.0, "luck": 0.0, "turn_chance": 0.0}
    if step >= 0 and step < STEPS.size() and STEPS[step].has("time"):
        astronaut["decision_time"] = STEPS[step]["time"]
    return {"astronaut": astronaut, "world": {"fog": false}}


func step_count() -> int:
    return STEPS.size()


func closing() -> String:
    return CLOSING


func exit_cell() -> Vector2i:
    return EXIT_CELL


func _setup() -> void:
    Events.decision_resolved.connect(_on_decision_resolved)


func _enter_step() -> void:
    _passed = false
    _ask_for(STEPS[step]["text"])


func _poll(_delta: float) -> bool:
    return _passed


## Says the text with a new way: not down, not where the astronaut is heading.
func _ask_for(text: String) -> void:
    var astronaut := game.astronaut
    var ways: Array[Vector2i] = []
    for dir in LevelData.DIRS:
        if dir != DOWN and dir != astronaut.heading:
            ways.append(dir)
    target = ways[randi_range(0, ways.size() - 1)]
    say(text.replace("%s", "{%s}" % Decision.dir_name(target)))


func _on_decision_resolved(decision: Decision, _by_player: bool) -> void:
    if phase != Phase.RUNNING or step >= STEPS.size():
        return
    var went := Decision.dir_name(decision.chosen)
    if STEPS[step]["kind"] == "garble":
        match decision.outcome:
            Decision.Outcome.MISHEARD:
                _passed = true
            Decision.Outcome.PLAYER:
                failed("GOOD ORDER. NOW PRESS A WRONG KEY ON PURPOSE.")
            _:
                failed("NO ORDER SENT. START ONE, THEN PRESS A WRONG KEY.")
        # This one is not skipped: the next exercise builds on it.
        tries = 0
        return
    match decision.outcome:
        Decision.Outcome.PLAYER:
            if decision.chosen == target:
                _passed = true
                return
            failed("ORDER SENT: %s." % went)
        Decision.Outcome.MISHEARD:
            failed("GARBLED. THE ASTRONAUT WENT %s." % went)
        _:
            failed("TIMED OUT. THE ASTRONAUT WENT %s." % went)
    # An order is practised until it gets through.
    tries = 0
    _ask_for(AGAIN)
