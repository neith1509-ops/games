extends Control
var player: Node3D
var traffic: Array = []
var racers: Array = []
var route: Array = []
var next_gate: int = 1
var landmarks: Array = []
var expanded: bool = false
var compact_size := Vector2(164,164)
var compact_position := Vector2(20,142)

func set_compact(value: Vector2) -> void:
    compact_size = value; compact_position = position if not expanded else Vector2(5,4)
    if not expanded:
        custom_minimum_size = value; size = value
    queue_redraw()

func _ready() -> void:
    clip_contents = true
    mouse_filter = Control.MOUSE_FILTER_STOP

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
    var size: float = 350.0 if expanded else compact_size.x
    var scale: float = 0.48 if expanded else 0.25
    draw_style_box(background(),Rect2(Vector2.ZERO,Vector2(size,size)))
    draw_rect(Rect2(2,2,8,size-4),Color("256676"))
    var origin: Vector3 = player.global_position if is_instance_valid(player) else Vector3.ZERO
    if expanded:
        for road in range(-3,4):
            var road_x := size*0.5 + (road*80.0-origin.x)*scale
            var road_y := size*0.5 + (road*80.0-origin.z)*scale
            draw_rect(Rect2(road_x-5,8,10,size-16),Color("35434b"))
            draw_rect(Rect2(8,road_y-5,size-16,10),Color("35434b"))
        draw_rect(Rect2(10,10,size-20,size-20),Color(0,0,0,0),false,2.0)
    var base_x: float = floorf(origin.x / 80.0) * 80.0
    var base_z: float = floorf(origin.z / 80.0) * 80.0
    for i in range(-3,4):
        var x_point: Vector2 = point(Vector3(base_x + i*80.0,0,origin.z))
        var z_point: Vector2 = point(Vector3(origin.x,0,base_z + i*80.0))
        draw_line(Vector2(x_point.x,8),Vector2(x_point.x,size-8),Color("647985") if expanded else Color("50616a"),2 if expanded else 2)
        draw_line(Vector2(8,z_point.y),Vector2(size-8,z_point.y),Color("647985") if expanded else Color("50616a"),2 if expanded else 2)
    for place in landmarks:
        var pos: Vector3 = place.position
        var marker: Vector2 = point(pos)
        draw_circle(marker,6 if expanded else 4,place.color)
        if expanded: draw_string(ThemeDB.fallback_font,marker+Vector2(9,-7),place.name,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("fff4e6"))
    if route.size()>1:
        for i in route.size(): draw_line(point(route[i]),point(route[(i+1)%route.size()]),Color("f6bb73"),2,true)
        draw_circle(point(route[next_gate%route.size()]),6,Color("16f016"))
    # Player arrow and landmarks replace the obsolete fixed garage marker.
    for car in traffic:
        if is_instance_valid(car): draw_circle(point(car.position),1.7,Color("8e9fa8"))
    for driver in racers:
        if is_instance_valid(driver.car) and driver.finish_time<0: draw_circle(point(driver.car.position),3,Color("ff7277"))
    if is_instance_valid(player):
        var center: Vector2 = Vector2(size*0.5,size*0.5)
        var forward: Vector3 = -player.global_transform.basis.z
        var f := Vector2(forward.x,forward.z)
        var side := Vector2(-f.y,f.x)
        draw_colored_polygon(PackedVector2Array([center+f*7,center-f*4+side*4,center-f*4-side*4]),Color("ee1111"))

func background() -> StyleBoxFlat:
    var style := StyleBoxFlat.new(); style.bg_color=Color(0.025,0.055,0.075,0.97)
    style.border_color=Color("345563"); style.set_border_width_all(1); style.set_corner_radius_all(14)
    return style
