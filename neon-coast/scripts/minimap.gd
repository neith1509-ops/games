extends Control
var player: Node3D
var traffic: Array = []
var racers: Array = []
var route: Array = []
var next_gate: int = 1
var landmarks: Array = []
var expanded: bool = false
var compact_size := Vector2(210,210)
var compact_position := Vector2(26,180)
var redraw_elapsed: float = 0.0

func set_compact(value: Vector2) -> void:
    compact_size = value; compact_position = position if not expanded else Vector2(5,4)
    if not expanded:
        custom_minimum_size = value; size = value
    queue_redraw()

func _ready() -> void:
    clip_contents = true
    mouse_filter = Control.MOUSE_FILTER_STOP
    size = compact_size

func _process(delta: float) -> void:
    redraw_elapsed += delta
    if redraw_elapsed >= 0.08:
        redraw_elapsed = 0.0
        queue_redraw()

func set_expanded(value: bool) -> void:
    expanded = value
    custom_minimum_size = Vector2(350,350) if expanded else compact_size
    size = custom_minimum_size
    var viewport_size := get_viewport_rect().size
    position = (viewport_size - size) * 0.5 if expanded else compact_position
    z_index = 20 if expanded else 0
    queue_redraw()

func point(pos: Vector3) -> Vector2:
    var size: float = 350.0 if expanded else compact_size.x
    var scale: float = 0.46 if expanded else 0.25
    var origin := player.global_position if is_instance_valid(player) else Vector3.ZERO
    return Vector2(size*0.5,size*0.5)+Vector2(pos.x-origin.x,pos.z-origin.z)*scale

func _gui_input(event: InputEvent) -> void:
    if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
        set_expanded(not expanded)
        accept_event()

func _draw() -> void:
    var side: float = 350.0 if expanded else minf(size.x, size.y)
    var scale: float = 0.48 if expanded else 0.25
    draw_style_box(background(), Rect2(Vector2.ZERO, Vector2(side, side)))
    var origin: Vector3 = player.global_position if is_instance_valid(player) else Vector3.ZERO
    var half_world: float = side / (2.0 * scale)
    var first_x: int = floori((origin.x - half_world) / 80.0) - 1
    var last_x: int = ceili((origin.x + half_world) / 80.0) + 1
    var first_z: int = floori((origin.z - half_world) / 80.0) - 1
    var last_z: int = ceili((origin.z + half_world) / 80.0) + 1

    # Meridian uses 62 m blocks separated by 17 m streets on an 80 m grid.
    for ix in range(first_x, last_x + 1):
        for iz in range(first_z, last_z + 1):
            var block_center := Vector2((ix * 80.0 + 40.0 - origin.x) * scale, (iz * 80.0 + 40.0 - origin.z) * scale) + Vector2.ONE * side * 0.5
            var block_rect := Rect2(block_center - Vector2.ONE * (31.0 * scale), Vector2.ONE * (62.0 * scale))
            draw_rect(block_rect, Color("263b3d"))
            draw_rect(block_rect, Color(0.46, 0.62, 0.56, 0.38), false, 1.0)
    for ix in range(first_x, last_x + 1):
        var road_x: float = side * 0.5 + (ix * 80.0 - origin.x) * scale
        draw_rect(Rect2(road_x - 8.5 * scale, 0, 17.0 * scale, side), Color("414b50"))
        draw_line(Vector2(road_x, 0), Vector2(road_x, side), Color(0.78, 0.79, 0.73, 0.22), 1.0)
    for iz in range(first_z, last_z + 1):
        var road_y: float = side * 0.5 + (iz * 80.0 - origin.z) * scale
        draw_rect(Rect2(0, road_y - 8.5 * scale, side, 17.0 * scale), Color("414b50"))
        draw_line(Vector2(0, road_y), Vector2(side, road_y), Color(0.78, 0.79, 0.73, 0.22), 1.0)

    draw_rect(Rect2(2, 2, side - 4, side - 4), Color(0, 0, 0, 0), false, 2.0)
    for place in landmarks:
        var marker: Vector2 = point(place.position)
        draw_circle(marker, 6 if expanded else 4, place.color)
        if expanded:
            draw_string(ThemeDB.fallback_font, marker + Vector2(9, -7), place.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fff4e6"))
    if route.size() > 1:
        for i in route.size():
            draw_line(point(route[i]), point(route[(i + 1) % route.size()]), Color("f6bb73"), 2, true)
        draw_circle(point(route[next_gate % route.size()]), 6, Color("16f016"))
    for car in traffic:
        if is_instance_valid(car):
            draw_circle(point(car.global_position), 2.2 if expanded else 1.7, Color("a9bbc5"))
    for driver in racers:
        if is_instance_valid(driver.car) and driver.finish_time < 0:
            draw_circle(point(driver.car.global_position), 3, Color("ff7277"))
    if is_instance_valid(player):
        var center := Vector2(side * 0.5, side * 0.5)
        var forward: Vector3 = -player.global_transform.basis.z
        var f := Vector2(forward.x, forward.z).normalized()
        var side_vector := Vector2(-f.y, f.x)
        draw_colored_polygon(PackedVector2Array([
            center + f * 8.5,
            center - f * 5.5 + side_vector * 5.0,
            center - f * 5.5 - side_vector * 5.0
        ]), Color("ffcf70"))
    if expanded:
        draw_string(ThemeDB.fallback_font, Vector2(14, 24), "MERIDIAN / LIVE MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("d7eee8"))

func background() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.025, 0.055, 0.075, 0.97)
    style.border_color = Color("345563")
    style.set_border_width_all(1)
    style.set_corner_radius_all(14)
    return style
