extends Control
## Mobile HUD controls use independent touch IDs for simultaneous actions.
var fingers: Dictionary = {}
var zones: Dictionary = {}
var active: bool = false

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func layout() -> void:
    var v: Vector2 = get_viewport_rect().size
    zones = {
        "left": Rect2(20, v.y-132, 76, 76),
        "right": Rect2(104, v.y-132, 76, 76),
        "brake": Rect2(v.x-214, v.y-116, 82, 78),
        "accelerate": Rect2(v.x-122, v.y-150, 100, 112),
        "handbrake": Rect2(v.x-214, v.y-206, 82, 76),
        "boost": Rect2(v.x-122, v.y-252, 100, 78),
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
            for action in zones:
                if zones[action].has_point(event.position):
                    fingers[event.index] = action
                    Input.action_press(action)
                    get_viewport().set_input_as_handled()
                    break
        elif fingers.has(event.index):
            var action: String = fingers[event.index]
            fingers.erase(event.index)
            if action not in fingers.values():
                Input.action_release(action)
            get_viewport().set_input_as_handled()
        queue_redraw()

func clear() -> void:
    for action in fingers.values():
        Input.action_release(action)
    fingers.clear()
    queue_redraw()

func _draw() -> void:
    if not active:
        return
    layout()
    var labels: Dictionary = {
        "left":"◀", "right":"▶", "brake":"BRAKE", "accelerate":"GAS",
        "handbrake":"DRIFT", "boost":"NITRO", "jump":"JUMP",
        "run":"RUN", "interact":"ENTER"
    }
    for action in zones:
        var rect: Rect2 = zones[action]
        var style := StyleBoxFlat.new()
        style.set_corner_radius_all(22)
        style.set_border_width_all(1)
        style.bg_color = Color(0.12,0.34,0.34,0.88) if action in fingers.values() else Color(0.025,0.055,0.075,0.58)
        style.border_color = Color(0.72,0.82,0.68,0.72)
        draw_style_box(style, rect)
        var text: String = labels[action]
        var font := ThemeDB.fallback_font
        var size: int = 15 if text.length() > 4 else 19
        var text_size: Vector2 = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
        draw_string(font,rect.get_center()-Vector2(text_size.x/2,-5),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("f1eee4"))
