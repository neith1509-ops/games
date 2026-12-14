extends RefCounted
## The club now uses a licensed audio file rather than generated waveforms.
static func music() -> AudioStream:
    var stream := load("res://assets/audio/menu-loop.ogg") as AudioStreamOggVorbis
    if stream != null:
        stream.loop = true
    return stream

static func ambience() -> AudioStream:
    return null
