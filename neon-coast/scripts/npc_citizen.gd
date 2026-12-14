extends Node3D
## Lightweight city resident: waypoint routine plus contextual conversation.
const Character = preload("res://scripts/character.gd")

var resident_name: String = "Resident"
var avatar_id: String = "m01"
var district_name: String = "DOWNTOWN"
var route: Array[Vector3] = []
var target_index: int = 0
var walk_speed: float = 1.35
var visual: Node3D
var active: bool = true
var idle_left: float = 0.0
var conversation: Array[String] = []

func _ready() -> void:
    visual = Character.new()
    visual.avatar = avatar_id
    visual.curvy = avatar_id.begins_with("f")
    add_child(visual)
    visual.position = Vector3.ZERO
    if route.size() > 1:
        global_position = route[0]
    conversation = [
        "The city feels different depending on the hour.",
        "I usually walk around this district. There is always something happening.",
        "Have you visited the park and the market nearby?"
    ]

func _process(delta: float) -> void:
    if not active or route.size() < 2:
        if is_instance_valid(visual):
            visual.move(0.0)
        return
    if idle_left > 0.0:
        idle_left = maxf(0.0, idle_left - delta)
        visual.move(0.0)
        return
    var destination: Vector3 = route[target_index]
    var offset: Vector3 = destination - global_position
    offset.y = 0.0
    if offset.length() < 0.8:
        target_index = (target_index + 1) % route.size()
        idle_left = randf_range(1.0, 3.5)
        return
    var direction: Vector3 = offset.normalized()
    global_position += direction * walk_speed * delta
    rotation.y = atan2(direction.x, direction.z)
    visual.move(walk_speed)

func set_active(value: bool) -> void:
    active = value
    visible = value
    set_process(value)

func get_dialogue(hour: int) -> String:
    if hour >= 21 or hour < 6:
        return "%s: It's late. Most of the neighborhood is quiet now." % resident_name
    if hour >= 6 and hour < 11:
        return "%s: Good morning! The streets are waking up." % resident_name
    if district_name == "OLD QUARTER":
        return "%s: The old quarter has some of the best little shops in town." % resident_name
    if district_name == "SUNSET BEACH":
        return "%s: The sea breeze makes this a good place for a walk." % resident_name
    if district_name == "PORT MERIDIAN":
        return "%s: The port is busy today. Lots of deliveries coming through." % resident_name
    return "%s: Downtown is always moving. Keep exploring!" % resident_name
