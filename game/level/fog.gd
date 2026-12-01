class_name Fog
extends Node2D
## Hides what the lamp has not lit yet: rock over the level, cut out by a shader along a mask.

const SHADER := preload("res://game/level/fog.gdshader")
## Px per texel of the mask.
const TEXEL := 8
## px between two samples along a line of sight.
const SAMPLE_STEP := 8.0
## px moved, or cosine of the turn of the beam, before the sight is checked again.
const LOOK_DISTANCE := 3.0
const LOOK_TURN := 0.996
## Light (0..1) at which a cell counts as seen.
const SEEN_LEVEL := 0.15
## In sight radii.
const BEAM_REACH := 1.6
const BEAM_HALF_ANGLE := deg_to_rad(30.0)
const BEAM_FEATHER := deg_to_rad(16.0)

var data: LevelData
var rock_tint := Color.WHITE
## Seen cells, floor and walls: {Vector2i: true}.
var seen := {}

var _floor_total := 0
var _floor_seen := 0
var _last_origin := Vector2.INF
var _last_radius := -1.0
var _last_direction := Vector2.ZERO
var _mask: Image
var _texture: ImageTexture
var _size := Vector2i.ZERO


func setup(level_data: LevelData) -> void:
    data = level_data
    seen.clear()
    _floor_seen = 0
    _floor_total = 0
    for y in data.height():
        for x in data.width():
            if data.is_floor(Vector2i(x, y)):
                _floor_total += 1
    _last_origin = Vector2.INF
    _last_radius = -1.0
    _last_direction = Vector2.ZERO
    texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
    # No lamp lights up what is unknown, or its beam would show on it.
    light_mask = 0
    var pixels := Vector2i(data.width(), data.height()) * data.cell_size
    _size = Vector2i(ceili(pixels.x / float(TEXEL)), ceili(pixels.y / float(TEXEL)))
    _mask = Image.create_empty(_size.x, _size.y, false, Image.FORMAT_L8)
    _texture = ImageTexture.create_from_image(_mask)
    var shader_material := ShaderMaterial.new()
    shader_material.shader = SHADER
    shader_material.set_shader_parameter("mask", _texture)
    shader_material.set_shader_parameter("level_size", Vector2(_size * TEXEL))
    material = shader_material
    queue_redraw()


func is_seen(cell: Vector2i) -> bool:
    return seen.has(cell)


## 0..1
func explored_ratio() -> float:
    return float(_floor_seen) / maxf(_floor_total, 1.0)


func reveal_all() -> void:
    if _floor_seen >= _floor_total:
        return
    for y in data.height():
        for x in data.width():
            seen[Vector2i(x, y)] = true
    _floor_seen = _floor_total
    _mask.fill(Color.WHITE)
    _texture.update(_mask)


## Returns the number of new floor cells. No beam when the direction is ZERO.
func look(origin: Vector2, radius: float, direction: Vector2 = Vector2.ZERO) -> int:
    var same_direction := direction == _last_direction \
            or (direction != Vector2.ZERO and _last_direction != Vector2.ZERO and direction.dot(_last_direction) >= LOOK_TURN)
    if radius == _last_radius and same_direction and origin.distance_to(_last_origin) < LOOK_DISTANCE:
        return 0
    _last_origin = origin
    _last_radius = radius
    _last_direction = direction
    var reach := radius * (BEAM_REACH if direction != Vector2.ZERO else 1.0)
    var lit := _lit_cells(origin, reach)

    var added := 0
    for cell: Vector2i in lit:
        if seen.has(cell) or not data.is_floor(cell):
            continue
        if _light(origin, radius, direction, data.cell_center(cell)) >= SEEN_LEVEL:
            _reveal(cell)
            added += 1

    var from := _texel(origin - Vector2(reach, reach))
    var to := _texel(origin + Vector2(reach, reach))
    var changed := false
    for ty in range(from.y, to.y + 1):
        for tx in range(from.x, to.x + 1):
            var center := Vector2(tx + 0.5, ty + 0.5) * TEXEL
            if not lit.has(data.world_to_cell(center)):
                continue
            var value := _light(origin, radius, direction, center)
            if value > _mask.get_pixel(tx, ty).r + 0.004:
                _mask.set_pixel(tx, ty, Color(value, value, value))
                changed = true
    if changed:
        _texture.update(_mask)
    return added


func _texel(point: Vector2) -> Vector2i:
    var texel := Vector2i((point / TEXEL).floor())
    return texel.clamp(Vector2i.ZERO, _size - Vector2i.ONE)


func _light(origin: Vector2, radius: float, direction: Vector2, point: Vector2) -> float:
    var offset := point - origin
    var distance := offset.length()
    var value := 1.0 - distance / maxf(radius, 1.0)
    if direction != Vector2.ZERO and distance > 0.0:
        var angle := absf(offset.angle_to(direction))
        var inside := clampf(1.0 - (angle - BEAM_HALF_ANGLE) / BEAM_FEATHER, 0.0, 1.0)
        value = maxf(value, (1.0 - distance / (radius * BEAM_REACH)) * inside)
    return clampf(value, 0.0, 1.0)


## Floor cells a line of sight gets to and the walls next to them: {Vector2i: true}.
func _lit_cells(origin: Vector2, reach: float) -> Dictionary:
    var lit := {}
    var from := data.world_to_cell(origin - Vector2(reach, reach))
    var to := data.world_to_cell(origin + Vector2(reach, reach))
    for y in range(from.y, to.y + 1):
        for x in range(from.x, to.x + 1):
            var cell := Vector2i(x, y)
            if not data.is_floor(cell):
                continue
            var center := data.cell_center(cell)
            if origin.distance_to(center) <= reach + data.cell_size * 0.5 and _clear_line(origin, center):
                lit[cell] = true
    var walls := {}
    for cell: Vector2i in lit:
        for y in range(-1, 2):
            for x in range(-1, 2):
                var neighbour := cell + Vector2i(x, y)
                if not data.is_floor(neighbour):
                    walls[neighbour] = true
    lit.merge(walls)
    return lit


func _reveal(cell: Vector2i) -> void:
    seen[cell] = true
    _floor_seen += 1
    for y in range(-1, 2):
        for x in range(-1, 2):
            var neighbour := cell + Vector2i(x, y)
            if not data.is_floor(neighbour):
                seen[neighbour] = true


## A line that slips diagonally between two wall corners is blocked as well.
func _clear_line(from: Vector2, to: Vector2) -> bool:
    var steps := maxi(ceili(from.distance_to(to) / SAMPLE_STEP), 1)
    var previous := data.world_to_cell(from)
    for i in range(1, steps + 1):
        var cell := data.world_to_cell(from.lerp(to, float(i) / steps))
        if cell == previous:
            continue
        if not data.is_floor(cell):
            return false
        if cell.x != previous.x and cell.y != previous.y \
                and not data.is_floor(Vector2i(cell.x, previous.y)) and not data.is_floor(Vector2i(previous.x, cell.y)):
            return false
        previous = cell
    return true


func _draw() -> void:
    if data == null:
        return
    var margin := Vector2(Level.MARGIN_CELLS, Level.MARGIN_CELLS) * data.cell_size
    draw_texture_rect(Art.texture(&"rock_fill"), Rect2(-margin, Vector2(data.width(), data.height()) * data.cell_size + margin * 2.0), true, rock_tint)
