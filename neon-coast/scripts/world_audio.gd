extends Node
## Sample-based spatial audio. No oscillators, noise generators or procedural sound effects.
var streams: Dictionary = {}
var players: Array[AudioStreamPlayer3D] = []
var next_player: int = 0

func _ready() -> void:
    streams = {
        "step_concrete": load("res://assets/audio/footstep-concrete.wav"),
        "step_stone": load("res://assets/audio/footstep-stone.ogg"),
        "step_gravel": load("res://assets/audio/footstep-gravel.ogg"),
        "step_wood": load("res://assets/audio/footstep-indoor.wav"),
        "step_carpet": load("res://assets/audio/footstep-carpet.wav"),
        "step_leaves": load("res://assets/audio/footstep-leaves.ogg"),
        "door_open": load("res://assets/audio/door-open-creak.wav"),
        "door_close": load("res://assets/audio/door-close.wav"),
        "jump": load("res://assets/audio/jump.wav")
    }
    for i in 5:
        var player := AudioStreamPlayer3D.new()
        player.max_distance = 32.0
        player.unit_size = 7.0
        player.volume_db = -12.0
        add_child(player)
        players.append(player)

func play_event(event: String, surface: String = "concrete", world_position: Vector3 = Vector3.ZERO) -> void:
    var key: String = event
    if event == "step":
        key = "step_" + surface
        if not streams.has(key) or streams[key] == null:
            key = "step_concrete"
    if not streams.has(key) or streams[key] == null:
        return
    var player: AudioStreamPlayer3D = players[next_player]
    next_player = (next_player + 1) % players.size()
    player.stop()
    player.stream = streams[key]
    player.global_position = world_position
    player.pitch_scale = randf_range(0.96, 1.04) if event == "step" else 1.0
    player.play()

func play_event_at(event: String, world_position: Vector3) -> void:
    # Ambient cooking/dish events stay silent until a matching licensed recording is added.
    return
