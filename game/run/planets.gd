class_name Planets
## The journey from the edge of the solar system inwards to Earth. Every
## planet is a stretch of levels.

## pace: multiplier of the tempo at the first level of the planet; it
## rises towards the next planet's pace over the levels of this one.
## floor, edge, ambient: floor, bright edge of the walls and light outside
## the lamp in its levels. color: the planet on the cards and the journey map.
## size: diameter on the journey map, px.
const LIST := [
    {"id": "pluto", "name": "PLUTO", "levels": 3, "pace": 1.0, "color": Palette.PLUTO_EDGE, "size": 8,
            "floor": Palette.PLUTO_FLOOR, "edge": Palette.PLUTO_EDGE, "ambient": Palette.PLUTO_AMBIENT},
    {"id": "neptune", "name": "NEPTUNE", "levels": 3, "pace": 1.12, "color": Palette.NEPTUNE_EDGE, "size": 34,
            "floor": Palette.NEPTUNE_FLOOR, "edge": Palette.NEPTUNE_EDGE, "ambient": Palette.NEPTUNE_AMBIENT},
    {"id": "uranus", "name": "URANUS", "levels": 3, "pace": 1.26, "color": Palette.URANUS_EDGE, "size": 36,
            "floor": Palette.URANUS_FLOOR, "edge": Palette.URANUS_EDGE, "ambient": Palette.URANUS_AMBIENT},
    {"id": "saturn", "name": "SATURN", "levels": 4, "pace": 1.42, "color": Palette.SATURN_EDGE, "size": 54,
            "floor": Palette.SATURN_FLOOR, "edge": Palette.SATURN_EDGE, "ambient": Palette.SATURN_AMBIENT},
    {"id": "jupiter", "name": "JUPITER", "levels": 4, "pace": 1.6, "color": Palette.JUPITER_EDGE, "size": 60,
            "floor": Palette.JUPITER_FLOOR, "edge": Palette.JUPITER_EDGE, "ambient": Palette.JUPITER_AMBIENT},
    {"id": "mars", "name": "MARS", "levels": 4, "pace": 1.82, "color": Palette.MARS_EDGE, "size": 14,
            "floor": Palette.MARS_FLOOR, "edge": Palette.MARS_EDGE, "ambient": Palette.MARS_AMBIENT},
    # The destination: no levels, its pace is where the curve ends.
    {"id": "earth", "name": "EARTH", "levels": 0, "pace": 2.0, "color": Palette.GREEN, "size": 18},
]


static func count() -> int:
    return LIST.size()


## Index of the destination, the planet without levels.
static func last() -> int:
    return LIST.size() - 1


static func total_levels() -> int:
    var total := 0
    for planet: Dictionary in LIST:
        total += int(planet["levels"])
    return total


static func first_level(planet: int) -> int:
    var index := 0
    for i in clampi(planet, 0, last()):
        index += int(LIST[i]["levels"])
    return index


## Past the end it is the last planet with levels.
static func planet_of(level_index: int) -> int:
    var index := 0
    for i in LIST.size():
        var levels: int = LIST[i]["levels"]
        if levels > 0 and level_index < index + levels:
            return i
        index += levels
    return last() - 1


static func info(planet: int) -> Dictionary:
    return LIST[clampi(planet, 0, last())]


## Counted from 0.
static func level_in_planet(level_index: int) -> int:
    return level_index - first_level(planet_of(level_index))


static func is_last_in_planet(level_index: int) -> bool:
    var planet := planet_of(level_index)
    return level_in_planet(level_index) >= int(LIST[planet]["levels"]) - 1


static func is_journey_complete(level_index: int) -> bool:
    return level_index >= total_levels()


## "PLUTO 2"
static func title(level_index: int) -> String:
    return "%s %d" % [info(planet_of(level_index))["name"], level_in_planet(level_index) + 1]


static func floor_tint(planet: int) -> Color:
    return _tint(info(planet)["floor"], Palette.FLOOR)


static func rock_tint(planet: int) -> Color:
    return _tint(info(planet)["edge"], Palette.ROCK_EDGE)


## May be above 1 per channel.
static func _tint(wanted: Color, painted: Color) -> Color:
    return Color(wanted.r / painted.r, wanted.g / painted.g, wanted.b / painted.b)


static func pace_of(level_index: int) -> float:
    if level_index < 0:
        return float(LIST[0]["pace"])
    var planet := planet_of(level_index)
    var here: Dictionary = LIST[planet]
    var next: Dictionary = LIST[mini(planet + 1, last())]
    var share := float(level_in_planet(level_index)) / maxf(int(here["levels"]), 1)
    return lerpf(here["pace"], next["pace"], clampf(share, 0.0, 1.0))


static func apply_pace(pace: float, astronaut: AstronautStats, shifter: GravityShifterStats, world: WorldStats) -> void:
    var p := maxf(pace, 0.1)
    var half := sqrt(p)
    astronaut.walk_speed *= p
    astronaut.decision_time /= pow(p, 0.6)
    world.enemy_speed *= p
    world.mine_fuse_time /= half
    world.prop_max_speed *= half
    shifter.rotate_speed *= half
    shifter.force *= half
    shifter.recharge_rate *= half
    shifter.cooldown = maxf(shifter.cooldown / half, 0.2)
