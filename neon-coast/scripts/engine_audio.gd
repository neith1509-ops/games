extends AudioStreamPlayer
## Layered procedural engine and tyre ambience; no external audio assets required.
var phase: float = 0.0
var exhaust_phase: float = 0.0
var noise_phase: float = 0.0
var car: CharacterBody3D
var playback: AudioStreamGeneratorPlayback
var shift_flash: float = 0.0
var previous_load: float = 0.0

func _ready() -> void:
    var generator := AudioStreamGenerator.new()
    generator.mix_rate = 22050
    generator.buffer_length = 0.12
    stream = generator
    volume_db = -21
    play()
    playback = get_stream_playback()

func _process(delta: float) -> void:
    if playback == null or not is_instance_valid(car):
        return
    var speed_ratio: float = clampf(absf(car.speed) / maxf(car.max_speed, 1.0), 0.0, 1.0)
    var load: float = clampf(absf(car.throttle), 0.0, 1.0)
    if absf(load - previous_load) > 0.42:
        shift_flash = 0.08
    previous_load = load
    shift_flash = maxf(0.0, shift_flash - delta)
    var rpm: float = 38.0 + speed_ratio * 105.0 + load * 38.0
    var frames: int = mini(playback.get_frames_available(), 1800)
    for i in frames:
        phase = fposmod(phase + rpm / 22050.0, 1.0)
        exhaust_phase = fposmod(exhaust_phase + rpm * 0.5 / 22050.0, 1.0)
        noise_phase = fposmod(noise_phase + 1.0 / 22050.0, 1.0)
        var engine: float = sin(phase * TAU) * 0.48
        engine += sin(phase * TAU * 2.0) * 0.22
        engine += sin(phase * TAU * 3.0) * 0.10
        engine += sin(exhaust_phase * TAU) * 0.12
        var road_noise: float = sin(noise_phase * TAU * 713.0) * speed_ratio * 0.025
        var skid: float = 0.0
        if car.handbrake:
            skid = sin(noise_phase * TAU * 1880.0) * speed_ratio * 0.09
        var shift: float = sin(noise_phase * TAU * 58.0) * shift_flash * 0.18
        var sample: float = (engine * (0.12 + load * 0.16 + speed_ratio * 0.06) + road_noise + skid + shift)
        sample = tanh(sample * 1.6)
        playback.push_frame(Vector2.ONE * sample)
