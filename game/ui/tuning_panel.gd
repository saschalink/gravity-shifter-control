class_name TuningPanel
extends PanelContainer
## Live sliders for RunState.TUNABLES; closing it saves the values.

const POINTS_MAX := 10000
const POINTS_STEP := 50
## Seconds a direction has to be held before it repeats, and between repeats.
const REPEAT_DELAY := 0.35
const REPEAT_RATE := 0.07
const HEADING_GAP := 5

var _rows: Array[Dictionary] = []
var _points_slider: HSlider
var _points_number: Label
## {direction: seconds held}
var _held := {}


func _ready() -> void:
    # The game is paused while the panel is open; the panel is not.
    process_mode = Node.PROCESS_MODE_ALWAYS
    var style := StyleBoxFlat.new()
    style.bg_color = Color(Palette.VOID, 0.95)
    style.border_color = Palette.LIGHT
    style.set_border_width_all(1)
    style.set_content_margin_all(6)
    add_theme_stylebox_override(&"panel", style)
    var small := Theme.new()
    small.default_font = PixelFont.FONT
    small.default_font_size = PixelFont.SIZE
    theme = small

    var scroll := ScrollContainer.new()
    scroll.follow_focus = true
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override(&"separation", 3)
    scroll.add_child(list)

    list.add_child(_make_heading("TUNING   (Esc / Start closes and saves)"))
    _add_button(list, "Reset settings to defaults", _on_reset_pressed)
    _add_button(list, "Reset save game", func() -> void:
        SaveGame.reset()
        _refresh())
    _add_button(list, "Reset upgrades and found items", func() -> void: SaveGame.clear_upgrades())
    _add_button(list, "Clear highscore board", func() -> void: Highscores.clear())
    _add_button(list, "Points to 0", func() -> void: _set_points(0))
    list.add_child(_make_points_row())
    var line := StyleBoxLine.new()
    line.color = Palette.DIM
    var rule := HSeparator.new()
    rule.add_theme_stylebox_override(&"separator", line)
    rule.add_theme_constant_override(&"separation", 9)
    list.add_child(rule)

    var group := ""
    for tunable: Dictionary in RunState.TUNABLES:
        if tunable["group"] != group:
            if group != "":
                var gap := Control.new()
                gap.custom_minimum_size.y = HEADING_GAP
                list.add_child(gap)
            group = tunable["group"]
            list.add_child(_make_heading(group.to_upper()))
        list.add_child(_make_row(tunable))

func toggle() -> void:
    visible = not visible
    _held.clear()
    if visible:
        _refresh()
        (_rows[0]["control"] as Control).grab_focus()
    else:
        RunState.save_tuning()


## Repeats a held direction: Godot's focus navigation does not for joypads.
func _process(delta: float) -> void:
    if not visible:
        return
    for direction: Array in [[&"up", SIDE_TOP], [&"down", SIDE_BOTTOM], [&"left", SIDE_LEFT], [&"right", SIDE_RIGHT]]:
        var name: StringName = direction[0]
        var pressed := Input.is_action_pressed("ui_%s" % name) or Input.is_action_pressed("decide_%s" % name)
        if not pressed:
            _held.erase(name)
            continue
        var before: float = _held.get(name, 0.0)
        var now := before + delta
        _held[name] = now
        # The first press is the GUI's; from the delay on every REPEAT_RATE is ours.
        if now >= REPEAT_DELAY and int((now - REPEAT_DELAY) / REPEAT_RATE) > int((before - REPEAT_DELAY) / REPEAT_RATE):
            _step(direction[1])
    if Input.is_action_just_pressed(&"gs_activate") and not Input.is_action_just_pressed(&"ui_accept"):
        var owner := _focused()
        if owner is CheckBox:
            (owner as CheckBox).button_pressed = not (owner as CheckBox).button_pressed
        elif owner is Button:
            (owner as Button).pressed.emit()


## The first row when nothing in the panel has the focus.
func _focused() -> Control:
    var owner := get_viewport().gui_get_focus_owner()
    if owner == null or not is_ancestor_of(owner):
        owner = _rows[0]["control"]
        owner.grab_focus()
    return owner


func _step(side: Side) -> void:
    var owner := _focused()
    if side == SIDE_LEFT or side == SIDE_RIGHT:
        if owner is HSlider:
            var slider := owner as HSlider
            slider.value += slider.step * (1.0 if side == SIDE_RIGHT else -1.0)
        return
    var next := owner.find_valid_focus_neighbor(side)
    if next != null:
        next.grab_focus()


func _make_heading(text: String) -> Label:
    var heading := Label.new()
    heading.text = text
    heading.modulate = Palette.ACCENT
    return heading


func _make_points_row() -> Control:
    _points_number = Label.new()
    var row := _make_slider_row("Banked points", _points_number)
    _points_slider = HSlider.new()
    _points_slider.max_value = POINTS_MAX
    _points_slider.step = POINTS_STEP
    _points_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _points_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    _points_slider.custom_minimum_size = Vector2(90, 12)
    _points_slider.value_changed.connect(func(value: float) -> void: _set_points(int(value)))
    row.add_child(_points_slider)
    return row


## The row without its slider, which the caller adds below name and number.
func _make_slider_row(text: String, number: Label) -> VBoxContainer:
    var row := VBoxContainer.new()
    row.add_theme_constant_override(&"separation", 1)
    var top := HBoxContainer.new()
    var caption := Label.new()
    caption.text = text
    caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(caption)
    number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    top.add_child(number)
    row.add_child(top)
    return row


func _add_button(list: Control, text: String, action: Callable) -> void:
    var button := Button.new()
    button.text = text
    button.pressed.connect(action)
    list.add_child(button)


func _set_points(value: int) -> void:
    SaveGame.set_points(value)
    _refresh_points()


func _refresh_points() -> void:
    _points_slider.set_value_no_signal(SaveGame.points)
    _points_number.text = str(SaveGame.points)


func _make_row(tunable: Dictionary) -> Control:
    if tunable.get("bool", false):
        var box := CheckBox.new()
        box.text = tunable["label"]
        box.toggled.connect(func(on: bool) -> void: RunState.set_value(tunable, on))
        _rows.append({"tunable": tunable, "control": box})
        return box

    var number := Label.new()
    var row := _make_slider_row(tunable["label"], number)
    var slider := HSlider.new()
    if tunable.has("options"):
        slider.max_value = (tunable["options"] as Array).size() - 1
        slider.step = 1.0
    else:
        slider.min_value = tunable["min"]
        slider.max_value = tunable["max"]
        slider.step = tunable["step"]
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    slider.custom_minimum_size = Vector2(90, 12)
    row.add_child(slider)
    slider.value_changed.connect(func(value: float) -> void:
        RunState.set_value(tunable, value)
        number.text = _format(tunable, value))
    _rows.append({"tunable": tunable, "control": slider, "number": number})
    return row


func _refresh() -> void:
    for row in _rows:
        var tunable: Dictionary = row["tunable"]
        var value: Variant = RunState.get_value(tunable)
        if row["control"] is CheckBox:
            (row["control"] as CheckBox).set_pressed_no_signal(value)
        else:
            (row["control"] as HSlider).set_value_no_signal(value)
            (row["number"] as Label).text = _format(tunable, value)
    _refresh_points()


func _format(tunable: Dictionary, value: float) -> String:
    if tunable.has("options"):
        return (tunable["options"] as Array)[clampi(int(value), 0, (tunable["options"] as Array).size() - 1)]
    if tunable.get("int", false) or float(tunable["step"]) >= 1.0:
        return str(int(roundf(value)))
    return "%.2f" % value


func _on_reset_pressed() -> void:
    RunState.clear_tuning()
    _refresh()
