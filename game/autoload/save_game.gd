extends Node
## What survives a run: banked points, the upgrades bought with them, records.

const BASE_SLOTS := 3
const SLOTS_UPGRADE := "slots"
const STACKING_UPGRADE := "stacking"
const SCRAPER_UPGRADE := "scraper"
## How points set by hand are called on the highscore board.
const FREE_POINTS := "Banked points"

var path := "user://save.cfg"

var points := 0
var best_score := 0
## Counted from 1.
var best_level := 0
var runs := 0
## Index into Planets.LIST.
var planet_reached := 0
var departure := 0
## Bought upgrade levels: {id: level}.
var upgrades := {}
## One per slot: {"id": String, "level": int}, {} = empty.
var slots: Array[Dictionary] = []
## Found items that wait for a slot, in the order found.
var stash: Array[Dictionary] = []
## {key: amount}, see ScoreEntry.STATS. Written with the next save only.
var career := {}
## Labels of everything that ever made the game easier for this astronaut.
var eased: Array[String] = []
## The name last entered on the highscore board.
var last_name := ""
var tutorial_warned := false
var tutorials_done: Array[String] = []


func _ready() -> void:
    _fit_slots()
    load_file()


static func item(id: String, level: int = 1) -> Dictionary:
    return {"id": id, "level": level}


## banked: the part of the score credited at warps already. True for a new best.
func bank_run(score: int, level_reached: int, banked: int = 0) -> bool:
    var new_best := score > best_score
    points += score - banked
    runs += 1
    best_score = maxi(best_score, score)
    best_level = maxi(best_level, level_reached)
    save_file()
    return new_best


func bank_points(amount: int) -> void:
    points += maxi(amount, 0)
    save_file()


func add_stat(key: String, amount: float = 1.0) -> void:
    career[key] = career.get(key, 0.0) + amount


func note_eased(labels: Array[String]) -> void:
    var before := eased.size()
    for label in labels:
        if not eased.has(label):
            eased.append(label)
    if eased.size() > before:
        save_file()


func set_last_name(value: String) -> void:
    last_name = value
    save_file()


func set_tutorial_warned() -> void:
    tutorial_warned = true
    save_file()


func note_tutorial_done(id: String) -> void:
    if not tutorials_done.has(id):
        tutorials_done.append(id)
        save_file()


func reach_planet(planet: int) -> void:
    planet_reached = maxi(planet_reached, planet)
    departure = mini(planet, Planets.last() - 1)
    save_file()


func set_departure(planet: int) -> void:
    departure = clampi(planet, 0, mini(planet_reached, Planets.last() - 1))
    save_file()


func upgrade_level(id: String) -> int:
    return upgrades.get(id, 0)


## False when it is maxed out or too expensive.
func buy(id: String) -> bool:
    var price := Upgrades.cost(id, upgrade_level(id))
    if price < 0 or price > points:
        return false
    points -= price
    upgrades[id] = upgrade_level(id) + 1
    _fit_slots()
    save_file()
    _refresh_stats()
    return true


## -1 when no level was bought or there is no scraper.
func refund_of(id: String) -> int:
    return Upgrades.refund(id, upgrade_level(id), scrap_share())


func sell(id: String) -> bool:
    var level := upgrade_level(id)
    var refund := refund_of(id)
    if refund < 0:
        return false
    points += refund
    if level <= 1:
        upgrades.erase(id)
    else:
        upgrades[id] = level - 1
    _fit_slots()
    save_file()
    _refresh_stats()
    return true


# --- found items ---

## Share of the value that things sell for; 0 without the scraper.
func scrap_share() -> float:
    return Upgrades.scrap_share(upgrade_level(SCRAPER_UPGRADE))


func sale_price(id: String, level: int) -> int:
    return Upgrades.sale_price(id, level, scrap_share())


## Returns what it brought; 0 when there is no scraper or no such item.
func sell_item(id: String, level: int) -> int:
    var price := sale_price(id, level)
    var index := stash.find(item(id, level))
    if price <= 0 or index < 0:
        return 0
    stash.remove_at(index)
    points += price
    save_file()
    return price


func slot_count() -> int:
    return BASE_SLOTS + upgrade_level(SLOTS_UPGRADE)


## Highest level items of a kind may be stacked to in one slot.
func stack_limit() -> int:
    return 1 + upgrade_level(STACKING_UPGRADE)


## Items of slots that are gone and a second item of a kind go into the stash.
func _fit_slots() -> void:
    while slots.size() > slot_count():
        var lost: Dictionary = slots.pop_back()
        if not lost.is_empty():
            stash.append(lost)
    var kinds := {}
    for i in slots.size():
        if slots[i].is_empty():
            continue
        if kinds.has(slots[i]["id"]):
            stash.append(slots[i])
            slots[i] = {}
        else:
            kinds[slots[i]["id"]] = true
    while slots.size() < slot_count():
        slots.append({})


func slot_id(slot: int) -> String:
    if slot < 0 or slot >= slots.size():
        return ""
    return slots[slot].get("id", "")


func slot_level(slot: int) -> int:
    if slot < 0 or slot >= slots.size():
        return 0
    return int(slots[slot].get("level", 0))


func free_slot() -> int:
    return slots.find({})


## Levels of an entry that the slots hold together.
func slotted_level(id: String) -> int:
    return slot_levels().get(id, 0)


func has_room_for(id: String, level: int) -> bool:
    return slotted_level(id) + level <= Upgrades.levels_of(id)


## The slot an item would be stacked into; -1 when there is none.
func stack_slot(id: String, level: int) -> int:
    var best := -1
    for i in slots.size():
        if slot_id(i) != id or slot_level(i) + level > stack_limit():
            continue
        if best < 0 or slot_level(i) > slot_level(best):
            best = i
    return best


## Where an item would go; -1 when no slot takes it. A kind sits in one slot only.
func fit(id: String, level: int) -> int:
    if not has_room_for(id, level):
        return -1
    var slot := stack_slot(id, level)
    if slot >= 0:
        return slot
    return -1 if slotted_level(id) > 0 else free_slot()


func _put(slot: int, moving: Dictionary) -> void:
    if slot_id(slot) == moving["id"]:
        slots[slot]["level"] = slot_level(slot) + int(moving["level"])
    else:
        slots[slot] = moving.duplicate()


## Into a slot, otherwise into the stash. Returns the slot, or -1.
func add_item(id: String, level: int = 1) -> int:
    var found := item(id, level)
    var slot := fit(id, level)
    if slot >= 0:
        _put(slot, found)
    else:
        stash.append(found)
    save_file()
    _refresh_stats()
    return slot


## From the stash into the slots. Returns the slot, -1 when no slot takes it.
func place(stash_index: int) -> int:
    if stash_index < 0 or stash_index >= stash.size():
        return -1
    var moving := stash[stash_index]
    var slot := fit(moving["id"], int(moving["level"]))
    if slot < 0:
        return -1
    stash.remove_at(stash_index)
    _put(slot, moving)
    save_file()
    _refresh_stats()
    return slot


func take_out(slot: int) -> bool:
    if slot < 0 or slot >= slots.size() or slots[slot].is_empty():
        return false
    stash.append(slots[slot])
    slots[slot] = {}
    save_file()
    _refresh_stats()
    return true


## Returns how many items that were; a stacked one counts every level.
func clear_slots() -> int:
    var lost := 0
    for i in slots.size():
        lost += slot_level(i)
        slots[i] = {}
    if lost > 0:
        save_file()
        _refresh_stats()
    return lost


func clear_stash() -> int:
    var lost := 0
    for stored in stash:
        lost += int(stored["level"])
    stash.clear()
    if lost > 0:
        save_file()
    return lost


## Upgrade levels the items in the slots are worth: {id: level}.
func slot_levels() -> Dictionary:
    var levels := {}
    for slotted in slots:
        if not slotted.is_empty():
            levels[slotted["id"]] = levels.get(slotted["id"], 0) + int(slotted["level"])
    return levels


## Every kind and level once, in the order of the catalogue, higher levels
## first: [{"id": String, "level": int, "count": int}, ...]
func stash_groups() -> Array[Dictionary]:
    var groups: Array[Dictionary] = []
    for id in Upgrades.ids():
        var counts := {}
        for stored in stash:
            if stored["id"] == id:
                counts[int(stored["level"])] = counts.get(int(stored["level"]), 0) + 1
        var levels := counts.keys()
        levels.sort()
        levels.reverse()
        for level: int in levels:
            groups.append({"id": id, "level": level, "count": counts[level]})
    return groups


func clear_points() -> void:
    points = 0
    save_file()


func set_points(value: int) -> void:
    if value > points:
        note_eased([FREE_POINTS])
    points = maxi(value, 0)
    save_file()


func has_gear() -> bool:
    return points > 0 or upgrades.values().any(func(level: int) -> bool: return level > 0) \
            or not stash.is_empty() or slots.any(func(slot: Dictionary) -> bool: return not slot.is_empty())


func reset_astronaut() -> void:
    points = 0
    clear_upgrades()


## Forgets the bought upgrades and the found items.
func clear_upgrades() -> void:
    upgrades = {}
    stash.clear()
    slots.clear()
    _fit_slots()
    save_file()
    _refresh_stats()


func save_file() -> void:
    var config := ConfigFile.new()
    config.set_value("save", "points", points)
    config.set_value("save", "best_score", best_score)
    config.set_value("save", "best_level", best_level)
    config.set_value("save", "runs", runs)
    config.set_value("save", "planet_reached", planet_reached)
    config.set_value("save", "departure", departure)
    config.set_value("save", "upgrades", upgrades)
    config.set_value("save", "slots", slots)
    config.set_value("save", "stash", stash)
    config.set_value("save", "career", career)
    config.set_value("save", "eased", eased)
    config.set_value("save", "last_name", last_name)
    config.set_value("save", "tutorial_warned", tutorial_warned)
    config.set_value("save", "tutorials_done", tutorials_done)
    config.save(path)


func load_file() -> void:
    var config := ConfigFile.new()
    if config.load(path) != OK:
        return
    points = config.get_value("save", "points", 0)
    best_score = config.get_value("save", "best_score", 0)
    best_level = config.get_value("save", "best_level", 0)
    runs = config.get_value("save", "runs", 0)
    planet_reached = clampi(config.get_value("save", "planet_reached", 0), 0, Planets.last())
    departure = clampi(config.get_value("save", "departure", planet_reached), 0, mini(planet_reached, Planets.last() - 1))
    upgrades = config.get_value("save", "upgrades", {})
    slots.clear()
    for saved: Variant in config.get_value("save", "slots", []):
        slots.append(_parse_item(saved))
    stash.clear()
    for saved: Variant in config.get_value("save", "stash", []):
        var parsed := _parse_item(saved)
        if not parsed.is_empty():
            stash.append(parsed)
    career = config.get_value("save", "career", {})
    eased.assign(config.get_value("save", "eased", []))
    last_name = config.get_value("save", "last_name", "")
    tutorial_warned = config.get_value("save", "tutorial_warned", false)
    tutorials_done.assign(config.get_value("save", "tutorials_done", []))
    _adopt_catalogue()
    # The save may hold no slots or another number of them.
    _fit_slots()
    _refresh_stats()


## Takes {"id", "level"} or, from older saves, the bare id; {} for anything else.
func _parse_item(saved: Variant) -> Dictionary:
    if saved is String and saved != "":
        return item(saved)
    if saved is Dictionary and (saved as Dictionary).has("id"):
        return item(saved["id"], maxi(int(saved.get("level", 1)), 1))
    return {}


## Older saves: bought levels of what is an item become items in the stash;
## what the catalogue does not know is dropped.
func _adopt_catalogue() -> void:
    for id: String in upgrades.keys():
        if Upgrades.is_item(id):
            for i in int(upgrades[id]):
                stash.append(item(id))
        if Upgrades.find(id).is_empty() or Upgrades.is_item(id):
            upgrades.erase(id)
    for i in slots.size():
        if not slots[i].is_empty() and Upgrades.find(slots[i]["id"]).is_empty():
            slots[i] = {}
    stash.assign(stash.filter(func(stored: Dictionary) -> bool: return not Upgrades.find(stored["id"]).is_empty()))


## SaveGame loads before RunState exists; RunState reads the upgrades itself then.
func _refresh_stats() -> void:
    if RunState.is_node_ready():
        RunState.rebuild_stats()


func reset() -> void:
    points = 0
    best_score = 0
    best_level = 0
    runs = 0
    planet_reached = 0
    departure = 0
    upgrades = {}
    career = {}
    eased.clear()
    last_name = ""
    tutorial_warned = false
    tutorials_done.clear()
    stash.clear()
    slots.clear()
    _fit_slots()
    _refresh_stats()
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(path)
