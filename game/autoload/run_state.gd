extends Node
## Holds the values that are in effect right now and the state of the current run.

const ASTRONAUT_DEFAULTS := preload("res://game/data/astronaut_stats.tres")
const SHIFTER_DEFAULTS := preload("res://game/data/gravity_shifter_stats.tres")
const WORLD_DEFAULTS := preload("res://game/data/world_stats.tres")

## What the tuning panel shows, in this order. "easier" says which way a value
## can make the game easier: "up", "down" or "any"; without it, neither.
const TUNABLES := [
    {"group": "Sound & picture", "target": "world", "prop": "sfx_volume", "label": "Sound volume", "min": 0.0, "max": 1.0, "step": 0.05},
    {"group": "Sound & picture", "target": "world", "prop": "music_volume", "label": "Ambience volume", "min": 0.0, "max": 1.0, "step": 0.05},
    {"group": "Sound & picture", "target": "world", "prop": "breath_volume", "label": "Breath volume", "min": 0.0, "max": 1.0, "step": 0.05},
    {"group": "Sound & picture", "target": "world", "prop": "vhs_strength", "label": "VHS wear", "min": 0.0, "max": 2.0, "step": 0.1},
    {"group": "Sound & picture", "target": "world", "prop": "dome_distortion", "label": "Dome rim distortion", "min": 0.0, "max": 24.0, "step": 1.0},
    {"group": "Controls", "target": "gs", "prop": "hold_mode", "label": "Hold button to sustain", "bool": true},
    {"group": "Controls", "target": "world", "prop": "retry_level", "label": "Retry level (R, pause menu)", "bool": true, "easier": "any"},
    {"group": "Run & flow", "target": "world", "prop": "pace_scale", "label": "Pace scale (all planets)", "min": 0.5, "max": 2.5, "step": 0.05, "easier": "down"},
    {"group": "Run & flow", "target": "world", "prop": "time_points", "label": "Points per second left", "min": 0.0, "max": 20.0, "step": 1.0, "int": true, "easier": "up"},
    {"group": "Run & flow", "target": "world", "prop": "briefing_wait", "label": "Briefing waits for a button", "bool": true},
    {"group": "Run & flow", "target": "world", "prop": "briefing_hold", "label": "Briefing hold in the corner", "min": 0.0, "max": 5.0, "step": 0.1, "easier": "up"},
    {"group": "Run & flow", "target": "world", "prop": "intro_hold", "label": "Intro: whole page (s)", "min": 0.0, "max": 10.0, "step": 0.1},
    {"group": "Run & flow", "target": "world", "prop": "run_end_clears_slots", "label": "Run end empties the slots", "bool": true},
    {"group": "Run & flow", "target": "world", "prop": "run_end_clears_stash", "label": "Run end empties 'Found in levels'", "bool": true},
    {"group": "Gravity shifter", "target": "gs", "prop": "rotate_speed", "label": "GS rotate speed", "min": 0.5, "max": 8.0, "step": 0.1, "easier": "up"},
    {"group": "Gravity shifter", "target": "gs", "prop": "rotate_accel", "label": "GS rotate accel", "min": 1.0, "max": 60.0, "step": 1.0, "easier": "up"},
    {"group": "Gravity shifter", "target": "gs", "prop": "force", "label": "Field force", "min": 50.0, "max": 1500.0, "step": 10.0, "easier": "any"},
    {"group": "Gravity shifter", "target": "gs", "prop": "pulse_duration", "label": "Pulse duration", "min": 0.2, "max": 5.0, "step": 0.1, "easier": "up"},
    {"group": "Gravity shifter", "target": "gs", "prop": "cooldown", "label": "Cooldown", "min": 0.0, "max": 5.0, "step": 0.1, "easier": "down"},
    {"group": "Gravity shifter", "target": "gs", "prop": "dome_radius", "label": "Dome radius", "min": 80.0, "max": 180.0, "step": 5.0, "easier": "up"},
    {"group": "Gravity shifter", "target": "gs", "prop": "uniform_field", "label": "Uniform field direction", "bool": true, "easier": "any"},
    {"group": "Gravity shifter", "target": "gs", "prop": "repel", "label": "Repel instead of pull", "bool": true, "easier": "any"},
    {"group": "Gravity shifter", "target": "gs", "prop": "dome_only", "label": "Field only inside dome", "bool": true, "easier": "any"},
    {"group": "Gravity shifter", "target": "gs", "prop": "battery_capacity", "label": "Battery capacity", "min": 1.0, "max": 20.0, "step": 0.5, "easier": "up"},
    {"group": "Gravity shifter", "target": "gs", "prop": "recharge_rate", "label": "Battery recharge", "min": 0.0, "max": 2.0, "step": 0.05, "easier": "up"},
    {"group": "Gravity shifter", "target": "gs", "prop": "battery_refill", "label": "Battery refill per level", "min": 0.0, "max": 1.0, "step": 0.05, "easier": "up"},
    {"group": "Astronaut", "target": "astronaut", "prop": "walk_speed", "label": "Walk speed", "min": 10.0, "max": 100.0, "step": 1.0, "easier": "any"},
    {"group": "Astronaut", "target": "astronaut", "prop": "field_walk_bonus", "label": "Walk bonus in field", "min": 0.0, "max": 1.0, "step": 0.05, "easier": "any"},
    {"group": "Astronaut", "target": "astronaut", "prop": "drill_dps", "label": "Tool power", "min": 0.2, "max": 5.0, "step": 0.1, "easier": "up"},
    {"group": "Astronaut", "target": "astronaut", "prop": "magnet_reach", "label": "Magnet reach (px)", "min": 0.0, "max": 200.0, "step": 2.0, "easier": "up"},
    {"group": "Astronaut", "target": "astronaut", "prop": "oxygen_refill", "label": "Oxygen refill per level", "min": 0.0, "max": 1.0, "step": 0.05, "easier": "up"},
    {"group": "Sight & map", "target": "astronaut", "prop": "sight_radius", "label": "Sight radius", "min": 30.0, "max": 500.0, "step": 2.0, "easier": "up"},
    {"group": "Sight & map", "target": "world", "prop": "fog", "label": "Fog of war", "bool": true, "easier": "any"},
    {"group": "Sight & map", "target": "astronaut", "prop": "map_level", "label": "Minimap level", "min": 0.0, "max": 3.0, "step": 1.0, "int": true, "easier": "up"},
    {"group": "Sight & map", "target": "astronaut", "prop": "dead_end_sight", "label": "Turn back before dead ends (px)", "min": 0.0, "max": 48.0, "step": 1.0, "easier": "up"},
    {"group": "Shield", "target": "astronaut", "prop": "shield_charges", "label": "Shield uses per level", "min": 0.0, "max": 6.0, "step": 1.0, "int": true, "easier": "up"},
    {"group": "Shield", "target": "astronaut", "prop": "shield_cost", "label": "Shield battery cost", "min": 0.0, "max": 6.0, "step": 0.25, "easier": "down"},
    {"group": "Shield", "target": "astronaut", "prop": "shield_radius", "label": "Shield radius", "min": 16.0, "max": 96.0, "step": 2.0, "easier": "up"},
    {"group": "Shield", "target": "astronaut", "prop": "shield_damage", "label": "Shield damage", "min": 0.0, "max": 6.0, "step": 0.5, "easier": "up"},
    {"group": "Decisions", "target": "astronaut", "prop": "decision_time", "label": "Decision time", "min": 1.0, "max": 10.0, "step": 0.5, "easier": "up"},
    {"group": "Decisions", "target": "astronaut", "prop": "sequence_length", "label": "Arrows per choice", "min": 1.0, "max": 6.0, "step": 1.0, "int": true, "easier": "down"},
    {"group": "Decisions", "target": "astronaut", "prop": "turn_chance", "label": "Own turns at junctions", "min": 0.0, "max": 1.0, "step": 0.05, "easier": "any"},
    {"group": "Decisions", "target": "astronaut", "prop": "no_order_penalty", "label": "No order: clock penalty (s)", "min": 0.0, "max": 15.0, "step": 0.5, "easier": "down"},
    {"group": "Decisions", "target": "astronaut", "prop": "garbled_penalty", "label": "Garbled order: clock penalty (s)", "min": 0.0, "max": 15.0, "step": 0.5, "easier": "down"},
    {"group": "Decisions", "target": "astronaut", "prop": "garbled_luck", "label": "Garbled order: right way anyway", "min": 0.0, "max": 1.0, "step": 0.05, "easier": "up"},
    {"group": "Decisions", "target": "astronaut", "prop": "decision_preview", "label": "Combo preview before junctions", "bool": true, "easier": "any"},
    {"group": "Decisions", "target": "astronaut", "prop": "preview_lead_ms", "label": "Preview lead (ms)", "min": 0.0, "max": 6000.0, "step": 100.0, "int": true, "easier": "up"},
    {"group": "Decisions", "target": "astronaut", "prop": "preview_build_ms", "label": "Preview build-up (ms)", "min": 0.0, "max": 3000.0, "step": 50.0, "int": true, "easier": "down"},
    {"group": "Decisions", "target": "astronaut", "prop": "preview_flash", "label": "Preview: a key lights its row", "bool": true, "easier": "any"},
    {"group": "Decisions", "target": "astronaut", "prop": "preview_flash_ms", "label": "Preview flash (ms)", "min": 50.0, "max": 2000.0, "step": 50.0, "int": true, "easier": "up"},
    {"group": "Damage & healing", "target": "astronaut", "prop": "impact_damage_speed", "label": "Impact damage speed", "min": 30.0, "max": 400.0, "step": 5.0, "easier": "up"},
    {"group": "Damage & healing", "target": "astronaut", "prop": "impact_damage", "label": "Impact damage (hearts)", "min": 0.25, "max": 2.0, "step": 0.25, "easier": "down"},
    {"group": "Damage & healing", "target": "astronaut", "prop": "crush_time", "label": "Crush time", "min": 0.2, "max": 3.0, "step": 0.1, "easier": "up"},
    {"group": "Damage & healing", "target": "astronaut", "prop": "crush_damage", "label": "Crush damage (hearts)", "min": 0.25, "max": 2.0, "step": 0.25, "easier": "down"},
    {"group": "Damage & healing", "target": "astronaut", "prop": "heal_seconds", "label": "Seconds left per heart healed", "min": 2.0, "max": 40.0, "step": 1.0, "easier": "down"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "prop_linear_damp", "label": "Element drag", "min": 0.0, "max": 6.0, "step": 0.1, "easier": "any"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "prop_max_speed", "label": "Element max speed", "min": 100.0, "max": 1000.0, "step": 10.0, "easier": "any"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "prop_impact_speed", "label": "Element impact speed", "min": 60.0, "max": 600.0, "step": 10.0, "easier": "any"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "enemy_speed", "label": "Enemy speed", "min": 0.0, "max": 3.0, "step": 0.1, "easier": "down"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "enemy_impact_impulse", "label": "Enemy impact toughness", "min": 30.0, "max": 400.0, "step": 10.0, "easier": "down"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "enemy_crush_time", "label": "Enemy crush time", "min": 0.2, "max": 3.0, "step": 0.1, "easier": "down"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "mine_impact_speed", "label": "Mine impact speed", "min": 20.0, "max": 400.0, "step": 10.0, "easier": "any"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "mine_fuse_time", "label": "Mine fuse time", "min": 0.2, "max": 4.0, "step": 0.1, "easier": "any"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "mine_blast_radius", "label": "Mine blast radius", "min": 20.0, "max": 160.0, "step": 2.0, "easier": "any"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "mine_blast_speed", "label": "Mine blast throw", "min": 0.0, "max": 800.0, "step": 10.0, "easier": "any"},
    {"group": "Elements, enemies & mines", "target": "world", "prop": "mine_blast_damage", "label": "Mine blast damage", "min": 0.0, "max": 8.0, "step": 0.5, "easier": "any"},
    {"group": "Weapons", "target": "world", "prop": "net_time", "label": "Net hold time", "min": 1.0, "max": 12.0, "step": 0.5, "easier": "up"},
    {"group": "Weapons", "target": "world", "prop": "canister_blast_radius", "label": "Canister blast radius", "min": 20.0, "max": 160.0, "step": 2.0, "easier": "any"},
    {"group": "Weapons", "target": "world", "prop": "laser_damage", "label": "Laser damage", "min": 0.5, "max": 8.0, "step": 0.5, "easier": "up"},
    {"group": "Weapons", "target": "world", "prop": "satellite_time", "label": "Satellite time", "min": 2.0, "max": 30.0, "step": 1.0, "easier": "up"},
    {"group": "Weapons", "target": "world", "prop": "singularity_radius", "label": "Singularity reach", "min": 40.0, "max": 200.0, "step": 5.0, "easier": "up"},
    {"group": "Weapons", "target": "world", "prop": "stasis_time", "label": "Stasis time", "min": 1.0, "max": 8.0, "step": 0.5, "easier": "up"},
    {"group": "Weapons", "target": "world", "prop": "seeker_radius", "label": "Seeker blast radius", "min": 20.0, "max": 100.0, "step": 2.0, "easier": "up"},
]

## What a lesson of the tutorial borrows of the run and hands back when it ends.
const LESSON_BORROWS: Array[StringName] = [&"level_index", &"run_score", &"carried_hp", &"carried_oxygen", &"carried_battery", &"carried_weapons"]

var tuning_path := "user://tuning.cfg"

## Effective stats.
var astronaut_stats: AstronautStats
var gs_stats: GravityShifterStats
var world_stats: WorldStats

var _base_astronaut: AstronautStats
var _base_shifter: GravityShifterStats
var _base_world: WorldStats

# --- current run ---
var run_seed := 0
## Not 0: every run uses this seed.
var fixed_seed := 0
## Counted from 0 over the whole journey.
var level_index := 0
var run_score := 0
## The part of run_score that was banked at a warp already.
var banked := 0
var levels_cleared := 0
var start_planet := 0
## {key: amount}, see ScoreEntry.STATS.
var run_stats := {}
var results: Array[LevelResult] = []
## Hearts; 0 = full.
var carried_hp := 0.0
## Seconds of oxygen; below 0 = full.
var carried_oxygen := -1.0
## Seconds of charge; below 0 = full.
var carried_battery := -1.0
## The one in hand first: [{"id": String, "charges": int}, ...].
var carried_weapons: Array[Dictionary] = []
var warp_lines := ShuffleBag.new()
## Found items the run took with it in end_run.
var items_lost := 0

# --- a lesson of the tutorial ---
## {"upgrades": {id: level}, "values": {target: {prop: value}}}; empty
## outside a lesson.
var _lesson := {}
## {property: value}.
var _before_lesson := {}

# --- current level ---
var artifacts_found := 0
var artifacts_total := 0
## Drifters and guards; mines do not count.
var enemies_killed := 0
var enemies_total := 0
var elapsed := 0.0


func _ready() -> void:
    reset_stats()
    load_tuning()
    Events.pickup_collected.connect(_on_pickup_collected)
    Events.enemy_killed.connect(_on_enemy_killed)
    Events.decision_resolved.connect(_on_decision_resolved)
    Events.astronaut_died.connect(func(_cause: String) -> void: add_stat("deaths"))
    Events.item_found.connect(func(_id: String, _slot: int) -> void: add_stat("items"))
    Events.gs_activated.connect(func() -> void: add_stat("pulses"))
    Events.weapon_fired.connect(func(_id: String) -> void: add_stat("shots"))
    for argument in OS.get_cmdline_user_args():
        if argument.begins_with("--seed="):
            fixed_seed = argument.trim_prefix("--seed=").to_int()


## Back to the defaults, without tuning. Upgrades stay.
func reset_stats() -> void:
    _base_astronaut = ASTRONAUT_DEFAULTS.duplicate() as AstronautStats
    _base_shifter = SHIFTER_DEFAULTS.duplicate() as GravityShifterStats
    _base_world = WORLD_DEFAULTS.duplicate() as WorldStats
    rebuild_stats()


func rebuild_stats() -> void:
    astronaut_stats = _base_astronaut.duplicate() as AstronautStats
    gs_stats = _base_shifter.duplicate() as GravityShifterStats
    world_stats = _base_world.duplicate() as WorldStats
    Upgrades.apply(upgrade_levels(), astronaut_stats, gs_stats)
    Planets.apply_pace(pace(), astronaut_stats, gs_stats, world_stats)
    # A lesson has the last word.
    var values: Dictionary = _lesson.get("values", {})
    for target: String in values:
        for prop: String in values[target]:
            _effective(target).set(prop, values[target][prop])


func pace() -> float:
    return Planets.pace_of(level_index) * _base_world.pace_scale


func planet() -> int:
    return Planets.planet_of(level_index)


## Bought levels and the items in the slots together: {id: level}.
func upgrade_levels() -> Dictionary:
    if in_lesson():
        return (_lesson["upgrades"] as Dictionary).duplicate()
    var levels: Dictionary = SaveGame.upgrades.duplicate()
    var slotted := SaveGame.slot_levels()
    for id: String in slotted:
        levels[id] = levels.get(id, 0) + slotted[id]
    return levels


## Without an id a random item of the catalogue. Returns the id.
func find_item(id: String = "") -> String:
    if id == "":
        id = Upgrades.random_item()
    var slot := SaveGame.add_item(id)
    rebuild_stats()
    Events.item_found.emit(id, slot)
    if slot >= 0:
        Events.upgrade_found.emit(id)
    return id


func _on_pickup_collected(kind: int) -> void:
    if in_lesson():
        return
    if kind == Pickup.Kind.UPGRADE:
        find_item()
    elif kind == Pickup.Kind.ARTIFACT:
        add_stat("artifacts")


func _on_enemy_killed(kind: String) -> void:
    if kind != "mine":
        add_stat("kills")


func _on_decision_resolved(decision: Decision, _by_player: bool) -> void:
    match decision.outcome:
        Decision.Outcome.PLAYER:
            add_stat("combos")
        Decision.Outcome.MISHEARD:
            add_stat("garbled")
        Decision.Outcome.ALONE:
            add_stat("unanswered")


func add_stat(key: String, amount: float = 1.0) -> void:
    if in_lesson():
        return
    run_stats[key] = run_stats.get(key, 0.0) + amount
    SaveGame.add_stat(key, amount)


## Call once the run is booked, so it counts itself.
func score_entry() -> ScoreEntry:
    var entry := ScoreEntry.new()
    entry.id = "%08x%08x" % [randi(), randi()]
    entry.score = run_score
    entry.created = int(Time.get_unix_time_from_system())
    entry.build = BuildInfo.label()
    entry.run_seed = run_seed
    entry.departed = Planets.info(start_planet)["name"]
    entry.levels = levels_cleared
    entry.runs = SaveGame.runs
    entry.run = ScoreEntry.whole_numbers(run_stats)
    entry.career = ScoreEntry.whole_numbers(SaveGame.career)
    entry.tuned = SaveGame.eased.duplicate()
    return entry


func begin_run(from_planet: int = -1) -> void:
    run_seed = fixed_seed if fixed_seed != 0 else randi_range(100000, 999999)
    start_planet = from_planet if from_planet >= 0 else SaveGame.departure
    level_index = Planets.first_level(start_planet)
    run_score = 0
    banked = 0
    levels_cleared = 0
    run_stats = {}
    results.clear()
    carried_hp = 0.0
    carried_oxygen = -1.0
    carried_battery = -1.0
    carried_weapons = []
    warp_lines.clear()
    items_lost = 0
    rebuild_stats()


## True when the score beat the best so far.
func end_run() -> bool:
    var new_best := SaveGame.bank_run(run_score, level_index + 1, banked)
    items_lost = 0
    if world_stats.run_end_clears_slots:
        items_lost += SaveGame.clear_slots()
    if world_stats.run_end_clears_stash:
        items_lost += SaveGame.clear_stash()
    return new_best


# --- lessons of the tutorial ---

## upgrades: {id: level}; values: {"astronaut" | "gs" | "world": {property: value}}.
## Called again within a lesson, it changes what is in effect.
func begin_lesson(upgrades: Dictionary = {}, values: Dictionary = {}) -> void:
    if not in_lesson():
        for prop in LESSON_BORROWS:
            var held: Variant = get(prop)
            _before_lesson[prop] = held.duplicate(true) if held is Array else held
        level_index = 0
        run_score = 0
        carried_weapons = []
        refill()
    _lesson = {"upgrades": upgrades, "values": values}
    rebuild_stats()


func end_lesson() -> void:
    if not in_lesson():
        return
    _lesson = {}
    for prop: StringName in _before_lesson:
        set(prop, _before_lesson[prop])
    _before_lesson = {}
    rebuild_stats()


func in_lesson() -> bool:
    return not _lesson.is_empty()


func begin_level() -> void:
    note_eased_settings()
    artifacts_found = 0
    artifacts_total = 0
    enemies_killed = 0
    enemies_total = 0
    elapsed = 0.0


func record(result: LevelResult) -> void:
    results.append(result)
    run_score += result.total()
    if result.won:
        levels_cleared += 1
        carried_hp = minf(result.hp + result.healed(), result.max_hp)
        carried_oxygen = result.oxygen
        carried_battery = result.battery
        carried_weapons = result.weapons.duplicate(true)


func advance_level() -> void:
    level_index += 1
    rebuild_stats()


func refill() -> void:
    carried_hp = 0.0
    carried_oxygen = -1.0
    carried_battery = -1.0


func bank() -> void:
    SaveGame.bank_points(run_score - banked)
    banked = run_score


func level_seed() -> int:
    return run_seed * 1009 + level_index * 7919


# --- tuning: reads and writes the base ---

func get_value(tunable: Dictionary) -> Variant:
    return _target(tunable["target"]).get(tunable["prop"])


func set_value(tunable: Dictionary, value: Variant) -> void:
    if tunable.get("int", false) or tunable.has("options"):
        value = int(value)
    _target(tunable["target"]).set(tunable["prop"], value)
    rebuild_stats()


## Without tuning and upgrades.
func default_value(tunable: Dictionary) -> Variant:
    match tunable["target"]:
        "gs":
            return SHIFTER_DEFAULTS.get(tunable["prop"])
        "world":
            return WORLD_DEFAULTS.get(tunable["prop"])
    return ASTRONAUT_DEFAULTS.get(tunable["prop"])


## Labels of what makes the game easier right now than it was meant to be.
func eased_settings() -> Array[String]:
    var labels: Array[String] = []
    for tunable: Dictionary in TUNABLES:
        if _is_eased(tunable):
            labels.append(tunable["label"])
    if fixed_seed != 0:
        labels.append("Fixed seed")
    return labels


func _is_eased(tunable: Dictionary) -> bool:
    if not tunable.has("easier"):
        return false
    var now: Variant = get_value(tunable)
    var default: Variant = default_value(tunable)
    if tunable.get("bool", false):
        return now != default
    var change := float(now) - float(default)
    if absf(change) < 0.001:
        return false
    match tunable["easier"]:
        "up":
            return change > 0.0
        "down":
            return change < 0.0
    return true


func note_eased_settings() -> void:
    SaveGame.note_eased(eased_settings())


func save_tuning() -> void:
    note_eased_settings()
    var config := ConfigFile.new()
    for tunable: Dictionary in TUNABLES:
        config.set_value(tunable["target"], tunable["prop"], get_value(tunable))
    config.save(tuning_path)


func load_tuning() -> void:
    var config := ConfigFile.new()
    if config.load(tuning_path) != OK:
        return
    for tunable: Dictionary in TUNABLES:
        if config.has_section_key(tunable["target"], tunable["prop"]):
            set_value(tunable, config.get_value(tunable["target"], tunable["prop"]))


func clear_tuning() -> void:
    reset_stats()
    if FileAccess.file_exists(tuning_path):
        DirAccess.remove_absolute(tuning_path)


func _target(target: String) -> Resource:
    match target:
        "gs":
            return _base_shifter
        "world":
            return _base_world
    return _base_astronaut


func _effective(target: String) -> Resource:
    match target:
        "gs":
            return gs_stats
        "world":
            return world_stats
    return astronaut_stats
