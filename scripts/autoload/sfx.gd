extends Node
## Ses efektleri: tüm sesler kodla sentezlenir (harici dosya yok, çevrimdışı çalışır).
## Arayüz tıklaması, satın alma, seviye atlama, müşteri gelişi ve kapı zili sesleri.

const MIX_RATE := 22050
const MAX_PLAYERS := 8

var enabled := true

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(MAX_PLAYERS):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		player.volume_db = -8.0
		add_child(player)
		_players.append(player)
	_build_all()
	Events.equipment_purchased.connect(_on_equipment_purchased)
	Events.level_up.connect(_on_level_up)
	Events.customer_spawned.connect(_on_customer_spawned)
	Events.quest_completed.connect(_on_quest_completed)

func _build_all() -> void:
	_streams["click"] = _make("click", 0.07, func(t: float, d: float) -> float:
		return sin(TAU * 1250.0 * t) * pow(1.0 - t / d, 3.0) * 0.5)
	_streams["purchase"] = _make("purchase", 0.32, func(t: float, d: float) -> float:
		var f := 660.0 if t < d * 0.5 else 990.0
		return sin(TAU * f * t) * pow(1.0 - t / d, 1.6) * 0.45)
	_streams["level_up"] = _make("level_up", 0.55, func(t: float, d: float) -> float:
		var step := int(t / d * 4.0)
		var freqs := [523.25, 659.25, 783.99, 1046.5]
		var f: float = freqs[clampi(step, 0, 3)]
		return sin(TAU * f * t) * pow(1.0 - t / d, 1.2) * 0.4)
	_streams["door"] = _make("door", 0.42, func(t: float, d: float) -> float:
		var env := exp(-t * 9.0)
		return (sin(TAU * 1320.0 * t) + 0.5 * sin(TAU * 1980.0 * t)) * env * 0.3)
	_streams["step"] = _make("step", 0.09, func(t: float, d: float) -> float:
		return (randf() * 2.0 - 1.0) * pow(1.0 - t / d, 4.0) * 0.22)
	_streams["error"] = _make("error", 0.22, func(t: float, d: float) -> float:
		return sin(TAU * 180.0 * t) * pow(1.0 - t / d, 1.4) * 0.4)

func _make(_name: String, duration: float, gen: Callable) -> AudioStreamWAV:
	var frames := int(duration * MIX_RATE)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in range(frames):
		var t := float(i) / float(MIX_RATE)
		var sample: float = clampf(gen.call(t, duration), -1.0, 1.0)
		data.encode_s16(i * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream

func has_sound(sound: String) -> bool:
	return _streams.has(sound)

func get_stream(sound: String) -> AudioStreamWAV:
	return _streams.get(sound, null)

func player_count() -> int:
	return _players.size()

func names() -> Array:
	return _streams.keys()

func play(sound: String) -> bool:
	if not enabled or not _streams.has(sound):
		return false
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = _streams[sound]
	player.play()
	return true

func stop_all() -> void:
	for player in _players:
		player.stop()

func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		stop_all()

func _on_equipment_purchased(_type: String) -> void:
	play("purchase")

func _on_level_up(_level: int) -> void:
	play("level_up")

func _on_customer_spawned(_customer: Node) -> void:
	play("door")

func _on_quest_completed(_id: String, _reward: int) -> void:
	play("level_up")
