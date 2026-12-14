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
    draw_texture(art.stick, stick - art.stick.get_size() / 2.0)
    draw_texture(art.knob, stick + joystick_value * joystick_radius - art.knob.get_size() / 2.0)
    if zones.has("punch"):
        var centre: Vector2 = place(882, 570, Vector2.ZERO, true, true).position
        draw_arc(centre, 72.0, 0, TAU, 64, Color(0.04, 0.04, 0.04), 1.6, true)
    for action in zones:
        var rect: Rect2 = zones[action]
        var held: bool = action in fingers.values() or (action == "run" and sprint_toggle) or (action == "crouch" and sneak_toggle)
        var tint: Color = Color(0.55, 1.0, 0.7) if held else Color.WHITE
        if art.has(action if action != "punch" else "fist"):
            var texture: Texture2D = art["fist" if action == "punch" else action]
            var shift: Vector2 = punch_offset if action == "punch" else Vector2.ZERO
            draw_texture(texture, rect.get_center() + shift - texture.get_size() / 2.0, tint)
        else:
            _pedal(rect, {"brake":"BRAKE","accelerate":"GAS","handbrake":"DRIFT","camera":"CAM"}[action], held)

func _pedal(rect: Rect2, text: String, held: bool) -> void:
    var centre: Vector2 = rect.get_center()
    var radius: float = minf(rect.size.x, rect.size.y) * 0.46
    draw_circle(centre, radius, Color("57795f") if held else Color("646464"))
    draw_arc(centre, radius, 0, TAU, 48, Color(0.04, 0.04, 0.04), 2.0, true)
    var font := ThemeDB.fallback_font
    var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
    draw_string(font, centre + Vector2(-width / 2.0, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("d8d8d8"))
