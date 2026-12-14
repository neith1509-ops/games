extends Control
## Contextual Roblox-style mobile stick and compact action buttons.
var fingers: Dictionary = {}
var zones: Dictionary = {}
signal action_tapped(action: String)
var active: bool = false
var vehicle_mode: bool = true
var joystick_id: int = -1
var joystick_center: Vector2 = Vector2.ZERO
var joystick_value: Vector2 = Vector2.ZERO
var joystick_radius: float = 58.0
var sprint_toggle: bool = false
var sneak_toggle: bool = false

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_vehicle_mode(value: bool) -> void:
    vehicle_mode = value
    clear()
    queue_redraw()

func layout() -> void:
    var v: Vector2 = get_viewport_rect().size
    if vehicle_mode:
        zones = {
            "brake": Rect2(v.x-202, v.y-104, 76, 72),
            "accelerate": Rect2(v.x-112, v.y-142, 92, 108),
            "handbrake": Rect2(v.x-202, v.y-190, 76, 72),
            "camera": Rect2(v.x-294, v.y-190, 78, 72),
            "interact": Rect2(v.x-294, v.y-104, 78, 72)
        }
    else:
        zones = {
            "jump": Rect2(v.x-112, v.y-190, 76, 72),
            "crouch": Rect2(v.x-112, v.y-104, 76, 72),
            "punch": Rect2(v.x-202, v.y-104, 76, 72),
            "run": Rect2(28, v.y-232, 108, 54),
            "interact": Rect2(v.x-202, v.y-190, 76, 72)
        }

func _input(event: InputEvent) -> void:
    if not active:
        return
    layout()
    if event is InputEventScreenTouch:
        if event.pressed:
            var touched_button := false
            for action in zones:
                if zones[action].has_point(event.position):
                    touched_button = true
                    if action == "run":
                        sprint_toggle = not sprint_toggle
                        if sprint_toggle:
                            Input.action_press("run")
                        else:
                            Input.action_release("run")
                    elif action == "crouch":
                        sneak_toggle = not sneak_toggle
                        action_tapped.emit(action)
                    elif action == "camera":
                        action_tapped.emit(action)
                    else:
                        fingers[event.index] = action
                        Input.action_press(action)
                        if action == "interact": action_tapped.emit(action)
                    get_viewport().set_input_as_handled()
                    break
            if not touched_button and joystick_id == -1 and event.position.x < get_viewport_rect().size.x * 0.48 and event.position.y > get_viewport_rect().size.y * 0.34:
                joystick_id = event.index
                joystick_center = event.position
                _update_joystick(event.position)
                get_viewport().set_input_as_handled()
        else:
            if event.index == joystick_id:
                joystick_id = -1
                joystick_value = Vector2.ZERO
                _release_movement()
                get_viewport().set_input_as_handled()
            elif fingers.has(event.index):
                var action: String = fingers[event.index]
                fingers.erase(event.index)
                if action not in fingers.values():
                    Input.action_release(action)
                get_viewport().set_input_as_handled()
        queue_redraw()
    elif event is InputEventScreenDrag and event.index == joystick_id:
        _update_joystick(event.position)
        get_viewport().set_input_as_handled()
        queue_redraw()

func _release_movement() -> void:
    for action in ["left","right","accelerate","brake"]:
        Input.action_release(action)

func _update_joystick(position: Vector2) -> void:
    var offset: Vector2 = position - joystick_center
    joystick_value = offset.limit_length(joystick_radius) / joystick_radius
    _release_movement()
    if absf(joystick_value.x) > 0.08:
        var action_x := "left" if joystick_value.x < 0.0 else "right"
        Input.action_press(action_x, absf(joystick_value.x))
    if absf(joystick_value.y) > 0.08:
        var action_y := "accelerate" if joystick_value.y < 0.0 else "brake"
        Input.action_press(action_y, absf(joystick_value.y))

func clear() -> void:
    for action in fingers.values():
        Input.action_release(action)
    fingers.clear()
    joystick_id = -1
    joystick_value = Vector2.ZERO
    sprint_toggle = false
    sneak_toggle = false
    Input.action_release("run")
    _release_movement()
    queue_redraw()

func _draw() -> void:
    if not active:
        return
    layout()
    if joystick_id >= 0:
        draw_circle(joystick_center, joystick_radius, Color(0.02,0.05,0.07,0.42))
        draw_arc(joystick_center, joystick_radius, 0, TAU, 48, Color(0.78,0.84,0.82,0.72), 2.0)
        draw_circle(joystick_center + joystick_value * joystick_radius, 23, Color(0.78,0.84,0.82,0.82))
    var labels: Dictionary = {
        "brake":"BRAKE", "accelerate":"GAS", "handbrake":"DRIFT", "camera":"CAM",
        "jump":"JUMP", "crouch":"SNEAK", "punch":"PUNCH", "run":"RUN", "interact":"EXIT" if vehicle_mode else "USE"
    }
    for action in zones:
        var rect: Rect2 = zones[action]
        var is_active: bool = action in fingers.values() or (action == "run" and sprint_toggle) or (action == "crouch" and sneak_toggle)
        var centre: Vector2 = rect.get_center()
        var radius: float = minf(rect.size.x, rect.size.y) * 0.43
        draw_circle(centre, radius + 3.0, Color(0.01,0.025,0.035,0.58))
        draw_circle(centre, radius, Color(0.12,0.42,0.34,0.96) if is_active else Color(0.025,0.055,0.068,0.82))
        draw_arc(centre, radius, 0, TAU, 48, Color("6ee3cb") if is_active else Color(0.72,0.84,0.80,0.82), 2.2)
        draw_arc(centre, radius - 5.0, -PI * 0.82, -PI * 0.18, 24, Color(0.45,0.78,0.73,0.5), 1.0)
        var text: String = labels[action]
        var font := ThemeDB.fallback_font
        var size: int = 13 if text.length() > 4 else 16
        var text_size: Vector2 = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
        draw_string(font,rect.get_center()-Vector2(text_size.x/2,-5),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("f1eee4"))
