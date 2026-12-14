extends RefCounted
## Original synthesized club loop and room ambience (no samples).
const RATE: int = 22050

static func music() -> AudioStreamWAV:
    var beat: float = 60.0 / 124.0
    var total: int = int(beat * 16.0 * RATE)
    var data := PackedByteArray(); data.resize(total * 2)
    var rng := RandomNumberGenerator.new(); rng.seed = 7
    var roots: Array = [55.0, 55.0, 43.65, 49.0]
    for i in total:
        var t: float = float(i) / RATE
        var p: float = fmod(t, beat)
        var bar: int = int(t / (beat * 4.0)) % 4
        var kick: float = sin(TAU * (48.0 * p + 3.5 * (1.0 - exp(-p * 30.0)))) * exp(-p * 11.0)
        var off: float = fmod(t + beat * 0.5, beat)
        var hat: float = rng.randf_range(-1, 1) * exp(-off * 55.0) * 0.22
        var clap: float = rng.randf_range(-1, 1) * exp(-p * 28.0) * 0.3 if int(t / beat) % 2 == 1 else 0.0
        var bass: float = (sin(TAU * roots[bar] * t) + 0.35 * sin(TAU * roots[bar] * 2.0 * t)) * minf(1.0, p * 9.0) * 0.35
        var pad: float = (sin(TAU * roots[bar] * 4.0 * t) + sin(TAU * roots[bar] * 4.756 * t) + sin(TAU * roots[bar] * 5.993 * t)) * 0.05
        data.encode_s16(i * 2, int(clampf((kick * 0.8 + hat + clap + bass + pad) * 0.6, -1, 1) * 32000))
    return _loop(data, total)

static func ambience() -> AudioStreamWAV:
    var total: int = RATE * 8
    var data := PackedByteArray(); data.resize(total * 2)
    var rng := RandomNumberGenerator.new(); rng.seed = 11
    var low: float = 0.0
    for i in total:
        var t: float = float(i) / RATE
        low += (rng.randf_range(-1, 1) - low) * 0.09
        var voices: float = low * (0.55 + 0.25 * sin(t * 7.3) * sin(t * 2.6))
        var c: float = fmod(t, 2.7)
        var clink: float = sin(TAU * 2600.0 * c) * exp(-c * 25.0) * 0.12
        data.encode_s16(i * 2, int(clampf(voices * 0.5 + clink, -1, 1) * 28000))
    return _loop(data, total)

static func _loop(data: PackedByteArray, frames: int) -> AudioStreamWAV:
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = RATE
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD; wav.loop_end = frames; wav.data = data
    return wav
