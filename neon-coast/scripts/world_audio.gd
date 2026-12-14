extends Node
## Procedural one-shot effects for footsteps, jumping and doors.
const RATE: int = 22050
var players: Dictionary = {}
var streams: Dictionary = {}
var spatial_players: Array[AudioStreamPlayer3D] = []

func _ready() -> void:
    for event in ["step", "jump", "door", "punch", "cook", "dish"]:
        var player := AudioStreamPlayer.new()
        add_child(player)
        player.volume_db = -19.0 if event == "step" else -13.0
        players[event] = player
        streams[event] = _make_sound(event)
    for i in 3:
        var spatial := AudioStreamPlayer3D.new()
        spatial.max_distance = 34.0
        spatial.unit_size = 7.0
        spatial.volume_db = -17.0
        add_child(spatial)
        spatial_players.append(spatial)

func play_event_at(event: String, world_position: Vector3) -> void:
    if not streams.has(event):
        return
    for spatial in spatial_players:
        if not spatial.playing:
            spatial.global_position = world_position
            spatial.stream = streams[event]
            spatial.play()
            return

func play_event(event: String) -> void:
    if not players.has(event): return
    var player: AudioStreamPlayer = players[event]
    player.stream = streams[event]
    player.play()

func _make_sound(event: String) -> AudioStreamWAV:
    var duration: float = 0.12 if event == "step" else (0.32 if event == "jump" else (0.18 if event == "punch" else (0.85 if event == "cook" else (0.62 if event == "dish" else 0.24))))
    var frames: int = int(duration * RATE)
    var data := PackedByteArray()
    data.resize(frames * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 91 if event == "step" else (177 if event == "jump" else (319 if event == "punch" else (481 if event == "cook" else (593 if event == "dish" else 245))))
    var noise_state: float = 0.0
    for i in frames:
        var t: float = float(i) / RATE
        var envelope: float = pow(maxf(0.0, 1.0 - t / duration), 2.0)
        var sample: float = 0.0
        if event == "step":
            sample = sin(TAU * (78.0 - 24.0 * t / duration) * t) * envelope * 0.65
            sample += rng.randf_range(-1.0, 1.0) * envelope * 0.12
        elif event == "jump":
            noise_state = lerpf(noise_state, rng.randf_range(-1.0, 1.0), 0.22)
            sample = noise_state * envelope * 0.22
            sample += sin(TAU * (190.0 - 110.0 * t / duration) * t) * envelope * 0.28
        elif event == "punch":
            noise_state = lerpf(noise_state, rng.randf_range(-1.0, 1.0), 0.72)
            var transient: float = exp(-t * 42.0)
            sample = noise_state * envelope * 0.42
            sample += sin(TAU * (92.0 - 34.0 * t / duration) * t) * envelope * 0.52
            sample += transient * 0.22
        elif event == "cook":
            var clink: float = sin(TAU * (720.0 + 260.0 * sin(t * 19.0)) * t)
            sample = clink * envelope * 0.18 + rng.randf_range(-1.0, 1.0) * envelope * 0.13
            sample *= 0.45 + 0.55 * absf(sin(t * 8.0))
        elif event == "dish":
            var clatter: float = sin(TAU * 1180.0 * t) * 0.22 + sin(TAU * 1640.0 * t) * 0.12
            sample = clatter * envelope * absf(sin(t * 13.0)) + rng.randf_range(-1.0, 1.0) * envelope * 0.08
        else:
            sample = sin(TAU * (155.0 - 55.0 * t / duration) * t) * envelope * 0.55
            sample += rng.randf_range(-1.0, 1.0) * envelope * 0.08
        data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 30000.0))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = RATE
    wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
    wav.data = data
    return wav
