extends Node

# ==============================================================================
# 프로시저럴 동화풍 오르골 사운드 매니저 (외부 오디오 파일 없이 0KB로 맑은 오르골 합성!)
# ==============================================================================
const SAMPLE_RATE: float = 22050.0

var bgm_enabled: bool = true
var sfx_enabled: bool = true

var sfx_player: AudioStreamPlayer
var bgm_player: AudioStreamPlayer
var bgm_timer: float = 0.0
var bgm_step: int = 0

# 아련하고 따뜻한 동화풍 오르골 멜로디 (C장조 / A단조 왈츠 아르페지오, Hz)
const BGM_NOTES: Array[float] = [
	523.25, 659.25, 783.99, 1046.50, # C5 E5 G5 C6
	440.00, 523.25, 659.25, 880.00,  # A4 C5 E5 A5
	349.23, 440.00, 523.25, 698.46,  # F4 A4 C5 F5
	392.00, 493.88, 587.33, 783.99   # G4 B4 D5 G5
]


func _ready() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -8.0
	add_child(sfx_player)

	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = -18.0
	add_child(bgm_player)


func _process(delta: float) -> void:
	if not bgm_enabled:
		return
	bgm_timer += delta
	if bgm_timer >= 0.72:
		bgm_timer = 0.0
		var freq: float = BGM_NOTES[bgm_step % BGM_NOTES.size()]
		bgm_step += 1
		_play_tone(bgm_player, [freq], 0.62, 0.25)


func toggle_bgm() -> bool:
	bgm_enabled = not bgm_enabled
	if not bgm_enabled and bgm_player.playing:
		bgm_player.stop()
	return bgm_enabled


func play_click() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [880.0], 0.07, 0.35)


func play_item() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [659.25, 880.0, 1174.66], 0.11, 0.4)


func play_success() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [523.25, 659.25, 783.99, 1046.50], 0.12, 0.45)


func play_locked() -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [220.0, 196.0], 0.1, 0.35)


func play_note(freq: float, dur: float = 0.25) -> void:
	if not sfx_enabled:
		return
	_play_tone(sfx_player, [freq], dur, 0.42)


func _play_tone(player: AudioStreamPlayer, freqs: Array[float], note_dur: float, amp: float) -> void:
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
			var prog := float(i) / float(max(1, per_note))
			# 오르골 특유의 빠른 어택 + 부드러운 지수 감쇠 엔벨로프
			var env := minf(1.0, prog * 24.0) * exp(-prog * 4.5)
			var sample_f := (sin(TAU * f * t) * 0.72 + sin(TAU * f * 2.0 * t) * 0.22 + sin(TAU * f * 3.0 * t) * 0.06) * env * amp
			var s16 := clampi(int(sample_f * 32767.0), -32768, 32767)
			data[write_idx * 2] = s16 & 0xFF
			data[write_idx * 2 + 1] = (s16 >> 8) & 0xFF
			write_idx += 1

	wav.data = data
	player.stream = wav
	player.play()
