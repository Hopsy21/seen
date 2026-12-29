extends RefCounted
## Every sound is generated here once and stored in baked/sounds.res; the game only plays them back.
const RATE := 22050.0
# name: length, loops
const LIST := {"wind": [9.0, true], "step": [0.3, false], "heart": [0.5, false], "bird": [0.14, false], "creak": [0.7, false], "slam": [0.35, false], "crunch": [0.5, false],
	"whisper": [2.5, false], "scream": [1.5, false], "scream_short": [0.8, false], "horn": [0.4, false], "shot": [0.9, false], "click": [0.1, false], "sting": [1.5, false], "static": [1.0, false],
	"siren": [6.0, true], "hum": [2.0, true], "tune": [12.8, true], "voice": [5.0, false], "crank": [2.4, false], "engine": [2.0, true], "crash": [1.4, false], "take": [0.25, false], "tear": [3.0, false], "boom": [2.2, false], "ring": [4.0, true], "geiger": [0.05, false]}
const NOTES := [64, 67, 71, 67, 63, 67, 71, 67, 62, 66, 69, 66, 59, 62, 66, 59]
var lp := 0.0
var ph := 0.0
var br := 0.0

func bake() -> Resource:
	var r := Resource.new()
	for k in LIST:
		lp = 0.0; ph = 0.0; br = 0.0
		seed(hash(k))
		var dur: float = LIST[k][0]
		var n := int(dur * RATE)
		var f := PackedFloat32Array(); f.resize(n)
		var peak := 0.01
		for i in n:
			f[i] = sample(k, i / RATE, dur)
			peak = maxf(peak, absf(f[i]))
		if LIST[k][1] and k == "wind":      # hide the seam of the loop
			for i in 11025: f[i] = lerpf(f[n - 11025 + i], f[i], i / 11025.0)
			n -= 11025
		var b := PackedByteArray(); b.resize(n * 2)
		for i in n: b.encode_s16(i * 2, int(f[i] / peak * 32000.0))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = int(RATE)
		w.data = b
		if LIST[k][1]:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = n
		r.set_meta(k, [w, peak])
	return r

func sample(type: String, t: float, dur: float) -> float:
	var n := randf() * 2.0 - 1.0
	var env := sin(PI * t / dur)
	match type:
		"wind":
			br = clampf(br + randf_range(-0.02, 0.02), -1.0, 1.0) * 0.998
			return br * 0.22 + sin(t * TAU * 46.0) * 0.03
		"step":
			lp += (n - lp) * 0.12
			return lp * exp(-t * 22.0) * 4.0
		"take":
			lp += (n - lp) * 0.3
			return lp * exp(-t * 18.0) + sin(t * TAU * 620.0) * exp(-t * 30.0) * 0.4
		"heart":
			return sin(t * TAU * 52.0) * (exp(-pow((t - 0.05) * 28.0, 2.0)) + 0.7 * exp(-pow((t - 0.27) * 24.0, 2.0))) * 1.6
		"bird":
			ph += (3300.0 + 900.0 * sin(t * 45.0)) / RATE
			return sin(ph * TAU) * env
		"creak":
			ph += (95.0 + 70.0 * sin(t * 5.5) + 25.0 * sin(t * 31.0)) / RATE
			lp += (pow(1.0 - fmod(ph, 1.0), 6.0) * (0.6 + 0.4 * n) - lp) * 0.45
			return lp * env * 0.8
		"slam":
			lp += (n - lp) * 0.2
			return (lp * 3.0 + sin(t * TAU * 70.0)) * exp(-t * 20.0)
		"crunch":
			lp += (n - lp) * 0.25
			return lp * (0.3 + absf(sin(t * 47.0) * sin(t * 113.0))) * exp(-t * 6.0) * 3.5
		"whisper":
			lp += (n - lp) * 0.35
			return (n - lp) * (0.5 + 0.5 * sin(t * 13.0) * sin(t * 2.7 + 1.0)) * env
		"scream", "scream_short":
			ph += (700.0 + sin(t * 40.0) * 150.0 - t * 250.0) / RATE
			return ((fmod(ph, 1.0) * 2.0 - 1.0) * 0.6 + n * 0.3) * env
		"horn":
			return (1.0 if fmod(t * 410.0, 1.0) < 0.5 else -1.0) * 0.4
		"shot":
			ph += (90.0 - t * 60.0) / RATE
			lp += (n - lp) * 0.5
			return lp * exp(-t * 9.0) * 1.3 + sin(ph * TAU) * exp(-t * 6.0) * 0.8
		"click": return n * exp(-t * 120.0)
		"sting":
			ph += (220.0 + t * 900.0) / RATE
			return ((1.0 if fmod(ph, 1.0) < 0.5 else -1.0) * 0.5 + n * 0.8) * exp(-t * 1.5)
		"static": return n * env
		"siren":      # old hand-cranked air raid siren, two rotors
			var f := 235.0 + 215.0 * (0.5 - 0.5 * cos(t * TAU / 6.0))
			ph += f / RATE
			var a := fmod(ph, 1.0) * 2.0 - 1.0
			var b := fmod(ph * 1.2, 1.0) * 2.0 - 1.0
			lp += (a * 0.6 + b * 0.5 - lp) * 0.35
			return lp * (0.75 + 0.25 * (0.5 - 0.5 * cos(t * TAU / 6.0)))
		"hum": return sin(t * TAU * 50.0) * 0.6 + sin(t * TAU * 100.0) * 0.4 + sin(t * TAU * 300.0) * 0.12
		"tune":       # a waltz box through a cracked loudspeaker
			var i := int(t / 0.8)
			var u := fmod(t, 0.8)
			var fr := 440.0 * pow(2.0, (NOTES[i % 16] - 69) / 12.0) * (1.0 + 0.006 * sin(t * 5.0))
			var s := sin(u * TAU * fr) * exp(-u * 3.0) + 0.4 * sin(u * TAU * fr * 2.01) * exp(-u * 5.0) + 0.2 * sin(u * TAU * fr * 4.03) * exp(-u * 9.0)
			return clampf(s * 1.6, -0.8, 0.8) + n * 0.05 * (1.0 + 2.0 * float(randf() < 0.002))
		"voice":      # somebody far away on the radio; the words are in the subtitles
			var syl := fmod(t * 4.3, 1.0)
			var talk := 1.0 if sin(t * 2.1) > -0.5 and t > 0.4 and t < 4.6 else 0.0
			var f0 := 118.0 + 22.0 * sin(t * 3.1) + 14.0 * sin(t * 7.7)
			ph += f0 / RATE
			var g := pow(1.0 - fmod(ph, 1.0), 4.0) - 0.2
			var f1 := 480.0 + 260.0 * sin(floorf(t * 4.3) * 2.4)
			lp += (g * (sin(t * TAU * f1) + 0.6 * sin(t * TAU * (1500.0 + 420.0 * sin(floorf(t * 4.3) * 5.1)))) - lp) * 0.5
			return lp * sin(PI * syl) * talk * 1.4 + n * (0.16 + 0.08 * sin(t * 1.7))
		"crank":
			var c := 0.5 + 0.5 * sin(t * TAU * 5.5)
			lp += (n - lp) * 0.2
			return (sin(t * TAU * (70.0 + 25.0 * c)) * 0.6 + lp * 1.2) * (0.4 + 0.6 * c) * minf(1.0, (dur - t) * 5.0)
		"engine":
			lp += (n - lp) * 0.12
			return (pow(1.0 - fmod(t * 42.0, 1.0), 3.0) - 0.25) * (0.8 + 0.2 * sin(t * TAU * 10.5)) + lp * 0.5
		"geiger": return n * exp(-t * 260.0) + sin(t * TAU * 1900.0) * exp(-t * 190.0) * 0.6
		"ring":       # ears that hurt: two high tones beating against each other
			return sin(t * TAU * 3150.0) * 0.6 + sin(t * TAU * 3157.0) * 0.5 + sin(t * TAU * 6300.0) * 0.15 + sin(t * TAU * 48.0) * 0.25
		"tear":       # sheet metal being ripped off a roof
			var y := 330.0 + 240.0 * sin(t * 2.3) + 130.0 * sin(t * 7.1)
			ph += y * (1.0 + 0.10 * lp) / RATE
			lp += (n - lp) * 0.3
			var grip := pow(0.5 + 0.5 * sin(t * TAU * (9.0 - t * 2.0)), 2.0)
			return (sin(ph * TAU) + 0.7 * sin(ph * TAU * 2.76) + 0.5 * sin(ph * TAU * 5.4) + lp * 2.2) * (0.25 + grip) * minf(t * 6.0, 1.0) * clampf((dur - t) * 1.6, 0.0, 1.0)
		"boom":       # something very heavy steps on the ground
			lp += (n - lp) * 0.04
			ph += (30.0 + 45.0 * exp(-t * 9.0)) / RATE
			return sin(ph * TAU) * exp(-t * 2.6) + 0.5 * sin(ph * TAU * 2.0) * exp(-t * 4.0) + lp * 3.0 * exp(-t * 2.2)
		"crash":
			lp += (n - lp) * 0.35
			return lp * exp(-t * 3.5) * 2.0 + sin(t * TAU * 1130.0) * exp(-t * 7.0) * 0.3 + sin(t * TAU * 60.0) * exp(-t * 9.0)
	return 0.0
