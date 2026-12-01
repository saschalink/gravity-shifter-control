class_name Phrases
extends Resource
## The wordings for one occasion; one of them comes at random. In a text {s}
## is a burst of static, %s what the game fills in.

## The astronaut: ask, dead_end_ask, understood, misheard, alone (these three
## with %s for the direction), dead_end, chatter, low_oxygen; static are the
## bursts for {s}. Control at the start of a level: tip, tip_no_map (a tip
## only without the Map upgrade), exit, far, near, upgrade, weapon, medkit,
## blank. The warp card: warp.
@export_enum("static", "ask", "dead_end_ask", "understood", "misheard", "alone", "dead_end", "chatter", "low_oxygen",
        "tip", "tip_no_map", "exit", "far", "near", "upgrade", "weapon", "medkit", "blank", "warp") var kind := "chatter"
@export var texts := PackedStringArray()
## The first level of the journey they may come in, counted from 1.
@export_range(1, 21) var from_level := 1
## An id from Planets.LIST (for warp the planet ahead); empty: every planet.
@export var planet := ""
