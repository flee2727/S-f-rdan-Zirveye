extends Node
## Prosedürel ortam müziği: açılışta bir kez üretilen, döngüde çalan yumuşak akor pedi.
## Gerçek kayıt/kütüphane dosyası kullanılmaz (geçici varlık). Üretim tek seferliktir,
## böylece mobilde kare başına maliyet oluşmaz.

const MIX_RATE := 11025
const LOOP_SECONDS := 16.0
const VOLUME_DB := -16.0

## Am - F - C - G akorları (Hz); her akor 4 saniye.
const CHORDS := [
	[110.00, 164.81, 261.63],
	[87.31, 174.61, 261.63],
	[130.81, 196.00, 329.63],
	[98.00, 196.00, 293.66],
]

var enabled := true
var _player: AudioStreamPlayer

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.volume_db = VOLUME_DB
	add_child(_player)
	call_deferred("_start")

func _start() -> void:
	_player.stream = build_stream()
	if enabled:
		_player.play()

## Döngüye uygun 16 bit mono akor pedi üretir.
func build_stream() -> AudioStreamWAV:
	var frames := int(MIX_RATE * LOOP_SECONDS)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var chord_len := LOOP_SECONDS / float(CHORDS.size())
	for i in range(frames):
		var t := float(i) / float(MIX_RATE)
		var idx := int(t / chord_len) % CHORDS.size()
		var chord: Array = CHORDS[idx]
		var local_t := fmod(t, chord_len)
		# Akor geçişlerinde yumuşak giriş/çıkış
		var env := minf(1.0, local_t / 0.8) * minf(1.0, (chord_len - local_t) / 0.8)
		var sample := 0.0
		for v in range(chord.size()):
			var freq: float = chord[v]
			var vibrato := 1.0 + 0.0025 * sin(TAU * 0.21 * t + float(v))
			sample += sin(TAU * freq * vibrato * t) * (0.5 - 0.12 * float(v))
		sample += 0.18 * sin(TAU * chord[0] * 0.5 * t)
		sample = sample * env * 0.16
		var value := int(clampf(sample, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	stream.data = data
	return stream

func set_enabled(value: bool) -> void:
	enabled = value
	if _player == null:
		return
	if enabled:
		if _player.stream == null:
			_player.stream = build_stream()
		_player.play()
	else:
		_player.stop()

func toggle() -> bool:
	set_enabled(not enabled)
	return enabled

func is_playing() -> bool:
	return _player != null and _player.playing

func to_dict() -> Dictionary:
	return {"enabled": enabled}

func from_dict(data: Dictionary) -> void:
	set_enabled(bool(data.get("enabled", true)))
