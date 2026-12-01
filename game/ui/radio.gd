class_name Radio
## The lines said over the radio, from the wordings of the phrasebook.

static var book: Phrasebook = preload("res://game/data/phrasebook.tres")


## By default for the level the run is in.
static func wordings_of(kind: String, level_index: int = -1) -> Array[String]:
    var level := level_index if level_index >= 0 else RunState.level_index
    return book.texts(kind, level, Planets.info(Planets.planet_of(level))["id"])


## A random wording, %s as the direction and {s} as static; "" for none.
static func line(wordings: Array, direction: String = "") -> String:
    if wordings.is_empty():
        return ""
    var text: String = wordings[randi_range(0, wordings.size() - 1)]
    var bursts := wordings_of("static")
    while text.contains("{s}"):
        var at := text.find("{s}")
        var burst: String = bursts[randi_range(0, bursts.size() - 1)] if not bursts.is_empty() else "..."
        text = text.substr(0, at) + burst + text.substr(at + 3)
    return text.replace("%s", direction)


static func crackle(text: String, lost: int = 1) -> String:
    var result := text
    for i in lost:
        var at := randi_range(0, maxi(result.length() - 1, 0))
        if result.length() > 0 and result[at] != " " and result[at] != ".":
            result = result.substr(0, at) + "-" + result.substr(at + 1)
    return result
