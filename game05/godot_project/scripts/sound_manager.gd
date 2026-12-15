extends Node

# ==============================================================================
# 프로시저럴 칼림바 / 물방울 / 유리병 공명 사운드 매니저 (0KB 합성 오디오)
# - 펜타토닉 5음계(C-D-E-G-A) 연쇄 진화 음계 상승
# ==============================================================================
const SAMPLE_RATE: float = 22050.0

# C5, D5, E5, G5, A5, C6, D6, E6
const PENTATONIC_HZ: Array[float] = [
	523.25, 587.33, 659.25, 783.99,
	880.00, 1046.50, 1174.66, 1318.51
]

# 잔잔한 공방 밤하늘 칼림바 BGM 루프
const BGM_NOTES: Array[float] = [
	392.00, 523.25, 659.25, 783.99,
	349.23, 440.00, 523.25, 659.25,
	329.63, 392.00, 523.25, 659.25,
	293.66, 392.00, 493.88, 587.33
]

var bgm_enabled: bool = true
var sfx_enabled: bool = true

var sfx_pool: Array[AudioStreamPlayer] = []
var pool_idx: int = 0
var bgm_player: AudioStreamPlayer
var bgm_timer: float = 0.0
var bgm_step: int = 0


func _ready() -> void:
	for _i in range(4):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		sfx_pool.append(p)

	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = -21.0
	add_child(bgm_player)


func _process(delta: float) -> void:
	if not bgm_enabled:
		return
	bgm_timer += delta
	if bgm_timer >= 0.85:
		bgm_timer = 0.0
		var freq: float = BGM_NOTES[bgm_step % BGM_NOTES.size()]
		bgm_step += 1
		_play_kalimba_stream(bgm_player, [freq], 0.72, 0.22)


func toggle_bgm() -> bool:
	bgm_enabled = not bgm_enabled
	if not bgm_enabled and bgm_player.playing:
		bgm_player.stop()
	return bgm_enabled


func _next_sfx_player() -> AudioStreamPlayer:
	var p := sfx_pool[pool_idx % sfx_pool.size()]
	pool_idx += 1
	return p


func play_click() -> void:
	if not sfx_enabled:
		return
	_play_kalimba_stream(_next_sfx_player(), [880.0], 0.07, 0.30)


func play_glass_tap() -> void:
	if not sfx_enabled:
		return
	_play_kalimba_stream(_next_sfx_player(), [1318.51, 1567.98], 0.09, 0.28)


func play_water_plop() -> void:
	if not sfx_enabled:
		return
	var p := _next_sfx_player()
	var dur := 0.14
	var total := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0
	for i in range(total):
		var prog := float(i) / float(total)
		var f := lerpf(420.0, 960.0, prog * prog)
		phase += TAU * f / SAMPLE_RATE
		var env := minf(1.0, prog * 30.0) * exp(-prog * 8.0)
		var s := sin(phase) * env * 0.45
		var s16 := clampi(int(s * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(SAMPLE_RATE)
	wav.data = data
	p.stream = wav
	p.play()


func play_kalimba(combo_step: int = 0) -> void:
	if not sfx_enabled:
		return
	var idx := clampi(combo_step, 0, PENTATONIC_HZ.size() - 1)
	var freq := PENTATONIC_HZ[idx]
	_play_kalimba_stream(_next_sfx_player(), [freq], 0.24, 0.42)


func play_spirit_chime() -> void:
	if not sfx_enabled:
		return
	_play_kalimba_stream(_next_sfx_player(), [523.25, 659.25, 783.99, 1174.66], 0.11, 0.42)


func play_bottle_complete() -> void:
	if not sfx_enabled:
		return
	_play_kalimba_stream(_next_sfx_player(), [523.25, 587.33, 659.25, 783.99, 1046.50], 0.13, 0.46)


func play_undo() -> void:
	if not sfx_enabled:
		return
	_play_kalimba_stream(_next_sfx_player(), [659.25, 523.25], 0.09, 0.30)


func play_locked() -> void:
	if not sfx_enabled:
		return
	_play_kalimba_stream(_next_sfx_player(), [246.94, 220.0], 0.09, 0.30)


func _play_kalimba_stream(player: AudioStreamPlayer, freqs: Array[float], note_dur: float, amp: float) -> void:
	var total_samples := int(SAMPLE_RATE * note_dur * float(freqs.size()))
	if total_samples <= 0:
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(SAMPLE_RATE)
	wav.stereo = false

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
			# 칼림바/마림바 특유의 따뜻한 목재 톤(1배음 + 부드러운 2배음 + 미세 타격감)
			var env := minf(1.0, prog * 28.0) * exp(-prog * 5.2)
			var sample_f := (
				sin(TAU * f * t) * 0.76
				+ sin(TAU * f * 2.0 * t) * 0.19
				+ sin(TAU * f * 3.0 * t) * 0.05
			) * env * amp
			var s16 := clampi(int(sample_f * 32767.0), -32768, 32767)
			data[write_idx * 2] = s16 & 0xFF
			data[write_idx * 2 + 1] = (s16 >> 8) & 0xFF
			write_idx += 1

	wav.data = data
	player.stream = wav
	player.play()
