class_name GravityShifterStats
extends Resource
## Values of the GravityShifter that upgrades change.

## rad/s
@export var rotate_speed := 2.8
## rad/s²
@export var rotate_accel := 16.0
## px/s²
@export var force := 450.0
@export var pulse_duration := 1.6
@export var cooldown := 1.2
@export var ramp_time := 0.12
@export var hold_mode := true
## false: bodies fall towards the shifter. true: everything falls the same way.
@export var uniform_field := false
@export var repel := false
@export var dome_only := true
## px
@export var dome_radius := 100.0
## Seconds of pulse.
@export var battery_capacity := 6.0
@export var battery_start := 6.0
## Seconds of pulse regained per second.
@export var recharge_rate := 0.2
@export var min_charge := 0.4
## Share of the battery charged at the start of a level; 0 = carried over as it is.
@export var battery_refill := 0.0
