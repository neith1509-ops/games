extends Control
var player: Node3D
var traffic: Array = []
var racers: Array = []
var route: Array = []
var next_gate: int = 1
var landmarks: Array = []
var expanded: bool = false

func _ready() -> void:
    clip_contents = true
    mouse_filter = Control.MOUSE_FILTER_STOP

func set_expanded(value: bool) -> void:
    expanded = value
    custom_minimum_size = Vector2(300,300) if expanded else Vector2(210,210)
    size = custom_minimum_size
    position = Vector2(20,20) if expanded else Vector2(26,140)
    z_index = 20 if expanded else 0
    queue_redraw()

func point(pos: Vector3) -> Vector2:
    var size: float = 300.0 if expanded else 210.0
    var scale: float = 0.46 if expanded else 0.34
    var origin := player.global_position if is_instance_valid(player) else Vector3.ZERO
    return Vector2(size*0.5,size*0.5)+Vector2(pos.x-origin.x,pos.z-origin.z)*scale

func _gui_input(event: InputEvent) -> void:
    if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
        set_expanded(not expanded)
        accept_event()

func _draw() -> void:
    var size: float = 300.0 if expanded else 210.0
    var scale: float = 0.30 if expanded else 0.34
    draw_style_box(background(),Rect2(Vector2.ZERO,Vector2(size,size)))
    draw_rect(Rect2(2,2,14,size-4),Color("256676"))
    var origin: Vector3 = player.global_position if is_instance_valid(player) else Vector3.ZERO
    var base_x: float = floorf(origin.x / 80.0) * 80.0
    var base_z: float = floorf(origin.z / 80.0) * 80.0
    for i in range(-3,4):
        var x_point: Vector2 = point(Vector3(base_x + i*80.0,0,origin.z))
        var z_point: Vector2 = point(Vector3(origin.x,0,base_z + i*80.0))
        draw_line(Vector2(x_point.x,8),Vector2(x_point.x,size-8),Color("50616a"),3)
        draw_line(Vector2(8,z_point.y),Vector2(size-8,z_point.y),Color("50616a"),3)
    for place in landmarks:
        var pos: Vector3 = place.position
        var marker: Vector2 = point(pos)
        draw_circle(marker,6 if expanded else 4,place.color)
        if expanded: draw_string(ThemeDB.fallback_font,marker+Vector2(9,-7),place.name,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("fff4e6"))
    if route.size()>1:
        for i in route.size(): draw_line(point(route[i]),point(route[(i+1)%route.size()]),Color("f6bb73"),2,true)
        draw_circle(point(route[next_gate%route.size()]),5,Color("fff4cc"))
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
        draw_colored_polygon(PackedVector2Array([center+f*7,center-f*4+side*4,center-f*4-side*4]),Color("5bffe0"))

func background() -> StyleBoxFlat:
    var style := StyleBoxFlat.new(); style.bg_color=Color(0.035,0.075,0.11,0.93)
    style.border_color=Color("345563"); style.set_border_width_all(1); style.set_corner_radius_all(14)
    return style
