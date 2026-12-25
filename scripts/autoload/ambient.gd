extends Node
## Sürekli ortam sesi: sokak uğultusu + rüzgâr. Ses kodla üretilir (harici dosya yok),
## gündüz daha yüksek, gece daha kısık çalar. Ayarlar > "Ortam sesi" ile kapatılabilir.

const SAMPLE_RATE := 11025
const LOOP_SECONDS := 4.0

var enabled := true

var _player: AudioStreamPlayer
var _night_player: AudioStreamPlayer
var _target_db := -18.0

func _ready() -> void:
	_player = _make_player("Gunduz")
	_night_player = _make_player("Gece")
	_player.stream = _build_city_noise()
	_night_player.stream = _build_wind()
	_player.volume_db = -80.0
	_night_player.volume_db = -80.0
	_player.play()
	_night_player.play()
	set_process(true)

func _make_player(label: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = label
	add_child(player)
	return player

func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		_player.volume_db = -80.0
		_night_player.volume_db = -80.0

func is_playing() -> bool:
	return _player.playing and _night_player.playing

func day_volume_db() -> float:
	return _player.volume_db

func night_volume_db() -> float:
	return _night_player.volume_db

func _process(_delta: float) -> void:
	if not enabled:
		return
	var hour := Clock.hour_float()
	var daylight := clampf(sin((hour - 6.0) / 12.0 * PI), 0.0, 1.0)
	_target_db = lerpf(-30.0, -16.0, daylight)
	_player.volume_db = lerpf(_player.volume_db, _target_db, 0.05)
	_night_player.volume_db = lerpf(_night_player.volume_db, lerpf(-14.0, -34.0, daylight), 0.05)

func _build_city_noise() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * LOOP_SECONDS)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240117
	var low := 0.0
	for i in range(frames):
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.02)
		var hum := sin(TAU * 55.0 * float(i) / float(SAMPLE_RATE)) * 0.12
		var sample := clampf(low * 0.55 + hum, -1.0, 1.0) * _loop_fade(i, frames)
		data.encode_s16(i * 2, int(sample * 32000.0))
	return _wav(data)

func _build_wind() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * LOOP_SECONDS)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7717
	var value := 0.0
	for i in range(frames):
		value = lerpf(value, rng.randf_range(-1.0, 1.0), 0.35)
		var gust := 0.55 + 0.45 * sin(TAU * float(i) / float(frames))
		var sample := clampf(value * 0.32 * gust, -1.0, 1.0) * _loop_fade(i, frames)
		data.encode_s16(i * 2, int(sample * 32000.0))
	return _wav(data)

func _loop_fade(index: int, frames: int) -> float:
	var fade := int(SAMPLE_RATE * 0.12)
	if index < fade:
		return float(index) / float(fade)
	if index > frames - fade:
		return float(frames - index) / float(fade)
	return 1.0

func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(SAMPLE_RATE * LOOP_SECONDS)
	stream.data = data
	return stream
