class_name Upgrades
## The catalogue of upgrades and items, and how they change the stats.

## Price of level 1, 2, 3 of any upgrade.
const COSTS: Array[int] = [250, 600, 1200]
## Share of its value or price that sells at each level of the scraper.
const SCRAP_SHARES: Array[float] = [0.3, 0.5, 0.75]

## An entry: kind "upgrade" (the default) or "item"; target "astronaut"
## (default) or "gs"; steps: one help line per level, start the one for level
## 0; items: weight, how often it is found (1 = as often as most), and value,
## what one level is worth.
## An effect: add and mul apply once per level; with a level the effect
## applies once, from that level on; min: the property never drops below this
## (0 without); int: the property is a whole number.
const LIST := [
    # --- bought in the shop ---
    {"id": "boots", "title": "BOOTS", "text": "WALKS FASTER.", "levels": 3, "unit": "PX/S",
            "effects": [{"prop": "walk_speed", "add": 4.0}]},
    {"id": "tool", "title": "TOOL", "text": "DRILLS THROUGH BLOCKERS FASTER.", "levels": 3, "unit": "DAMAGE/S",
            "effects": [{"prop": "drill_dps", "add": 0.5}]},
    {"id": "tank", "title": "OXYGEN TANK", "text": "A QUARTER MORE OXYGEN PER LEVEL.", "levels": 3, "unit": "S",
            "effects": [{"prop": "max_oxygen", "add": 15.0}]},
    {"id": "suit", "title": "SUIT", "text": "ONE MORE HEART.", "levels": 2, "unit": "HP",
            "effects": [{"prop": "max_hp", "add": 1.0, "int": true}]},
    {"id": "lamp", "title": "LAMP", "text": "SEES FURTHER.", "levels": 2, "unit": "PX",
            "effects": [{"prop": "sight_radius", "add": 60.0}]},
    {"id": "map", "title": "MAP", "text": "MINIMAP, THEN THE EXIT, THEN ARTIFACTS.", "levels": 3, "start": "NO MINIMAP, ONLY GENERAL TIPS.",
            "steps": ["A MINIMAP OF THE EXPLORED AREA.", "THE EXIT ON THE MINIMAP.", "ARTIFACTS AND ITEMS ON THE MINIMAP."],
            "effects": [{"prop": "map_level", "add": 1.0, "int": true}]},
    {"id": "shield", "title": "SHIELD", "text": "ELECTRIC SHIELD. THROWS CREATURES BACK. NEEDS BATTERY.", "levels": 3, "unit": "USES PER LEVEL",
            "effects": [{"prop": "shield_charges", "add": 1.0, "int": true}]},
    {"id": "antenna", "title": "ANTENNA", "text": "CLEARER RADIO: ONE KEY LESS PER ORDER.", "levels": 2, "unit": "KEYS",
            "effects": [{"prop": "sequence_length", "add": -1.0, "min": 3.0, "int": true}]},
    {"id": "slots", "title": "EXTRA SLOTS", "text": "ONE MORE SLOT FOR THE ITEMS YOU FIND.", "levels": 2, "start": "THREE SLOTS",
            "steps": ["FOUR SLOTS", "FIVE SLOTS"], "effects": []},
    {"id": "stacking", "title": "SLOT EXTENSION", "text": "STACKS ITEMS OF A KIND IN ONE SLOT.", "levels": 2, "start": "ONLY ONE OF A KIND GOES INTO THE SLOTS.",
            "steps": ["TWO OF A KIND STACK TO LEVEL 2.", "THREE OF A KIND STACK TO LEVEL 3."], "effects": []},
    {"id": "foreshadowing", "title": "FORESHADOWING", "text": "THE NEXT QUESTION SHOWS UP AHEAD OF TIME.", "levels": 3, "start": "QUESTIONS COME WITHOUT WARNING.",
            "steps": ["A PREVIEW OF THE NEXT JUNCTION.", "A QUARTER MORE TIME TO ANSWER.", "A KEY LIGHTS ITS ROW, THE PREVIEW COMES EARLIER."],
            "effects": [{"prop": "decision_preview", "set": true, "level": 1}, {"prop": "decision_time", "mul": 1.25, "level": 2},
                    {"prop": "preview_flash", "set": true, "level": 3}, {"prop": "preview_lead_ms", "add": 1000, "level": 3, "int": true}]},
    {"id": "scraper", "title": "SCRAPER", "text": "SELLS FOUND ITEMS AND BOUGHT LEVELS.", "levels": 3, "start": "NOTHING CAN BE SOLD.",
            "steps": ["SELLS AT 30% OF THE VALUE.", "SELLS AT 50% OF THE VALUE.", "SELLS AT 75% OF THE VALUE."], "effects": []},
    # --- found in levels ---
    {"id": "motor", "kind": "item", "value": 300, "title": "MOTOR", "text": "SHIFTER MOVES FASTER AROUND THE DOME.", "levels": 3, "unit": "RAD/S",
            "target": "gs", "effects": [{"prop": "rotate_speed", "add": 0.5}]},
    {"id": "coil", "kind": "item", "value": 300, "title": "COIL", "text": "STRONGER PULL.", "levels": 3, "unit": "PX/S2",
            "target": "gs", "effects": [{"prop": "force", "add": 70.0}]},
    {"id": "cooler", "kind": "item", "value": 300, "title": "COOLER", "text": "SHORTER COOLDOWN AFTER A PULSE.", "levels": 3, "unit": "S",
            "target": "gs", "effects": [{"prop": "cooldown", "add": -0.25, "min": 0.2}]},
    {"id": "charger", "kind": "item", "value": 300, "title": "CHARGER", "text": "BATTERY REFILLS FASTER.", "levels": 3, "unit": "S/S",
            "target": "gs", "effects": [{"prop": "recharge_rate", "add": 0.08}]},
    {"id": "aim", "kind": "item", "value": 500, "title": "WEAPON INTELLIGENCE", "text": "AIMS LASER, SINGULARITY, AND SEEKER AT A CREATURE.", "levels": 1,
            "start": "WEAPONS FLY THE WAY YOU WALK.", "steps": ["THE NEAREST CREATURE IN SIGHT IS THE TARGET."],
            "effects": [{"prop": "weapon_aim", "set": true}]},
    {"id": "cone", "kind": "item", "value": 300, "title": "CONE EXTENSION", "text": "A WIDER DOME: THE FIELD REACHES FURTHER.", "levels": 3, "unit": "PX",
            "target": "gs", "effects": [{"prop": "dome_radius", "add": 25.0}]},
    {"id": "sensor", "kind": "item", "value": 400, "title": "ECHO SENSOR", "text": "TURNS BACK BEFORE THE END OF A DEAD END.", "levels": 3,
            "start": "WALKS INTO EVERY DEAD END.",
            "steps": ["TURNS BACK 5 PX BEFORE THE END.", "TURNS BACK 10 PX BEFORE THE END.", "TURNS BACK 38 PX BEFORE THE END, OUT OF REACH OF ITEMS."],
            "warning": "USE WITH MAGNETS OR SACRIFICE ITEMS IN CORNERS FOR SPEED.",
            "effects": [{"prop": "dead_end_sight", "add": 5.0, "level": 1}, {"prop": "dead_end_sight", "add": 5.0, "level": 2},
                    {"prop": "dead_end_sight", "add": 28.0, "level": 3}]},
    {"id": "navigator", "kind": "item", "value": 800, "title": "NAVIGATOR", "text": "THE WAY OUT LIGHTS UP ON THE FLOOR NOW AND THEN.", "levels": 3, "weight": 0.35,
            "start": "THE WAY OUT IS YOURS TO FIND.",
            "steps": ["EVERY 60 S THE WAY OUT SHOWS FOR 3 S.", "EVERY 45 S THE WAY OUT SHOWS FOR 4 S.", "EVERY 30 S THE WAY OUT SHOWS FOR 5 S."],
            "effects": [{"prop": "navigator_interval", "set": 60.0, "level": 1}, {"prop": "navigator_interval", "set": 45.0, "level": 2},
                    {"prop": "navigator_interval", "set": 30.0, "level": 3}, {"prop": "navigator_time", "add": 1.0}, {"prop": "navigator_time", "add": 2.0, "level": 1}]},
    {"id": "deflector", "kind": "item", "value": 500, "title": "DEFLECTOR", "text": "DEBRIS THAT HITS YOU DOES LESS HARM.", "levels": 3,
            "start": "FLYING CRATES AND ROCKS HURT.",
            "steps": ["THEY DO HALF THE HARM.", "THEY DO A QUARTER OF THE HARM.", "THEY BOUNCE OFF IN SPARKS."],
            "effects": [{"prop": "impact_deflection", "add": 0.25}, {"prop": "impact_deflection", "add": 0.25, "level": 1}]},
    {"id": "sofa", "kind": "item", "value": 500, "title": "SOFA", "text": "A LEVEL CLEARED HEALS A HEART AND A HALF.", "levels": 1, "unit": "HP",
            "effects": [{"prop": "rest_heal", "add": 1.5}]},
    {"id": "magnet", "kind": "item", "value": 400, "title": "MAGNET", "text": "PICKUPS CLOSE BY FLY TO YOU.", "levels": 3,
            "start": "PICKUPS STAY WHERE THEY LIE.", "steps": ["REACH 40 PX, NOT QUITE A CELL.", "REACH 64 PX.", "REACH 88 PX, NOT QUITE TWO CELLS."],
            "effects": [{"prop": "magnet_reach", "add": 24.0}, {"prop": "magnet_reach", "add": 16.0, "level": 1}]},
    {"id": "luck", "kind": "item", "value": 400, "title": "LUCK TALISMAN", "text": "GOES THE RIGHT WAY MORE OFTEN, SHORTER PENALTIES.", "levels": 3,
            "start": "NO ORDER COSTS 6 S, A GARBLED ONE 3 S.",
            "steps": ["10% LUCKIER, NO ORDER 4 S, GARBLED 2 S.", "20% LUCKIER, NO ORDER 2 S, GARBLED 1 S.", "30% LUCKIER, NO ORDER 1 S, GARBLED 0.5 S."],
            "effects": [{"prop": "luck", "add": 0.1}, {"prop": "no_order_penalty", "add": -2.0, "min": 1.0}, {"prop": "garbled_penalty", "add": -1.0, "min": 0.5}]},
    {"id": "time", "kind": "item", "value": 400, "title": "TIME TRAVELLER", "text": "MORE TIME ON THE CLOCK OF EVERY LEVEL.", "levels": 3,
            "start": "THE CLOCK AS THE LEVEL SETS IT.", "steps": ["5% MORE TIME.", "10% MORE TIME.", "15% MORE TIME."],
            "effects": [{"prop": "time_bonus", "add": 0.05}]},
]


static func find(id: String) -> Dictionary:
    for upgrade: Dictionary in LIST:
        if upgrade["id"] == id:
            return upgrade
    return {}


static func ids() -> Array[String]:
    var result: Array[String] = []
    for upgrade: Dictionary in LIST:
        result.append(upgrade["id"])
    return result


static func is_item(id: String) -> bool:
    return find(id).get("kind", "upgrade") == "item"


static func of_kind(kind: String) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for upgrade: Dictionary in LIST:
        if upgrade.get("kind", "upgrade") == kind:
            result.append(upgrade)
    return result


static func upgrades() -> Array[Dictionary]:
    return of_kind("upgrade")


static func items() -> Array[Dictionary]:
    return of_kind("item")


static func levels_of(id: String) -> int:
    return int(find(id).get("levels", 0))


static func random_item() -> String:
    var all := items()
    var total := 0.0
    for item in all:
        total += float(item.get("weight", 1.0))
    var roll := randf() * total
    for item in all:
        roll -= float(item.get("weight", 1.0))
        if roll < 0.0:
            return item["id"]
    return all[-1]["id"] if not all.is_empty() else ""


## Price of the next level; -1 when there is none, or for an item.
static func cost(id: String, current_level: int) -> int:
    var upgrade := find(id)
    if upgrade.is_empty() or is_item(id) or current_level >= int(upgrade["levels"]) or current_level >= COSTS.size():
        return -1
    return COSTS[current_level]


## What the last bought level sells for; -1 when none was bought, or at no share.
static func refund(id: String, current_level: int, share: float) -> int:
    if current_level <= 0 or share <= 0.0 or find(id).is_empty() or is_item(id):
        return -1
    return roundi(COSTS[mini(current_level, COSTS.size()) - 1] * share)


static func scrap_share(scraper_level: int) -> float:
    if scraper_level <= 0:
        return 0.0
    return SCRAP_SHARES[mini(scraper_level, SCRAP_SHARES.size()) - 1]


## An upgrade found as an item (an older save) is worth what its first level costs.
static func value_of(id: String) -> int:
    var upgrade := find(id)
    if upgrade.is_empty():
        return 0
    return int(upgrade.get("value", COSTS[0]))


static func sale_price(id: String, level: int, share: float) -> int:
    return roundi(value_of(id) * level * share)


static func stats_of(upgrade: Dictionary, astronaut: AstronautStats, shifter: GravityShifterStats) -> Resource:
    return shifter if upgrade.get("target", "astronaut") == "gs" else astronaut


## The one effect that adds an amount per level; empty when the entry is not that simple.
static func value_effect(upgrade: Dictionary) -> Dictionary:
    var effects: Array = upgrade.get("effects", [])
    if effects.size() != 1:
        return {}
    var effect: Dictionary = effects[0]
    if effect.has("add") and not effect.has("level") and not effect.has("mul") and not effect.has("set"):
        return effect
    return {}


static func value_at(effect: Dictionary, level: int, base: float) -> float:
    var value := base
    var times := level
    if effect.has("level"):
        if level < int(effect["level"]):
            return base
        times = 1
    if effect.has("set"):
        return float(effect["set"])
    if effect.has("add"):
        value += float(effect["add"]) * times
    if effect.has("mul"):
        value *= pow(float(effect["mul"]), times)
    return maxf(value, float(effect.get("min", 0.0)))


## levels: {id: level}.
static func apply(levels: Dictionary, astronaut: AstronautStats, shifter: GravityShifterStats) -> void:
    for upgrade: Dictionary in LIST:
        # Never more than the entry has: a save may know more levels of it.
        var level: int = mini(levels.get(upgrade["id"], 0), int(upgrade["levels"]))
        if level <= 0:
            continue
        var target := stats_of(upgrade, astronaut, shifter)
        for effect: Dictionary in upgrade.get("effects", []):
            apply_effect(effect, level, target)


static func apply_effect(effect: Dictionary, level: int, target: Resource) -> void:
    var prop: String = effect["prop"]
    if effect.has("set"):
        if level >= int(effect.get("level", 1)):
            target.set(prop, effect["set"])
        return
    var value := value_at(effect, level, float(target.get(prop)))
    if effect.get("int", false):
        target.set(prop, roundi(value))
    else:
        target.set(prop, value)
