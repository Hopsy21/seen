extends Node
## Plays the sounds prepared by tools/make_sounds.gd
var bank := load("res://baked/sounds.res")
var pool := []
var queue := []          # sounds waiting for their delay
var loops := {}
const PANS := [-0.7, -0.35, 0.0, 0.35, 0.7]

func _ready() -> void:
	for i in PANS.size():
		var b := "pan%d" % i
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			var fx := AudioEffectPanner.new()
			fx.pan = PANS[i]
			AudioServer.add_bus_effect(AudioServer.bus_count - 1, fx)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	loop("wind", 1.0)

func play(type: String, vol := 0.5, pan := 0.0, dur := 0.3, delay := 0.0) -> void:
	if type == "scream" and dur < 1.0: type = "scream_short"
	if delay > 0.0: queue.append([delay, type, vol, pan])
	else: _start(type, vol, pan)

func _start(type: String, vol: float, pan: float) -> void:
	var s: Array = bank.get_meta(type)
	for p in pool:
		if p.playing: continue
		p.stream = s[0]
		p.volume_db = linear_to_db(maxf(0.0001, vol * s[1]))
		p.pitch_scale = randf_range(0.94, 1.06)
		p.bus = "pan%d" % clampi(roundi((pan + 0.7) / 0.35), 0, 4)
		p.play()
		return

## A sound that keeps running; vol 0 stops it
func loop(type: String, vol: float, pitch := 1.0) -> void:
	if not loops.has(type):
		if vol <= 0.0: return
		loops[type] = AudioStreamPlayer.new()
		loops[type].stream = bank.get_meta(type)[0]
		add_child(loops[type])
	var p: AudioStreamPlayer = loops[type]
	p.volume_db = linear_to_db(maxf(0.0001, vol * bank.get_meta(type)[1]))
	p.pitch_scale = pitch
	if vol <= 0.0: p.stop()
	elif not p.playing: p.play()

func _process(d: float) -> void:
	for q in queue: q[0] -= d
	for q in queue:
		if q[0] <= 0.0: _start(q[1], q[2], q[3])
	queue = queue.filter(func(q): return q[0] > 0.0)
