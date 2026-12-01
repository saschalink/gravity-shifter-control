class_name AstronautStats
extends Resource
## Values of the astronaut that upgrades change.

@export var walk_speed := 30.0
## Hearts.
@export var max_hp := 5
## Seconds.
@export var max_oxygen := 60.0
## Seconds between losses of suffocation_damage hearts without oxygen.
@export var suffocation_interval := 2.0
@export var suffocation_damage := 0.5
## Seconds of time left that refill one heart.
@export var heal_seconds := 10.0
@export var drill_dps := 1.0
@export var decision_time := 4.0
## Seconds off the level clock.
@export var no_order_penalty := 6.0
@export var garbled_penalty := 3.0
## Chance to turn off at a junction without an order.
@export var turn_chance := 0.25
## Arrows per option.
@export var sequence_length := 5
@export var decision_preview := false
@export var preview_lead_ms := 2500
@export var preview_build_ms := 600
@export var preview_flash := false
@export var preview_flash_ms := 400
## px/s, scaled by sqrt(mass); impact_damage hearts at this speed.
@export var impact_damage_speed := 110.0
@export var impact_damage := 0.5
## Seconds of pressure for one hit of crush_damage hearts.
@export var crush_time := 0.8
@export var crush_damage := 0.5
@export var invulnerable_time := 1.0
## Seconds.
@export var oxygen_pickup := 30.0
## px
@export var sight_radius := 60.0
## px before the middle of a dead end at which the astronaut turns back; 0 = off.
@export var dead_end_sight := 0.0
## 0 no minimap, 1 explored area, 2 also the exit, 3 also artifacts and upgrades.
@export var map_level := 0
## Share of the walk speed the field adds or takes.
@export var field_walk_bonus := 0.4
## Share of the tank refilled at the start of a level; 0 = carried over as it is.
@export var oxygen_refill := 1.0
## Activations per level; 0 = no shield.
@export var shield_charges := 0
@export var shield_duration := 2.0
## Seconds of battery charge of the shifter.
@export var shield_cost := 1.5
## px
@export var shield_radius := 34.0
@export var shield_damage := 1.0
## px/s
@export var shield_push := 240.0
## Laser, singularity and seeker aim at the nearest creature in sight.
@export var weapon_aim := false
## Seconds between showings of the way to the exit; 0 = off.
@export var navigator_interval := 0.0
@export var navigator_time := 0.0
## 0..1 share of debris damage turned away.
@export var impact_deflection := 0.0
## Hearts after every cleared level.
@export var rest_heal := 0.0
## px
@export var magnet_reach := 0.0
## Chance that a garbled order leads towards the exit anyway.
@export var garbled_luck := 0.25
## Chance that a decision made alone or misheard leads towards the exit.
@export var luck := 0.0
## Share of the time limit added to every level clock.
@export var time_bonus := 0.0


func decision_penalty(outcome: Decision.Outcome) -> float:
    match outcome:
        Decision.Outcome.ALONE:
            return no_order_penalty
        Decision.Outcome.MISHEARD:
            return garbled_penalty
    return 0.0
