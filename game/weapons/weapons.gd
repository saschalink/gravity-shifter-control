class_name Weapons
## The catalogue of weapons the astronaut finds in levels.

## symbol: the character in the object grid of a level.
const LIST := [
    {"id": "laser", "title": "LASER", "text": "A BEAM BOTH WAYS ALONG THE CORRIDOR.", "charges": 3, "symbol": "1", "color": Palette.RED},
    {"id": "satellite", "title": "SATELLITE", "text": "ORBITS YOU FOR A WHILE AND HITS WHAT IT MEETS.", "charges": 2, "symbol": "2", "color": Palette.LIGHT},
    {"id": "singularity", "title": "SINGULARITY", "text": "THROWN AHEAD: PULLS EVERYTHING IN, THEN COLLAPSES.", "charges": 2, "symbol": "3", "color": Palette.MAGENTA},
    {"id": "stasis", "title": "STASIS", "text": "FREEZES EVERY CREATURE UNDER THE DOME FOR A MOMENT.", "charges": 2, "symbol": "4", "color": Palette.VISOR_SHINE},
    {"id": "seeker", "title": "SEEKER", "text": "A MISSILE THAT HUNTS THE NEAREST CREATURE.", "charges": 3, "symbol": "5", "color": Palette.ORANGE},
]


static func find(id: String) -> Dictionary:
    for weapon: Dictionary in LIST:
        if weapon["id"] == id:
            return weapon
    return {}


static func ids() -> Array[String]:
    var result: Array[String] = []
    for weapon: Dictionary in LIST:
        result.append(weapon["id"])
    return result


static func symbols() -> String:
    var result := ""
    for weapon: Dictionary in LIST:
        result += weapon["symbol"]
    return result


static func by_symbol(symbol: String) -> String:
    for weapon: Dictionary in LIST:
        if weapon["symbol"] == symbol:
            return weapon["id"]
    return ""


static func charges(id: String) -> int:
    var weapon := find(id)
    return int(weapon.get("charges", 0))


static func color(id: String) -> Color:
    var weapon := find(id)
    return weapon.get("color", Palette.WHITE)
