class_name ScoreEntry
extends RefCounted
## One line of the highscore board: a run that made it to Earth.

## Raised when the meaning of the fields changes.
const SCHEMA := 1
const NAME_LENGTH := 10
const NO_NAME := "ASTRONAUT"
## The counters, in the order the board lists them.
const STATS := [
    {"key": "metres", "title": "METRES WALKED"},
    {"key": "combos", "title": "COMBOS ENTERED"},
    {"key": "garbled", "title": "ORDERS GARBLED"},
    {"key": "unanswered", "title": "ORDERS MISSED"},
    {"key": "kills", "title": "CREATURES BEATEN"},
    {"key": "artifacts", "title": "ARTIFACTS FOUND"},
    {"key": "items", "title": "ITEMS FOUND"},
    {"key": "pulses", "title": "PULSES FIRED"},
    {"key": "shots", "title": "WEAPONS FIRED"},
    {"key": "retries", "title": "LEVELS RETRIED"},
    {"key": "time", "title": "TIME IN LEVELS", "clock": true},
]

var id := ""
var player := NO_NAME
var score := 0
## Unix time.
var created := 0
var build := ""
var run_seed := 0
var departed := ""
## Levels cleared in this run.
var levels := 0
## Runs of this astronaut so far, with this one.
var runs := 0
## The counters of this run and of all runs so far: {key: whole number}.
var run := {}
var career := {}
## Labels of the settings that made the game easier for this astronaut.
var tuned: Array[String] = []


## m:ss
static func clock(seconds: int) -> String:
    return "%d:%02d" % [floori(seconds / 60.0), seconds % 60]


static func ranks_before(a: ScoreEntry, b: ScoreEntry) -> bool:
    if a.score != b.score:
        return a.score > b.score
    if a.created != b.created:
        return a.created < b.created
    return a.id < b.id


func is_tuned() -> bool:
    return not tuned.is_empty()


func to_dict() -> Dictionary:
    return {
        "schema": SCHEMA,
        "id": id,
        "player": player,
        "score": score,
        "created": created,
        "build": build,
        "run_seed": run_seed,
        "departed": departed,
        "levels": levels,
        "runs": runs,
        "run": run,
        "career": career,
        "tuned": tuned,
    }


## The data may come from somewhere else; numbers that went through JSON are floats.
static func from_dict(data: Dictionary) -> ScoreEntry:
    var entry := ScoreEntry.new()
    entry.id = str(data.get("id", ""))
    entry.player = str(data.get("player", NO_NAME))
    entry.score = int(data.get("score", 0))
    entry.created = int(data.get("created", 0))
    entry.build = str(data.get("build", ""))
    entry.run_seed = int(data.get("run_seed", 0))
    entry.departed = str(data.get("departed", ""))
    entry.levels = int(data.get("levels", 0))
    entry.runs = int(data.get("runs", 0))
    entry.run = whole_numbers(data.get("run", {}))
    entry.career = whole_numbers(data.get("career", {}))
    var labels: Variant = data.get("tuned", [])
    if labels is Array:
        for label: Variant in labels:
            entry.tuned.append(str(label))
    return entry


static func whole_numbers(counters: Variant) -> Dictionary:
    var whole := {}
    if counters is Dictionary:
        for key: Variant in counters:
            whole[str(key)] = roundi(float(counters[key]))
    return whole
