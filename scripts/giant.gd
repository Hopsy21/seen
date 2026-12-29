extends Node3D
## Siren Head. Stands among the siren poles without moving, walks around, howls, hunts.
## Walls and roofs hide you. The ground shakes and the ears hurt more and more as he comes closer.
const MOUTH := Vector3(0.972, 0.854, 0.591)      # opening of the big horn, measured from the head bone
const AXIS := Vector3(0.885, -0.059, 0.462)
## What he says. Voices he has stolen, played through the horns.
const WORDS := {
	"lure": ["counting_one_five", "counting_six_ten", "counting_short", "calling_help", "help_me", "hello", "come_here", "repeat_broadcast", "seek_shelter", "stay_inside"],
	"found": ["i_see_you", "found_you"],
	"chase": ["scream_short", "laugh", "scream"],
	"search": ["searching", "where_are_you", "come_here", "hello"],
	"lost": ["laugh", "stay_inside", "counting_short"],
	"whisper": ["whisper_behind_you", "whisper_dont_move"],
}
var voice: AudioStreamPlayer3D      # in his head
var breath: AudioStreamPlayer3D     # right behind your back
var clips := {}
var said := ""
var talk_t := 14.0
var main
var player
var anim: AnimationPlayer
var skel: Skeleton3D
var state := "off"
var t := 0.0
var goal := Vector2.ZERO
var last := Vector2.ZERO      # where he last knew you were
var unseen := 0.0
var step_t := 0.0
var speed := 0.0
var stuck := 0.0
var ghost := 0.0
var howl := 0.0               # how loud the siren is now
var near := 0.0               # 0 far away, 1 right above you

func _ready() -> void:
	var n: Node3D = load("res://models/siren_head.glb").instantiate()
	add_child(n)
	anim = n.find_children("*", "AnimationPlayer", true, false)[0]
	skel = n.find_children("*", "Skeleton3D", true, false)[0]
	for a in ["idle", "walk", "turn"]: anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	visible = false
	for set_ in WORDS.values(): for w in set_: clips[w] = load("res://sounds/siren_head/%s.mp3" % w)
	clips["scream_long"] = load("res://sounds/siren_head/scream_long.mp3")
	voice = AudioStreamPlayer3D.new()
	voice.unit_size = 26.0
	voice.max_distance = 260.0
	voice.position = Vector3(0, 10.4, 0)
	add_child(voice)
	breath = AudioStreamPlayer3D.new()
	breath.unit_size = 3.0
	breath.top_level = true
	add_child(breath)

func talking() -> bool: return voice.playing

func hush() -> void:
	voice.stop()
	breath.stop()

## kind = a list in WORDS or the name of one clip. Never the same clip twice in a row.
func speak(kind: String, cut := false) -> void:
	if voice.playing and not cut: return
	var list: Array = WORDS.get(kind, [kind]).filter(func(w): return w != said)
	if list.is_empty(): return
	said = list.pick_random()
	if kind == "whisper":
		breath.global_position = player.cam.global_position + player.global_basis.z * 1.6 + player.global_basis.x * randf_range(-0.8, 0.8)
		breath.stream = clips[said]
		breath.play()
		return
	voice.stream = clips[said]
	voice.pitch_scale = randf_range(0.94, 1.0)
	voice.play()

func _talk(d: float, dist: float) -> void:
	voice.volume_db = move_toward(voice.volume_db, -7.0 if main.indoors else 0.0, d * 20.0)
	talk_t -= d
	if talk_t > 0.0 or voice.playing: return
	match state:
		"still", "roam", "look":
			if dist < 60.0 and randf() < 0.3: speak("whisper")
			else: speak("lure")
			talk_t = randf_range(16.0, 32.0)
		"chase":
			speak("chase")
			talk_t = randf_range(6.0, 10.0)
		"search":
			speak("search")
			talk_t = randf_range(5.0, 7.0)

func set_state(s: String) -> void:
	var before := state
	state = s
	t = 0.0
	match s:
		"off": hush()
		"chase":
			if before == "howl": speak("found", true)
			talk_t = 7.0
		"search": talk_t = 1.0
		"roam":
			if before == "search":
				speak("lost")
				talk_t = 20.0
	visible = s != "off"
	match s:
		"still":      # not even breathing
			anim.play("idle")
			anim.seek(0.0, true)
			anim.pause()
			speed = 0.0
		"roam", "chase", "search": anim.play("walk", 0.5)
		"howl":
			anim.play("howl", 0.3)
			speed = 0.0
		"look":
			anim.play("turn", 0.6)
			speed = 0.0
		"grab": anim.play("grab", 0.15)

func flat() -> Vector2: return Vector2(global_position.x, global_position.z)
func you() -> Vector2: return Vector2(player.global_position.x, player.global_position.z)

## Take a place among the poles, not too close to the player and not in front of the eyes
func hide_among_poles() -> void:
	var best := Vector2.ZERO
	var far := -1e9
	for p in main.camp.STILL:
		var d: float = p.distance_to(you())
		var score: float = -absf(d - 75.0) - (200.0 if d < 45.0 else 0.0) + randf() * 25.0
		if score > far:
			far = score
			best = p
	global_position = main.terrain.at(best)
	rotation.y = randf() * TAU
	set_state("still")

func hear(p: Vector3) -> void:
	if state in ["grab", "off"]: return
	last = Vector2(p.x, p.z)
	set_state("howl")

func sees() -> bool:
	var lv: Dictionary = main.quest.level
	var d := flat().distance_to(you())
	if d > lv["sight"] * (2.6 if player.light.visible else 1.8): return false
	var head := global_position + Vector3(0, 10.4, 0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head, player.cam.global_position, 0xFFFFFFFF, [player.get_rid()]))
	return hit.is_empty()

func _physics_process(d: float) -> void:
	near = 0.0
	if state == "off": return
	t += d
	var dist := flat().distance_to(you())
	near = pow(clampf(1.0 - (dist - 5.0) / 60.0, 0.0, 1.0), 1.6)
	if state == "grab": return
	if main.busy:
		howl = move_toward(howl, 0.0, d)
		return
	_talk(d, dist)
	var hunts: bool = main.quest.level["hunts"]
	var loud: bool = Vector2(player.velocity.x, player.velocity.z).length() > 5.0 and dist < main.quest.level["sight"] * 1.5 and not main.indoors
	howl = move_toward(howl, {"howl": 1.0, "chase": 0.55, "search": 0.15}.get(state, 0.0), d * 0.8)
	match state:
		"still":
			if dist < 24.0 and (sees() or loud): hear(player.global_position)
			elif t > main.quest.level["wait"][1]: wander()
		"roam":
			walk_to(goal, 2.6, d)
			if hunts and (sees() or loud): hear(player.global_position)
			elif flat().distance_to(goal) < 4.0:
				if randf() < 0.45: hide_here()
				else: set_state("look")
		"look":
			if hunts and sees(): hear(player.global_position)
			elif t > 7.0: wander()
		"howl":      # everybody must hear that he has found you
			turn_to(last, d)
			if t > 4.2:
				unseen = 0.0
				if hunts: set_state("chase")
				else: wander()
		"chase":
			if sees():
				unseen = 0.0
				last = you()
			else: unseen += d
			walk_to(last, main.quest.level["speed"], d)
			if dist < 4.0 and unseen < 0.5: main.caught()
			elif unseen > 5.0 or (unseen > 1.0 and flat().distance_to(last) < 4.5): set_state("search")
		"search":      # stands over the house and listens
			if t < 5.0: walk_to(last + Vector2.from_angle(t * 0.6) * 7.0, 2.2, d)
			elif anim.current_animation != "turn": anim.play("turn", 0.6)
			if t > 1.0 and sees(): set_state("chase")
			elif t > 13.0: wander()

func hide_here() -> void:
	set_state("still")

func wander() -> void:
	var places: Array = main.terrain.places
	var c := []
	for p in places: c.append(p["p"])
	for p in main.camp.STILL: c.append(p)
	c.sort_custom(func(a, b): return a.distance_to(you()) < b.distance_to(you()))
	goal = c[randi() % 6]      # stays in the part of the map where you are
	set_state("roam")

func turn_to(p: Vector2, d: float) -> void:
	var v := p - flat()
	if v.length() > 0.3: rotation.y = lerp_angle(rotation.y, atan2(v.x, v.y), minf(1.0, d * 2.2))

func walk_to(p: Vector2, v: float, d: float) -> void:
	var me := flat()
	var dir := (p - me).normalized()
	ghost = maxf(0.0, ghost - d)
	if ghost <= 0.0:
		for s in main.camp.solids:      # walk around buildings
			var off: Vector2 = me - s[0]
			var gap: float = off.length() - s[1] - 1.6
			if gap < 5.0 and off.dot(dir) < 0.0 and s[0].distance_to(p) > s[1]:
				var side := off.orthogonal().normalized()
				if side.dot(dir) < 0.0: side = -side
				dir = dir.lerp(side + off.normalized() * clampf(0.6 - gap * 0.3, 0.0, 1.0), clampf(1.0 - gap / 5.0, 0.0, 1.0)).normalized()
	speed = move_toward(speed, v, d * 3.0)
	var to := me + dir * speed * d
	if to.distance_to(p) > me.distance_to(p) - 0.2 * speed * d: stuck += d
	else: stuck = maxf(0.0, stuck - d)
	if stuck > 4.0:      # tall enough to step over it
		stuck = 0.0
		ghost = 3.0
	global_position = Vector3(to.x, lerpf(global_position.y, main.terrain.height(to.x, to.y), minf(1.0, d * 6.0)), to.y)
	turn_to(me + dir * 5.0, d)
	anim.speed_scale = clampf(speed / 2.9, 0.4, 2.6)
	step_t += d * anim.speed_scale
	if step_t > 1.5:      # half of the walk cycle: a foot lands
		step_t = 0.0
		var k: float = pow(clampf(1.0 - me.distance_to(you()) / 95.0, 0.0, 1.0), 1.4)
		if k > 0.01:
			var side3: Vector3 = player.global_basis.x
			main.audio.play("boom", k, clampf(side3.dot((global_position - player.global_position).normalized()), -0.7, 0.7))
			player.shake = maxf(player.shake, 1.1 * k)

## Opening of the horn and the direction it points to, in the world
func horn() -> Array:
	var x := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("head"))
	return [x * MOUTH, (x.basis * AXIS).normalized()]
