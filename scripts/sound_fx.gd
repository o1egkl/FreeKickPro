class_name SoundFx

var _whistle: AudioStreamPlayer
var _kick: AudioStreamPlayer
var _cheer: AudioStreamPlayer
var _miss: AudioStreamPlayer

func setup(parent: Node) -> void:
	_whistle = _make_player(parent, _gen_whistle(), -8.0)
	_kick = _make_player(parent, _gen_kick(), -3.0)
	_cheer = _make_player(parent, _gen_crowd_cheer(), -5.0)
	_miss = _make_player(parent, _gen_crowd_groan(), -8.0)

func play_whistle() -> void:
	if _whistle != null and _whistle.stream != null:
		_whistle.play()

func play_kick() -> void:
	if _kick != null and _kick.stream != null:
		_kick.play()

func play_goal_cheer() -> void:
	if _cheer != null and _cheer.stream != null:
		_cheer.play()

func play_miss() -> void:
	if _miss != null and _miss.stream != null:
		_miss.play()

func _make_player(parent: Node, stream: AudioStreamWAV, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	parent.add_child(p)
	return p

func _gen_kick() -> AudioStreamWAV:
	var sr := 22050
	var dur := 0.22
	var n := int(sr * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * 28.0)
		var freq: float = lerpf(155.0, 46.0, minf(t * 14.0, 1.0))
		var thud: float = sin(TAU * freq * t) * 0.8 + rng.randf_range(-0.25, 0.25) * exp(-t * 55.0)
		var sample := clampi(int(thud * env * 28000.0), -32767, 32767)
		data.encode_s16(i * 2, sample)
	return _wav_from_pcm16(data, sr)

func _gen_whistle() -> AudioStreamWAV:
	var sr := 22050
	var dur := 0.28
	var n := int(sr * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = minf(t / 0.02, 1.0) * minf((dur - t) / 0.05, 1.0)
		var pea: float = 0.8 + 0.2 * sin(TAU * 42.0 * t)
		var tone: float = (sin(TAU * 2850.0 * t) * 0.65 + sin(TAU * 3120.0 * t) * 0.35) * pea
		var sample := clampi(int(tone * env * 18000.0), -32767, 32767)
		data.encode_s16(i * 2, sample)
	return _wav_from_pcm16(data, sr)

func _gen_crowd_cheer() -> AudioStreamWAV:
	var sr := 22050
	var dur := 1.8
	var n := int(sr * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = minf(t / 0.18, 1.0) * exp(-maxf(0.0, t - 0.5) * 1.4)
		var noise: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.86 + noise * 0.14
		var roar: float = lp * 2.2 + sin(TAU * 190.0 * t) * 0.08
		var sample := clampi(int(roar * env * 24000.0), -32767, 32767)
		data.encode_s16(i * 2, sample)
	return _wav_from_pcm16(data, sr)

func _gen_crowd_groan() -> AudioStreamWAV:
	var sr := 22050
	var dur := 0.9
	var n := int(sr * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = minf(t / 0.15, 1.0) * exp(-t * 2.2)
		lp = lp * 0.91 + rng.randf_range(-1.0, 1.0) * 0.09
		var sample := clampi(int(lp * 2.1 * env * 18000.0), -32767, 32767)
		data.encode_s16(i * 2, sample)
	return _wav_from_pcm16(data, sr)

func _wav_from_pcm16(pcm: PackedByteArray, mix_rate: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = pcm
	return wav
