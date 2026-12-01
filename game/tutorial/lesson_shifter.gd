class_name LessonShifter
extends Lesson
## Tutorial about the gravity shifter alone, in a small room under the dome.

const TERRAIN := [
    "#####",
    "#,,,#",
    "#,S,#",
    "#,,,#",
    "#####",
]
const CRATE := preload("res://game/props/crate.tscn")
## Radians from a mark, px from a field, seconds to stay there.
const MARK_REACH := 0.14
const FIELD_REACH := 20.0
const HOLD := 0.35
## Seconds.
const PULSE_ENOUGH := 0.5
## kind: "mark" = park the shifter at `angle` on the dome (radians, 0 = right,
## clockwise), "pulse" = fire one, "field" = pull the crate to `at` (px from
## the middle of the room).
const STEPS := [
    {"kind": "mark", "angle": -PI / 2.0,
            "text": "THE GRAVITY SHIFTER ORBITS THE DOME. %s AND %s STEER IT.\nPARK ON THE YELLOW MARK."},
    {"kind": "mark", "angle": 0.7,
            "text": "ACCELERATION AND BRAKING TAKE TIME.\nPARK ON THE NEXT MARK."},
    {"kind": "mark", "angle": 2.7,
            "text": "TAKE THE SHORTER PATH — IT IS FASTER.\nPARK ON ONE MORE MARK."},
    {"kind": "pulse",
            "text": "HOLD %s TO FIRE A GRAVITY PULSE. IT DRAINS THE BATTERY (SEE BOTTOM LEFT).\nFIRE A PULSE NOW."},
    {"kind": "field", "at": Vector2(52, 52),
            "text": "AFTER A PULSE, THE BATTERY RECHARGES. PULSES PULL LOOSE OBJECTS TOWARD THE SHIFTER.\nMOVE THE CRATE INTO THE MARKED FIELD."},
    {"kind": "field", "at": Vector2(-52, 52),
            "text": "ONLY OBJECTS UNDER THE DOME ARE AFFECTED. THEY KEEP DRIFTING BRIEFLY.\nMOVE THE CRATE INTO THE NEXT FIELD."},
]
const CLOSING := "THAT'S THE SHIFTER. NEXT: THE WALK."

var crate: Prop

var _held := 0.0
var _pulsed := 0.0


func title() -> String:
    return "THE SHIFTER"


func intro() -> Array[String]:
    return [
        "THE ASTRONAUT WALKS CONTINUOUSLY. YOU GUIDE FROM ABOVE USING RADIO ORDERS AND THE GRAVITY SHIFTER ON THE DOME.",
        "THIS SECTION COVERS THE SHIFTER ONLY: STEER, PULSE, AND MOVE OBJECTS.",
    ]


func outro() -> Array[Dictionary]:
    return [
        MenuScreen.line("STEER, PULSE, PULL — THAT'S ALL IT DOES."),
        MenuScreen.line("NEXT: THE WALK WITH THE ASTRONAUT.", "", Palette.MID, 1, 8),
    ]


func level() -> LevelData:
    return make_level(TERRAIN)


func upgrades() -> Dictionary:
    return {"lamp": 2}


func values() -> Dictionary:
    return {"world": {"fog": false}}


func step_count() -> int:
    return STEPS.size()


func has_astronaut() -> bool:
    return false


func closing() -> String:
    return CLOSING


## The middle of the room.
func middle() -> Vector2:
    return game.astronaut.global_position


func _enter_step() -> void:
    _held = 0.0
    _pulsed = 0.0
    var spec: Dictionary = STEPS[step]
    var text: String = spec["text"]
    match spec["kind"]:
        "mark":
            if text.contains("%s"):
                text = text % [ButtonPrompts.name_of(&"gs_rotate_ccw"), ButtonPrompts.name_of(&"gs_rotate_cw")]
        "pulse":
            text = text % ButtonPrompts.name_of(&"gs_activate")
        "field":
            _need_crate()
    say(text)


func _need_crate() -> void:
    if crate == null or not is_instance_valid(crate):
        crate = game.level.spawn_prop(CRATE, middle() + Vector2(-42, -38))


func _poll(delta: float) -> bool:
    var spec: Dictionary = STEPS[step]
    var shifter := game.shifter
    match spec["kind"]:
        "mark":
            var off := absf(wrapf(shifter.angle - float(spec["angle"]), -PI, PI))
            _held = _held + delta if off <= MARK_REACH else 0.0
            return _held >= HOLD
        "pulse":
            if shifter.is_active():
                _pulsed += delta
            return _pulsed >= PULSE_ENOUGH and not shifter.is_active()
        "field":
            _need_crate()
            var at: Vector2 = middle() + spec["at"]
            _held = _held + delta if crate.global_position.distance_to(at) <= FIELD_REACH else 0.0
            return _held >= HOLD
    return false


func _draw_world(canvas: Node2D) -> void:
    if phase != Phase.RUNNING or step >= STEPS.size() or STEPS[step]["kind"] != "field":
        return
    var at: Vector2 = middle() + STEPS[step]["at"]
    var half := FIELD_REACH + 3.0
    var color := Palette.GREEN if _held > 0.0 else Palette.ACCENT
    var offset := fmod(_time * 8.0, 8.0)
    for side in 4:
        var from := at + Vector2(-half, -half).rotated(side * PI / 2.0)
        var along := Vector2(1, 0).rotated(side * PI / 2.0)
        var done := -offset
        while done < half * 2.0:
            var start := maxf(done, 0.0)
            var end := minf(done + 4.0, half * 2.0)
            if end > start:
                canvas.draw_line(from + along * start, from + along * end, color, 1.0)
            done += 8.0


## The mark on the dome: an arc outside the rail and a notch inside.
func _draw_marks() -> void:
    if phase != Phase.RUNNING or step >= STEPS.size() or STEPS[step]["kind"] != "mark":
        return
    var angle: float = STEPS[step]["angle"]
    var radius := RunState.gs_stats.dome_radius
    var center := SCREEN / 2.0
    var color := Palette.GREEN if _held > 0.0 else Palette.ACCENT
    if _held <= 0.0 and fmod(_time, 0.6) >= 0.45:
        color = Palette.ORANGE
    draw_arc(center, radius + GravityShifter.MOUNT + 16.0, angle - MARK_REACH, angle + MARK_REACH, 8, color, 3.0)
    var direction := Vector2.from_angle(angle)
    draw_line(center + direction * (radius - 10.0), center + direction * (radius - 2.0), color, 1.0)
