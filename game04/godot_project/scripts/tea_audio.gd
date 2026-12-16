extends Node

const SAMPLE_RATE: float = 22050.0

var bgm_enabled: bool = true
var sfx_enabled: bool = true

var sfx_player: AudioStreamPlayer
var bgm_player: AudioStreamPlayer
var rain_player: AudioStreamPlayer
var bgm_timer: float = 0.0
var bgm_step: int = 0

# 아련하고 따뜻한 심야 재즈/오르골 아르페지오
const BGM_NOTES: Array[float] = [
	392.00, 493.88, 587.33, 739.99, # Gmaj7
	329.63, 392.00, 493.88, 659.25, # Em7
	440.00, 523.25, 659.25, 783.99, # Am7
	349.23, 440.00, 523.25, 659.25  # Fmaj7
]


func _ready() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -7.0
	add_child(sfx_player)

	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = -17.0
	add_child(bgm_player)

	rain_player = AudioStreamPlayer.new()
	rain_player.volume_db = -26.0
	add_child(rain_player)
	_start_rain_loop()


func _start_rain_loop() -> void:
	var samples := int(SAMPLE_RATE * 1.5)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(SAMPLE_RATE)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = samples

	var data := PackedByteArray()
	data.resize(samples * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4049
	var lp := 0.0
	for i in range(samples):
		# 부드러운 저역통과 빗소리 화이트노이즈
		lp = lp * 0.86 + rng.randf_range(-1.0, 1.0) * 0.14
		var v := clampi(int(lp * 0.35 * 32767.0), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	wav.data = data
	rain_player.stream = wav
	if bgm_enabled:
		rain_player.play()


func _process(delta: float) -> void:
	if not bgm_enabled:
		return
	bgm_timer += delta
	if bgm_timer >= 0.78:
		bgm_timer = 0.0
		var freq: float = BGM_NOTES[bgm_step % BGM_NOTES.size()]
		bgm_step += 1
		_play_tone(bgm_player, [freq], 0.65, 0.24)


func toggle_bgm() -> bool:
	bgm_enabled = not bgm_enabled
	if not bgm_enabled:
		if bgm_player.playing:
			bgm_player.stop()
		if rain_player.playing:
			rain_player.stop()
	else:
		if rain_player.stream != null and not rain_player.playing:
			rain_player.play()
	return bgm_enabled


func play_click() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [784.0], 0.06, 0.32)


func play_bell() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [880.0, 1174.66], 0.18, 0.42)


func play_pour() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [392.0, 440.0, 493.88, 523.25], 0.09, 0.34)


func play_cup() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [587.33, 440.0], 0.08, 0.36)


func play_success() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [523.25, 659.25, 783.99, 1046.50], 0.12, 0.45)


func play_weird() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [440.0, 415.30, 392.0], 0.12, 0.35)


func _play_tone(player: AudioStreamPlayer, freqs: Array[float], note_dur: float, amp: float) -> void:
	var total_samples := int(SAMPLE_RATE * note_dur * float(freqs.size()))
	if total_samples <= 0:
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total_samples * 2)

	var per_note := int(SAMPLE_RATE * note_dur)
	var write_idx := 0
	for f in freqs:
		for i in range(per_note):
			if write_idx >= total_samples:
				break
			var t := float(i) / SAMPLE_RATE
			var prog := float(i) / float(maxi(1, per_note))
			var env := minf(1.0, prog * 22.0) * exp(-prog * 4.2)
			var sample_f := (sin(TAU * f * t) * 0.72 + sin(TAU * f * 2.0 * t) * 0.22 + sin(TAU * f * 3.0 * t) * 0.06) * env * amp
			var s_int := clampi(int(sample_f * 32767.0), -32767, 32767)
			data[write_idx * 2] = s_int & 0xFF
			data[write_idx * 2 + 1] = (s_int >> 8) & 0xFF
			write_idx += 1

	wav.data = data
	player.stream = wav
	player.play()
