extends AudioStreamPlayer3D
## Recorded engine sample player. No procedural engine synthesis.
## Source: "Racing Car Engine Sound Loops" by domasx2, OpenGameArt.
## CC0 1.0: https://creativecommons.org/publicdomain/zero/1.0/
## Original recording source is public domain; loop asset released as CC0.
var car: CharacterBody3D

func _ready() -> void:
    max_distance = 95.0
    unit_size = 14.0
    volume_db = -80.0
    var path := "res://assets/audio/car-engine-loop.wav"
    if ResourceLoader.exists(path):
        var engine_stream := load(path) as AudioStreamWAV
        if engine_stream != null:
            engine_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
            stream = engine_stream
            volume_db = -22.0
            play()

func _process(_delta: float) -> void:
    if not playing or not is_instance_valid(car):
        return
    var speed_ratio: float = clampf(absf(car.speed) / maxf(car.max_speed, 1.0), 0.0, 1.0)
    var load: float = clampf(absf(car.throttle), 0.0, 1.0)
    pitch_scale = lerpf(0.88, 1.28, maxf(speed_ratio, load * 0.7))
    volume_db = lerpf(-27.0, -17.0, maxf(speed_ratio, load))
