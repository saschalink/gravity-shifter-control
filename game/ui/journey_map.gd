class_name JourneyMap
## The journey as a row of planets, with the astronaut on its way.

const PANEL_X := 40.0
const PANEL_SIZE := Vector2(560, 86)
## Where the first planet begins and the last one ends.
const LEFT := 66.0
const RIGHT := 574.0
## From the top of the strip: the line of the planets, and their names.
const CENTER_Y := 36.0
const NAMES_Y := 74.0
## Dotted way: px between two dots, and px from a planet.
const DOT_STEP := 6.0
const DOT_MARGIN := 5.0
## Seconds.
const TRAVEL_TIME := 2.6
const REST_TIME := 0.9
## px from a planet.
const SHIP_MARGIN := 11.0
const AHEAD := Color(0.55, 0.55, 0.62)


## x of the middle of every planet.
static func positions() -> Array[float]:
    var total := 0.0
    for planet in Planets.count():
        total += size_of(planet)
    var gap := (RIGHT - LEFT - total) / (Planets.count() - 1)
    var out: Array[float] = []
    var x := LEFT
    for planet in Planets.count():
        out.append(roundf(x + size_of(planet) / 2.0))
        x += size_of(planet) + gap
    return out


static func size_of(planet: int) -> float:
    return float(Planets.info(planet)["size"])


## For a strip at the top of the screen. to = from: it has arrived.
static func astronaut_at(from: int, to: int, time: float) -> Vector2:
    var xs := positions()
    var bob := sin(time * 3.0) * 1.5
    if to <= from:
        return Vector2(xs[from] - size_of(from) / 2.0 - SHIP_MARGIN, CENTER_Y + bob)
    var start := xs[from] + size_of(from) / 2.0 + SHIP_MARGIN
    var end := xs[to] - size_of(to) / 2.0 - SHIP_MARGIN
    var phase := clampf(fmod(time, TRAVEL_TIME + REST_TIME) / TRAVEL_TIME, 0.0, 1.0)
    return Vector2(lerpf(start, end, smoothstep(0.0, 1.0, phase)), CENTER_Y + bob)


## top: y of the strip. from: the planet cleared, to: the one warped to.
static func draw(item: CanvasItem, top: float, from: int, to: int, time: float, line: Color = Palette.LIGHT) -> void:
    var panel := Rect2(Vector2(PANEL_X, top), PANEL_SIZE)
    item.draw_rect(panel, Palette.VOID)
    PixelArt.frame(item, panel, line)
    var xs := positions()
    var astronaut := astronaut_at(from, to, time) + Vector2(0, top)
    var center := top + CENTER_Y

    for leg in Planets.count() - 1:
        var x := xs[leg] + size_of(leg) / 2.0 + DOT_MARGIN
        var end := xs[leg + 1] - size_of(leg + 1) / 2.0 - DOT_MARGIN
        while x <= end:
            var color := Palette.DIM
            if leg < from:
                color = Palette.MID
            elif leg == from and to > from and x < astronaut.x:
                color = Palette.ACCENT
            item.draw_rect(Rect2(roundf(x), center, 2.0, 1.0), color)
            x += DOT_STEP

    for planet in Planets.count():
        var info := Planets.info(planet)
        var reached := planet <= maxi(from, to)
        Art.draw_frame(item, &"planets", planet, Vector2(xs[planet], center), Color.WHITE if reached else AHEAD)
        var color := Palette.DIM
        if planet == to:
            color = info["color"]
        elif reached:
            color = Palette.MID
        PixelFont.draw_centered(item, xs[planet], top + NAMES_Y, info["name"], color)

    Art.draw_frame(item, &"astronaut", 20, astronaut)
