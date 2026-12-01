class_name LevelGenerator
extends RefCounted
## Builds a LevelData; the same seed, difficulty and pace always give the same level.
## Corridors run on a lattice: every second cell can be a node, the cell between two nodes connects them.

# Planned against these, not against upgraded stats, so a seed gives the same level for everybody.
const WALK_SPEED := 30.0
const OXYGEN := 60.0
const OXYGEN_PICKUP := 30.0
const CELL := 48.0
## Seconds the tool needs through what may lie on the way.
const DRILL_TIMES := {"c": 2.5, "C": 7.5, "r": 6.0, "n": 1.0, "p": 4.0, "g": 6.0}
## Seconds a junction costs when nobody answers.
const DECISION_TIME := 4.0
## Seconds a junction costs a player who answers at once.
const DECISION_FAST := 1.0
## Share of the oxygen the way to the exit may cost without any help.
const OXYGEN_BUDGET := 0.7
## Seconds the time limit leaves a fast run on top.
const SLACK_FIRST := 24.0
const SLACK_LAST := 12.0
const SLACK_LEVELS := 20
const MIN_TIME_LIMIT := 45.0
const PICKUP_SYMBOLS := "ohHau12345"
const ATTEMPTS := 40

var _rng := RandomNumberGenerator.new()
var _params := {}
var _width := 0
var _height := 0
## cell -> terrain symbol; everything not in here is wall.
var _terrain := {}
## cell -> object symbol
var _objects := {}
var _used_nodes := {}
var _main_cells: Array[Vector2i] = []
## Every branch as cells from the junction outwards; the last one is the dead end.
var _branches: Array[Array] = []
var _pocket_cells: Array[Vector2i] = []
var _search_budget := 0


static func params_for(difficulty: int) -> Dictionary:
    var d := maxi(difficulty, 0)
    var half := int(d / 2.0)
    return {
        "difficulty": d,
        "cols": mini(8 + d, 12),
        "rows": mini(5 + half, 7),
        ## Lattice steps (two cells each).
        "main_steps": mini(9 + 2 * d, 22),
        "branches": mini(2 + half, 6),
        "branch_steps": 2 + mini(int(d / 3.0), 2),
        "pockets": mini(5 + half, 8),
        "blocker_chance": minf(0.2 + 0.02 * d, 0.32),
        "mines": mini(1 + half, 5),
        "drifters": mini(int((d + 1) / 2.0), 5),
        "guards": mini(half, 3),
        "jammers": 0 if d < 2 else (1 if d < 5 else (2 if d < 12 else 3)),
        "artifacts": mini(2 + half, 4),
        "weapons": 0 if d < 1 else (1 if d < 9 else 2),
        ## Share of the pocket floor that holds something to throw.
        "clutter": minf(0.85 + 0.01 * d, 0.95),
    }


static func start_oxygen(difficulty: int) -> float:
    return OXYGEN * (1.0 if difficulty <= 0 else RunState.astronaut_stats.oxygen_refill)


## Null only if no attempt produced a valid level.
static func generate(level_seed: int, difficulty: int, pace: float = 1.0) -> LevelData:
    for attempt in ATTEMPTS:
        var generator := LevelGenerator.new()
        var data := generator._build(level_seed + attempt * 7919, difficulty, pace)
        if data != null and data.validate().is_empty():
            return data
    return null


## Seconds to the exit along the shortest way: walking, drilling, deciding at every junction.
static func estimate_time(data: LevelData, decision_seconds: float = DECISION_TIME) -> float:
    var seconds := 0.0
    var cell := data.start_cell()
    var route := _route_to_exit(data)
    var pace := maxf(data.pace, 0.1)
    while route.has(cell) and route[cell] != Vector2i.ZERO:
        seconds += CELL / (WALK_SPEED * pace)
        if data.nav_exits(cell).size() >= 3:
            seconds += decision_seconds / pow(pace, 0.6)
        seconds += DRILL_TIMES.get(data.object_at(cell), 0.0)
        cell += route[cell]
    return seconds


static func fast_time(data: LevelData) -> float:
    return estimate_time(data, DECISION_FAST)


static func slack(difficulty: int) -> float:
    return lerpf(SLACK_FIRST, SLACK_LAST, clampf(difficulty / float(SLACK_LEVELS), 0.0, 1.0))


static func time_limit_for(data: LevelData, difficulty: int) -> float:
    return maxf(MIN_TIME_LIMIT, ceilf((fast_time(data) + slack(difficulty)) / 5.0) * 5.0)


## For every walkable cell the direction that leads to the exit.
static func _route_to_exit(data: LevelData) -> Dictionary:
    var exit := data.exit_cell()
    var route := {exit: Vector2i.ZERO}
    var queue: Array[Vector2i] = [exit]
    var head := 0
    while head < queue.size():
        var cell := queue[head]
        head += 1
        for dir in data.nav_exits(cell):
            if not route.has(cell + dir):
                route[cell + dir] = -dir
                queue.append(cell + dir)
    return route


func _build(level_seed: int, difficulty: int, pace: float) -> LevelData:
    _rng.seed = level_seed
    _params = params_for(difficulty)
    var cols: int = _params["cols"]
    var rows: int = _params["rows"]
    _width = cols * 2 + 1
    _height = rows * 2 + 1

    var start := Vector2i(_rng.randi_range(0, cols - 1), _rng.randi_range(0, rows - 1))
    var main_nodes := _find_path(start, _params["main_steps"])
    if main_nodes.is_empty():
        return null
    _main_cells = _carve(main_nodes)
    _terrain[_main_cells[0]] = LevelData.START
    _terrain[_main_cells[-1]] = LevelData.EXIT
    _add_branches(main_nodes)
    # A way that coils up tightly leaves no room beside it: try again.
    if _add_pockets() < mini(2, int(_params["pockets"])):
        return null
    _place_objects()

    var data := LevelData.new()
    data.pace = pace
    data.terrain = _rows_of(_terrain, LevelData.WALL)
    data.objects = _rows_of(_objects, ".")
    _add_oxygen(data)
    data.time_limit = time_limit_for(data, difficulty)
    return data


# --- corridors ---------------------------------------------------------------

func _cell_of(node: Vector2i) -> Vector2i:
    return node * 2 + Vector2i(1, 1)


func _node_is_free(node: Vector2i) -> bool:
    var inside: bool = node.x >= 0 and node.y >= 0 and node.x < int(_params["cols"]) and node.y < int(_params["rows"])
    return inside and not _used_nodes.has(node)


## A path of exactly `steps` steps that never touches itself; empty if the search gave up.
func _find_path(start: Vector2i, steps: int) -> Array[Vector2i]:
    var path: Array[Vector2i] = [start]
    _used_nodes[start] = true
    _search_budget = 4000
    if _extend(path, steps):
        return path
    return []


func _extend(path: Array[Vector2i], steps_left: int) -> bool:
    if steps_left == 0:
        return true
    _search_budget -= 1
    if _search_budget <= 0:
        return false
    for dir in _directions_from(path):
        var next: Vector2i = path[-1] + dir
        if not _node_is_free(next):
            continue
        path.append(next)
        _used_nodes[next] = true
        if _extend(path, steps_left - 1):
            return true
        path.pop_back()
        _used_nodes.erase(next)
    return false


func _directions_from(path: Array[Vector2i]) -> Array[Vector2i]:
    var dirs: Array[Vector2i] = []
    dirs.assign(_shuffled(LevelData.DIRS))
    if path.size() >= 2 and _rng.randf() < 0.55:
        var straight: Vector2i = path[-1] - path[-2]
        dirs.erase(straight)
        dirs.push_front(straight)
    return dirs


func _shuffled(items: Array) -> Array:
    var result := items.duplicate()
    for i in range(result.size() - 1, 0, -1):
        var j := _rng.randi_range(0, i)
        var swap: Variant = result[i]
        result[i] = result[j]
        result[j] = swap
    return result


func _carve(nodes: Array[Vector2i]) -> Array[Vector2i]:
    var cells: Array[Vector2i] = []
    for i in nodes.size():
        var cell := _cell_of(nodes[i])
        if i > 0:
            cells.append(cell - (nodes[i] - nodes[i - 1]))
        cells.append(cell)
    for cell in cells:
        if not _terrain.has(cell):
            _terrain[cell] = LevelData.NAV
    return cells


## Dead ends off the main path, never at its two ends and never two next to each other.
func _add_branches(main_nodes: Array[Vector2i]) -> void:
    var roots: Array[int] = []
    for index: int in _shuffled(range(1, main_nodes.size() - 1)):
        if roots.size() >= int(_params["branches"]):
            break
        if roots.has(index - 1) or roots.has(index + 1):
            continue
        if _grow_branch(main_nodes[index]):
            roots.append(index)
    var extra := mini(int(_params["branches"]) - 2, 2)
    for branch: Array in _shuffled(_branches.duplicate()):
        if extra <= 0:
            break
        if branch.size() >= 4:
            # branch[1] is the first node cell after the junction.
            var node: Vector2i = (branch[1] - Vector2i(1, 1)) / 2
            if _grow_branch(node):
                extra -= 1


func _grow_branch(root: Vector2i) -> bool:
    var nodes: Array[Vector2i] = [root]
    var wanted := _rng.randi_range(1, _params["branch_steps"])
    for step in wanted:
        var grown := false
        for dir in _directions_from(nodes):
            if _node_is_free(nodes[-1] + dir):
                nodes.append(nodes[-1] + dir)
                _used_nodes[nodes[-1]] = true
                grown = true
                break
        if not grown:
            break
    if nodes.size() < 2:
        return false
    var cells := _carve(nodes)
    cells.pop_front()
    _branches.append(cells)
    return true


## No two pockets open next to each other and none at a junction. Returns how many were made.
func _add_pockets() -> int:
    var made := 0
    var mouths := {}
    for index: int in _shuffled(range(2, _main_cells.size() - 3)):
        if made >= int(_params["pockets"]):
            break
        var cell := _main_cells[index]
        if mouths.has(index - 1) or mouths.has(index + 1) or _floor_neighbours(cell) != 2:
            continue
        var side := Vector2i.ZERO
        for dir: Vector2i in _shuffled(LevelData.DIRS):
            if _carve_open(cell + dir, cell):
                side = dir
                break
        if side == Vector2i.ZERO:
            continue
        mouths[index] = true
        made += 1
        var mouth := cell + side
        var deep := mouth
        if _rng.randf() < 0.55 and _carve_open(mouth + side, mouth):
            deep = mouth + side
        if _rng.randf() < 0.4:
            var bend := Vector2i(side.y, side.x) * (1 if _rng.randf() < 0.5 else -1)
            if not _carve_open(deep + bend, deep):
                _carve_open(deep - bend, deep)
    return made


## Pocket floor may only touch the cell it grows from, so it stays a dead end with one mouth.
func _carve_open(cell: Vector2i, from: Vector2i) -> bool:
    if cell.x < 1 or cell.y < 1 or cell.x > _width - 2 or cell.y > _height - 2:
        return false
    if _terrain.has(cell):
        return false
    for dir in LevelData.DIRS:
        var neighbour: Vector2i = cell + dir
        if neighbour != from and _terrain.has(neighbour):
            return false
    _terrain[cell] = LevelData.POCKET
    _pocket_cells.append(cell)
    return true


## 2 on a plain corridor cell, more at a junction or a pocket mouth.
func _floor_neighbours(cell: Vector2i) -> int:
    var count := 0
    for dir in LevelData.DIRS:
        if _terrain.has(cell + dir):
            count += 1
    return count


# --- objects -----------------------------------------------------------------

func _is_free(cell: Vector2i) -> bool:
    var symbol: String = _terrain.get(cell, LevelData.WALL)
    return not _objects.has(cell) and (symbol == LevelData.NAV or symbol == LevelData.POCKET)


func _place_objects() -> void:
    var start := _main_cells[0]
    var last := _main_cells.size() - 1
    var d := int(_params["difficulty"])

    var tips: Array[Vector2i] = []
    for branch in _branches:
        tips.append(branch[-1])
    tips.assign(_shuffled(tips))
    for i in tips.size():
        _objects[tips[i]] = "a" if i < int(_params["artifacts"]) else _supply()
    # From the second level on, one dead end holds an upgrade.
    if int(_params["drifters"]) > 0 and tips.size() >= 2:
        _objects[tips[-1]] = "u"

    # Mines: not close to the start, not next to each other, not at a junction.
    var mines: Array[int] = []
    for index: int in _shuffled(range(4, last - 1)):
        if mines.size() >= int(_params["mines"]):
            break
        var spaced := true
        for other in mines:
            if absi(other - index) < 3:
                spaced = false
        if spaced and _is_free(_main_cells[index]) and _floor_neighbours(_main_cells[index]) == 2:
            _objects[_main_cells[index]] = "m"
            mines.append(index)

    # Guards: straight pieces in the back part of the way, far apart.
    var guards: Array[int] = []
    for index: int in _shuffled(range(maxi(8, int(last * 0.4)), last - 2)):
        if guards.size() >= int(_params["guards"]):
            break
        var cell := _main_cells[index]
        var straight := cell - _main_cells[index - 1] == _main_cells[index + 1] - cell
        var spaced := guards.is_empty() or absi(guards[0] - index) >= 8
        # A guard that walks into a mine on its own would set it off.
        for mine in mines:
            if absi(mine - index) <= 3:
                spaced = false
        if straight and spaced and _is_free(cell):
            _objects[cell] = "g"
            guards.append(index)

    # Blockers, never at a junction of the main path.
    for index in range(3, last):
        var cell := _main_cells[index]
        if _is_free(cell) and _floor_neighbours(cell) == 2 and _rng.randf() < float(_params["blocker_chance"]):
            _objects[cell] = _blocker(d)
    for branch in _branches:
        for i in branch.size() - 1:
            if _is_free(branch[i]) and _rng.randf() < float(_params["blocker_chance"]) * 0.6:
                _objects[branch[i]] = "r" if _rng.randf() < 0.3 else _blocker(d)

    for cell in _pocket_cells:
        if _rng.randf() < float(_params["clutter"]):
            _objects[cell] = _arsenal(d)

    # Drifters and jammers, off the main path.
    var branch_cells: Array[Vector2i] = []
    for branch in _branches:
        for i in branch.size() - 1:
            branch_cells.append(branch[i])
    var lairs: Array[Vector2i] = []
    lairs.append_array(_pocket_cells)
    lairs.append_array(branch_cells)
    var drifters := 0
    for cell: Vector2i in _shuffled(lairs):
        if drifters >= int(_params["drifters"]):
            break
        if _is_free(cell) and Vector2(cell - start).length() >= 5.0:
            _objects[cell] = "d"
            drifters += 1

    var jammers := 0
    for cell: Vector2i in _shuffled(lairs):
        if jammers >= int(_params["jammers"]):
            break
        if _is_free(cell) and Vector2(cell - start).length() >= 6.0:
            _objects[cell] = "j" if _rng.randf() < 0.5 else "i"
            jammers += 1

    # Supplies and weapons from the second level on.
    if int(_params["drifters"]) > 0:
        _put_on_main_path(_supply(), 0.35)
    var weapons := int(_params["weapons"])
    if weapons >= 1:
        _put_on_main_path(_random_weapon(), _rng.randf_range(0.2, 0.7))
    if weapons >= 2:
        for cell: Vector2i in _shuffled(branch_cells):
            if _is_free(cell):
                _objects[cell] = _random_weapon()
                break


func _blocker(d: int) -> String:
    var roll := _rng.randf()
    if d >= 1 and roll < 0.15:
        return "p"
    if roll < 0.3:
        return "n"
    return "C" if _rng.randf() < 0.3 else "c"


func _arsenal(d: int) -> String:
    var roll := _rng.randf()
    if roll < 0.3:
        return "c"
    if roll < 0.5:
        return "r"
    if roll < 0.68:
        return "n"
    if roll < 0.84:
        return "p" if d >= 1 else "c"
    return "t" if d >= 2 else "r"


func _supply() -> String:
    var roll := _rng.randf()
    if roll < 0.5:
        return "o"
    return "h" if roll < 0.85 else "H"


func _random_weapon() -> String:
    var symbols := Weapons.symbols()
    return symbols[_rng.randi_range(0, symbols.length() - 1)]


## On a free cell near the given share of the way, at least `spacing` cells from other pickups if possible.
func _put_on_main_path(symbol: String, share: float, spacing: int = 4) -> bool:
    var wanted := clampi(roundi((_main_cells.size() - 1) * share), 2, _main_cells.size() - 2)
    var best := -1
    var best_distance := -1
    for offset in _main_cells.size():
        for index: int in [wanted + offset, wanted - offset]:
            if index < 2 or index > _main_cells.size() - 2 or not _is_free(_main_cells[index]):
                continue
            var distance := _pickup_distance(index)
            if distance >= spacing:
                _objects[_main_cells[index]] = symbol
                return true
            if distance > best_distance:
                best = index
                best_distance = distance
    if best < 0:
        return false
    _objects[_main_cells[best]] = symbol
    return true


## Cells along the main path to the nearest pickup on it.
func _pickup_distance(index: int) -> int:
    for offset in range(1, _main_cells.size()):
        for other: int in [index + offset, index - offset]:
            if other >= 0 and other < _main_cells.size() and PICKUP_SYMBOLS.contains(_objects.get(_main_cells[other], ".")):
                return offset
    return _main_cells.size()


func _add_oxygen(data: LevelData) -> void:
    var missing := estimate_time(data) - start_oxygen(int(_params["difficulty"])) * OXYGEN_BUDGET
    var needed := int(ceilf(maxf(missing, 0.0) / OXYGEN_PICKUP))
    for i in needed:
        _put_on_main_path("o", float(i + 1) / (needed + 1))
    if needed > 0:
        data.objects = _rows_of(_objects, ".")


func _rows_of(cells: Dictionary, empty: String) -> PackedStringArray:
    var rows := PackedStringArray()
    for y in _height:
        var row := ""
        for x in _width:
            row += cells.get(Vector2i(x, y), empty)
        rows.append(row)
    return rows
