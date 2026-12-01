class_name Astronaut
extends CharacterBody2D
## The astronaut: walks through the level on its own and asks at junctions.

enum State { IDLE, WALK, DECIDE, DRILL, DEAD, DONE }
## Frames of one float cycle; the first stands on the ground.
const FLOAT_CYCLE := 5

const BEAM_TURN := 9.0
## Sight radius the lamp textures are made for.
const BASE_SIGHT := 130.0
const LAMP_SCALE := 1.3
const BEAM_SCALE := 1.7
const PIXELS_PER_METRE := 12.0
const DECIDE_ACTIONS: Array[StringName] = [&"decide_up", &"decide_right", &"decide_down", &"decide_left"]
## Seconds of oxygen per box of the display.
const OXYGEN_BOX := 10.0
const OXYGEN_WARN_BOXES := 2
var level: LevelData
var cell := Vector2i.ZERO
var target_cell := Vector2i.ZERO
## ZERO before the first step.
var heading := Vector2i.ZERO
var state := State.IDLE
## Seconds.
var oxygen := 0.0
var decision: Decision
## The question of the next junction, made ahead for the preview.
var upcoming: Decision
var upcoming_cell := Vector2i(-1, -1)
var visited := {}
var rng := RandomNumberGenerator.new()
## Hits hurt, but the last quarter of a heart stays.
var immortal := false
## No sprite, no body, no breath; the lamp stays on.
var absent := false: set = _set_absent

var _invulnerable := 0.0
var _pressure := 0.0
var _pressed := false
var _suffocation := 0.0
var _time := 0.0
var _collision := KinematicCollision2D.new()
var _last_position := Vector2.ZERO
var _settle_frames := 0
var _fx_timer := 0.0
var _last_frame := 0

@onready var health: Health = $Health
@onready var sprite: AnimatedSprite2D = $Sprite2D
@onready var shield: Shield = $Shield
@onready var weapon: WeaponSlot = $Weapon
@onready var beam: PointLight2D = $Beam
@onready var lamp: PointLight2D = $Lamp


func _ready() -> void:
    var stats := RunState.astronaut_stats
    add_to_group("astronaut")
    sprite.sprite_frames = Art.frames(&"astronaut")
    lamp.texture = Art.texture(&"light")
    beam.texture = Art.texture(&"light_cone")
    _fit_lamp(stats)
    sprite.play(&"idle_down")
    health.reset(stats.max_hp)
    if RunState.carried_hp > 0.0:
        health.hp = minf(RunState.carried_hp, stats.max_hp)
    oxygen = stats.max_oxygen
    if RunState.carried_oxygen >= 0.0:
        oxygen = minf(RunState.carried_oxygen + stats.oxygen_refill * stats.max_oxygen, stats.max_oxygen)
    Events.pickup_collected.connect(_on_pickup_collected)
    Events.upgrade_found.connect(_on_upgrade_found)


func _exit_tree() -> void:
    Sfx.loop(&"drill", false)
    Sfx.breathe(&"")


func place(level_data: LevelData) -> void:
    level = level_data
    cell = level.start_cell()
    target_cell = cell
    heading = Vector2i.ZERO
    upcoming = null
    global_position = level.cell_center(cell)


func start(level_data: LevelData) -> void:
    place(level_data)
    heading = level.start_heading
    _arrive()


func _set_absent(value: bool) -> void:
    absent = value
    collision_layer = 0 if absent else 4
    collision_mask = 0 if absent else 19
    beam.visible = not absent


## 0..1, how close to being crushed.
func pressure_ratio() -> float:
    return clampf(_pressure / maxf(RunState.astronaut_stats.crush_time, 0.01), 0.0, 1.0)


func is_alive() -> bool:
    return state != State.DEAD


## Hearts, rounded to quarters, at least a quarter.
func hurt(amount: float, cause: String, ignore_invulnerability: bool = false) -> void:
    if state == State.DEAD or state == State.DONE or amount <= 0.0:
        return
    if _invulnerable > 0.0 and not ignore_invulnerability:
        return
    if shield.is_active() and (cause == "enemy" or cause == "explosion"):
        return
    amount = maxf(roundf(amount * 4.0) / 4.0, 0.25)
    if immortal:
        amount = minf(amount, health.hp - 0.25)
        if amount <= 0.0:
            return
    _invulnerable = RunState.astronaut_stats.invulnerable_time
    health.damage(amount)
    Events.astronaut_hurt.emit(amount, cause)
    if health.is_dead():
        state = State.DEAD
        decision = null
        Events.astronaut_died.emit(cause)


func heal(amount: float) -> void:
    if state == State.DEAD or amount <= 0.0:
        return
    health.hp = minf(health.hp + amount, health.max_hp)


func can_heal() -> bool:
    return state != State.DEAD and health.hp < health.max_hp


func add_pressure(amount: float) -> void:
    _pressed = true
    _pressure += amount
    if _pressure >= RunState.astronaut_stats.crush_time:
        _pressure = 0.0
        hurt(RunState.astronaut_stats.crush_damage, "crush")


func _physics_process(delta: float) -> void:
    var stats := RunState.astronaut_stats
    _settle_physics()
    _time += delta
    _invulnerable = maxf(_invulnerable - delta, 0.0)
    if not _pressed:
        _pressure = maxf(_pressure - delta, 0.0)
    _pressed = false
    sprite.visible = not absent and (_invulnerable <= 0.0 or fmod(_invulnerable, 0.16) < 0.08 or state == State.DEAD)
    _animate()
    _fit_lamp(stats)
    if heading != Vector2i.ZERO:
        beam.rotation = lerp_angle(beam.rotation, Vector2(heading).angle(), 1.0 - exp(-BEAM_TURN * delta))
    queue_redraw()
    Sfx.loop(&"drill", state == State.DRILL)
    var breathing := state != State.DEAD and state != State.DONE and not absent
    Sfx.breathe((&"breath_low" if is_short_of_air() else &"breath") if breathing else &"")
    if _landed():
        Fx.burst(get_parent(), global_position + Vector2(0, 5), &"dust")
        Sfx.play(&"step")
    if state == State.IDLE or state == State.DEAD or state == State.DONE:
        return

    _breathe(delta, stats)
    if (state == State.WALK or state == State.DRILL) and _sees_dead_end(stats):
        _turn_back()
    _fx_timer -= delta
    if _fx_timer <= 0.0 and state == State.DRILL:
        _fx_timer = 0.07
        Fx.burst(get_parent(), global_position + Vector2(heading) * 8.0, &"sparks")
    match state:
        State.WALK:
            var before := global_position
            _walk(delta, stats)
            RunState.add_stat("metres", global_position.distance_to(before) / PIXELS_PER_METRE)
        State.DRILL:
            _drill(delta, stats)
        State.DECIDE:
            _wait_for_decision(delta)
    if state == State.WALK or state == State.DRILL:
        _look_ahead(delta, stats)


func _fit_lamp(stats: AstronautStats) -> void:
    var scale_factor := stats.sight_radius / BASE_SIGHT
    lamp.texture_scale = LAMP_SCALE * scale_factor
    beam.texture_scale = BEAM_SCALE * scale_factor


func beam_direction() -> Vector2:
    if heading == Vector2i.ZERO:
        return Vector2.ZERO
    return Vector2.from_angle(beam.rotation)


func _animate() -> void:
    if state == State.DEAD:
        sprite.play(&"dead")
        return
    var action := "idle"
    if state == State.WALK:
        action = "walk"
    elif state == State.DRILL:
        action = "drill"
    var view := "down"
    sprite.flip_h = false
    if heading != Vector2i.ZERO:
        match Decision.arrow_of(heading):
            0:
                view = "up"
            1:
                view = "side"
            3:
                view = "side"
                sprite.flip_h = true
    var animation := StringName("%s_%s" % [action, view])
    if sprite.animation != animation:
        # The animations share the float cycle: carry on at the same frame.
        var frame := sprite.frame
        var progress := sprite.frame_progress
        sprite.play(animation)
        if frame < sprite.sprite_frames.get_frame_count(animation):
            sprite.set_frame_and_progress(frame, progress)
    # Waiting, it comes to rest on the ground.
    if action == "idle" and sprite.frame % FLOAT_CYCLE == 0:
        sprite.pause()
    elif not sprite.is_playing():
        sprite.play()


## True once each time the float touches the ground.
func _landed() -> bool:
    var frame := sprite.frame
    var landed := frame != _last_frame and frame % FLOAT_CYCLE == 0
    _last_frame = frame
    return landed and not absent and (state == State.WALK or state == State.IDLE or state == State.DECIDE)


## Godot keeps the last velocity of a kinematic body that stopped moving and
## uses it for bounces; two more frames at the unchanged position clear it.
func _settle_physics() -> void:
    if global_position != _last_position:
        _last_position = global_position
        _settle_frames = 2
    elif _settle_frames > 0:
        _settle_frames -= 1
        PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, global_transform)


func oxygen_boxes() -> int:
    return maxi(ceili(RunState.astronaut_stats.max_oxygen / OXYGEN_BOX), 1)


## A box that was started counts.
func oxygen_boxes_left() -> int:
    return int(ceilf(oxygen / RunState.astronaut_stats.max_oxygen * oxygen_boxes()))


func is_short_of_air() -> bool:
    return oxygen_boxes_left() <= OXYGEN_WARN_BOXES


func _breathe(delta: float, stats: AstronautStats) -> void:
    oxygen = maxf(oxygen - delta, 0.0)
    if oxygen > 0.0:
        _suffocation = 0.0
        return
    _suffocation += delta
    if _suffocation >= stats.suffocation_interval:
        _suffocation = 0.0
        hurt(stats.suffocation_damage, "oxygen", true)


func _walk(delta: float, stats: AstronautStats) -> void:
    var to_target := level.cell_center(target_cell) - global_position
    var step := stats.walk_speed * _field_walk_factor(to_target.normalized(), stats) * delta
    if to_target.length() <= step:
        global_position += to_target
        _arrive()
        return
    var motion := to_target.normalized() * step
    if test_move(global_transform, motion, _collision):
        global_position += _collision.get_travel()
        if _health_of(_collision.get_collider()) != null:
            state = State.DRILL
        return
    global_position += motion


## Faster with the pull of the field, slower against it.
func _field_walk_factor(direction: Vector2, stats: AstronautStats) -> float:
    var field := GravityField.current
    if field == null or not field.is_active():
        return 1.0
    var pull := field.acceleration_at(global_position) / maxf(RunState.gs_stats.force, 1.0)
    return maxf(1.0 + stats.field_walk_bonus * pull.dot(direction), 0.1)


func _drill(delta: float, stats: AstronautStats) -> void:
    var to_target := level.cell_center(target_cell) - global_position
    # Reach at least as far as one walking step, or walking and drilling would alternate.
    var reach := maxf(2.0, stats.walk_speed * delta * (1.5 + stats.field_walk_bonus))
    if not test_move(global_transform, to_target.normalized() * reach, _collision):
        state = State.WALK
        return
    var blocker := _health_of(_collision.get_collider())
    if blocker != null:
        blocker.damage(stats.drill_dps * delta)
    sprite.position.y = 0.0


func _health_of(collider: Object) -> Health:
    if collider is Node:
        return (collider as Node).get_node_or_null("Health") as Health
    return null


func _arrive() -> void:
    cell = target_cell
    visited[cell] = true
    if level.terrain_at(cell) == LevelData.EXIT:
        state = State.DONE
        Events.exit_reached.emit()
        return
    var exits := level.nav_exits(cell, -heading)
    if exits.is_empty():
        if heading == Vector2i.ZERO:
            state = State.IDLE
        else:
            _go(-heading)
    elif exits.size() == 1:
        _go(exits[0])
    else:
        # At a junction the way back is on offer too.
        _ask(level.nav_exits(cell))


func _go(dir: Vector2i) -> void:
    heading = dir
    target_cell = cell + dir
    state = State.WALK


func _sees_dead_end(stats: AstronautStats) -> bool:
    if stats.dead_end_sight <= 0.0 or target_cell == cell or level.terrain_at(target_cell) == LevelData.EXIT:
        return false
    if not level.nav_exits(target_cell, -heading).is_empty():
        return false
    return global_position.distance_to(level.cell_center(target_cell)) <= stats.dead_end_sight


## The dead end counts as visited, so it is not chosen again.
func _turn_back() -> void:
    visited[target_cell] = true
    heading = -heading
    target_cell = cell
    state = State.WALK
    Events.dead_end_seen.emit()


## The next junction and the cells to walk to it: {"cell": Vector2i,
## "cells": int}. Empty when the exit or a dead end comes first.
func _junction_ahead() -> Dictionary:
    var here := target_cell
    var dir := heading
    var cells := 0
    while cells < 16:
        if level.terrain_at(here) == LevelData.EXIT:
            return {}
        var exits := level.nav_exits(here, -dir)
        if exits.size() >= 2:
            return {"cell": here, "cells": cells}
        if exits.is_empty():
            return {}
        dir = exits[0]
        here += dir
        cells += 1
    return {}


func _look_ahead(delta: float, stats: AstronautStats) -> void:
    var ahead := _junction_ahead()
    if upcoming != null:
        if ahead.is_empty() or ahead["cell"] != upcoming_cell:
            upcoming = null
        else:
            upcoming.preview_age += delta
            upcoming.flash = maxf(upcoming.flash - delta, 0.0)
        return
    if ahead.is_empty() or not stats.decision_preview or stats.preview_lead_ms <= 0:
        return
    var distance := global_position.distance_to(level.cell_center(target_cell)) + int(ahead["cells"]) * level.cell_size
    if distance / maxf(stats.walk_speed, 1.0) > stats.preview_lead_ms / 1000.0:
        return
    upcoming_cell = ahead["cell"]
    upcoming = Decision.create(level.nav_exits(upcoming_cell), stats.sequence_length, stats.decision_time, rng)
    upcoming.preview_age = 0.0
    Events.decision_previewed.emit(upcoming)


func _ask(exits: Array[Vector2i]) -> void:
    var stats := RunState.astronaut_stats
    if upcoming != null and upcoming_cell == cell:
        decision = upcoming
        decision.time_left = stats.decision_time
    else:
        decision = Decision.create(exits, stats.sequence_length, stats.decision_time, rng)
    upcoming = null
    state = State.DECIDE
    sprite.position.y = 0.0
    Events.decision_requested.emit(decision)


func _wait_for_decision(delta: float) -> void:
    decision.miss_flash = maxf(decision.miss_flash - delta, 0.0)
    decision.time_left -= delta
    if decision.time_left > 0.0:
        return
    if decision.entered.is_empty():
        _resolve(_lucky(_own_choice()), Decision.Outcome.ALONE)
    else:
        # Half a sequence counts as a garbled order.
        _resolve(_lucky(_other_way(decision.aimed_at()), RunState.astronaut_stats.garbled_luck), Decision.Outcome.MISHEARD)


## Straight on while that way is new, otherwise a new way; with turn_chance
## a turn off instead. The way back or a pocket it has seen only as a last resort.
func _own_choice() -> Vector2i:
    var fresh: Array[Vector2i] = []
    var onward: Array[Vector2i] = []
    var nooks: Array[Vector2i] = []
    var any: Array[Vector2i] = []
    for option in decision.options:
        var dir: Vector2i = option["dir"]
        any.append(dir)
        if dir == -heading:
            continue
        var seen := visited.has(cell + dir)
        if level.is_pocket(cell + dir):
            if not seen:
                nooks.append(dir)
            continue
        onward.append(dir)
        if not seen:
            fresh.append(dir)
    if rng.randf() < RunState.astronaut_stats.turn_chance:
        var sideways := nooks.duplicate()
        for dir in fresh:
            if dir != heading:
                sideways.append(dir)
        if not sideways.is_empty():
            return sideways[rng.randi_range(0, sideways.size() - 1)]
    if fresh.has(heading):
        return heading
    if not fresh.is_empty():
        return fresh[rng.randi_range(0, fresh.size() - 1)]
    if onward.has(heading):
        return heading
    var pool := onward if not onward.is_empty() else any
    return pool[rng.randi_range(0, pool.size() - 1)]


## With a chance of AstronautStats.luck plus `chance`, the way towards the
## exit instead of `fallback`; never the way back.
func _lucky(fallback: Vector2i, chance: float = 0.0) -> Vector2i:
    chance += RunState.astronaut_stats.luck
    if chance <= 0.0 or decision == null or rng.randf() >= chance:
        return fallback
    var way := level.path(cell, level.exit_cell())
    if way.size() < 2:
        return fallback
    var towards := way[1] - cell
    if towards == -heading:
        return fallback
    for option in decision.options:
        if option["dir"] == towards:
            return towards
    return fallback


## A way the player did not mean, and not the way back if there is another.
func _other_way(meant: Vector2i) -> Vector2i:
    var others: Array[Vector2i] = []
    var forward: Array[Vector2i] = []
    for option in decision.options:
        var dir: Vector2i = option["dir"]
        if dir != meant:
            others.append(dir)
            if dir != -heading:
                forward.append(dir)
    var pool := forward if not forward.is_empty() else others
    if pool.is_empty():
        return meant
    return pool[rng.randi_range(0, pool.size() - 1)]


func _resolve(dir: Vector2i, outcome: Decision.Outcome) -> void:
    var resolved := decision
    resolved.chosen = dir
    resolved.outcome = outcome
    resolved.by_player = outcome == Decision.Outcome.PLAYER
    decision = null
    _go(dir)
    Events.decision_resolved.emit(resolved, resolved.by_player)


func _unhandled_input(event: InputEvent) -> void:
    if state != State.DECIDE or decision == null:
        _flash_preview(event)
        return
    for arrow in DECIDE_ACTIONS.size():
        if event.is_action_pressed(DECIDE_ACTIONS[arrow]):
            get_viewport().set_input_as_handled()
            match decision.feed(arrow):
                Decision.Feed.CHOSEN:
                    _resolve(decision.chosen, Decision.Outcome.PLAYER)
                Decision.Feed.MISS:
                    Sfx.play(&"miss")
                    _resolve(_lucky(_other_way(decision.attempted), RunState.astronaut_stats.garbled_luck), Decision.Outcome.MISHEARD)
                _:
                    Sfx.play(&"arrow")
            return


## While the preview is up, a direction key lights the row of that way.
func _flash_preview(event: InputEvent) -> void:
    var stats := RunState.astronaut_stats
    if upcoming == null or not stats.preview_flash or not stats.decision_preview:
        return
    for arrow in DECIDE_ACTIONS.size():
        if event.is_action_pressed(DECIDE_ACTIONS[arrow]):
            get_viewport().set_input_as_handled()
            upcoming.flash_dir = LevelData.DIRS[arrow]
            upcoming.flash = stats.preview_flash_ms / 1000.0
            return


func _on_pickup_collected(kind: int) -> void:
    var stats := RunState.astronaut_stats
    match kind:
        Pickup.Kind.OXYGEN:
            oxygen = minf(oxygen + stats.oxygen_pickup, stats.max_oxygen)
        Pickup.Kind.MEDKIT, Pickup.Kind.MEDKIT_LARGE:
            heal(Pickup.HEAL[kind])
        Pickup.Kind.ARTIFACT:
            RunState.artifacts_found += 1


func _on_upgrade_found(id: String) -> void:
    health.max_hp = RunState.astronaut_stats.max_hp
    if id == "suit":
        health.hp = minf(health.hp + 1.0, health.max_hp)


func _draw() -> void:
    match state:
        State.DECIDE:
            if fmod(_time, 0.5) < 0.35:
                PixelFont.draw(self, Vector2(-3, -18), "?", Palette.ACCENT)
    var pressure := pressure_ratio()
    if pressure > 0.0:
        draw_arc(Vector2.ZERO, 10.0, -PI / 2.0, -PI / 2.0 + TAU * pressure, 16, Palette.ACCENT, 1.0)
