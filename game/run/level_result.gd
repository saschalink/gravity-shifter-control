class_name LevelResult
extends RefCounted
## How one level ended, and what that is worth.

const CLEAR_POINTS := 100
const POINTS_PER_SECOND := 5
const POINTS_PER_HP := 20
const OXYGEN_POINTS := 60
const ARTIFACT_POINTS := 50
const KILL_POINTS := 20
const SHIELD_POINTS := 25
const EXPLORE_POINTS := 50
## Share of par_score() needed for each grade; below the last one it is a D.
const GRADES := [["S", 0.85], ["A", 0.7], ["B", 0.5], ["C", 0.3]]
const CAUSES := {
    "impact": "HIT BY DEBRIS",
    "crush": "CRUSHED",
    "oxygen": "OUT OF OXYGEN",
    "enemy": "CAUGHT BY A CREATURE",
    "explosion": "BLOWN UP",
    "abandoned": "RUN ABANDONED",
}

var level_index := 0
var won := false
## Empty when the level was cleared.
var cause := ""
var elapsed := 0.0
var time_left := 0.0
var time_limit := 0.0
var points_per_second := POINTS_PER_SECOND
## Hearts at the exit, before the refill.
var hp := 0.0
var max_hp := 0
## Seconds of time left that refill one heart.
var heal_seconds := 10.0
## Hearts given back for free before the time left buys any.
var rest_heal := 0.0
## Seconds.
var oxygen := 0.0
## Seconds of charge.
var battery := 0.0
## The one in hand first, with their charges.
var weapons: Array[Dictionary] = []
## 0..1
var oxygen_ratio := 0.0
var artifacts_found := 0
var artifacts_total := 0
var enemies_killed := 0
var enemies_total := 0
var shield_left := 0
var shield_total := 0
## 0..1
var explored_ratio := 0.0


func clear_points() -> int:
    return CLEAR_POINTS if won else 0


func free_heal() -> float:
    if not won:
        return 0.0
    return clampf(minf(rest_heal, max_hp - hp), 0.0, float(max_hp))


## Hearts refilled: the free ones, then what the time left buys, in quarters.
func healed() -> float:
    if not won:
        return 0.0
    var free := free_heal()
    var affordable := floorf(time_left / maxf(heal_seconds, 0.01) * 4.0) / 4.0
    return free + clampf(minf(affordable, max_hp - hp - free), 0.0, float(max_hp))


func heal_time() -> float:
    return (healed() - free_heal()) * heal_seconds


func time_kept() -> float:
    return maxf(time_left - heal_time(), 0.0)


func points_for_time(seconds: float) -> int:
    return int(seconds) * points_per_second if won else 0


func time_points() -> int:
    return points_for_time(time_kept())


func hp_points() -> int:
    return roundi(hp * POINTS_PER_HP) if won else 0


func oxygen_points() -> int:
    return roundi(oxygen_ratio * OXYGEN_POINTS) if won else 0


func explore_points() -> int:
    return roundi(explored_ratio * EXPLORE_POINTS) if won else 0


## Artifacts and kills count even when the astronaut did not make it out.
func artifact_points() -> int:
    return artifacts_found * ARTIFACT_POINTS


## Not part of par_score().
func kill_points() -> int:
    return enemies_killed * KILL_POINTS


## Not part of par_score().
func shield_points() -> int:
    return shield_left * SHIELD_POINTS if won else 0


func total() -> int:
    if cause == "abandoned":
        return 0
    return clear_points() + time_points() + hp_points() + oxygen_points() + explore_points() \
            + artifact_points() + kill_points() + shield_points()


## Everything seen and found, no damage, a quarter of the time and half the oxygen left.
func par_score() -> int:
    return CLEAR_POINTS + roundi(time_limit * 0.25) * points_per_second + max_hp * POINTS_PER_HP \
            + roundi(OXYGEN_POINTS * 0.5) + EXPLORE_POINTS + artifacts_total * ARTIFACT_POINTS


func grade() -> String:
    if not won:
        return "D"
    var share := float(total()) / maxf(par_score(), 1.0)
    for entry: Array in GRADES:
        if share >= entry[1]:
            return entry[0]
    return "D"


func cause_text() -> String:
    return CAUSES.get(cause, cause.to_upper())
