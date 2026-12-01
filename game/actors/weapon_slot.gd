class_name WeaponSlot
extends Node2D
## The weapons the astronaut carries: up to MAX_WEAPONS, one of them in hand.

const MAX_WEAPONS := 3
## px
const AIM_RANGE := 220.0

## Id from Weapons.LIST; empty when nothing is in hand.
var id := ""
var charges := 0
## The weapons not in hand, in switching order: [{"id": String, "charges": int}, ...].
var others: Array[Dictionary] = []
var denied := 0.0
var switch_denied := 0.0

@onready var astronaut: Astronaut = get_parent()


func _ready() -> void:
    for entry: Dictionary in RunState.carried_weapons:
        if int(entry["charges"]) > 0:
            if id == "":
                id = entry["id"]
                charges = int(entry["charges"])
            else:
                others.append({"id": entry["id"], "charges": int(entry["charges"])})
    Events.weapon_found.connect(take)


func has_weapon() -> bool:
    return id != "" and charges > 0


func title() -> String:
    return Weapons.find(id).get("title", "") if id != "" else ""


func max_charges() -> int:
    return Weapons.charges(id)


## The weapon in hand first.
func stock() -> Array[Dictionary]:
    var all: Array[Dictionary] = []
    if has_weapon():
        all.append({"id": id, "charges": charges})
    all.append_array(others)
    return all


func count() -> int:
    return stock().size()


func can_switch() -> bool:
    return not others.is_empty()


func next_id() -> String:
    return others[0]["id"] if can_switch() else ""


func charges_of(weapon_id: String) -> int:
    for entry in stock():
        if entry["id"] == weapon_id:
            return int(entry["charges"])
    return 0


## Refills a weapon carried already; with the pack full the new one replaces the one in hand.
func take(new_id: String) -> void:
    if Weapons.find(new_id).is_empty():
        return
    if id == new_id:
        charges = Weapons.charges(new_id)
        return
    for entry in others:
        if entry["id"] == new_id:
            entry["charges"] = Weapons.charges(new_id)
            return
    if not has_weapon():
        equip(new_id)
    elif others.size() < MAX_WEAPONS - 1:
        others.append({"id": new_id, "charges": Weapons.charges(new_id)})
    else:
        equip(new_id)


func equip(new_id: String) -> void:
    if Weapons.find(new_id).is_empty():
        return
    id = new_id
    charges = Weapons.charges(new_id)


func cycle() -> bool:
    if not can_switch() or not astronaut.is_alive() or astronaut.state == Astronaut.State.DONE:
        switch_denied = 0.3
        Sfx.play(&"deny")
        return false
    if has_weapon():
        others.append({"id": id, "charges": charges})
    var next: Dictionary = others.pop_front()
    id = next["id"]
    charges = int(next["charges"])
    Sfx.play(&"menu_move")
    return true


func aim() -> Vector2:
    var heading := Vector2(astronaut.heading) if astronaut.heading != Vector2i.ZERO else Vector2.DOWN
    if not RunState.astronaut_stats.weapon_aim:
        return heading
    var prey := nearest_enemy()
    if prey == null:
        return heading
    var towards := prey.global_position - astronaut.global_position
    return towards.normalized() if towards != Vector2.ZERO else heading


func nearest_enemy() -> Enemy:
    var space := astronaut.get_world_2d().direct_space_state
    var best: Enemy = null
    var best_distance := AIM_RANGE
    for node in get_tree().get_nodes_in_group("enemies"):
        var enemy := node as Enemy
        if enemy == null:
            continue
        var distance := astronaut.global_position.distance_to(enemy.global_position)
        if distance < best_distance and Explosion.clear_line(space, astronaut.global_position, enemy.global_position):
            best = enemy
            best_distance = distance
    return best


func clear() -> void:
    id = ""
    charges = 0
    others.clear()


func fire() -> bool:
    if not has_weapon() or not astronaut.is_alive() or astronaut.state == Astronaut.State.DONE:
        denied = 0.3
        Sfx.play(&"deny")
        return false
    charges -= 1
    var world := RunState.world_stats
    var parent := astronaut.get_parent()
    var here := astronaut.global_position
    var heading := aim()
    match id:
        "laser":
            LaserBeam.fire(parent, here, heading, world.laser_damage)
        "satellite":
            var count := 0
            for node in get_tree().get_nodes_in_group("satellites"):
                count += 1
            Satellite.launch(parent, astronaut, world.satellite_time, count * PI).add_to_group("satellites")
        "singularity":
            Singularity.throw(parent, here, heading, world.singularity_radius)
        "stasis":
            StasisWave.fire(parent, here, RunState.gs_stats.dome_radius, world.stasis_time)
        "seeker":
            Seeker.launch(parent, here, heading, world.seeker_radius)
    Events.weapon_fired.emit(id)
    if charges <= 0:
        id = ""
        charges = 0
        if can_switch():
            var next: Dictionary = others.pop_front()
            id = next["id"]
            charges = int(next["charges"])
    return true


func _physics_process(delta: float) -> void:
    denied = maxf(denied - delta, 0.0)
    switch_denied = maxf(switch_denied - delta, 0.0)
    if astronaut.state == Astronaut.State.DONE:
        return
    if Input.is_action_just_pressed(&"weapon"):
        fire()
    if Input.is_action_just_pressed(&"weapon_next"):
        cycle()
