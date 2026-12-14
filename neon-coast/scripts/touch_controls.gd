extends Control
## Official LEROY HUD: art cut from the author's drawing, laid out on its 1129x720 canvas.
var fingers: Dictionary = {}
var zones: Dictionary = {}
signal action_tapped(action: String)
signal punch_thrown(direction: Vector2)
var active: bool = false
var vehicle_mode: bool = true
var has_weapon: bool = false
## Filled by the game: which contextual buttons have something to do right now.
var near_interaction: bool = false
var near_car: bool = false
var joystick_id: int = -1
var joystick_center: Vector2 = Vector2.ZERO
var joystick_value: Vector2 = Vector2.ZERO
var joystick_radius: float = 55.0
var punch_id: int = -1
var punch_origin: Vector2 = Vector2.ZERO
var punch_offset: Vector2 = Vector2.ZERO
var sprint_toggle: bool = false
var sneak_toggle: bool = false
const DESIGN := Vector2(1129, 720)
const PUNCH_REACH: float = 24.0
var art: Dictionary = {}

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    for name in ["gear","menu","aim","jump","crouch","hand","car","fist","stick","knob","run"]:
        art[name] = load("res://assets/hud/%s.png" % name)

## Right-hand and bottom elements stay glued to their edges on wider screens.
func place(x: float, y: float, half: Vector2, right: bool, bottom: bool) -> Rect2:
    var v: Vector2 = get_viewport_rect().size
    var centre := Vector2(v.x - (DESIGN.x - x) if right else x, v.y - (DESIGN.y - y) if bottom else y)
    return Rect2(centre - half, half * 2.0)

func set_vehicle_mode(value: bool) -> void:
    vehicle_mode = value
    clear()
    queue_redraw()

func set_context(interaction: bool, car: bool) -> void:
    if interaction != near_interaction or car != near_car:
        near_interaction = interaction; near_car = car
        queue_redraw()

func layout() -> void:
    var v: Vector2 = get_viewport_rect().size
    zones = {
        "gear": place(1040, 18, Vector2(16, 16), true, false),
        "menu": place(1097, 21, Vector2(25, 16), true, false),
    }
    if vehicle_mode:
        # The drawing covers walking; driving keeps pedals and reuses its car button to get out.
        zones["brake"] = Rect2(v.x-202, v.y-104, 76, 72)
        zones["accelerate"] = Rect2(v.x-112, v.y-142, 92, 108)
        zones["handbrake"] = Rect2(v.x-202, v.y-190, 76, 72)
        zones["camera"] = Rect2(v.x-294, v.y-190, 78, 72)
        zones["car"] = place(867, 450, Vector2(38, 31), true, true)
        return
    zones["jump"] = place(1085, 496, Vector2(40, 40), true, true)
    zones["crouch"] = place(1082, 662, Vector2(40, 40), true, true)
    zones["punch"] = place(884, 571, Vector2(60, 60), true, true)
    zones["run"] = place(185, 285, Vector2(40, 40), false, true)
    if has_weapon:
        zones["aim"] = place(1085, 376, Vector2(38, 30), true, true)
    if near_interaction:
        zones["hand"] = place(779, 450, Vector2(38, 30), true, true)
    if near_car:
        zones["car"] = place(867, 450, Vector2(38, 31), true, true)

## The stick area under the red curve of the drawing.
func stick_area(position: Vector2) -> bool:
    var lift: float = get_viewport_rect().size.y - DESIGN.y
    var outline := PackedVector2Array([Vector2(0, 430), Vector2(65, 375), Vector2(140, 343), Vector2(215, 335), Vector2(300, 345), Vector2(390, 392), Vector2(455, 465), Vector2(505, 565), Vector2(550, 722), Vector2(0, 722)])
    return Geometry2D.is_point_in_polygon(position - Vector2(0, lift), outline)

func _input(event: InputEvent) -> void:
    if not active:
        return
    layout()
    if event is InputEventScreenTouch:
        if event.pressed:
            if _press(event.index, event.position):
                get_viewport().set_input_as_handled()
        elif _release(event.index):
            get_viewport().set_input_as_handled()
        queue_redraw()
    elif event is InputEventScreenDrag:
        if event.index == joystick_id:
            _update_joystick(event.position)
        elif event.index == punch_id:
            punch_offset = (event.position - punch_origin).limit_length(PUNCH_REACH)
        else:
            return
        get_viewport().set_input_as_handled()
        queue_redraw()

func _press(index: int, position: Vector2) -> bool:
    for action in zones:
        if not zones[action].has_point(position):
            continue
        match action:
            "run":
                sprint_toggle = not sprint_toggle
                if sprint_toggle: Input.action_press("run")
                else: Input.action_release("run")
            "crouch":
                sneak_toggle = not sneak_toggle
                action_tapped.emit("crouch")
            "punch":
                punch_id = index; punch_origin = position; punch_offset = Vector2.ZERO
            "gear":
                action_tapped.emit("settings")
            "menu":
                action_tapped.emit("pause")
            "hand":
                action_tapped.emit("interact")
            "car":
                action_tapped.emit("car")
            "camera", "aim":
                action_tapped.emit(action)
            _:
                fingers[index] = action
                Input.action_press(action)
        return true
    if joystick_id == -1 and stick_area(position):
        joystick_id = index
        joystick_center = position
        _update_joystick(position)
        return true
    return false

func _release(index: int) -> bool:
    if index == joystick_id:
        joystick_id = -1
        joystick_value = Vector2.ZERO
        _release_movement()
    elif index == punch_id:
        punch_id = -1
        punch_thrown.emit(punch_offset / PUNCH_REACH)
        punch_offset = Vector2.ZERO
    elif fingers.has(index):
        var action: String = fingers[index]
        fingers.erase(index)
        if action not in fingers.values():
            Input.action_release(action)
    else:
        return false
    return true

func _release_movement() -> void:
    # Moving the stick must not lift a pedal another finger is holding.
    for action in ["left","right","accelerate","brake"]:
        if action not in fingers.values():
            Input.action_release(action)

func _update_joystick(position: Vector2) -> void:
    var offset: Vector2 = position - joystick_center
    joystick_value = offset.limit_length(joystick_radius) / joystick_radius
    _release_movement()
    if absf(joystick_value.x) > 0.08:
        Input.action_press("left" if joystick_value.x < 0.0 else "right", absf(joystick_value.x))
    if absf(joystick_value.y) > 0.08:
        Input.action_press("accelerate" if joystick_value.y < 0.0 else "brake", absf(joystick_value.y))

func clear() -> void:
    for action in fingers.values():
        Input.action_release(action)
    fingers.clear()
    joystick_id = -1
    joystick_value = Vector2.ZERO
    punch_id = -1
    punch_offset = Vector2.ZERO
    sprint_toggle = false
    sneak_toggle = false
    Input.action_release("run")
    _release_movement()
    queue_redraw()

func _draw() -> void:
    if not active:
        return
    layout()
    var stick: Vector2 = joystick_center if joystick_id >= 0 else place(185, 569, Vector2.ZERO, false, true).position
    var pad_radius: float = 75.0
    draw_circle(stick, pad_radius, Color(0.025, 0.045, 0.058, 0.48))
    draw_arc(stick, pad_radius, 0.0, TAU, 72, Color(0.75, 0.86, 0.88, 0.42), 2.0, true)
    draw_arc(stick, pad_radius - 8.0, 0.0, TAU, 72, Color(0.35, 0.86, 0.78, 0.26), 1.2, true)
    for i in 8:
        var angle: float = TAU * float(i) / 8.0
        var direction := Vector2(cos(angle), sin(angle))
        draw_line(stick + direction * 61.0, stick + direction * 69.0, Color(0.78, 0.88, 0.88, 0.48), 2.0, true)
    var knob: Vector2 = stick + joystick_value * joystick_radius
    draw_circle(knob, 37.0, Color(0.10, 0.17, 0.20, 0.88))
    draw_arc(knob, 37.0, 0.0, TAU, 64, Color("72e8d2"), 2.5, true)
    draw_circle(knob, 26.0, Color(0.17, 0.26, 0.29, 0.92))
    draw_circle(knob, 3.0, Color("d7fff5"))

    for action in zones:
        var rect: Rect2 = zones[action]
        var held: bool = action in fingers.values() or (action == "run" and sprint_toggle) or (action == "crouch" and sneak_toggle)
        if action in ["accelerate", "brake", "handbrake"]:
            _draw_pedal_button(action, rect, held)
        else:
            _draw_tactical_button(action, rect, held)

func _draw_tactical_button(action: String, rect: Rect2, held: bool) -> void:
    var center: Vector2 = rect.get_center()
    if action == "punch":
        center += punch_offset
    var radius: float = minf(rect.size.x, rect.size.y) * 0.48
    var accent: Color = Color("ffbd65") if action in ["punch", "aim"] else Color("6ce8d2")
    if held:
        accent = Color("fff0b0")
    draw_circle(center, radius, Color(0.025, 0.045, 0.058, 0.78))
    draw_arc(center, radius, 0.0, TAU, 64, Color(0.72, 0.84, 0.86, 0.76), 2.0, true)
    draw_arc(center, radius - 4.0, -0.95, 1.0, 32, accent, 2.4, true)
    draw_circle(center, radius - 8.0, Color(0.09, 0.15, 0.18, 0.70))
    _draw_tactical_glyph(action, center, radius * 0.52, accent)
    if held:
        draw_arc(center, radius + 2.0, 0.0, TAU, 64, accent, 2.2, true)

func _draw_tactical_glyph(action: String, center: Vector2, s: float, color: Color) -> void:
    var w: float = maxf(2.0, s * 0.11)
    match action:
        "gear":
            draw_circle(center, s * 0.42, color, false, w)
            draw_circle(center, s * 0.15, color, false, w)
            for i in 8:
                var a: float = TAU * float(i) / 8.0
                var d := Vector2(cos(a), sin(a))
                draw_line(center + d * s * 0.52, center + d * s * 0.78, color, w + 0.4, true)
        "menu":
            for i in 3:
                var y: float = center.y + (float(i) - 1.0) * s * 0.48
                draw_line(Vector2(center.x - s * 0.72, y), Vector2(center.x + s * 0.72, y), color, w + 0.5, true)
        "aim":
            draw_circle(center, s * 0.55, color, false, w)
            draw_circle(center, s * 0.12, color, true)
            draw_line(center + Vector2(-s, 0), center + Vector2(-s * 0.35, 0), color, w, true)
            draw_line(center + Vector2(s * 0.35, 0), center + Vector2(s, 0), color, w, true)
            draw_line(center + Vector2(0, -s), center + Vector2(0, -s * 0.35), color, w, true)
            draw_line(center + Vector2(0, s * 0.35), center + Vector2(0, s), color, w, true)
        "jump":
            draw_line(center + Vector2(0, s * 0.82), center + Vector2(0, -s * 0.45), color, w + 1.0, true)
            draw_line(center + Vector2(0, -s * 0.45), center + Vector2(-s * 0.48, 0), color, w + 1.0, true)
            draw_line(center + Vector2(0, -s * 0.45), center + Vector2(s * 0.48, 0), color, w + 1.0, true)
            draw_line(center + Vector2(-s * 0.42, s * 0.72), center + Vector2(s * 0.42, s * 0.72), color, w, true)
        "crouch":
            draw_circle(center + Vector2(-s * 0.24, -s * 0.58), s * 0.19, color, false, w)
            draw_line(center + Vector2(-s * 0.16, -s * 0.34), center + Vector2(s * 0.30, s * 0.04), color, w + 1.0, true)
            draw_line(center + Vector2(s * 0.30, s * 0.04), center + Vector2(s * 0.62, s * 0.04), color, w + 1.0, true)
            draw_line(center + Vector2(s * 0.04, -s * 0.08), center + Vector2(-s * 0.38, s * 0.48), color, w + 1.0, true)
            draw_line(center + Vector2(-s * 0.38, s * 0.48), center + Vector2(-s * 0.72, s * 0.48), color, w + 1.0, true)
        "punch":
            draw_rect(Rect2(center + Vector2(-s * 0.56, -s * 0.05), Vector2(s * 0.92, s * 0.56)), color, false, w)
            for i in 4:
                var x: float = center.x - s * 0.48 + float(i) * s * 0.24
                draw_line(Vector2(x, center.y - s * 0.10), Vector2(x, center.y - s * 0.48), color, w + 0.8, true)
            draw_line(center + Vector2(-s * 0.38, s * 0.50), center + Vector2(s * 0.48, s * 0.50), color, w, true)
        "run":
            draw_circle(center + Vector2(-s * 0.08, -s * 0.55), s * 0.16, color, false, w)
            draw_line(center + Vector2(-s * 0.08, -s * 0.34), center + Vector2(s * 0.30, 0), color, w + 1.0, true)
            draw_line(center + Vector2(s * 0.30, 0), center + Vector2(s * 0.65, -s * 0.18), color, w + 1.0, true)
            draw_line(center + Vector2(s * 0.10, -s * 0.08), center + Vector2(-s * 0.32, s * 0.35), color, w + 1.0, true)
            draw_line(center + Vector2(-s * 0.32, s * 0.35), center + Vector2(-s * 0.68, s * 0.62), color, w + 1.0, true)
            draw_line(center + Vector2(s * 0.12, s * 0.02), center + Vector2(s * 0.52, s * 0.42), color, w + 1.0, true)
        "hand":
            draw_circle(center + Vector2(0, -s * 0.32), s * 0.20, color, false, w)
            draw_line(center + Vector2(-s * 0.38, s * 0.65), center + Vector2(-s * 0.38, -s * 0.05), color, w, true)
            draw_line(center + Vector2(-s * 0.38, -s * 0.05), center + Vector2(-s * 0.20, -s * 0.05), color, w, true)
            draw_line(center + Vector2(-s * 0.20, -s * 0.05), center + Vector2(-s * 0.20, s * 0.45), color, w, true)
            draw_line(center + Vector2(-s * 0.20, s * 0.45), center + Vector2(s * 0.34, s * 0.45), color, w, true)
            draw_line(center + Vector2(s * 0.34, s * 0.45), center + Vector2(s * 0.42, s * 0.10), color, w, true)
            draw_line(center + Vector2(s * 0.42, s * 0.10), center + Vector2(s * 0.26, -s * 0.02), color, w, true)
        "car":
            var body := PackedVector2Array([
                center + Vector2(-s * 0.72, -s * 0.28), center + Vector2(-s * 0.48, -s * 0.62),
                center + Vector2(s * 0.42, -s * 0.62), center + Vector2(s * 0.72, -s * 0.28),
                center + Vector2(s * 0.72, s * 0.42), center + Vector2(-s * 0.72, s * 0.42)
            ])
            draw_colored_polygon(body, color)
            draw_line(center + Vector2(-s * 0.40, -s * 0.18), center + Vector2(s * 0.40, -s * 0.18), Color("18262a"), w, true)
            draw_line(center + Vector2(-s * 0.40, s * 0.12), center + Vector2(s * 0.40, s * 0.12), Color("18262a"), w, true)
        "camera":
            draw_rect(Rect2(center + Vector2(-s * 0.68, -s * 0.38), Vector2(s * 1.05, s * 0.76)), color, false, w)
            draw_circle(center + Vector2(s * 0.12, 0), s * 0.23, color, false, w)
            draw_rect(Rect2(center + Vector2(-s * 0.46, -s * 0.56), Vector2(s * 0.38, s * 0.18)), color, false, w)
        _:
            draw_circle(center, s * 0.45, color, false, w)

func _draw_pedal_button(action: String, rect: Rect2, held: bool) -> void:
    var center: Vector2 = rect.get_center()
    var radius: float = minf(rect.size.x, rect.size.y) * 0.46
    var accent: Color = Color("ffbd65") if action == "accelerate" else Color("6ce8d2")
    if held:
        accent = Color("fff0b0")
    draw_circle(center, radius, Color(0.025, 0.045, 0.058, 0.80))
    draw_arc(center, radius, 0.0, TAU, 56, Color(0.72, 0.84, 0.86, 0.75), 2.0, true)
    draw_arc(center, radius - 4.0, -0.8, 1.0, 28, accent, 2.4, true)
    var caption: String = "GAS" if action == "accelerate" else ("BRAKE" if action == "brake" else "DRIFT")
    var font := ThemeDB.fallback_font
    var font_size: int = 11
    var width: float = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    draw_string(font, center + Vector2(-width * 0.5, 4), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, accent)
