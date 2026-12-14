extends Control
## Analog steering and independent touch buttons for mobile play.
var fingers: Dictionary = {}
var zones: Dictionary = {}
var active: bool = false
var joystick_id: int = -1
var joystick_center: Vector2 = Vector2.ZERO
var joystick_value: Vector2 = Vector2.ZERO
var joystick_radius: float = 68.0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func layout() -> void:
    var v: Vector2 = get_viewport_rect().size
    joystick_center = Vector2(104, v.y - 105)
    zones = {
        "brake": Rect2(v.x-214, v.y-116, 82, 78),
        "accelerate": Rect2(v.x-122, v.y-150, 100, 112),
        "handbrake": Rect2(v.x-214, v.y-206, 82, 76),
        "camera": Rect2(v.x-310, v.y-276, 78, 72),
        "jump": Rect2(v.x-310, v.y-112, 78, 72),
        "run": Rect2(v.x-310, v.y-194, 78, 72),
        "interact": Rect2(v.x-310, v.y-276, 78, 72)
    }

func _input(event: InputEvent) -> void:
    if not active:
        return
    layout()
    if event is InputEventScreenTouch:
        if event.pressed:
            if joystick_id == -1 and event.position.distance_to(joystick_center) <= joystick_radius * 1.65:
                joystick_id = event.index
                _update_joystick(event.position)
                get_viewport().set_input_as_handled()
            else:
                for action in zones:
                    if zones[action].has_point(event.position):
                        fingers[event.index] = action
                        if action == "camera":
                            var main := get_tree().current_scene
                            if main != null and main.has_method("on_action"): main.on_action("camera",-1)
                        else:
                            Input.action_press(action)
                        get_viewport().set_input_as_handled()
                        break
        else:
            if event.index == joystick_id:
                joystick_id = -1
                joystick_value = Vector2.ZERO
                Input.action_release("left")
                Input.action_release("right")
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

func _update_joystick(position: Vector2) -> void:
    var offset: Vector2 = position - joystick_center
    joystick_value = offset.limit_length(joystick_radius) / joystick_radius
    Input.action_release("left")
    Input.action_release("right")
    if joystick_value.x < -0.08:
        Input.action_press("left", absf(joystick_value.x))
    elif joystick_value.x > 0.08:
        Input.action_press("right", joystick_value.x)

func clear() -> void:
    for action in fingers.values():
        Input.action_release(action)
    fingers.clear()
    joystick_id = -1
    joystick_value = Vector2.ZERO
    Input.action_release("left")
    Input.action_release("right")
    queue_redraw()

func _draw() -> void:
    if not active:
        return
    layout()
    draw_circle(joystick_center, joystick_radius, Color(0.02,0.05,0.07,0.48))
    draw_arc(joystick_center, joystick_radius, 0, TAU, 48, Color(0.78,0.78,0.68,0.72), 2.0)
    draw_circle(joystick_center + joystick_value * joystick_radius, 27, Color(0.72,0.76,0.68,0.68))
    var labels: Dictionary = {
        "brake":"BRAKE", "accelerate":"GAS", "handbrake":"DRIFT",
        "camera":"CAM", "jump":"JUMP", "run":"RUN", "interact":"ENTER"
    }
    for action in zones:
        var rect: Rect2 = zones[action]
        var style := StyleBoxFlat.new()
        style.set_corner_radius_all(22)
        style.set_border_width_all(1)
        style.bg_color = Color(0.55,0.32,0.15,0.92) if action in fingers.values() else Color(0.025,0.035,0.045,0.68)
        style.border_color = Color(0.82,0.68,0.46,0.82)
        draw_style_box(style, rect)
        var text: String = labels[action]
        var font := ThemeDB.fallback_font
        var size: int = 14 if text.length() > 4 else 18
        var text_size: Vector2 = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
        draw_string(font,rect.get_center()-Vector2(text_size.x/2,-5),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("f1eee4"))
