extends Node

# Hype BGM + Tactile SFX Engine for Sheru Bhai: The Billionaire Rush!
# Automatically plays uploaded real audio files from res://assets/audio/ if present:
#   bgm_menu.ogg / bgm_menu.mp3   bgm_rush.ogg / bgm_rush.mp3
#   sfx_click.wav  sfx_coin.wav   sfx_jump.wav  sfx_slide.wav
#   sfx_powerup.wav  sfx_crash.wav  sfx_stumble.wav  sfx_boost.wav  sfx_victory.wav
# Falls back to an upbeat synthesized arcade trap/bass BGM & punchy SFX so it never runs silent!

const SAMPLE_RATE: float = 22050.0
const BASS_NOTES: Array[float] = [110.0, 110.0, 130.81, 110.0, 146.83, 130.81, 98.0, 110.0]
const LEAD_NOTES: Array[float] = [440.0, 523.25, 659.25, 587.33, 523.25, 440.0, 392.0, 523.25]

var _sfx_player: AudioStreamPlayer
var _sfx_playback: AudioStreamGeneratorPlayback
var _engine_player: AudioStreamPlayer
var _engine_playback: AudioStreamGeneratorPlayback
var _bgm_synth_player: AudioStreamPlayer
var _bgm_synth_playback: AudioStreamGeneratorPlayback
var _bgm_file_player: AudioStreamPlayer
var _sfx_file_player: AudioStreamPlayer
var _custom_sfx: Dictionary = {}

var _bgm_mode: String = "menu" # "menu", "rush", "off"
var _bgm_has_custom_menu: bool = false
var _bgm_has_custom_rush: bool = false
var _bgm_phase: float = 0.0
var _bgm_lead_phase: float = 0.0
var _bgm_step_time: float = 0.0
var _bgm_step_idx: int = 0
var _kick_env: float = 0.0
var _hat_env: float = 0.0

var _engine_phase: float = 0.0
var _engine_rpm: float = 0.0
var _engine_active: bool = false
var _nitro_active: bool = false

var _tone_freq: float = 0.0
var _tone_end_freq: float = 0.0
var _tone_time: float = 0.0
var _tone_dur: float = 0.0
var _tone_amp: float = 0.0
var _tone_noise: float = 0.0


func _ready() -> void:
	_engine_player = AudioStreamPlayer.new()
	var eng_gen := AudioStreamGenerator.new()
	eng_gen.mix_rate = SAMPLE_RATE
	eng_gen.buffer_length = 0.1
	_engine_player.stream = eng_gen
	add_child(_engine_player)
	_engine_player.play()
	_engine_playback = _engine_player.get_stream_playback() as AudioStreamGeneratorPlayback

	_sfx_player = AudioStreamPlayer.new()
	var sfx_gen := AudioStreamGenerator.new()
	sfx_gen.mix_rate = SAMPLE_RATE
	sfx_gen.buffer_length = 0.1
	_sfx_player.stream = sfx_gen
	add_child(_sfx_player)
	_sfx_player.play()
	_sfx_playback = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback

	_bgm_synth_player = AudioStreamPlayer.new()
	var bgm_gen := AudioStreamGenerator.new()
	bgm_gen.mix_rate = SAMPLE_RATE
	bgm_gen.buffer_length = 0.15
	_bgm_synth_player.stream = bgm_gen
	add_child(_bgm_synth_player)
	_bgm_synth_player.play()
	_bgm_synth_playback = _bgm_synth_player.get_stream_playback() as AudioStreamGeneratorPlayback

	_bgm_file_player = AudioStreamPlayer.new()
	add_child(_bgm_file_player)
	_sfx_file_player = AudioStreamPlayer.new()
	add_child(_sfx_file_player)

	_preload_custom_audio()
	set_bgm_mode("menu")


func _try_load_stream(base_path: String) -> AudioStream:
	for ext in [".ogg", ".mp3", ".wav"]:
		var full: String = base_path + ext
		if ResourceLoader.exists(full):
			return load(full) as AudioStream
	return null


func _preload_custom_audio() -> void:
	_bgm_has_custom_menu = (_try_load_stream("res://assets/audio/bgm_menu") != null)
	_bgm_has_custom_rush = (_try_load_stream("res://assets/audio/bgm_rush") != null)
	for key in ["click", "coin", "jump", "slide", "powerup", "crash", "stumble", "boost", "victory"]:
		var st: AudioStream = _try_load_stream("res://assets/audio/sfx_" + str(key))
		if st:
			_custom_sfx[str(key)] = st


func _apply_bgm_loop(st: AudioStream) -> void:
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	elif st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = true
	elif st is AudioStreamWAV:
		(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD


func set_bgm_mode(mode_name: String) -> void:
	if _bgm_mode == mode_name:
		return
	_bgm_mode = mode_name
	var muted: bool = bool(SaveManager.data["settings"]["muted"])
	if mode_name == "off" or muted:
		_bgm_file_player.stop()
		return
	var custom_st: AudioStream = _try_load_stream("res://assets/audio/bgm_" + mode_name)
	if custom_st:
		_apply_bgm_loop(custom_st)
		_bgm_file_player.stream = custom_st
		_bgm_file_player.volume_db = linear_to_db(maxf(0.01, float(SaveManager.data["settings"]["music_volume"])))
		_bgm_file_player.play()
	else:
		_bgm_file_player.stop()


func _process(_delta: float) -> void:
	var muted: bool = bool(SaveManager.data["settings"]["muted"])
	var sfx_vol: float = 0.0 if muted else float(SaveManager.data["settings"]["sfx_volume"])
	var music_vol: float = 0.0 if muted else float(SaveManager.data["settings"]["music_volume"])

	# Sync custom BGM file volume/looping if present
	var use_custom_bgm: bool = (_bgm_mode == "menu" and _bgm_has_custom_menu) or (_bgm_mode == "rush" and _bgm_has_custom_rush)
	if use_custom_bgm:
		_bgm_file_player.volume_db = linear_to_db(maxf(0.001, music_vol)) if music_vol > 0.01 else -80.0
		if not muted and not _bgm_file_player.playing and _bgm_mode != "off":
			_bgm_file_player.play()

	# Synthesized hype BGM beat (128 BPM rush / 102 BPM lobby) when no custom audio file is uploaded
	if _bgm_synth_playback:
		var b_frames: int = _bgm_synth_playback.get_frames_available()
		var bpm: float = 128.0 if _bgm_mode == "rush" else 102.0
		var step_dur: float = 60.0 / bpm / 2.0 # eighth-note groove
		var synth_amp: float = (music_vol * 0.22) if (not use_custom_bgm and _bgm_mode != "off" and not muted) else 0.0
		for i in range(b_frames):
			var out_s: float = 0.0
			if synth_amp > 0.001:
				_bgm_step_time += 1.0 / SAMPLE_RATE
				if _bgm_step_time >= step_dur:
					_bgm_step_time -= step_dur
					_bgm_step_idx = (_bgm_step_idx + 1) % 16
					if _bgm_step_idx % 4 == 0 or (_bgm_mode == "rush" and _bgm_step_idx == 14):
						_kick_env = 1.0
					if _bgm_step_idx % 2 == 1:
						_hat_env = 0.55
				var note_idx: int = int(floor(float(_bgm_step_idx) / 2.0)) % BASS_NOTES.size()
				var bass_f: float = BASS_NOTES[note_idx]
				var lead_f: float = LEAD_NOTES[(note_idx + (2 if _bgm_mode == "rush" else 0)) % LEAD_NOTES.size()]
				_bgm_phase = fmod(_bgm_phase + bass_f / SAMPLE_RATE, 1.0)
				_bgm_lead_phase = fmod(_bgm_lead_phase + lead_f / SAMPLE_RATE, 1.0)
				var kick: float = sin(_kick_env * 16.0) * _kick_env * _kick_env * 0.85
				var hat: float = (randf() * 2.0 - 1.0) * _hat_env * 0.22
				var bass: float = (_bgm_phase * 2.0 - 1.0) * 0.32
				var lead_gate: float = 1.0 if (_bgm_step_idx % 4 == 0 or _bgm_step_idx % 4 == 2) else 0.25
				var lead: float = sin(_bgm_lead_phase * TAU) * 0.22 * lead_gate
				out_s = (kick + hat + bass + lead) * synth_amp
				_kick_env = maxf(0.0, _kick_env - 6.5 / SAMPLE_RATE)
				_hat_env = maxf(0.0, _hat_env - 22.0 / SAMPLE_RATE)
			_bgm_synth_playback.push_frame(Vector2(out_s, out_s))

	# Engine RPM synth
	if _engine_playback:
		var frames: int = _engine_playback.get_frames_available()
		var freq: float = 52.0 + _engine_rpm * 145.0 + (42.0 if _nitro_active else 0.0)
		var inc: float = freq / SAMPLE_RATE
		var amp: float = (0.14 if _nitro_active else 0.085) * sfx_vol if _engine_active else 0.0
		for i in range(frames):
			_engine_phase = fmod(_engine_phase + inc, 1.0)
			var saw: float = (_engine_phase * 2.0 - 1.0) * 0.65
			var sub: float = sin(_engine_phase * TAU * 0.5) * 0.35
			var sample: float = (saw + sub) * amp
			_engine_playback.push_frame(Vector2(sample, sample))

	# One-shot SFX synth (supports tonal sweeps + noise crunch for collisions!)
	if _sfx_playback:
		var s_frames: int = _sfx_playback.get_frames_available()
		for i in range(s_frames):
			var sample: float = 0.0
			if _tone_time < _tone_dur and _tone_dur > 0.001:
				var t: float = _tone_time / _tone_dur
				var cur_f: float = lerpf(_tone_freq, _tone_end_freq, t)
				var env: float = (1.0 - t)
				var tone: float = sin(_tone_time * TAU * cur_f) * (1.0 - _tone_noise)
				var noise: float = (randf() * 2.0 - 1.0) * _tone_noise
				sample = (tone + noise) * _tone_amp * env * sfx_vol
				_tone_time += 1.0 / SAMPLE_RATE
			_sfx_playback.push_frame(Vector2(sample, sample))


func _play_custom_or_tone(key: String, start_f: float, end_f: float, dur: float, amp: float, noise_mix: float = 0.0) -> void:
	var muted: bool = bool(SaveManager.data["settings"]["muted"])
	if muted:
		return
	if _custom_sfx.has(key):
		_sfx_file_player.stream = _custom_sfx[key] as AudioStream
		_sfx_file_player.volume_db = linear_to_db(maxf(0.01, float(SaveManager.data["settings"]["sfx_volume"])))
		_sfx_file_player.play()
		return
	_tone_freq = start_f
	_tone_end_freq = end_f
	_tone_dur = dur
	_tone_time = 0.0
	_tone_amp = amp
	_tone_noise = noise_mix


func set_driving_audio(active: bool, rpm_ratio: float, nitro: bool) -> void:
	_engine_active = active
	_engine_rpm = clampf(rpm_ratio, 0.0, 1.0)
	_nitro_active = nitro


func play_click() -> void:
	_play_custom_or_tone("click", 660.0, 990.0, 0.055, 0.16, 0.0)


func play_coin(combo: int = 1) -> void:
	var p: float = 780.0 + float(mini(combo, 12)) * 45.0
	_play_custom_or_tone("coin", p, p * 1.48, 0.11, 0.24, 0.0)


func play_jump() -> void:
	_play_custom_or_tone("jump", 240.0, 620.0, 0.16, 0.24, 0.0)


func play_slide() -> void:
	_play_custom_or_tone("slide", 290.0, 95.0, 0.18, 0.18, 0.22)


func play_powerup() -> void:
	_play_custom_or_tone("powerup", 520.0, 1240.0, 0.30, 0.28, 0.0)


func play_boost() -> void:
	_play_custom_or_tone("boost", 320.0, 1100.0, 0.28, 0.26, 0.18)


func play_stumble() -> void:
	_play_custom_or_tone("stumble", 180.0, 75.0, 0.20, 0.28, 0.45)


func play_crash() -> void:
	_play_custom_or_tone("crash", 160.0, 32.0, 0.38, 0.42, 0.65)


func play_victory() -> void:
	_play_custom_or_tone("victory", 440.0, 988.0, 0.48, 0.30, 0.0)
