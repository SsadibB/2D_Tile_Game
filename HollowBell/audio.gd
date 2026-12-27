extends Node
## Sound effects from the project plus synthesised horror ambience.

const RATE := 22050
var sounds := {}
var drone: AudioStreamPlayer
var heart: AudioStreamPlayer
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var last_played := {}


func _ready() -> void:
	for n in ["coin", "explosion", "hurt", "jump", "power_up", "tap"]:
		sounds[n] = load("res://Sprites/sounds/%s.wav" % n)
	sounds.swing = _synth(0.14, func(t): return (randf() - 0.5) * sin(PI * t / 0.14) * 0.7)
	sounds.hit = _synth(0.16, func(t): return (sin(TAU * 140.0 * t) + (randf() - 0.5)) * exp(-t * 25.0) * 0.6)
	sounds.gem = _synth(0.6, func(t): return _bell(t, 1320.0 if t < 0.12 else 1760.0))
	sounds.bolt = _synth(0.3, func(t): return sin(TAU * (500.0 + t * 2000.0) * t) * exp(-t * 8.0) * 0.4)
	sounds.bell1 = _synth(2.0, func(t): return _bell(t, 660.0))
	sounds.bell2 = _synth(2.2, func(t): return _bell(t, 440.0))
	sounds.bell3 = _synth(2.6, func(t): return _bell(t, 294.0))
	sounds.toll = _synth(4.0, func(t): return _bell(t, 98.0))
	sounds.flare = _synth(0.5, func(t): return (randf() * 2.0 - 1.0) * exp(-t * 9.0) * 0.5)
	sounds.sting = _synth(0.9, func(t): return (fmod(t * (900.0 - t * 500.0), 1.0) - 0.5 + (randf() - 0.5) * 0.6) * exp(-t * 4.0) * 0.6)
	sounds.thunder = _synth(2.5, func(t): return (randf() - 0.5) * (sin(TAU * 31.0 * t) + 1.0) * exp(-t * 1.6) * 0.8)
	sounds.whisper = _synth(1.8, func(t): return (randf() - 0.5) * sin(PI * t / 1.8) * absf(sin(t * 17.0)) * 0.25)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	drone = AudioStreamPlayer.new()
	# Whole numbers of cycles so the loop has no click.
	drone.stream = _synth(8.0, func(t): return 0.16 * sin(TAU * 55.0 * t) + 0.12 * sin(TAU * 58.25 * t) + 0.05 * sin(TAU * 110.5 * t) * sin(TAU * 0.25 * t) + (randf() - 0.5) * 0.025, true)
	drone.volume_db = -6.0
	add_child(drone)
	drone.play()
	heart = AudioStreamPlayer.new()
	heart.stream = _synth(1.0, func(t): return sin(TAU * 50.0 * t) * (exp(-t * 18.0) + (exp(-(t - 0.28) * 18.0) if t > 0.28 else 0.0)) * 0.8, true)
	heart.volume_db = -60.0
	add_child(heart)
	heart.play()


func _bell(t: float, f: float) -> float:
	return (sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.76 * t) + 0.25 * sin(TAU * f * 5.4 * t)) * exp(-t * 1.8) * 0.35


func _synth(seconds: float, wave: Callable, loop := false) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(clampf(wave.call(float(i) / RATE), -1.0, 1.0) * 32000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = count
	return s


func play(n: String) -> void:
	var now := Time.get_ticks_msec()
	if not sounds.has(n) or now - last_played.get(n, -1000) < 120:
		return
	last_played[n] = now
	var p := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	p.stream = sounds[n]
	p.volume_db = -8.0
	p.play()


## 0 = calm, 1 = terrified.
func set_fear(amount: float) -> void:
	heart.volume_db = -60.0 if amount < 0.15 else lerpf(-20.0, 2.0, amount)
	heart.pitch_scale = 1.0 + amount * 0.7


## Each land hums at its own pitch.
func set_tone(pitch: float) -> void:
	drone.pitch_scale = pitch
