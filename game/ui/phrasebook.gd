class_name Phrasebook
extends Resource
## Everything the game says over the radio and on the warp card.

@export var phrases: Array[Phrases] = []
## Without a map: the share of levels with a tip about the level instead of
## a general one.
@export_range(0.0, 1.0, 0.05) var mission_file_share := 0.0
## The same share with a map.
@export_range(0.0, 1.0, 0.05) var mission_file_share_with_map := 0.5


## level_index is counted from 0, planet_id is an id from Planets.LIST.
func texts(kind: String, level_index: int, planet_id: String) -> Array[String]:
    var result: Array[String] = []
    for phrase in phrases:
        if phrase.kind == kind and phrase.from_level <= level_index + 1 and (phrase.planet == "" or phrase.planet == planet_id):
            result.append_array(phrase.texts)
    return result
