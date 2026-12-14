extends Node3D
## Original, compact driving slice. Coordinates are authored in game meters.
const Models = preload("res://scripts/models.gd")
const ORIGIN := Vector3(900, 0, 0)
const STOPS := [
    ["Colombo", Vector3(900, 0, 50)],
    ["Kiribathgoda", Vector3(900, 0, -145)],
    ["Nittambuwa", Vector3(950, 0, -335)],
    ["Warakapola", Vector3(970, 0, -550)],
    ["Kegalle", Vector3(922, 0, -765)],
    ["Kadugannawa", Vector3(870, 0, -960)],
    ["Peradeniya", Vector3(894, 0, -1150)],
    ["Kandy", Vector3(924, 0, -1340)],
]
const ROAD_WIDTH := 13.0
const DELIVERY_REWARD := 1200
var stop_index: int = 1
var delivery_finished: bool = false
var corridor: Array[Vector3] = [ORIGIN + Vector3(0, 0, 120)]

func _ready() -> void:
    for stop in STOPS:
        corridor.append(stop[1])
    corridor.append(Vector3(924, 0, -1425))
    Models.box(self, Vector3(910, -0.55, -650), Vector3(258, 1.1, 1580), Color("708b58"), true)
    for x in [781, 1039]:
        Models.box(self, Vector3(x, 0.6, -650), Vector3(1, 1.2, 1580), Color("b6ac93"), true)
    for z in [-1440, 140]:
        Models.box(self, Vector3(910, 0.6, z), Vector3(258, 1.2, 1), Color("b6ac93"), true)
    for i in range(1, corridor.size()):
        build_segment(corridor[i - 1], corridor[i])
    for i in STOPS.size():
        build_stop(STOPS[i][0], STOPS[i][1], i)
    build_landmarks()
    Models.batch_static(self)

func build_segment(start: Vector3, finish: Vector3) -> void:
    var segment := finish - start
    var length := segment.length()
    var middle := (start + finish) / 2.0
    var yaw := atan2(segment.x, segment.z)
    var road := Models.box(self, middle + Vector3.UP * 0.008, Vector3(ROAD_WIDTH, 0.018, length + 3), Color("353c40"))
    road.rotation.y = yaw
    for distance in range(7, int(length) - 5, 10):
        var mark := Models.box(self, start + segment.normalized() * distance + Vector3.UP * 0.023,
            Vector3(0.13, 0.012, 3.4), Color("ece5cf"))
        mark.rotation.y = yaw

func build_stop(title: String, center: Vector3, index: int) -> void:
    var cluster := Node3D.new()
    add_child(cluster)
    cluster.position = center
    var sign := Label3D.new()
    cluster.add_child(sign)
    sign.position = Vector3(11, 3.8, 0)
    sign.text = title
    sign.font_size = 74
    sign.pixel_size = 0.013
    sign.modulate = Color("fff2c8")
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sign.visibility_range_end = 150
    for side in [-1, 1]:
        Models.box(cluster, Vector3(side * 18, 0.04, 0), Vector3(10, 0.08, 46), Color("b0aea0"), true)
        for row in [-1, 1]:
            var height: float = (12.0 if index in [0, STOPS.size() - 1] else 5.0) + index % 3
            Models.building(cluster, Vector3(side * 27, 0, row * 14), Vector3(8, height, 12),
                Color("ddc49e") if row == 1 else Color("b7c4ad"), 0)
            Models.palm(cluster, Vector3(side * 15, 0, row * 18), 5.5)
    Models.batch_static(cluster, 245)

func build_landmarks() -> void:
    var tower := STOPS[0][1] as Vector3
    tower += Vector3(54, 0, -28)
    Models.box(self, tower + Vector3.UP * 0.8, Vector3(11, 1.6, 11), Color("d6c9b2"), true)
    Models.cylinder(self, tower + Vector3.UP * 15, 2.1, 29, Color("d5c9c4"), 1.3)
    Models.cylinder(self, tower + Vector3.UP * 30, 1.5, 5, Color("ab567a"), 5.0)
    Models.cylinder(self, tower + Vector3.UP * 34, 5, 3, Color("d17a9b"), 2.0)
    Models.cylinder(self, tower + Vector3.UP * 39, 0.65, 8, Color("ddd5ca"), 0.18)
    var lake := Vector3(975, 0.02, -1351)
    var water := Models.cylinder(self, lake, 33, 0.04, Color("367b85"))
    water.scale.x = 0.69
    for i in 7:
        var hill := Models.cylinder(self, Vector3(802 + i * 4, 6, -995 - i * 55), 20, 12 + i, Color("476c45"), 2.5)
        hill.scale.z = 1.5

func on_road(position: Vector3) -> bool:
    var flat := Vector3(position.x, 0, position.z)
    for i in range(1, corridor.size()):
        var closest := Geometry3D.get_closest_point_to_segment(flat, corridor[i-1], corridor[i])
        if closest.distance_squared_to(flat) <= ROAD_WIDTH * ROAD_WIDTH / 4:
            return true
    return false

func closest_stop(position: Vector3) -> String:
    var nearest: Array = STOPS[0]
    var distance := INF
    for stop in STOPS:
        var sample := position.distance_squared_to(stop[1])
        if sample < distance:
            nearest = stop
            distance = sample
    return nearest[0]

func check_delivery(position: Vector3) -> bool:
    if delivery_finished or position.distance_to(STOPS[stop_index][1]) > 15:
        return false
    if stop_index == STOPS.size() - 1:
        delivery_finished = true
        return true
    stop_index += 1
    return false

func recovery_pose(position: Vector3) -> Array:
    var flat := Vector3(position.x, 0, position.z)
    var closest := corridor[0]
    var direction := Vector3.FORWARD
    for i in range(1, corridor.size()):
        var point := Geometry3D.get_closest_point_to_segment(flat, corridor[i - 1], corridor[i])
        if point.distance_squared_to(flat) < closest.distance_squared_to(flat):
            closest = point
            direction = (corridor[i] - corridor[i - 1]).normalized()
    return [closest, direction]
