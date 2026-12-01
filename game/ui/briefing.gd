class_name Briefing
## The tip that control gives over the radio at the start of a level.

const COMPASS: Array[String] = ["EAST", "NORTH-EAST", "NORTH", "NORTH-WEST", "WEST", "SOUTH-WEST", "SOUTH", "SOUTH-EAST"]
## Cells of way to the exit that are a long way; below half of it is close.
const LONG_WAY := 28

## kind -> the lowest level of the Map upgrade that offers it.
const LEVELS := {"exit": 2, "far": 1, "near": 1, "upgrade": 3, "weapon": 0, "medkit": 2, "blank": 0}

static var _last_kind := ""
## The last kind that was about the level: general tips in between do not count.
static var _last_file_kind := ""
static var _read := ShuffleBag.new()


## level_index is counted from 0.
static func pick(data: LevelData, map_level: int, level_index: int) -> String:
    var all := tips(data, map_level)
    var share := Radio.book.mission_file_share if map_level <= 0 else Radio.book.mission_file_share_with_map
    if all.is_empty() or randf() >= share:
        var general := _general_tip(level_index, map_level)
        if general != "":
            _last_kind = "general"
            return general
    if all.is_empty():
        _add(all, map_level, "blank")
    var fresh := all.filter(func(tip: Dictionary) -> bool: return tip["kind"] != _last_file_kind)
    if fresh.is_empty():
        fresh = all
    var tip: Dictionary = fresh[randi_range(0, fresh.size() - 1)]
    _last_kind = tip["kind"]
    _last_file_kind = _last_kind
    return tip["text"]


## "" when the book has none for this level.
static func _general_tip(level_index: int, map_level: int) -> String:
    var wordings := Radio.wordings_of("tip", level_index)
    if map_level <= 0:
        wordings.append_array(Radio.wordings_of("tip_no_map", level_index))
    var chosen: Variant = _read.pick(wordings)
    return Radio.line([chosen]) if chosen != null else ""


## Every tip that fits the level and the map level: {"kind", "text"}.
static func tips(data: LevelData, map_level: int) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var start := data.start_cell()
    var exit := data.exit_cell()
    _add(result, map_level, "exit", compass(start, exit))
    var way := data.path_length(start, exit)
    if way >= LONG_WAY:
        _add(result, map_level, "far")
    elif way >= 0 and way < LONG_WAY / 2:
        _add(result, map_level, "near")
    var upgrade := nearest(data, "u", start)
    if upgrade.x >= 0:
        _add(result, map_level, "upgrade", compass(start, upgrade))
    if nearest(data, Weapons.symbols(), start).x >= 0:
        _add(result, map_level, "weapon")
    var medkit := nearest(data, "hH", start)
    if medkit.x >= 0:
        _add(result, map_level, "medkit", compass(start, medkit))
    return result


## Without a value only the wordings that need none are used.
static func _add(result: Array[Dictionary], map_level: int, kind: String, value: String = "") -> void:
    if map_level < int(LEVELS[kind]):
        return
    var wordings: Array = Radio.wordings_of(kind)
    if value == "":
        wordings = wordings.filter(func(wording: String) -> bool: return not wording.contains("%s"))
    if wordings.is_empty():
        return
    result.append({"kind": kind, "text": Radio.line(wordings, value)})


## North is up on the map.
static func compass(from: Vector2i, to: Vector2i) -> String:
    var delta := to - from
    if delta == Vector2i.ZERO:
        return "RIGHT HERE"
    var angle := atan2(-float(delta.y), float(delta.x))
    return COMPASS[posmod(roundi(angle / (PI / 4.0)), 8)]


## (-1, -1) when there is none.
static func nearest(data: LevelData, symbols: String, from: Vector2i) -> Vector2i:
    var best := Vector2i(-1, -1)
    var best_distance := INF
    for y in data.height():
        for x in data.width():
            var cell := Vector2i(x, y)
            if not symbols.contains(data.object_at(cell)):
                continue
            var distance := Vector2(cell - from).length()
            if distance < best_distance:
                best = cell
                best_distance = distance
    return best
