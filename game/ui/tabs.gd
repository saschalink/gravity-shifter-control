class_name Tabs
## The pages of a screen as tabs on a rail across its card.

## Height of the open tab; the rail runs along its bottom edge.
const HEIGHT := 20.0
## From the left edge and from the top of the card.
const INSET := Vector2(12.0, 8.0)
const GAP := 4.0
const HINT := ["Q|E / L1|R1", "PAGE"]


## The y of the rail: where the page below the tabs begins.
static func rail(card: Rect2) -> float:
    return card.position.y + INSET.y + HEIGHT


static func draw(item: CanvasItem, card: Rect2, titles: Array, open: int) -> void:
    var top := card.position.y + INSET.y
    var x := card.position.x + INSET.x
    var open_tab := Rect2()
    for i in titles.size():
        var is_open := i == open
        var lift := 0.0 if is_open else 4.0
        var tab := Rect2(x, top + lift, PixelFont.width(titles[i]) + 20.0, HEIGHT - lift + 1.0)
        item.draw_rect(tab, Palette.VOID)
        PixelArt.frame(item, tab, Palette.LIGHT if is_open else Palette.DIM)
        PixelFont.draw(item, Vector2(x + 10.0, tab.position.y + roundf((tab.size.y - PixelFont.HEIGHT) / 2.0)), titles[i], Palette.WHITE if is_open else Palette.MID)
        if is_open:
            open_tab = tab
        x += tab.size.x + GAP
    item.draw_rect(Rect2(card.position.x + 1.0, rail(card), card.size.x - 2.0, 1.0), Palette.LIGHT)
    item.draw_rect(Rect2(open_tab.position.x + 1.0, rail(card), open_tab.size.x - 2.0, 1.0), Palette.VOID)


static func turned(page: int, step: int, count: int) -> int:
    return posmod(page + step, count)
