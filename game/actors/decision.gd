class_name Decision
extends RefCounted
## One question of the astronaut: several directions, each with an arrow sequence.

enum Feed { PROGRESS, MISS, CHOSEN }
enum Outcome { OPEN, PLAYER, ALONE, MISHEARD }

const NAMES: Array[String] = ["UP", "RIGHT", "DOWN", "LEFT"]

## Each option: {"dir": Vector2i, "label": String, "sequence": Array[int]}.
## Arrows are indices into LevelData.DIRS (0 up, 1 right, 2 down, 3 left).
var options: Array[Dictionary] = []
var entered: Array[int] = []
var duration := 4.0
var time_left := 4.0
var chosen := Vector2i.ZERO
var by_player := false
var outcome := Outcome.OPEN
## The way the player was entering when the input went wrong; ZERO at the first arrow.
var attempted := Vector2i.ZERO
var miss_flash := 0.0
## Seconds on screen as a preview; below 0 while not previewed.
var preview_age := -1.0
## The row lit in the preview, and seconds left.
var flash_dir := Vector2i.ZERO
var flash := 0.0


static func create(dirs: Array[Vector2i], sequence_length: int, time: float, rng: RandomNumberGenerator) -> Decision:
    var decision := Decision.new()
    decision.duration = time
    decision.time_left = time
    for dir in dirs:
        # The first arrow is the direction itself, so sequences never collide.
        var sequence: Array[int] = [arrow_of(dir)]
        for i in maxi(sequence_length, 1) - 1:
            sequence.append(rng.randi_range(0, 3))
        decision.options.append({"dir": dir, "label": dir_name(dir), "sequence": sequence})
    return decision


static func arrow_of(dir: Vector2i) -> int:
    return LevelData.DIRS.find(dir)


static func dir_name(dir: Vector2i) -> String:
    var index := arrow_of(dir)
    return NAMES[index] if index >= 0 else "?"


## True while what was entered so far still fits this option.
func is_alive(option: Dictionary) -> bool:
    var sequence: Array = option["sequence"]
    if entered.size() > sequence.size():
        return false
    for i in entered.size():
        if sequence[i] != entered[i]:
            return false
    return true


func aimed_at() -> Vector2i:
    if entered.is_empty():
        return Vector2i.ZERO
    for option in options:
        if is_alive(option):
            return option["dir"]
    return Vector2i.ZERO


func feed(arrow: int) -> Feed:
    attempted = aimed_at()
    entered.append(arrow)
    var any_alive := false
    for option in options:
        if is_alive(option):
            any_alive = true
            if entered.size() == (option["sequence"] as Array).size():
                chosen = option["dir"]
                by_player = true
                return Feed.CHOSEN
    if not any_alive:
        miss_flash = 0.3
        return Feed.MISS
    return Feed.PROGRESS
