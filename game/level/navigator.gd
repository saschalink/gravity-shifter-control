class_name Navigator
extends Node2D
## The navigator item: at intervals the shortest way to the exit lights up on the floor.

const WIDTH := 1.0
## Seconds.
const FADE_IN := 0.25
const FADE_OUT := 0.5
## px per piece of the beam.
const PIECE := 3.0
## px between two knots of the dust.
const DRIFT_SIZE := 22.0
const GRAIN_SIZE := 5.0
## px/s
const DRIFT_SPEED := 9.0
const GRAIN_SPEED := 26.0
## Dust (0..1) below CLEAR leaves the beam whole, above THICK it is gone.
const CLEAR := 0.52
const THICK := 0.72
## Share of the beam that is left inside a drift.
const REST := 0.14
## Share of the pieces in which a mote flares up, and flares per second.
const MOTES := 0.05
const MOTE_RATE := 5.0

var data: LevelData
var astronaut: Astronaut
## The astronaut's cell first, the exit last.
var route: Array[Vector2i] = []

var _from := Vector2i(-1, -1)
## Seconds since the way last lit up; negative without the item.
var _clock := -1.0
var _run := 0.0


func _ready() -> void:
    var unshaded := CanvasItemMaterial.new()
    unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = unshaded


func setup(level_data: LevelData, walker: Astronaut) -> void:
    data = level_data
    astronaut = walker
    route.clear()
    _from = Vector2i(-1, -1)
    _clock = -1.0
    queue_redraw()


func is_lit() -> bool:
    return glow() > 0.0


## 0..1
func glow() -> float:
    var time := RunState.astronaut_stats.navigator_time
    if _clock < 0.0 or _clock >= time or route.is_empty():
        return 0.0
    return minf(minf(_clock / FADE_IN, (time - _clock) / FADE_OUT), 1.0)


## 0 while it is lit, -1 without the item.
func seconds_to_next() -> float:
    if _clock < 0.0:
        return -1.0
    if _clock < RunState.astronaut_stats.navigator_time:
        return 0.0
    return RunState.astronaut_stats.navigator_interval - _clock


func _physics_process(delta: float) -> void:
    if data == null or astronaut == null:
        return
    var stats := RunState.astronaut_stats
    if stats.navigator_interval <= 0.0:
        if _clock >= 0.0:
            route.clear()
            _from = Vector2i(-1, -1)
            _clock = -1.0
            queue_redraw()
        return
    var was_lit := is_lit()
    if _clock < 0.0:
        _clock = 0.0
    else:
        _clock += delta
        if _clock >= stats.navigator_interval:
            _clock = fmod(_clock, stats.navigator_interval)
    _run += delta
    if astronaut.cell != _from:
        _from = astronaut.cell
        route = data.path(_from, data.exit_cell())
    if was_lit or is_lit():
        queue_redraw()


func _draw() -> void:
    var light := glow()
    if light <= 0.0:
        return
    var points := PackedVector2Array([astronaut.global_position])
    for i in range(1, route.size()):
        points.append(data.cell_center(route[i]))
    if points.size() < 2:
        points.append(data.cell_center(route[0]))
    var beam := Palette.LASER
    var flare := Palette.LASER.lerp(Palette.WHITE, 0.6)
    var tick := floorf(_run * MOTE_RATE)
    var start := 0.0
    for i in points.size() - 1:
        var length := points[i].distance_to(points[i + 1])
        if length <= 0.0:
            continue
        var along := (points[i + 1] - points[i]) / length
        var at := 0.0
        while at < length:
            var to := minf(at + PIECE, length)
            var here := start + at
            var dust := 0.75 * _noise((here - _run * DRIFT_SPEED) / DRIFT_SIZE) + 0.25 * _noise((here + _run * GRAIN_SPEED) / GRAIN_SIZE + 71.0)
            var through := lerpf(1.0, REST, smoothstep(CLEAR, THICK, dust))
            var from_point := points[i] + along * at
            var to_point := points[i] + along * to
            draw_line(from_point, to_point, Color(beam, 0.25 * light * through), WIDTH + 2.0)
            draw_line(from_point, to_point, Color(beam, 0.85 * light * through), WIDTH)
            var piece := floorf(here / PIECE)
            if through > 0.3 and _hash(piece * 3.7 + tick * 13.1) < MOTES:
                draw_circle(points[i] + along * at, 1.5, Color(flare, 0.85 * light))
            at = to
        start += length


static func _noise(x: float) -> float:
    var knot := floorf(x)
    var share := x - knot
    return lerpf(_hash(knot), _hash(knot + 1.0), share * share * (3.0 - 2.0 * share))


static func _hash(x: float) -> float:
    var value := sin(x * 127.1 + 311.7) * 43758.5453
    return value - floorf(value)
