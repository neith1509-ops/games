extends Node
## Procedural one-shot effects for footsteps, jumping and doors.
const RATE: int = 22050
var players: Dictionary = {}
var streams: Dictionary = {}

func _ready() -> void:
    for event in ["step", "jump", "door", "punch"]:
        var player := AudioStreamPlayer.new()
        add_child(player)
        player.volume_db = -19.0 if event == "step" else -13.0
        players[event] = player
        streams[event] = _make_sound(event)

func play_event(event: String) -> void:
    if not players.has(event): return
    var player: AudioStreamPlayer = players[event]
    player.stream = streams[event]
    player.play()

func _make_sound(event: String) -> AudioStreamWAV:
    var duration: float = 0.12 if event == "step" else (0.32 if event == "jump" else (0.18 if event == "punch" else 0.24))
    var frames: int = int(duration * RATE)
    var data := PackedByteArray()
    data.resize(frames * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 91 if event == "step" else (177 if event == "jump" else (319 if event == "punch" else 245))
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
