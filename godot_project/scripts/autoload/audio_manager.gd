extends Node

# Procedural zero-dependency AudioStreamGenerator synthesizer for Android 60 FPS
# Generates RPM-scaled engine purr, coin chimes, jump/slide cues, nitro roar, and crash impacts.

var _sfx_player: AudioStreamPlayer
var _sfx_playback: AudioStreamGeneratorPlayback
var _engine_player: AudioStreamPlayer
var _engine_playback: AudioStreamGeneratorPlayback

var _engine_phase: float = 0.0
var _engine_rpm: float = 0.0
var _engine_active: bool = false
var _nitro_active: bool = false

var _tone_freq: float = 0.0
var _tone_end_freq: float = 0.0
var _tone_time: float = 0.0
var _tone_dur: float = 0.0
var _tone_amp: float = 0.0

const SAMPLE_RATE := 22050.0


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


func _process(_delta: float) -> void:
	var muted: bool = bool(SaveManager.data["settings"]["muted"])
	var sfx_vol: float = 0.0 if muted else float(SaveManager.data["settings"]["sfx_volume"])

	# Fill engine buffer
	if _engine_playback:
		var frames: int = _engine_playback.get_frames_available()
		var freq: float = 52.0 + _engine_rpm * 140.0 + (38.0 if _nitro_active else 0.0)
		var inc: float = freq / SAMPLE_RATE
		var amp: float = (0.14 if _nitro_active else 0.09) * sfx_vol if _engine_active else 0.0
		for i in range(frames):
			_engine_phase = fmod(_engine_phase + inc, 1.0)
			var saw: float = (_engine_phase * 2.0 - 1.0) * 0.65
			var sub: float = sin(_engine_phase * TAU * 0.5) * 0.35
			var sample: float = (saw + sub) * amp
			_engine_playback.push_frame(Vector2(sample, sample))

	# Fill one-shot SFX buffer
	if _sfx_playback:
		var frames: int = _sfx_playback.get_frames_available()
		for i in range(frames):
			var sample: float = 0.0
			if _tone_time < _tone_dur and _tone_dur > 0.001:
				var t: float = _tone_time / _tone_dur
				var cur_f: float = lerpf(_tone_freq, _tone_end_freq, t)
				sample = sin(_tone_time * TAU * cur_f) * _tone_amp * (1.0 - t) * sfx_vol
				_tone_time += 1.0 / SAMPLE_RATE
			_sfx_playback.push_frame(Vector2(sample, sample))


func set_driving_audio(active: bool, rpm_ratio: float, nitro: bool) -> void:
	_engine_active = active
	_engine_rpm = clampf(rpm_ratio, 0.0, 1.0)
	_nitro_active = nitro


func _trigger_tone(start_f: float, end_f: float, dur: float, amp: float) -> void:
	_tone_freq = start_f
	_tone_end_freq = end_f
	_tone_dur = dur
	_tone_time = 0.0
	_tone_amp = amp


func play_coin(combo: int = 1) -> void:
	var p: float = 740.0 + float(mini(combo, 12)) * 42.0
	_trigger_tone(p, p * 1.45, 0.12, 0.22)


func play_jump() -> void:
	_trigger_tone(220.0, 520.0, 0.15, 0.22)


func play_slide() -> void:
	_trigger_tone(260.0, 90.0, 0.18, 0.16)


func play_powerup() -> void:
	_trigger_tone(520.0, 1120.0, 0.28, 0.25)


func play_crash() -> void:
	_trigger_tone(170.0, 35.0, 0.34, 0.35)


func play_victory() -> void:
	_trigger_tone(440.0, 880.0, 0.45, 0.28)
