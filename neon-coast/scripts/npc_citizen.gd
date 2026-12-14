extends Node3D
## Lightweight resident with a daily schedule, a home bed, and contextual dialogue.
const Character = preload("res://scripts/character.gd")

var resident_name: String = "Resident"
var avatar_id: String = "m01"
var district_name: String = "DOWNTOWN"
var route: Array[Vector3] = []
var target_index: int = 1
var walk_speed: float = 1.35
var visual: Node3D
var active: bool = true
var idle_left: float = 0.0
var current_hour: int = 9
var home_position: Vector3 = Vector3.ZERO
var home_entry_position: Vector3 = Vector3.ZERO
var home_room: Node3D
var inside_home: bool = false
var sleeping: bool = false
var routine_phase: String = "work"
var social_timer: float = 0.0
var conversation: Array[String] = []
# Dialogue memory stays on this resident while streamed out and back in.
var dialogue_history: Array[String] = []
var dialogue_count: int = 0
var last_dialogue: String = ""
var last_topic: String = ""
var occupation: String = "Resident"
var workplace_name: String = ""
var workplace_position: Vector3 = Vector3.ZERO
var household_id: String = ""
var sleep_start_hour: int = 22
var wake_hour: int = 6
var bed: Node3D
var speech_label: Label3D

func _ready() -> void:
    visual = Character.new()
    visual.avatar = avatar_id
    visual.curvy = avatar_id.begins_with("f")
    add_child(visual)
    visual.position = Vector3.ZERO
    speech_label = Label3D.new()
    add_child(speech_label)
    speech_label.position = Vector3(0, 2.25, 0)
    speech_label.font_size = 22
    speech_label.pixel_size = 0.006
    speech_label.modulate = Color("fff0c9")
    speech_label.outline_size = 8
    speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    speech_label.visible = false
    _build_home_bed()
    conversation = [
        "The city feels different depending on the hour.",
        "I usually walk around this district. There is always something happening.",
        "Have you visited the park and the market nearby?"
    ]

func _build_home_bed() -> void:
    bed = Node3D.new()
    bed.name = "ResidentBed"
    add_child(bed)
    var frame := StandardMaterial3D.new()
    frame.albedo_color = Color("594536")
    frame.roughness = 0.9
    var mattress := StandardMaterial3D.new()
    mattress.albedo_color = Color("c8c1b2")
    mattress.roughness = 1.0
    _bed_part(Vector3(0, 0.20, 0), Vector3(1.65, 0.28, 2.15), frame)
    _bed_part(Vector3(0, 0.40, 0), Vector3(1.58, 0.16, 2.05), mattress)
    _bed_part(Vector3(0, 0.52, -0.72), Vector3(1.25, 0.12, 0.42), mattress)
    for x in [-0.72, 0.72]:
        for z in [-0.92, 0.92]:
            _bed_part(Vector3(x, 0.10, z), Vector3(0.12, 0.20, 0.12), frame)
    bed.visible = false

func _bed_part(pos: Vector3, size: Vector3, material: Material) -> void:
    var mesh := MeshInstance3D.new()
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.material_override = material
    mesh.position = pos
    bed.add_child(mesh)

func set_world_hour(hour: int) -> void:
    current_hour = hour
    var next_phase: String = "sleep"
    if hour >= wake_hour and hour < 8:
        next_phase = "morning"
    elif hour >= 8 and hour < 12:
        next_phase = "work"
    elif hour >= 12 and hour < 14:
        next_phase = "break"
    elif hour >= 14 and hour < 18:
        next_phase = "work"
    elif hour >= 18 and hour < sleep_start_hour:
        next_phase = "home"
    if next_phase == routine_phase:
        sleeping = routine_phase == "sleep"
        return
    routine_phase = next_phase
    sleeping = routine_phase == "sleep"
    idle_left = 0.0
    social_timer = 0.0
    speech_label.visible = false
    if routine_phase == "sleep" or routine_phase == "home":
        target_index = 0
        if inside_home:
            global_position = home_position if sleeping else home_position + Vector3(-3.65, 0.0, 2.6)
    else:
        if inside_home:
            global_position = home_entry_position
            inside_home = false
        target_index = 2 if routine_phase == "break" and route.size() > 2 else (1 if route.size() > 1 else 0)
        bed.hide()
        visual.rotation = Vector3.ZERO
        visual.position = Vector3.ZERO
        visible = true

func _process(delta: float) -> void:
    if not active or route.is_empty():
        if is_instance_valid(visual):
            visual.move(0.0)
        return
    # During work shifts, residents walk to their assigned public workplace and stay there.
    if routine_phase == "work" and workplace_position != Vector3.ZERO:
        var work_offset: Vector3 = workplace_position - global_position
        work_offset.y = 0.0
        if work_offset.length() <= 1.1:
            visual.move(0.0)
            return
        var work_direction: Vector3 = work_offset.normalized()
        global_position += work_direction * walk_speed * delta
        rotation.y = atan2(work_direction.x, work_direction.z)
        visual.position = Vector3.ZERO
        visual.rotation = Vector3.ZERO
        visual.move(walk_speed)
        return
    # Residents spend evenings at home and sleep in their own bedrooms.
    if (routine_phase == "sleep" or routine_phase == "home") and is_instance_valid(home_room):
        if inside_home:
            visible = home_room.visible
            visual.position = Vector3(0, 0.56, 0) if sleeping else Vector3.ZERO
            visual.rotation = Vector3(PI / 2.0, 0, 0) if sleeping else Vector3.ZERO
            bed.hide()
            visual.move(0.0)
            return
        visible = true
        var door_offset: Vector3 = home_entry_position - global_position
        door_offset.y = 0.0
        if door_offset.length() < 0.65:
            global_position = home_position if sleeping else home_position + Vector3(-3.65, 0.0, 2.6)
            inside_home = true
            visible = home_room.visible
            visual.position = Vector3(0, 0.56, 0) if sleeping else Vector3.ZERO
            visual.rotation = Vector3(PI / 2.0, 0, 0) if sleeping else Vector3.ZERO
            bed.hide()
            visual.move(0.0)
            return
        var door_direction: Vector3 = door_offset.normalized()
        global_position += door_direction * walk_speed * delta
        rotation.y = atan2(door_direction.x, door_direction.z)
        visual.position = Vector3.ZERO
        visual.rotation = Vector3.ZERO
        visual.move(walk_speed)
        return
    if social_timer > 0.0:
        social_timer = maxf(0.0, social_timer - delta)
        speech_label.visible = social_timer > 0.0
        visual.move(0.0)
        return
    speech_label.visible = false
    if idle_left > 0.0:
        idle_left = maxf(0.0, idle_left - delta)
        visual.move(0.0)
        return
    var destination: Vector3 = route[target_index % route.size()]
    var offset: Vector3 = destination - global_position
    offset.y = 0.0
    if offset.length() < 0.75:
        if routine_phase == "morning" or routine_phase == "break":
            idle_left = 999999.0
            visual.move(0.0)
            return
        target_index += 1
        if target_index >= route.size():
            target_index = 1 if route.size() > 1 else 0
        idle_left = randf_range(2.0, 5.0)
        return
    bed.hide()
    visual.rotation = Vector3.ZERO
    visual.position = Vector3.ZERO
    var direction: Vector3 = offset.normalized()
    global_position += direction * walk_speed * delta
    rotation.y = atan2(direction.x, direction.z)
    visual.move(walk_speed)

func set_active(value: bool) -> void:
    active = value
    visible = value
    set_process(value)

func try_socialize(other: Node3D) -> bool:
    if not is_instance_valid(other) or other == self or social_timer > 0.0:
        return false
    if current_hour < 7 or current_hour >= 22:
        return false
    if global_position.distance_to(other.global_position) > 2.4:
        return false
    social_timer = randf_range(2.5, 4.5)
    speech_label.text = ["Hey! How is your day?", "Nice weather today.", "Have you been around the market?"][randi() % 3]
    speech_label.visible = true
    if other.has_method("receive_social"):
        other.receive_social()
    return true

func receive_social() -> void:
    social_timer = maxf(social_timer, 3.0)
    speech_label.text = ["Pretty good, thanks!", "I was just heading out.", "See you around!"][randi() % 3]
    speech_label.visible = true

func get_dialogue(hour: int) -> String:
    dialogue_count += 1
    var line: String = ""
    if hour >= sleep_start_hour or hour < wake_hour:
        line = "I'm heading to bed. It's quiet in %s at this hour." % district_name
    elif routine_phase == "work" and not workplace_name.is_empty():
        match workplace_name:
            "MARKET":
                line = "Welcome to the market. I can help you find groceries and everyday supplies."
            "BURGER":
                line = "Welcome! The kitchen is open. We serve hot meals and takeaway."
            "ICECREAM":
                line = "Hi there! Fresh ice cream is ready. Pick your favourite flavour."
            "PHARMACY":
                line = "Welcome to the pharmacy. We have everyday health and care essentials."
            "EXECUTIVE":
                line = "I work at Meridian Executive. The private club entrance is about 80 metres south of this building."
            _:
                line = "I'm working at %s today." % workplace_name
    elif dialogue_count > 1 and not last_topic.is_empty():
        line = "Good to see you again. I remember we talked about: %s" % last_topic
    elif hour >= 6 and hour < 11:
        line = "Good morning! The streets are waking up."
    elif hour >= 12 and hour < 14:
        line = "Taking a short break before heading back out."
    elif hour >= 18 and hour < 22:
        line = "The day is winding down. I'll be home later."
    elif not conversation.is_empty():
        var candidates: Array[String] = []
        for topic in conversation:
            if topic != last_dialogue and not dialogue_history.has(topic):
                candidates.append(topic)
        if candidates.is_empty():
            candidates = conversation.duplicate()
        line = candidates[randi() % candidates.size()]
    elif district_name == "OLD QUARTER":
        line = "The old quarter has some of the best little shops in town."
    elif district_name == "SUNSET BEACH":
        line = "The sea breeze makes this a good place for a walk."
    elif district_name == "PORT MERIDIAN":
        line = "The port is busy today. Lots of deliveries coming through."
    else:
        line = "Downtown is always moving. Keep exploring!"
    if not line.begins_with("Good to see you again."):
        last_topic = line
    last_dialogue = line
    dialogue_history.append(line)
    if dialogue_history.size() > 8:
        dialogue_history.pop_front()
    return "%s (%s): %s" % [resident_name, occupation, line]
