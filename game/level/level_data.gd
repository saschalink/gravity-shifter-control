class_name LevelData
extends Resource
## A level as two character grids of the same size; one character is one cell.
## terrain:  #  wall       .  corridor   S  start      X  exit
##           :  pocket: a dead-end nook the astronaut never walks into on its own
##           ,  open floor the astronaut ignores
## objects:  .  nothing    c  crate      C  three crates     r  rock
##           t  canister   n  net        p  spiked ball      u  upgrade
##           o  oxygen     a  artifact   h  medkit           H  large medkit
##           d  drifter    m  mine       g  guard
##           j  jammer that reverses the controls
##           i  jammer that inverts the field
##           1..5  a weapon, see Weapons.LIST

const WALL := "#"
const NAV := "."
const POCKET := ":"
const OPEN := ","
const START := "S"
const EXIT := "X"
const OBJECT_SYMBOLS := ".cCrtnpohHadmguji12345"

## Also the arrow order of decisions: up, right, down, left.
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

@export var title := ""
@export var cell_size := 48
@export var time_limit := 180.0
@export var pace := 1.0
## The way the astronaut walks off from the start. ZERO: it finds its way.
@export var start_heading := Vector2i.ZERO
@export var terrain: PackedStringArray
@export var objects: PackedStringArray


func width() -> int:
    return terrain[0].length() if terrain.size() > 0 else 0


func height() -> int:
    return terrain.size()


func terrain_at(cell: Vector2i) -> String:
    if cell.y < 0 or cell.y >= terrain.size():
        return WALL
    var row := terrain[cell.y]
    if cell.x < 0 or cell.x >= row.length():
        return WALL
    return row[cell.x]


func object_at(cell: Vector2i) -> String:
    if cell.y < 0 or cell.y >= objects.size():
        return "."
    var row := objects[cell.y]
    if cell.x < 0 or cell.x >= row.length():
        return "."
    return row[cell.x]


func is_floor(cell: Vector2i) -> bool:
    return terrain_at(cell) != WALL


func is_nav(cell: Vector2i) -> bool:
    var symbol := terrain_at(cell)
    return symbol == NAV or symbol == START or symbol == EXIT or symbol == POCKET


func is_pocket(cell: Vector2i) -> bool:
    return terrain_at(cell) == POCKET


func find(symbol: String) -> Vector2i:
    for y in terrain.size():
        var x := terrain[y].find(symbol)
        if x >= 0:
            return Vector2i(x, y)
    return Vector2i(-1, -1)


func start_cell() -> Vector2i:
    return find(START)


func exit_cell() -> Vector2i:
    return find(EXIT)


## The walls of a built level do not follow.
func set_terrain(cell: Vector2i, symbol: String) -> void:
    var row := terrain[cell.y]
    terrain[cell.y] = row.substr(0, cell.x) + symbol + row.substr(cell.x + 1)


func cell_center(cell: Vector2i) -> Vector2:
    return (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size


func world_to_cell(pos: Vector2) -> Vector2i:
    return Vector2i((pos / cell_size).floor())


func nav_exits(cell: Vector2i, exclude: Vector2i = Vector2i.ZERO) -> Array[Vector2i]:
    var exits: Array[Vector2i] = []
    for dir in DIRS:
        if dir != exclude and is_nav(cell + dir):
            exits.append(dir)
    return exits


## The neighbour of `from` on a shortest way over floor to `to`; `from` when there is none.
func next_step(from: Vector2i, to: Vector2i) -> Vector2i:
    if from == to or not is_floor(from) or not is_floor(to):
        return from
    var seen := {to: true}
    var queue: Array[Vector2i] = [to]
    var head := 0
    while head < queue.size():
        var cell := queue[head]
        head += 1
        for dir in DIRS:
            var next := cell + dir
            if seen.has(next) or not is_floor(next):
                continue
            if next == from:
                return cell
            seen[next] = true
            queue.append(next)
    return from


## Cells of the shortest way on foot; -1 when there is none.
func path_length(from: Vector2i, to: Vector2i) -> int:
    if not is_nav(from) or not is_nav(to):
        return -1
    var steps := {from: 0}
    var queue: Array[Vector2i] = [from]
    var head := 0
    while head < queue.size():
        var cell := queue[head]
        head += 1
        if cell == to:
            return steps[cell]
        for dir in nav_exits(cell):
            if not steps.has(cell + dir):
                steps[cell + dir] = steps[cell] + 1
                queue.append(cell + dir)
    return -1


## The first and the last cell included; empty when there is no way.
func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
    var way: Array[Vector2i] = []
    if not is_nav(from) or not is_nav(to):
        return way
    var came_from := {from: from}
    var queue: Array[Vector2i] = [from]
    var head := 0
    while head < queue.size() and not came_from.has(to):
        var cell := queue[head]
        head += 1
        for dir in nav_exits(cell):
            if not came_from.has(cell + dir):
                came_from[cell + dir] = cell
                queue.append(cell + dir)
    if not came_from.has(to):
        return way
    var cell := to
    while cell != from:
        way.push_front(cell)
        cell = came_from[cell]
    way.push_front(from)
    return way


func count_objects(symbol: String) -> int:
    var total := 0
    for row in objects:
        total += row.count(symbol)
    return total


func reachable_cells() -> Dictionary:
    var seen := {}
    var queue: Array[Vector2i] = [start_cell()]
    seen[queue[0]] = true
    while not queue.is_empty():
        var cell: Vector2i = queue.pop_back()
        for dir in nav_exits(cell):
            if not seen.has(cell + dir):
                seen[cell + dir] = true
                queue.append(cell + dir)
    return seen


## Empty when the level is usable.
func validate() -> PackedStringArray:
    var errors := PackedStringArray()
    if terrain.is_empty():
        errors.append("terrain is empty")
        return errors
    if objects.size() != terrain.size():
        errors.append("objects has %d rows, terrain has %d" % [objects.size(), terrain.size()])
    for y in terrain.size():
        if terrain[y].length() != width():
            errors.append("terrain row %d has %d cells, expected %d" % [y, terrain[y].length(), width()])
        if y < objects.size() and objects[y].length() != width():
            errors.append("objects row %d has %d cells, expected %d" % [y, objects[y].length(), width()])
    for y in height():
        for x in width():
            var cell := Vector2i(x, y)
            var on_border := x == 0 or y == 0 or x == width() - 1 or y == height() - 1
            if on_border and is_floor(cell):
                errors.append("border cell %s is not a wall" % cell)
            if object_at(cell) != "." and not is_floor(cell):
                errors.append("object '%s' at %s sits in a wall" % [object_at(cell), cell])
            if not OBJECT_SYMBOLS.contains(object_at(cell)):
                errors.append("unknown object '%s' at %s" % [object_at(cell), cell])
    if start_cell().x < 0:
        errors.append("no start (S)")
    if exit_cell().x < 0:
        errors.append("no exit (X)")
    if errors.is_empty() and not reachable_cells().has(exit_cell()):
        errors.append("exit is not reachable from the start")
    return errors
