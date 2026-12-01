extends Node
## Signal bus.

signal decision_previewed(decision: Decision)
signal decision_requested(decision: Decision)
signal decision_resolved(decision: Decision, by_player: bool)
signal dead_end_seen
## amount in hearts.
signal astronaut_hurt(amount: float, cause: String)
signal astronaut_died(cause: String)
signal exit_reached
signal pickup_collected(kind: int)
signal enemy_killed(kind: String)
## slot: -1 = into the stash.
signal item_found(id: String, slot: int)
signal upgrade_found(id: String)
signal weapon_found(id: String)
signal weapon_fired(id: String)

signal radio_message(text: String)
signal gs_activated
signal gs_deactivated
