extends Node
## Centralized procedural & bus-routed audio manager.
## Generates lightweight WAV SFX and room ambient drones at runtime so the
## foundation builds and runs cleanly with zero missing external audio assets.

const MIX_RATE := 22050
const SETTINGS_PATH := "user://settings.cfg"

enum Bus {
	MASTER,
	AMBIENT,
	SFX,
}

var master_volume: float = 0.85
var ambient_volume: float = 0.65
var sfx_volume: float = 0.85

var _ambient_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _streams: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_load_audio_settings()
	_build_audio_players()
	_synthesize_foundation_sounds()
	start_ambient_drone()


func _ensure_audio_buses() -> void:
	if AudioServer.get_bus_index("Ambient") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Ambient")
		AudioServer.set_bus_send(idx, "Master")

	if AudioServer.get_bus_index("SFX") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")

	set_bus_volume(Bus.MASTER, master_volume, false)
	set_bus_volume(Bus.AMBIENT, ambient_volume, false)
	set_bus_volume(Bus.SFX, sfx_volume, false)


func _load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	set_bus_volume(Bus.MASTER, float(cfg.get_value("audio", "master_volume", master_volume)), false)
	set_bus_volume(Bus.SFX, float(cfg.get_value("audio", "sfx_volume", sfx_volume)), false)
	set_bus_volume(Bus.AMBIENT, float(cfg.get_value("audio", "ambient_volume", ambient_volume)), false)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "ambient_volume", ambient_volume)
	cfg.save(SETTINGS_PATH)


func _build_audio_players() -> void:
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientDronePlayer"
	_ambient_player.bus = "Ambient"
	add_child(_ambient_player)

	for i in range(6):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer_%d" % i
		player.bus = "SFX"
		add_child(player)
		_sfx_pool.append(player)


func _synthesize_foundation_sounds() -> void:
	_streams["ambient_drone"] = _generate_ambient_drone_wav(4.0)
	_streams["footstep"] = _generate_footstep_wav(0.14)
	_streams["flashlight_click"] = _generate_click_wav(0.06, 1350.0)
	_streams["switch_click"] = _generate_click_wav(0.07, 980.0)
	_streams["door_creak"] = _generate_creak_wav(0.45)
	_streams["evidence_pickup"] = _generate_chime_wav(0.38)
	_streams["locked_rattle"] = _generate_click_wav(0.11, 320.0)
	_streams["emf_beep"] = _generate_emf_beep_wav(0.055)
	_streams["ghost_whisper"] = _generate_ghost_whisper_wav(0.95)
	_streams["ghost_hunt_alert"] = _generate_ghost_hunt_wav(1.1)


func start_ambient_drone() -> void:
	if _ambient_player.playing:
		return
	_ambient_player.stream = _streams["ambient_drone"]
	_ambient_player.volume_db = -10.0
	_ambient_player.play()


func set_ambient_room_profile(room_name: String) -> void:
	if _ambient_player == null:
		return
	match room_name:
		"Basement Study":
			_ambient_player.pitch_scale = 0.84
			_ambient_player.volume_db = -7.0
		"Hallway Corridor":
			_ambient_player.pitch_scale = 0.94
			_ambient_player.volume_db = -9.0
		"Living Room":
			_ambient_player.pitch_scale = 1.0
			_ambient_player.volume_db = -10.0
		_:
			_ambient_player.pitch_scale = 1.04
			_ambient_player.volume_db = -11.0


func play_sfx(sound_id: String, pitch_variance: float = 0.06, volume_db: float = -4.0) -> void:
	if not _streams.has(sound_id):
		return
	var player := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	player.stop()
	player.stream = _streams[sound_id]
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	player.play()


func play_emf_beep(level: int) -> void:
	if not _streams.has("emf_beep"):
		return
	var clamped_level := clampi(level, 1, 5)
	var player := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	player.stop()
	player.stream = _streams["emf_beep"]
	player.volume_db = lerpf(-12.0, -5.0, float(clamped_level - 1) / 4.0)
	player.pitch_scale = lerpf(0.85, 1.48, float(clamped_level - 1) / 4.0)
	player.play()


func get_stream(sound_id: String) -> AudioStream:
	return _streams.get(sound_id, null) as AudioStream


func set_bus_volume(bus: Bus, linear_value: float, save: bool = true) -> void:
	var clamped := clampf(linear_value, 0.0, 1.0)
	var bus_name := "Master"
	match bus:
		Bus.MASTER:
			master_volume = clamped
			bus_name = "Master"
		Bus.AMBIENT:
			ambient_volume = clamped
			bus_name = "Ambient"
		Bus.SFX:
			sfx_volume = clamped
			bus_name = "SFX"

	var idx := AudioServer.get_bus_index(bus_name)
	if idx != -1:
		AudioServer.set_bus_mute(idx, clamped <= 0.001)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))
	if save:
		save_settings()


func _generate_ambient_drone_wav(duration: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var noise_state := 0.0
	for i in range(sample_count):
		var t := float(i) / float(MIX_RATE)
		var lfo := 0.5 + 0.5 * sin(TAU * 0.25 * t)
		var sub := sin(TAU * 52.0 * t) * 0.28 + sin(TAU * 78.0 * t) * 0.14
		noise_state = lerpf(noise_state, randf_range(-1.0, 1.0), 0.04)
		var sample := (sub + noise_state * (0.18 + 0.14 * lfo)) * 0.45
		_write_pcm16(data, i, sample)
	return _build_wav(data, true, sample_count)


func _generate_footstep_wav(duration: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var filtered := 0.0
	for i in range(sample_count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 28.0)
		var thud := sin(TAU * lerpf(115.0, 48.0, t / duration) * t) * 0.65
		filtered = lerpf(filtered, randf_range(-1.0, 1.0), 0.25)
		var sample := (thud + filtered * 0.45) * env * 0.7
		_write_pcm16(data, i, sample)
	return _build_wav(data, false, sample_count)


func _generate_click_wav(duration: float, freq: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 68.0)
		var tone := sin(TAU * freq * t) * 0.55 + sin(TAU * freq * 1.9 * t) * 0.25
		var transient := randf_range(-0.35, 0.35) * exp(-t * 140.0)
		_write_pcm16(data, i, (tone * env + transient) * 0.75)
	return _build_wav(data, false, sample_count)


func _generate_creak_wav(duration: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	for i in range(sample_count):
		var progress := float(i) / float(sample_count)
		var env := sin(PI * progress)
		var freq := 180.0 + 70.0 * sin(progress * 14.0)
		phase += TAU * freq / float(MIX_RATE)
		var pulse := sin(phase) + 0.35 * sin(phase * 2.7)
		_write_pcm16(data, i, pulse * env * 0.35)
	return _build_wav(data, false, sample_count)


func _generate_chime_wav(duration: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 6.5)
		var tone := sin(TAU * 523.25 * t) * 0.45 + sin(TAU * 659.25 * t) * 0.35
		_write_pcm16(data, i, tone * env * 0.6)
	return _build_wav(data, false, sample_count)


func _generate_emf_beep_wav(duration: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(MIX_RATE)
		var progress := float(i) / float(sample_count)
		var env := sin(PI * progress)
		var tone := sin(TAU * 1950.0 * t) * 0.6 + sin(TAU * 3900.0 * t) * 0.2
		_write_pcm16(data, i, tone * env * 0.65)
	return _build_wav(data, false, sample_count)


func _generate_ghost_whisper_wav(duration: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var lp := 0.0
	for i in range(sample_count):
		var t := float(i) / float(MIX_RATE)
		var progress := float(i) / float(sample_count)
		var env := sin(PI * progress) * (0.65 + 0.35 * sin(TAU * 5.2 * t))
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.14)
		var tone := sin(TAU * (155.0 + 25.0 * sin(TAU * 2.1 * t)) * t) * 0.25
		_write_pcm16(data, i, (lp * 0.72 + tone) * env * 0.75)
	return _build_wav(data, false, sample_count)


func _generate_ghost_hunt_wav(duration: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var lp := 0.0
	for i in range(sample_count):
		var t := float(i) / float(MIX_RATE)
		var progress := float(i) / float(sample_count)
		var env := sin(PI * progress) * (0.6 + 0.4 * sin(TAU * 8.0 * t))
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.22)
		var sub := sin(TAU * (82.0 + 18.0 * sin(TAU * 4.5 * t)) * t) * 0.52
		var rasp := sin(TAU * 310.0 * t) * 0.18
		_write_pcm16(data, i, (sub + rasp + lp * 0.42) * env * 0.8)
	return _build_wav(data, false, sample_count)


func _write_pcm16(buffer: PackedByteArray, sample_index: int, value: float) -> void:
	var clamped := clampf(value, -1.0, 1.0)
	var int_val := int(round(clamped * 32767.0))
	buffer.encode_s16(sample_index * 2, int_val)


func _build_wav(data: PackedByteArray, loop: bool, sample_count: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = sample_count
	return wav
