class_name WorldStats
extends Resource
## Physics feel of the loose elements.

@export var prop_linear_damp := 1.6
@export var prop_angular_damp := 2.5
## px/s; keeps bodies from tunnelling through walls.
@export var prop_max_speed := 420.0
## Multiplies the thrust of the enemies.
@export var enemy_speed := 1.0
## Impulse (speed change x mass) of a collision that costs an enemy 1 HP.
@export var enemy_impact_impulse := 120.0
## Seconds of pressure that cost an enemy 1 HP.
@export var enemy_crush_time := 0.7
## Speed change (px/s) in a collision that counts as a hard impact for an element.
@export var prop_impact_speed := 220.0
@export var net_time := 5.0
@export var canister_blast_radius := 64.0
## px/s
@export var canister_blast_speed := 380.0
@export var pace_scale := 1.0
## The level waits until a button takes the tip from control away.
@export var briefing_wait := true
## Seconds the astronaut waits on the start cell after the tip; 0 = off.
@export var briefing_hold := 0.0

@export var laser_damage := 2.0
@export var satellite_time := 10.0
@export var singularity_radius := 100.0
@export var stasis_time := 3.0
@export var seeker_radius := 40.0

## Speed change (px/s) in a collision that sets a mine off.
@export var mine_impact_speed := 140.0
@export var mine_fuse_time := 1.2
@export var mine_blast_radius := 32.0
## px/s
@export var mine_blast_speed := 320.0
@export var mine_blast_damage := 2.0
## Points for every second left on the clock of a cleared level.
@export var time_points := 5
## On: a run that is over takes the found items in the slots with it.
@export var run_end_clears_slots := false
## The same for the stash, the found items that wait for a slot.
@export var run_end_clears_stash := false
## Seconds the comic intro shows the whole page; 0 = it waits for the button.
@export var intro_hold := 0.5
@export var fog := true
@export var retry_level := false
## 0..1
@export var sfx_volume := 0.8
@export var music_volume := 0.6
@export var breath_volume := 0.7
## px; 0 = off.
@export var dome_distortion := 7.0
## 0 = off, 1 = as meant, up to 2.
@export var vhs_strength := 1.0
