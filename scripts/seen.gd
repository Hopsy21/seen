extends Node3D
## SEEN. Lives in the cave, hunts in the forest at night.
## Animations: idle, stare, walk, run, scream, eat
var player: Node3D
var anim: AnimationPlayer
var glow: OmniLight3D
var t := 0.0

func _ready() -> void:
	var m: Node3D = preload("res://models/seen.glb").instantiate()
	add_child(m)
	anim = m.find_children("*", "AnimationPlayer", true, false)[0]
	for a in ["idle", "stare", "walk", "run", "eat"]:
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	anim.play("idle")
	graph = main.CaveScript.new(main.terrain).graph()
	goal = global_position
	set_state("away")
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var head := BoneAttachment3D.new()
	sk.add_child(head)
	head.bone_name = "head"
	# soft halo around each eye, so they show from far away in the dark
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 0.12, 0.05, 0.55))
	g.gradient.set_color(1, Color(1, 0.0, 0.0, 0.0))
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.disable_fog = true
	hm.albedo_texture = g
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.3)
	q.material = hm
	for p in [Vector3(0.066, 0.28, 0.19), Vector3(-0.062, 0.242, 0.19)]:     # eyes, relative to the head bone
		var h := MeshInstance3D.new()
		h.mesh = q
		h.position = p
		head.add_child(h)
	glow = OmniLight3D.new()
	glow.light_color = Color(1, 0.12, 0.05)
	glow.omni_range = 3.5
	glow.position = Vector3(0, 0.22, 0.4)
	head.add_child(glow)

## ---- behaviour ----
## away: not in the world   patrol: wandering his cave   stalk: creeping up through the forest
## wait: placed by story.gd (hidden at first)
## scream: he has seen you   chase   hold: main.gd is showing the catch
const CREEP := 2.0
var main
var state := "patrol"
var inside := true            # in the cave (true) or on the surface
var graph: AStar3D
var state_t := 0.0
var wait := 30.0
var unseen_t := 0.0
var goal := Vector3.ZERO
var think := 0.0
var waypoint := Vector3.ZERO
var grace := 0.0              # he ignores the player for this long
var step_t := 0.0

func set_state(s: String) -> void:
	state = s
	state_t = 0.0
	unseen_t = 0.0
	think = 0.0
	visible = s != "away" and s != "wait"

func lv() -> Dictionary:
	return main.quest.level

## A noise brings him: he comes to the door, looks at every point in turn and leaves again
var pts := []
var pt := 0
var pause := 0.0
var search_t := 0.0
func lure(first: Vector3, points: Array, from: float, sec: float) -> void:
	if state in ["scream", "chase", "hold", "wait"]: return
	if inside or not visible or global_position.distance_to(first) > from + 20.0:
		var a := randf() * TAU
		for i in 12:      # start on open ground, not inside a cliff or in front of the player's eyes
			a += TAU / 12.0
			var p := Vector2(first.x, first.z) + Vector2(cos(a), sin(a)) * from
			if absf(p.x) > 280.0 or absf(p.y) > 280.0 or main.terrain.river_dist(p) < 15.0 or absf(main.terrain.height(p.x, p.y) - first.y) > 6.0: continue
			var to_p := Vector3(p.x, 0, p.y) - Vector3(player.global_position.x, 0, player.global_position.z)
			global_position = main.terrain.at(p)
			if to_p.normalized().dot(-player.global_basis.z) < 0.3: break
		inside = false
	pts = [first] + points
	pt = 0
	pause = 0.0
	search_t = sec
	set_state("search")

func player_hid() -> void:
	if state not in ["chase", "scream"]: return
	if sees(player.global_position + -player.global_basis.z * 0.7) and global_position.distance_to(player.global_position) < 11.0 and lv()["hunts"]: return      # he saw which locker: he will come and open it
	var front: Vector3 = player.global_position - player.global_basis.z * 1.2
	pts = [front, front + player.global_basis.x * 1.4]
	pt = 0
	pause = 0.0
	search_t = 12.0
	set_state("search")

func hit() -> void:
	main.audio.play("scream", 0.9, pan(), 1.4)
	set_state("flee")
	show_anim("run", 1.8)

func go_home() -> void:
	inside = true
	global_position = main.CaveScript.LAIR
	goal = global_position
	set_state("patrol")

func go_away() -> void:
	set_state("away")
	wait = randf_range(lv()["wait"][0], lv()["wait"][1])

func appear(dist: float) -> void:      # somewhere behind the player's back
	inside = false
	var back: float = player.rotation.y + randf_range(-1.1, 1.1)
	var p := Vector2(player.global_position.x, player.global_position.z) + Vector2(sin(back), cos(back)) * dist
	p = p.clamp(Vector2(-285, -285), Vector2(285, 285))
	global_position = main.terrain.at(p)
	set_state("stalk")

func hidden() -> bool:
	return main.quest.hide_in != null

func sees(to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.5, 0), to + Vector3(0, 1.0, 0))
	q.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func route(to: Vector3) -> Vector3:    # next point on the way through the tunnels
	if sees(to) and absf(to.y - global_position.y) < 2.5: return to
	var path := graph.get_point_path(graph.get_closest_point(global_position), graph.get_closest_point(to))
	for i in range(path.size() - 1, -1, -1):
		if global_position.distance_to(path[i]) > 1.0 and sees(path[i]): return path[i]
	return path[0] if path.size() > 0 and global_position.distance_to(path[0]) > 1.0 else to

func move_to(to: Vector3, speed: float, d: float) -> void:
	var player_in: bool = main.in_cave
	think -= d
	if think <= 0.0:
		think = 0.2
		if inside: waypoint = route(to if player_in or state == "patrol" else main.CaveScript.OUTSIDE)
		else: waypoint = main.CaveScript.OUTSIDE if player_in else to
	var v := waypoint - global_position
	v.y = 0.0
	if not inside and v.length() > 1.0: v = _around(v, d)
	if not inside:
		speed *= maxf(0.3, main.terrain.normal(global_position.x, global_position.z).y)     # he climbs, but slowly
	if v.length() > 0.05:
		global_position += v.normalized() * minf(speed * d, v.length())
		rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), minf(1.0, d * 7.0))
	# crossing the entrance
	var o := main.CaveScript.OUTSIDE as Vector3
	if Vector2(global_position.x - o.x, global_position.z - o.z).length() < 1.5:
		if inside and not player_in and state != "patrol": inside = false
		elif not inside and player_in: inside = true
	if inside:
		var from := global_position + Vector3(0, 1.6, 0)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 6, 0), 0xFFFFFFFF, [player.get_rid()]))
		if hit: global_position.y = lerpf(global_position.y, hit.position.y, minf(1.0, d * 14.0))
	else:
		var y: float = main.terrain.height(global_position.x, global_position.z)
		var top := global_position + Vector3(0, 0.9, 0)      # cabin floors and steps
		var fl := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(top, top - Vector3(0, 2, 0), 0xFFFFFFFF, [player.get_rid()]))
		if fl and fl.position.y - y < 0.7 and fl.normal.y > 0.7: y = maxf(y, fl.position.y)
		global_position.y = lerpf(global_position.y, y, minf(1.0, d * 12.0)) if absf(global_position.y - y) < 1.0 else y
	step_t -= d * speed
	if step_t <= 0.0:
		step_t = 1.9
		var far := global_position.distance_to(player.global_position)
		if far < 25.0: main.audio.play("step", 0.8 * (1.0 - far / 25.0), pan(), 0.3)

## Trees, cabins and cars: try to the sides. If he makes no headway for a while he just goes through.
var side := 1.0
var stuck_t := 0.0
var ghost_t := 0.0
var mark := Vector3.ZERO
func _around(v: Vector3, d: float) -> Vector3:
	stuck_t += d
	if state in ["chase", "search"]: _doors()
	ghost_t -= d
	if stuck_t > 2.5:
		if global_position.distance_to(mark) < 2.0: ghost_t = 1.2
		mark = global_position
		stuck_t = 0.0
	if ghost_t > 0.0: return v
	var dir := v.normalized()
	var reach := minf(1.8, v.length() - 0.5)
	if reach <= 0.1 or _clear(dir, reach): return v
	for a in [0.5, 1.0, 1.5, 2.0]:
		for s in [side, -side]:
			var w: Vector3 = dir.rotated(Vector3.UP, a * s)
			if _clear(w, 1.8):
				side = s
				return w * v.length()
	return v

## He opens closed doors in his way
func _doors() -> void:
	for t in main.camp.things:
		if t.has("door") and not t["open"] and not t["busy"] and t["label"] == "DOOR" and not t.has("lock") and main.camp.handle_pos(t).distance_to(global_position + Vector3(0, 1.2, 0)) < 2.0:
			main.camp.swing(t, 0.8)

func _clear(dir: Vector3, reach: float) -> bool:
	for h in [0.9, 1.7]:
		var from: Vector3 = global_position + Vector3(0, h, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * (reach + 0.4))
		q.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit and hit.normal.y < 0.6 and not (hit.collider is StaticBody3D and hit.normal.y > 0.35): return false
	return true

func pan() -> float:
	var l := player.to_local(global_position)
	return clampf(l.x / (l.length() + 0.1), -0.8, 0.8)

func show_anim(n: String, speed := 1.0) -> void:
	anim.speed_scale = speed
	if anim.current_animation != n: anim.play(n, 0.25)

func _physics_process(d: float) -> void:
	t += d
	state_t += d
	grace = maxf(0.0, grace - d)
	glow.light_energy = 0.3 + 0.1 * sin(t * 2.1) + (0.4 if fmod(t, 5.3) < 0.08 else 0.0)
	var pp := player.global_position
	var to := pp - global_position
	var dist := to.length()
	if state == "hold": glow.light_energy = 0.04
	match state:
		"away":
			if main.in_cave:
				go_home()
				return
			if main.day: state_t = 0.0
			if state_t > wait: appear(randf_range(42, 55))
		"patrol":
			show_anim("walk", 1.5)
			if Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < 1.2 or state_t > 40.0:
				state_t = 0.0
				goal = graph.get_point_position(randi_range(2, graph.get_point_count() - 1))
			move_to(goal, CREEP, d)
			if not main.in_cave and dist > 30.0: go_away()
			elif grace <= 0.0 and dist < 18.0 and sees(pp): notice()
		"stalk":
			show_anim("walk", 1.6)
			move_to(pp, CREEP * 1.3, d)
			if main.day or dist > 85.0 or state_t > 60.0 or (not lv()["hunts"] and dist < 9.0): go_away()
			elif hidden() and dist < 6.0: go_away()
			elif not hidden() and grace <= 0.0 and dist < lv()["sight"] and (sees(pp) or dist < 9.0): notice()
		"search":
			search_t -= d
			pause -= d
			var goal_p: Vector3 = pts[pt]
			var left := Vector2(goal_p.x - global_position.x, goal_p.z - global_position.z).length()
			if pause > 0.0:
				show_anim("stare")
				if hidden(): rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, d * 2.5))
			elif left < 0.7 or state_t > (25.0 if pt == 0 else 6.0):
				pause = randf_range(1.2, 2.6)
				state_t = 0.0
				pt = 1 + pt % maxi(1, pts.size() - 1)
				if hidden() and dist < 5.0: main.audio.play("whisper", 0.45, pan())
			else:
				show_anim("run" if left > 9.0 else "walk", 1.3 if left > 9.0 else 1.6)
				move_to(goal_p, 5.6 if left > 9.0 else CREEP, d)
			if not hidden() and grace <= 0.0 and dist < lv()["sight"] and sees(pp): notice()
			elif search_t <= 0.0:
				set_state("leave")
				goal = pts[0]
		"leave":
			show_anim("walk", 1.7)
			var off := Vector2(goal.x - global_position.x, goal.z - global_position.z)
			if off.length() < 1.0: goal = main.terrain.at((Vector2(global_position.x, global_position.z) + Vector2(global_position.x - pp.x, global_position.z - pp.z).normalized() * 40.0).clamp(Vector2(-285, -285), Vector2(285, 285)))
			move_to(goal, CREEP * 1.5, d)
			if dist > 38.0 or state_t > 30.0: go_away()
			elif not hidden() and dist < lv()["sight"] * 0.7 and sees(pp): notice()
		"flee":
			show_anim("run", 1.8)
			if inside:
				move_to(main.CaveScript.LAIR, 8.0, d)
				if state_t > 5.0:
					grace = lv()["stun"] * 0.5
					set_state("patrol")
			else:
				move_to(global_position - Vector3(to.x, 0, to.z).normalized() * 10.0, 9.0, d)
				if dist > 45.0 or state_t > 6.0:
					go_away()
					wait += lv()["stun"]
		"scream":
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, d * 6.0))
			if state_t > 1.5: set_state("chase")
		"chase":
			show_anim("run", 1.5)
			move_to(pp, lv()["speed"], d)
			unseen_t = 0.0 if dist < 20.0 and sees(pp) else unseen_t + d
			if Vector2(to.x, to.z).length() < 1.35 and absf(to.y) < 2.0:
				set_state("hold")
				main.caught()
			elif unseen_t > 9.0 and dist > 22.0:
				if inside: set_state("patrol")
				else: go_away()
			elif not inside and (main.day or state_t > 45.0): go_away()

func notice() -> void:
	if not lv()["hunts"]:      # practice: he only looks at you and goes
		if not inside: go_away()
		return
	set_state("scream")
	show_anim("scream")
	main.audio.play("scream", 0.55, pan(), 1.4)
	main.audio.play("sting", 0.3, 0, 1.5)
