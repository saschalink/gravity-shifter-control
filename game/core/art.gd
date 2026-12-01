class_name Art
## Catalogue of the graphic assets from "atlas.png", based on a 16x16 grid.

const DIR := "res://assets/art/"
const ATLAS := "atlas.png"

## "anims": name -> frames, or {"frames": [...], "fps": n, "loop": bool}.
const SHEETS := {
    # Rows of ten frames: facing down, up, right (left is mirrored); row 3: 0 dead.
    &"astronaut": {"rect": Rect2i(144, 0, 160, 64), "frame": Vector2i(16, 16), "fps": 7.0, "anims": {
        &"idle_down": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], &"walk_down": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
        &"drill_down": [0, 1],
        &"idle_up": [10, 11, 12, 13, 14, 15, 16, 17, 18, 19], &"walk_up": [10, 11, 12, 13, 14, 15, 16, 17, 18, 19],
        &"drill_up": [10, 11],
        &"idle_side": [20, 21, 22, 23, 24, 25, 26, 27, 28, 29], &"walk_side": [20, 21, 22, 23, 24, 25, 26, 27, 28, 29],
        &"drill_side": [20, 21],
        &"dead": [30],
    }},
    &"drifter": {"rect": Rect2i(320, 0, 32, 16), "frame": Vector2i(16, 16), "fps": 5.0, "anims": {&"idle": [0, 1]}},
    &"guard": {"rect": Rect2i(320, 16, 32, 16), "frame": Vector2i(16, 16), "fps": 4.0, "anims": {&"idle": [0, 1]}},
    &"mine": {"rect": Rect2i(320, 32, 32, 16), "frame": Vector2i(16, 16), "fps": 6.0, "anims": {&"idle": [0], &"armed": [1, 0]}},
    &"jammer_reverse": {"rect": Rect2i(320, 48, 32, 16), "frame": Vector2i(16, 16), "fps": 3.0, "anims": {&"idle": [0], &"jam": [0, 1]}},
    &"jammer_invert": {"rect": Rect2i(320, 64, 32, 16), "frame": Vector2i(16, 16), "fps": 3.0, "anims": {&"idle": [0], &"jam": [0, 1]}},
    # 0 intact, 1 damaged.
    &"crate": {"rect": Rect2i(368, 0, 32, 16), "frame": Vector2i(16, 16)},
    &"canister": {"rect": Rect2i(368, 16, 32, 16), "frame": Vector2i(16, 16)},
    &"net": {"rect": Rect2i(368, 32, 16, 16), "frame": Vector2i(16, 16)},
    &"spike": {"rect": Rect2i(368, 48, 32, 16), "frame": Vector2i(16, 16)},
    &"rock": {"rect": Rect2i(368, 64, 32, 16), "frame": Vector2i(16, 16)},
    # One row per weapon, two frames each.
    &"weapons": {"rect": Rect2i(416, 0, 32, 80), "frame": Vector2i(16, 16), "fps": 2.5, "anims": {
        &"laser": [0, 1], &"satellite": [2, 3], &"singularity": [4, 5], &"stasis": [6, 7], &"seeker": [8, 9],
    }},
    # One row per kind, two frames each.
    &"pickups": {"rect": Rect2i(464, 0, 32, 96), "frame": Vector2i(16, 16), "fps": 2.5, "anims": {
        &"oxygen": [2, 3], &"artifact": [4, 5], &"upgrade": [6, 7],
        &"medkit": [8, 9], &"medkit_large": [10, 11],
    }},
    # Points to the left. 0 ready, 1 pulse, 2 cooling down or empty.
    &"shifter": {"rect": Rect2i(144, 80, 128, 32), "frame": Vector2i(32, 32), "step": Vector2i(48, 32)},
    &"exit": {"rect": Rect2i(0, 112, 128, 32), "frame": Vector2i(32, 32), "fps": 6.0, "anims": {&"idle": [0, 1, 2, 3]}},
    # The small pictures sit at the top left of 16 px cells.
    &"satellite": {"rect": Rect2i(160, 128, 8, 8), "frame": Vector2i(8, 8)},
    # Points to the right; two frames of exhaust.
    &"seeker": {"rect": Rect2i(176, 128, 28, 8), "frame": Vector2i(12, 8), "step": Vector2i(16, 16)},
    # 0 heart, 1 empty heart, 2 battery, 3 oxygen, 4 artifact, 5 switch pip, 6 empty pip.
    &"icons": {"cells": [
        Rect2i(208, 128, 8, 8), Rect2i(224, 128, 8, 8), Rect2i(160, 144, 8, 8), Rect2i(192, 144, 8, 8),
        Rect2i(176, 144, 8, 8), Rect2i(208, 144, 8, 8), Rect2i(224, 144, 8, 8),
    ]},
    # Eight per row; a level cell is 3 x 3 of them. See TILES.
    &"tiles": {"rect": Rect2i(0, 0, 128, 96), "frame": Vector2i(16, 16)},
    # Whole floor cells.
    &"floors": {"rect": Rect2i(0, 176, 240, 48), "frame": Vector2i(48, 48), "step": Vector2i(64, 48)},
    # In the order of Planets.LIST.
    &"planets": {"cells": [
        Rect2i(480, 240, 16, 32), Rect2i(352, 192, 48, 48), Rect2i(288, 192, 48, 64), Rect2i(288, 112, 112, 64),
        Rect2i(416, 112, 80, 64), Rect2i(480, 192, 16, 32), Rect2i(416, 192, 48, 32),
    ]},
    # Tiling needs a file of its own.
    &"rock_fill": {"file": "rock_fill.png", "frame": Vector2i(32, 32)},
    &"light": {"file": "light.png", "frame": Vector2i(256, 256)},
    # The beam starts in the middle and points to the right.
    &"light_cone": {"file": "light_cone.png", "frame": Vector2i(256, 256)},
}

## Edges and shadows are named after the side the floor (or the shading
## wall) is on, corners after the corner of the wall cell.
enum Tile {
    FLOOR, ROCK,
    EDGE_N, EDGE_E, EDGE_S, EDGE_W,
    OUTER_NW, OUTER_NE, OUTER_SE, OUTER_SW,
    INNER_NW, INNER_NE, INNER_SE, INNER_SW,
    SHADOW_N, SHADOW_E, SHADOW_S, SHADOW_W,
}

## Frame numbers per role; more than one are variants.
const TILES := {
    Tile.FLOOR: [44, 45, 46, 47],
    Tile.ROCK: [9],
    Tile.EDGE_N: [1, 20, 24, 25, 26, 27, 28],
    Tile.EDGE_E: [10, 11, 7, 15, 23, 31, 39],
    Tile.EDGE_S: [17, 4, 32, 33, 34, 35, 36],
    Tile.EDGE_W: [8, 13, 6, 14, 22, 30, 38],
    Tile.OUTER_NW: [0], Tile.OUTER_NE: [2], Tile.OUTER_SE: [18], Tile.OUTER_SW: [16],
    Tile.INNER_NW: [21], Tile.INNER_NE: [19], Tile.INNER_SE: [3], Tile.INNER_SW: [5],
    Tile.SHADOW_N: [40], Tile.SHADOW_E: [41], Tile.SHADOW_S: [42], Tile.SHADOW_W: [43],
}

static var _textures := {}
static var _frames := {}


## At exit the cached resources would be reported as leaked.
static func clear() -> void:
    _textures.clear()
    _frames.clear()


static func texture(sheet: StringName) -> Texture2D:
    var file: String = SHEETS[sheet].get("file", ATLAS)
    if not _textures.has(file):
        _textures[file] = load(DIR + file)
    return _textures[file]


static func frame_size(sheet: StringName, frame: int = 0) -> Vector2i:
    return Vector2i(region(sheet, frame).size)


static func frame_count(sheet: StringName) -> int:
    var info: Dictionary = SHEETS[sheet]
    if info.has("cells"):
        return info["cells"].size()
    var grid := _grid(sheet)
    return grid.x * grid.y


static func region(sheet: StringName, frame: int) -> Rect2:
    var info: Dictionary = SHEETS[sheet]
    if info.has("cells"):
        return Rect2(info["cells"][frame])
    var size: Vector2i = info["frame"]
    var columns := _grid(sheet).x
    var at := Vector2i(frame % columns, int(frame / float(columns))) * Vector2i(info.get("step", size))
    return Rect2(Rect2i(_area(sheet).position + at, size))


static func tile(role: Tile, variant: int = 0) -> int:
    var list: Array = TILES[role]
    return list[variant % list.size()]


static func _area(sheet: StringName) -> Rect2i:
    if SHEETS[sheet].has("rect"):
        return SHEETS[sheet]["rect"]
    return Rect2i(Vector2i.ZERO, Vector2i(texture(sheet).get_size()))


## Columns and rows of a sheet.
static func _grid(sheet: StringName) -> Vector2i:
    var size: Vector2i = SHEETS[sheet]["frame"]
    var step: Vector2i = SHEETS[sheet].get("step", size)
    var room := Vector2(_area(sheet).size + step - size) / Vector2(step)
    return Vector2i(room).maxi(1)


## Centred on pos.
static func draw_frame(item: CanvasItem, sheet: StringName, frame: int, pos: Vector2 = Vector2.ZERO, modulate: Color = Color.WHITE) -> void:
    var from := region(sheet, frame)
    item.draw_texture_rect_region(texture(sheet), Rect2((pos - from.size / 2.0).round(), from.size), from, modulate)


static func frames(sheet: StringName) -> SpriteFrames:
    if _frames.has(sheet):
        return _frames[sheet]
    var info: Dictionary = SHEETS[sheet]
    var result := SpriteFrames.new()
    result.remove_animation(&"default")
    var anims: Dictionary = info.get("anims", {})
    for anim: StringName in anims:
        var spec: Variant = anims[anim]
        var list: Array = spec["frames"] if spec is Dictionary else spec
        result.add_animation(anim)
        result.set_animation_speed(anim, spec.get("fps", info.get("fps", 6.0)) if spec is Dictionary else info.get("fps", 6.0))
        result.set_animation_loop(anim, spec.get("loop", true) if spec is Dictionary else true)
        for frame: int in list:
            var atlas := AtlasTexture.new()
            atlas.atlas = texture(sheet)
            atlas.region = region(sheet, frame)
            result.add_frame(anim, atlas)
    _frames[sheet] = result
    return result
