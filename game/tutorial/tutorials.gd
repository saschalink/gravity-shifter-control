class_name Tutorials
## Catalogue of the tutorials on the tutorial page of the controls screen.

const ABOUT: Array[String] = [
    "AN ASTRONAUT IS STRANDED AT THE EDGE OF THE SOLAR SYSTEM. YOUR ONLY WEAPON... IS NO WEAPON AT ALL, BUT DRILLING GEAR AND A RADIO. CAN YOU BRING THE ASTRONAUT HOME?",
    "CONTROLS ARE SIMPLE. SAVING THE ASTRONAUT REQUIRES FOCUS, SKILL, AND LUCK.",
    "EXPECT TO FAIL ON THE FIRST TRY...",
]

## Shown the first time the tutorial page is opened.
const WARNING_TITLE := "BEFORE YOU CONTINUE"
const WARNING: Array[String] = [
    "EVERYTHING HERE CAN BE DISCOVERED THROUGH PLAY.",
    "FIGURING IT OUT YOURSELF IS PART OF THE FUN.",
    "USING THE TUTORIAL IS ALSO FINE.",
]

## id: the key in the save. lessons: scripts in order; empty = the field guide.
const LIST := [
    {"id": "orders", "title": "RADIO ORDERS",
            "text": "SEND CORRECT ORDERS AT JUNCTIONS. SIX EXERCISES.",
            "lessons": [preload("res://game/tutorial/lesson_orders.gd")]},
    {"id": "shifter", "title": "THE GRAVITY SHIFTER",
            "text": "MASTER THE GRAVITY SHIFTER. SIX EXERCISES.",
            "lessons": [preload("res://game/tutorial/lesson_shifter.gd")]},
    {"id": "walk", "title": "THE WALK",
            "text": "CLEAR PATHS AND HANDLE THREATS. TEN EXERCISES.",
            "lessons": [preload("res://game/tutorial/lesson_walk.gd")]},
    {"id": "guide", "title": "FIELD GUIDE",
            "text": "TIPS ON THE GAME WORLD AWAIT IN THE FIELD GUIDE.",
            "lessons": []},
]


static func find(id: String) -> Dictionary:
    for tutorial: Dictionary in LIST:
        if tutorial["id"] == id:
            return tutorial
    return {}


static func ids() -> Array[String]:
    var result: Array[String] = []
    for tutorial: Dictionary in LIST:
        result.append(tutorial["id"])
    return result


static func lesson_count(id: String) -> int:
    return (find(id).get("lessons", []) as Array).size()


## A new lesson, counted from 0; null when there is none.
static func lesson(id: String, index: int) -> Lesson:
    var scripts: Array = find(id).get("lessons", [])
    if index < 0 or index >= scripts.size():
        return null
    return (scripts[index] as GDScript).new() as Lesson
