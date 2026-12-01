class_name Level
extends Node2D
## Turns a LevelData into walls, elements and pickups, and draws the terrain.

const CRATE := preload("res://game/props/crate.tscn")
const ROCK := preload("res://game/props/rock.tscn")
const CANISTER := preload("res://game/props/canister.tscn")
const NET := preload("res://game/props/net.tscn")
const SPIKE := preload("res://game/props/spike.tscn")
const DRIFTER := preload("res://game/enemies/drifter.tscn")
const MINE := preload("res://game/enemies/mine.tscn")
const GUARD := preload("res://game/enemies/guard.tscn")
const JAMMER_REVERSE := preload("res://game/enemies/jammer_reverse.tscn")
const JAMMER_INVERT := preload("res://game/enemies/jammer_invert.tscn")
const PICKUP := preload("res://game/pickups/pickup.tscn")
const EXIT_GATE := preload("res://game/pickups/exit_gate.tscn")
const CLUSTER_OFFSETS: Array[Vector2] = [Vector2(-9, -8), Vector2(9, -6), Vector2(0, 9)]

## px the light reaches into a wall.
const LIT_RIM := 9.0
const MARGIN_CELLS := 10
## One floor cell in this many is a whole picture from the "floors" sheet.
const PLATE_EVERY := 4

var data: LevelData
## Set them before build.
var floor_tint := Color.WHITE
var rock_tint := Color.WHITE

@onready var walls: StaticBody2D = $Walls
@onready var pickups: Node2D = $Pickups
@onready var props: Node2D = $Props
@onready var enemies: Node2D = $Enemies


func build(level_data: LevelData) -> void:
    data = level_data
    texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
    _build_walls()
    _build_occluders()
    _spawn_objects()
    queue_redraw()


func spawn_prop(scene: PackedScene, pos: Vector2) -> Prop:
    var prop: Prop = scene.instantiate()
    prop.position = pos
    props.add_child(prop)
    return prop


func spawn_enemy(scene: PackedScene, pos: Vector2) -> Enemy:
    var enemy: Enemy = scene.instantiate()
    enemy.level = data
    enemy.position = pos
    enemies.add_child(enemy)
    return enemy


func spawn_pickup(kind: Pickup.Kind, pos: Vector2, weapon_id: String = "") -> Pickup:
    var pickup: Pickup = PICKUP.instantiate()
    pickup.kind = kind
    pickup.weapon_id = weapon_id
    pickup.position = pos
    pickups.add_child(pickup)
    return pickup


## Merges wall cells into few rectangles, so sliding bodies meet few seams.
func _build_walls() -> void:
    var used := {}
    for y in data.height():
        for x in data.width():
            if not _is_free_wall(Vector2i(x, y), used):
                continue
            var columns := 1
            while _is_free_wall(Vector2i(x + columns, y), used) and x + columns < data.width():
                columns += 1
            var rows := 1
            while y + rows < data.height() and _row_is_free_wall(x, y + rows, columns, used):
                rows += 1
            for row in rows:
                for column in columns:
                    used[Vector2i(x + column, y + row)] = true
            var shape := RectangleShape2D.new()
            shape.size = Vector2(columns, rows) * data.cell_size
            var collider := CollisionShape2D.new()
            collider.shape = shape
            collider.position = (Vector2(x, y) + Vector2(columns, rows) / 2.0) * data.cell_size
            walls.add_child(collider)


## The sides that face floor are set back, so the rim of the wall is still lit.
func _build_occluders() -> void:
    var size := float(data.cell_size)
    for y in data.height():
        for x in data.width():
            var cell := Vector2i(x, y)
            if data.is_floor(cell) or not _touches_floor(cell):
                continue
            var north := data.is_floor(cell + Vector2i(0, -1))
            var east := data.is_floor(cell + Vector2i(1, 0))
            var south := data.is_floor(cell + Vector2i(0, 1))
            var west := data.is_floor(cell + Vector2i(-1, 0))
            var rect := Rect2(Vector2(cell) * size, Vector2(size, size))
            if north:
                rect = rect.grow_side(SIDE_TOP, -LIT_RIM)
            if east:
                rect = rect.grow_side(SIDE_RIGHT, -LIT_RIM)
            if south:
                rect = rect.grow_side(SIDE_BOTTOM, -LIT_RIM)
            if west:
                rect = rect.grow_side(SIDE_LEFT, -LIT_RIM)
            # Clockwise from the top left; a lit corner is cut out as a square.
            var points := PackedVector2Array()
            var rim := LIT_RIM
            if not north and not west and data.is_floor(cell + Vector2i(-1, -1)):
                points.append_array([rect.position + Vector2(0, rim), rect.position + Vector2(rim, rim), rect.position + Vector2(rim, 0)])
            else:
                points.append(rect.position)
            var corner := Vector2(rect.end.x, rect.position.y)
            if not north and not east and data.is_floor(cell + Vector2i(1, -1)):
                points.append_array([corner + Vector2(-rim, 0), corner + Vector2(-rim, rim), corner + Vector2(0, rim)])
            else:
                points.append(corner)
            if not south and not east and data.is_floor(cell + Vector2i(1, 1)):
                points.append_array([rect.end + Vector2(0, -rim), rect.end + Vector2(-rim, -rim), rect.end + Vector2(-rim, 0)])
            else:
                points.append(rect.end)
            corner = Vector2(rect.position.x, rect.end.y)
            if not south and not west and data.is_floor(cell + Vector2i(-1, 1)):
                points.append_array([corner + Vector2(rim, 0), corner + Vector2(rim, -rim), corner + Vector2(0, -rim)])
            else:
                points.append(corner)
            var shape := OccluderPolygon2D.new()
            shape.polygon = points
            var occluder := LightOccluder2D.new()
            occluder.occluder = shape
            walls.add_child(occluder)


func _touches_floor(cell: Vector2i) -> bool:
    for y in range(-1, 2):
        for x in range(-1, 2):
            if data.is_floor(cell + Vector2i(x, y)):
                return true
    return false


func _is_free_wall(cell: Vector2i, used: Dictionary) -> bool:
    return not data.is_floor(cell) and not used.has(cell)


func _row_is_free_wall(x: int, y: int, columns: int, used: Dictionary) -> bool:
    for column in columns:
        if not _is_free_wall(Vector2i(x + column, y), used):
            return false
    return true


func _spawn_objects() -> void:
    for y in data.height():
        for x in data.width():
            var cell := Vector2i(x, y)
            var center := data.cell_center(cell)
            match data.object_at(cell):
                "c":
                    spawn_prop(CRATE, center)
                "C":
                    for offset in CLUSTER_OFFSETS:
                        spawn_prop(CRATE, center + offset)
                "r":
                    spawn_prop(ROCK, center)
                "t":
                    spawn_prop(CANISTER, center)
                "n":
                    spawn_prop(NET, center)
                "p":
                    spawn_prop(SPIKE, center)
                "d":
                    spawn_enemy(DRIFTER, center)
                "m":
                    spawn_enemy(MINE, center)
                "g":
                    spawn_enemy(GUARD, center)
                "j":
                    spawn_enemy(JAMMER_REVERSE, center)
                "i":
                    spawn_enemy(JAMMER_INVERT, center)
                "o":
                    spawn_pickup(Pickup.Kind.OXYGEN, center)
                "h":
                    spawn_pickup(Pickup.Kind.MEDKIT, center)
                "H":
                    spawn_pickup(Pickup.Kind.MEDKIT_LARGE, center)
                "a":
                    spawn_pickup(Pickup.Kind.ARTIFACT, center)
                "u":
                    spawn_pickup(Pickup.Kind.UPGRADE, center)
                "1", "2", "3", "4", "5":
                    spawn_pickup(Pickup.Kind.WEAPON, center, Weapons.by_symbol(data.object_at(cell)))
    if data.exit_cell().x >= 0:
        _spawn_gate(data.exit_cell())


func _spawn_gate(cell: Vector2i) -> void:
    var gate: Node2D = EXIT_GATE.instantiate()
    gate.position = data.cell_center(cell)
    pickups.add_child(gate)


## Makes a corridor cell the exit of a level that was built without one.
func open_exit(cell: Vector2i) -> void:
    if data.exit_cell().x >= 0 or not data.is_nav(cell):
        return
    data.set_terrain(cell, LevelData.EXIT)
    _spawn_gate(cell)


func _draw() -> void:
    if data == null:
        return
    var tile := Art.frame_size(&"tiles").x
    var per_cell := maxi(int(data.cell_size / float(tile)), 1)
    var plates := Art.frame_size(&"floors").x == data.cell_size
    var margin := Vector2(MARGIN_CELLS, MARGIN_CELLS) * data.cell_size
    draw_texture_rect(Art.texture(&"rock_fill"), Rect2(-margin, Vector2(data.width(), data.height()) * data.cell_size + margin * 2.0), true, rock_tint)
    for y in data.height():
        for x in data.width():
            var cell := Vector2i(x, y)
            var is_floor := data.is_floor(cell)
            var plate := hash(cell)
            var whole := plates and is_floor and plate % PLATE_EVERY == 0
            if whole:
                var frame := int(plate / float(PLATE_EVERY)) % Art.frame_count(&"floors")
                draw_texture_rect_region(Art.texture(&"floors"), Rect2(Vector2(cell * data.cell_size), Vector2(Art.frame_size(&"floors"))), Art.region(&"floors", frame), floor_tint)
            for sub_y in per_cell:
                for sub_x in per_cell:
                    var sub := Vector2i(sub_x, sub_y)
                    var pos := Vector2(cell * data.cell_size + sub * tile)
                    var variant := hash(cell * per_cell + sub)
                    if is_floor:
                        if not whole:
                            _tile(pos, Art.tile(Art.Tile.FLOOR, variant), floor_tint)
                        _draw_shadows(cell, sub, per_cell - 1, pos)
                    else:
                        _tile(pos, _wall_tile(cell, sub, per_cell - 1, variant), rock_tint)


func _tile(pos: Vector2, frame: int, tint: Color = Color.WHITE) -> void:
    var size := Vector2(Art.frame_size(&"tiles"))
    draw_texture_rect_region(Art.texture(&"tiles"), Rect2(pos, size), Art.region(&"tiles", frame), tint)


func _draw_shadows(cell: Vector2i, sub: Vector2i, last: int, pos: Vector2) -> void:
    if sub.y == 0 and not data.is_floor(cell + Vector2i(0, -1)):
        _tile(pos, Art.tile(Art.Tile.SHADOW_N))
    if sub.x == last and not data.is_floor(cell + Vector2i(1, 0)):
        _tile(pos, Art.tile(Art.Tile.SHADOW_E))
    if sub.y == last and not data.is_floor(cell + Vector2i(0, 1)):
        _tile(pos, Art.tile(Art.Tile.SHADOW_S))
    if sub.x == 0 and not data.is_floor(cell + Vector2i(-1, 0)):
        _tile(pos, Art.tile(Art.Tile.SHADOW_W))


func _wall_tile(cell: Vector2i, sub: Vector2i, last: int, variant: int) -> int:
    var north := sub.y == 0 and data.is_floor(cell + Vector2i(0, -1))
    var south := sub.y == last and data.is_floor(cell + Vector2i(0, 1))
    var west := sub.x == 0 and data.is_floor(cell + Vector2i(-1, 0))
    var east := sub.x == last and data.is_floor(cell + Vector2i(1, 0))
    if north and west:
        return Art.tile(Art.Tile.OUTER_NW)
    if north and east:
        return Art.tile(Art.Tile.OUTER_NE)
    if south and east:
        return Art.tile(Art.Tile.OUTER_SE)
    if south and west:
        return Art.tile(Art.Tile.OUTER_SW)
    if north:
        return Art.tile(Art.Tile.EDGE_N, variant)
    if east:
        return Art.tile(Art.Tile.EDGE_E, variant)
    if south:
        return Art.tile(Art.Tile.EDGE_S, variant)
    if west:
        return Art.tile(Art.Tile.EDGE_W, variant)
    if sub == Vector2i(0, 0) and data.is_floor(cell + Vector2i(-1, -1)):
        return Art.tile(Art.Tile.INNER_NW)
    if sub == Vector2i(last, 0) and data.is_floor(cell + Vector2i(1, -1)):
        return Art.tile(Art.Tile.INNER_NE)
    if sub == Vector2i(last, last) and data.is_floor(cell + Vector2i(1, 1)):
        return Art.tile(Art.Tile.INNER_SE)
    if sub == Vector2i(0, last) and data.is_floor(cell + Vector2i(-1, 1)):
        return Art.tile(Art.Tile.INNER_SW)
    return Art.tile(Art.Tile.ROCK, variant)
