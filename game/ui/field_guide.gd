class_name FieldGuide
extends Node2D
## The field guide of the tutorial: tabbed pages of pictures, names and text.

signal closed

const SCREEN := Vector2(640, 400)
const CARD := Rect2(20, 4, 600, 376)
const ROW_HEIGHT := 18.0
## px at the foot of the card.
const FOOT := 10.0
## px from the left edge of the text area.
const ICON_X := 8.0
const TITLE_X := 24.0
const TEXT_X := 184.0
## Letters per line of a row's text.
const TEXT_LINE := 46
const PAGE_TITLES := ["COLLECTIBLES", "DEBRIS", "CREATURES", "WEAPONS", "UPGRADES", "ITEMS"]
## In the order of PAGE_TITLES.
enum Page { COLLECTIBLES, DEBRIS, CREATURES, WEAPONS, UPGRADES, ITEMS }
const HEADS := [
    "THE ASTRONAUT PICKS THEM UP IN PASSING. THE PULSE DOES NOT MOVE THEM.",
    "LOOSE OBJECTS: THE PULSE MOVES THEM. YOUR ARSENAL AND PERIL AT ONCE.",
    "THE PULSE MOVES THEM TOO. A HARD HIT AGAINST A WALL HURTS THEM.",
    "FOUND IN LEVELS. THREE AT MOST, EACH WITH A FEW CHARGES.",
    "BOUGHT IN THE SHOP WITH BANKED POINTS. THEY STAY FOR GOOD.",
    "FOUND IN DEAD ENDS. ONLY ACTIVE WHILE THEY'RE EQUIPPED.",
]
const COLLECTIBLES := [
    {"sheet": &"pickups", "frame": 2, "title": "OXYGEN", "text": "HALF A TANK. NO AIR COSTS HEARTS."},
    {"sheet": &"pickups", "frame": 8, "title": "MEDKIT", "text": "HEALS HALF A HEART, THE LARGE ONE A WHOLE HEART."},
    {"sheet": &"pickups", "frame": 4, "title": "ARTIFACT", "text": "POINTS. THEY COUNT EVEN IF THE RUN ENDS HERE."},
    {"sheet": &"pickups", "frame": 6, "title": "ITEM", "text": "GOES INTO A SLOT OR THE STASH. SEE ITEMS."},
    {"sheet": &"exit", "title": "EXIT", "text": "THE WAY OUT. TIME LEFT ON THE CLOCK REFILLS HEARTS."},
]
const DEBRIS := [
    {"sheet": &"crate", "title": "CRATE", "text": "LIGHT. BLOCKS THE PATH. BREAKS AFTER TWO HARD IMPACTS."},
    {"sheet": &"rock", "title": "ROCK", "text": "HEAVY AND TOUGH. THE THING TO THROW AT A GUARD."},
    {"sheet": &"canister", "title": "FUEL CANISTER", "text": "EXPLODES WHEN SLAMMED, DRILLED, OR CAUGHT IN A BLAST."},
    {"sheet": &"net", "title": "NET", "text": "HOLDS THE FIRST CREATURE IT TOUCHES FOR A WHILE."},
    {"sheet": &"spike", "title": "SPIKED BALL", "text": "BOUNCES OFF WALLS AND HURTS EVERY CREATURE IT HITS HARD."},
]
const CREATURES := [
    {"sheet": &"drifter", "title": "DRIFTER", "text": "HUNTS THE ASTRONAUT AND BITES. FLING IT AGAINST A WALL."},
    {"sheet": &"mine", "title": "MINE", "text": "THE FUSE STARTS WHEN THE ASTRONAUT IS CLOSE OR IT IS MOVED. GOES OFF AT ONCE ON A CREATURE."},
    {"sheet": &"guard", "title": "GUARD", "text": "WALKS UP AND DOWN ITS CORRIDOR. HEAVY, BARELY FEELS THE PULSE. THROW THINGS AT IT."},
    {"sheet": &"jammer_reverse", "title": "JAMMER", "text": "JAMS THE SIGNAL: INSIDE ITS RING THE STEERING IS REVERSED."},
    {"sheet": &"jammer_invert", "title": "JAMMER", "text": "JAMS THE SIGNAL: INSIDE ITS RING THE PULSE PUSHES INSTEAD OF PULLING."},
]

var page := 0


func open() -> void:
    page = 0
    visible = true
    queue_redraw()


func close() -> void:
    visible = false


func turn_page(step: int) -> void:
    page = Tabs.turned(page, step, PAGE_TITLES.size())
    Sfx.play(&"menu_move")
    queue_redraw()


## True when the event was meant for the guide.
func handle_input(event: InputEvent) -> bool:
    if event.is_action_pressed(&"gs_rotate_ccw") or event.is_action_pressed(&"decide_left"):
        turn_page(-1)
    elif event.is_action_pressed(&"gs_rotate_cw") or event.is_action_pressed(&"decide_right"):
        turn_page(1)
    elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"gs_activate") or event.is_action_pressed(&"ui_accept"):
        Sfx.play(&"menu_back")
        close()
        closed.emit()
    else:
        return false
    return true


## Rows of {"title", "text"}, optionally "sheet", "frame" and "color".
static func rows(of_page: int) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    match of_page:
        Page.COLLECTIBLES:
            result.assign(COLLECTIBLES)
        Page.DEBRIS:
            result.assign(DEBRIS)
        Page.CREATURES:
            result.assign(CREATURES)
        Page.WEAPONS:
            for i in Weapons.LIST.size():
                var weapon: Dictionary = Weapons.LIST[i]
                result.append({"sheet": &"weapons", "frame": i * 2, "title": weapon["title"], "color": weapon["color"],
                        "text": "%s %d CHARGES." % [weapon["text"], int(weapon["charges"])]})
        _:
            for entry: Dictionary in Upgrades.LIST:
                if Upgrades.is_item(entry["id"]) == (of_page == Page.ITEMS):
                    result.append({"title": entry["title"], "text": entry["text"]})
    return result


static func row_height(row: Dictionary) -> float:
    return maxf(ROW_HEIGHT, Lesson.lines_of(row["text"], TEXT_LINE).size() * 10.0 + 8.0)


## x: the y on screen at which the rows begin; y: where they have to end.
static func rows_area() -> Vector2:
    return Vector2(Tabs.rail(CARD) + 32.0, CARD.end.y - FOOT)


static func hints() -> String:
    return KeyHints.line([Tabs.HINT, KeyHints.confirm("BACK")])


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, SCREEN), Palette.VOID)
    PixelArt.frame(self, CARD, Palette.LIGHT)
    Tabs.draw(self, CARD, PAGE_TITLES, page)
    var left := CARD.position.x + 20.0
    var right := CARD.end.x - 20.0
    var y := Tabs.rail(CARD) + 12.0
    PixelFont.draw(self, Vector2(left, y), HEADS[page], Palette.MID)
    draw_rect(Rect2(left, y + 10.0, right - left, 1.0), Palette.DIM)
    y = rows_area().x
    for row in rows(page):
        _draw_row(row, left, y)
        y += row_height(row)
    KeyHints.draw(self, hints())


func _draw_row(row: Dictionary, left: float, y: float) -> void:
    var lines := Lesson.lines_of(row["text"], TEXT_LINE)
    if row.has("sheet"):
        var sheet: StringName = row["sheet"]
        # The larger pictures (rock, exit) are drawn at half their size.
        var size := Vector2(Art.frame_size(sheet))
        var zoom := 1.0 if size.x <= 20.0 else 0.5
        draw_set_transform(Vector2(left + ICON_X, y + 3.0), 0.0, Vector2(zoom, zoom))
        Art.draw_frame(self, sheet, int(row.get("frame", 0)))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    else:
        draw_rect(Rect2(left + ICON_X - 3.0, y, 7.0, 7.0), Palette.ACCENT)
    PixelFont.draw(self, Vector2(left + TITLE_X, y), row["title"], row.get("color", Palette.WHITE))
    for i in lines.size():
        PixelFont.draw(self, Vector2(left + TEXT_X, y + i * 10.0), lines[i], Palette.LIGHT)
