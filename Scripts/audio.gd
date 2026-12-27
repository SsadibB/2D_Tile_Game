extends Node
## Project sound effects, synthesised extras and the music track.

const RATE := 22050
var sounds := {}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var last_played := {}
var music: AudioStreamPlayer
var sfx_volume := 0.8
var music_volume := 0.6


func _ready() -> void:
	for n in ["coin", "explosion", "hurt", "jump", "power_up", "tap"]:
		sounds[n] = load("res://Sprites/sounds/%s.wav" % n)
	sounds.swing = _synth(0.18, func(t): return (randf() * 2.0 - 1.0) * sin(PI * t / 0.18) * 0.35)
	sounds.hit = _synth(0.14, func(t): return (signf(sin(TAU * (260.0 - t * 900.0) * t)) * 0.4 + randf() * 0.3) * exp(-t * 22.0))
	sounds.clink = _synth(0.2, func(t): return sin(TAU * 1900.0 * t) * exp(-t * 25.0) * 0.5)
	sounds.dash = _synth(0.22, func(t): return (randf() * 2.0 - 1.0) * exp(-t * 14.0) * 0.4)
	sounds.fire = _synth(0.4, func(t): return (randf() - 0.5 + sin(TAU * 90.0 * t) * 0.4) * exp(-t * 7.0) * 0.8)
	sounds.slam = _synth(0.5, func(t): return (sin(TAU * (90.0 - t * 80.0) * t) + (randf() - 0.5) * 0.6) * exp(-t * 7.0) * 0.8)
	sounds.wrong = _synth(0.4, func(t): return signf(sin(TAU * (160.0 - t * 120.0) * t)) * 0.22)
	sounds.solve = _synth(0.9, func(t): return sin(TAU * [523.0, 659.0, 784.0, 1046.0][mini(int(t / 0.12), 3)] * t) * 0.35 * exp(-maxf(0.0, t - 0.4) * 5.0))
	for i in 5:
		var f: float = [392.0, 494.0, 587.0, 698.0, 880.0][i]
		sounds["note%d" % i] = _synth(0.7, func(t): return (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * exp(-t * 5.0) * 0.4)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	var track: AudioStreamMP3 = load("res://Sprites/music/time_for_adventure.mp3")
	track.loop = true
	music = AudioStreamPlayer.new()
	music.stream = track
	add_child(music)
	apply_volume()
	music.play()


func apply_volume() -> void:
	music.volume_db = linear_to_db(maxf(0.0001, music_volume * 0.6))


func _synth(seconds: float, wave: Callable) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(clampf(wave.call(float(i) / RATE), -1.0, 1.0) * 32000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	return s


func play(n: String) -> void:
	var now := Time.get_ticks_msec()
	if not sounds.has(n) or now - last_played.get(n, -1000) < 60 or sfx_volume <= 0.0:
		return
	last_played[n] = now
	var p := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	p.stream = sounds[n]
	p.volume_db = linear_to_db(sfx_volume * 0.6)
	p.play()
