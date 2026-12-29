extends Node
## Morning: looking for Derek in the camp. Turn around... and wake up in the cave at night.
## Third catch: he eats you alive.
var main
var stage := ""               # bag, jacket, behind, night, home, end
var t := 0.0
var from_dir := Vector2.ZERO
var bird_t := 2.0
var seen_view := false

func target() -> Vector3:
	match stage:
		"bag": return main.camp.backpack
		"jacket": return main.camp.on(main.camp.JACKET)
		"home": return main.camp.on(main.camp.CAR)
		"repair": return main.quest.hint()[1] if main.quest.level["hints"] else Vector3.INF
	return Vector3.INF

func go(s: String, goal: String) -> void:
	stage = s
	t = 0.0
	main.ui.goal = goal
	if s in ["night", "home", "repair"]: main.camp.drop_tree()

func morning() -> void:
	main.set_time("morning")
	main.seen.set_state("wait")
	main.player.global_position = main.terrain.at(Vector2(-1, 160)) + Vector3(0, 0.3, 0)
	main.player.rotation.y = 0.0
	go("bag", "FIND DEREK'S CABIN - NUMBER 4")
	main.ui.say("DECEMBER 1994, MORNING.\nDEREK HAS BEEN MISSING FOR THREE DAYS.", 6.0)

func skip() -> void:
	if stage in ["bag", "jacket", "behind"] and not main.busy: attack()

func _physics_process(d: float) -> void:
	t += d
	if stage == "" or main.busy: return
	var p: Vector3 = main.player.global_position
	var flat := Vector2(p.x, p.z)
	var look := Vector2(-main.player.basis.z.x, -main.player.basis.z.z).normalized()
	if main.time == "morning" and stage != "behind":
		bird_t -= d
		if bird_t < 0.0:
			bird_t = randf_range(1.5, 6.0)
			for i in randi_range(2, 5): main.audio.play("bird", randf_range(0.03, 0.09), randf_range(-0.9, 0.9), 0.14, i * 0.17)
	if not seen_view and flat.distance_to(main.camp.TOWER) < 4.5 and p.y > main.terrain.height(p.x, p.z) + 12.0:
		seen_view = true
		main.ui.say("THE WHOLE VALLEY. SMOKE OVER THE CAMP...\nAND TWO RED LIGHTS BETWEEN THE TREES.", 7.0)
	match stage:
		"bag":
			if p.distance_to(main.camp.backpack) < 5.0: main.ui.goal = "TAKE A LOOK AT THE BACKPACK"
		"jacket":
			if flat.distance_to(main.camp.JACKET) < 4.0: main.ui.goal = "PICK UP THE JACKET"
		"behind":        # the birds have stopped. He stands right behind you and waits for you to turn.
			if fmod(t, 3.0) < d: main.audio.play("whisper", 0.25, 0.0, 2.2)
			var s := Vector2(main.seen.global_position.x, main.seen.global_position.z)
			if flat.distance_to(s) > 3.4:      # keeps close when you walk on
				s = flat + (s - flat).normalized() * 3.2
				main.seen.global_position = main.terrain.at(s)
			from_dir = (s - flat).normalized()
			main.seen.rotation.y = atan2(-from_dir.x, -from_dir.y)
			if t > 3.0 and main.ui.say_t <= 0.0: main.ui.say("SOMETHING IS BREATHING BEHIND YOU", 3.0)
			if (t > 0.6 and look.dot(from_dir) > 0.55) or t > 16.0: attack()
		"night":
			if not main.in_cave and p.y > -3.0:
				main.ui.say("YOU ARE OUT. HE KNOWS IT.", 4.0)
				if not main.quest.known:      # far away a tree comes down
					main.audio.play("crunch", 0.35, 0.35, 0.5, 5.0)
					main.audio.play("crunch", 0.5, 0.35, 0.5, 5.5)
					main.audio.play("boom", 0.6, 0.35, 1.0, 6.3)
					main.audio.play("crash", 0.3, 0.35, 1.0, 6.4)
				if main.quest.known: go("repair", "FIX DEREK'S CAR")
				else: go("home", "GET BACK TO THE CAR")
		"home":
			if flat.distance_to(main.camp.CAR) < 6.5:
				main.audio.play("creak", 0.5)
				main.audio.play("sting", 0.2)
				main.quest.known = true
				go("repair", "FIX DEREK'S CAR")
				main.ui.say("A TREE... ON MY CAR. THOSE ARE CLAW MARKS.\nHE DID THIS SO I CANNOT LEAVE.", 6.0)
				await get_tree().create_timer(6.2).timeout
				if stage == "repair" and not main.busy: main.ui.say("DEREK'S BLUE CAR IS STILL IN THE CAMP.\nMY BATTERY AND SPARE WHEEL WILL FIT IT.", 6.0)
		"repair":
			main.ui.goal = main.quest.hint()[0] if main.quest.level["hints"] else ("START THE ENGINE" if main.quest.ready_to_go() else "FIX DEREK'S CAR")

func take_bag() -> void:
	main.camp.bag_node.visible = false
	main.audio.play("step", 0.6, 0, 0.3)
	if stage != "bag": return
	main.ui.say("DEREK'S BACKPACK. HIS BED IS STILL MADE.\nSOMETHING RED LIES BEHIND THE CABIN...", 5.0)
	go("jacket", "LOOK BEHIND THE CABIN")

func take_jacket() -> void:
	main.camp.jacket_node.visible = false
	main.audio.play("step", 0.5, 0, 0.3)
	if main.time != "morning": return
	main.ui.say("HIS JACKET... IT IS STILL WARM.", 5.0)
	main.audio.play("sting", 0.12, 0, 1.5)
	go("behind", "")
	from_dir = Vector2(main.player.basis.z.x, main.player.basis.z.z).normalized()      # straight behind you
	main.seen.inside = false
	main.seen.global_position = main.terrain.at(Vector2(main.player.global_position.x, main.player.global_position.z) + from_dir * 2.7)
	main.seen.rotation.y = atan2(-from_dir.x, -from_dir.y)
	main.seen.visible = true
	main.seen.show_anim("stare")

func attack() -> void:
	stage = "attacked"
	main.ui.goal = ""
	main.busy = true
	await main.grab(1.5)
	Engine.set_meta("intro_done", true)
	main.set_time("night")
	await main.wake(0, "HOURS LATER...", "WHERE AM I?")
	go("night", "GET OUT OF THE CAVE")

## ---- first screen: how dangerous should he be ----
var menu_cam: Camera3D
func menu() -> void:
	main.busy = true
	main.ui.menu = true
	main.player.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var c: Vector3 = main.camp.on(main.camp.CAR)
	menu_cam = Camera3D.new()
	menu_cam.fov = 55
	main.add_child(menu_cam)
	menu_cam.global_position = c + Vector3(3.4, 0.8, 6.0)
	menu_cam.look_at(c + Vector3(-0.9, 1.75, 0))
	menu_cam.current = true
	var l := SpotLight3D.new()
	l.spot_range = 22
	l.spot_angle = 42
	l.light_energy = 5.0
	l.light_color = Color(1, 0.88, 0.7)
	menu_cam.add_child(l)
	main.seen.set_state("wait")
	main.seen.inside = false
	main.seen.global_position = main.terrain.at(main.camp.CAR + Vector2(-2.3, 1.2))
	main.seen.rotation.y = atan2(3.4 + 2.3, 6.0 - 1.2)
	main.seen.visible = true
	main.seen.show_anim("stare")

func choose(n: String) -> void:
	Engine.set_meta("level", n)
	main.quest.set_level(n)
	main.ui.menu = false
	main.audio.play("sting", 0.25)
	menu_cam.queue_free()
	main.player.cam.current = true
	main.player.active = true
	main.busy = false
	main.seen.visible = false
	if not main.ui.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main.start_story()

## ---- the good end: over the thing on the road, through the barrier, across the hole in the bridge ----
func escape() -> void:
	stage = "escape"
	main.ui.goal = ""
	main.ui.say_t = 0.0
	main.busy = true
	main.ui.release_all()
	var a = main.audio
	var T = main.terrain
	var car: Node3D = main.quest.car
	var pl = main.player
	var se = main.seen
	pl.active = false
	pl.set_physics_process(false)
	se.set_state("wait")
	for t in main.camp.things:
		if t.has("door") and t["own"] == car and t["open"]: main.camp.swing(t, 0.4)
	for i in 2:      # it takes two tries
		a.play("crank", 0.5)
		if i == 0: create_tween().tween_property(main.ui, "black", 1.0, 0.8)
		await get_tree().create_timer(2.3).timeout
	a.loop("engine", 0.25, 0.8)
	main.ui.note = "IT RUNS!"
	var inv: Transform3D = car.global_transform.affine_inverse()
	var q := []      # the parts we fitted travel with the car
	for k in main.quest.parts: q.append([main.quest.parts[k], inv * main.quest.parts[k].global_transform])
	var cam := Camera3D.new()
	cam.fov = 74
	car.add_child(cam)
	cam.position = Vector3(0.34, 1.10, -0.12)
	cam.rotation = Vector3(-0.04, PI, 0)
	cam.current = true
	for s in [-1, 1]:
		var h := SpotLight3D.new()
		h.position = Vector3(0.56 * s, 0.68, 2.15)
		h.rotation = Vector3(-0.07, PI, 0)
		h.spot_range = 55
		h.spot_angle = 32
		h.spot_attenuation = 0.5
		h.light_energy = 20.0
		h.light_color = Color(1, 0.9, 0.7)
		car.add_child(h)
	pl.light.visible = false
	var side_cam := Camera3D.new()      # watches the jump from the river bank
	side_cam.fov = 42
	main.add_child(side_cam)
	var go_on := {"along": T.road_at(main.camp.CAR + Vector2(0, 8)).y, "v": 3.0, "t": 0.0}      # a dictionary, because the functions below only get copies of plain numbers
	var state := 0
	var pos := func() -> Vector3:
		var p: Vector2 = T.road_point(go_on["along"])[0]
		var z: float = p.y - T.BRIDGE.y
		if absf(z) > 13.0: return T.at(p) + Vector3(0, 0.02, 0)
		return Vector3(p.x, T.DECK + 0.05 + (1.25 * (1.0 - pow(z / 5.6, 2.0)) if absf(z) < 5.6 else 0.0), p.y)      # the deck, and the flight across the gap
	var place := func() -> void:
		var p: Vector3 = pos.call()
		go_on["along"] -= 1.2
		var n: Vector3 = pos.call() - p
		go_on["along"] += 1.2
		car.global_position = p + Vector3(0, sin(go_on["t"] * 23.0) * 0.006 * go_on["v"] / 10.0, 0)
		car.rotation = Vector3(-atan2(n.y, Vector2(n.x, n.z).length()) * 0.7, atan2(n.x, n.z), sin(go_on["t"] * 17.0) * 0.004)
		for e in q: e[0].global_transform = car.global_transform * e[1]
		pl.global_position = car.global_position
	place.call()
	await get_tree().create_timer(1.2).timeout
	main.ui.note = ""
	create_tween().tween_property(main.ui, "black", 0.0, 1.0)
	var barrier: Node3D = main.camp.barrier
	var speed := Engine.time_scale
	while car.global_position.z < 268.0:
		await get_tree().physics_frame
		var d := get_physics_process_delta_time()
		go_on["t"] += d
		go_on["v"] = move_toward(go_on["v"], 22.0, d * (4.0 if state < 2 else 6.0))
		go_on["along"] -= go_on["v"] * d
		place.call()
		var z := car.global_position.z
		a.loop("engine", 0.28, 0.8 + go_on["v"] * 0.05 + (0.35 if state == 4 else 0.0))
		cam.rotation.z = sin(go_on["t"] * 5.0) * 0.004 * go_on["v"] / 10.0
		if state == 0 and z > 164.0:      # somebody stands in the middle of the road
			state = 1
			se.visible = true
			se.inside = false
			se.global_position = T.at(T.road_point(T.road_at(Vector2(0, 192)).y)[0])
			se.rotation.y = car.rotation.y + PI
			se.show_anim("stare")
			a.play("sting", 0.5, 0, 1.5)
			main.ui.say("DEREK...?", 1.6)
		if state == 1 and z > 176.0:
			state = 2
			se.show_anim("scream", 1.3)
			a.play("scream", 0.9, 0, 1.5)
		if state == 2 and z > 189.0:      # run over
			state = 3
			a.play("crash", 1.0)
			a.play("crunch", 1.0, 0, 0.5, 0.1)
			main.ui.hurt = 0.5
			main.ui.splash(7)
			se.show_anim("run", 0.2)
			var over := create_tween().set_parallel()      # over the roof
			over.tween_property(se, "global_position", se.global_position + Vector3(0.8, 3.4, -3.0), 0.45)
			over.tween_property(se, "rotation:x", -3.0, 0.45)
			over.chain().tween_callback(func(): se.visible = false; se.rotation.x = 0.0)
			cam.rotation.x = -0.13
			create_tween().tween_property(cam, "rotation:x", -0.04, 0.6)
		if state == 3 and z > 204.5:
			state = 4
			a.play("crash", 0.9)
			var tw := create_tween().set_parallel()
			tw.tween_property(barrier, "position", barrier.position + Vector3(4.5, 1.6, 9.0), 0.8)
			tw.tween_property(barrier, "rotation", Vector3(2.6, PI + 1.0, 0.8), 0.8)
		if state == 4 and z > 213.0:      # slow motion across the hole
			state = 5
			main.ui.drops.clear()
			side_cam.global_position = Vector3(14.5, 2.6, 216.5)
			side_cam.current = true
			Engine.time_scale = speed * 0.4
		if state == 5: side_cam.look_at(car.global_position + Vector3(0, 0.4, 0))
		if state == 5 and z > 228.0:
			state = 6
			Engine.time_scale = speed
			a.play("slam", 1.0)
			a.play("crash", 0.5)
			cam.current = true
			cam.position.y = 0.98
			create_tween().tween_property(cam, "position:y", 1.10, 0.5).set_trans(Tween.TRANS_BACK)
			main.ui.say("I AM OUT.", 1.2)
		if state == 6 and z > 251.0:      # he held on to the roof
			state = 7
			se.visible = true
			se.show_anim("scream", 1.6)
			a.play("scream", 1.0, 0, 1.5)
			main.ui.hurt = 1.0
		if state == 7:
			se.global_position = car.global_transform * Vector3(0.2, -0.62, 1.55)
			se.rotation.y = car.rotation.y + PI
			cam.rotation.z += sin(go_on["t"] * 19.0) * 0.05
	Engine.time_scale = speed
	main.ui.black = 1.0
	se.visible = false
	a.loop("engine", 0.0)
	a.play("crash", 1.0)
	a.play("slam", 1.0)
	a.play("crash", 0.8, 0.3, 1.4, 0.35)
	await _wreckage(car, cam, side_cam, go_on, place)
	a.play("whisper", 0.5, 0.5, 2.5)
	main.ui.won = true
	main.ui.over = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Coming to beside the burning car. Chapter 2 starts from here.
func _wreckage(car: Node3D, cam: Camera3D, eye: Camera3D, go_on: Dictionary, place: Callable) -> void:
	var T = main.terrain
	var a = main.audio
	go_on["v"] = 0.0
	go_on["t"] = 0.0
	place.call()
	var fwd: Vector3 = car.global_basis.z
	var left: Vector3 = car.global_basis.x
	var road_f := fwd
	var road_l := left
	var ground: Vector3 = T.at(Vector2(car.global_position.x, car.global_position.z) + Vector2(left.x, left.z) * 2.9)
	var shift: Vector3 = ground - car.global_position
	var parts := []
	for k in main.quest.parts: parts.append([main.quest.parts[k], car.global_transform.affine_inverse() * main.quest.parts[k].global_transform])
	car.global_position += shift
	var up: Vector3 = T.normal(ground.x, ground.z)      # sitting on the slope, one side a little lower
	var ahead: Vector3 = (fwd + left * 0.75).slide(up).normalized()
	car.global_basis = Basis(up.cross(ahead).normalized(), up, ahead)
	car.global_position -= up * 0.06
	for e in parts: e[0].global_transform = car.global_transform * e[1]
	for t in main.camp.things:      # sprung open by the impact
		if t.has("door") and t["own"] == car and t["label"] in ["ENGINE", "TRUNK"] and not t["open"]: t["node"].quaternion = t["rest"] * Quaternion(t["axis"], -t["angle"] * 0.6)
	for l in car.find_children("*", "SpotLight3D", true, false): l.light_energy = 3.0 if l.position.x > 0.0 else 0.0
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.98, 0.5)
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0, Color.WHITE)
	tex.gradient.set_color(1, Color(1, 1, 1, 0))
	for smoke in [false, true]:
		for at in [Vector3(0, 0.75, -1.65), Vector3(0.1, 0.8, 1.2)]:
			var p := CPUParticles3D.new()
			p.amount = 26 if not smoke else 16
			p.lifetime = 0.9 if not smoke else 3.0
			p.preprocess = 3.0
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(0.45, 0.05, 0.35)
			p.direction = Vector3.UP
			p.spread = 12.0
			p.gravity = Vector3(0.3, 1.5, 0)
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 1.9
			p.scale_amount_min = 0.5 if not smoke else 1.2
			p.scale_amount_max = 1.1 if not smoke else 2.4
			var c := Gradient.new()
			c.set_color(0, Color(1, 0.75, 0.25, 0.9) if not smoke else Color(0.05, 0.045, 0.04, 0.0))
			c.set_color(1, Color(0.8, 0.06, 0.0, 0.0) if not smoke else Color(0.03, 0.03, 0.03, 0.0))
			c.add_point(0.35, Color(1, 0.32, 0.05, 0.7) if not smoke else Color(0.05, 0.045, 0.04, 0.55))
			p.color_ramp = c
			var qm := QuadMesh.new()
			qm.size = Vector2(0.9, 0.9)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if smoke else BaseMaterial3D.BLEND_MODE_ADD
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.vertex_color_use_as_albedo = true
			m.albedo_texture = tex
			m.disable_fog = true
			qm.material = m
			p.mesh = qm
			main.add_child(p)
			p.global_position = car.global_transform * (at + Vector3(0, 1.0 if smoke else 0.0, 0))
	var fire := OmniLight3D.new()
	fire.light_color = Color(1, 0.45, 0.12)
	fire.omni_range = 19.0
	fire.shadow_enabled = true
	main.add_child(fire)
	fire.global_position = car.global_position + Vector3(0, 2.2, 0) - fwd * 0.6
	var lie: Vector3 = T.at(Vector2(car.global_position.x, car.global_position.z) - Vector2(fwd.x, fwd.z) * 4.6 - Vector2(left.x, left.z) * 3.4)
	eye.global_position = lie + Vector3(0, 0.34, 0)      # lying on the asphalt
	eye.look_at(car.global_position + Vector3(0, 0.9, 0))
	eye.fov = 66
	eye.rotation.z = 0.42
	eye.current = true
	var flat: Vector3 = eye.rotation
	main.ui.drops.clear()
	main.ui.splash(3)
	await get_tree().create_timer(2.2).timeout
	create_tween().tween_property(main.ui, "black", 0.0, 2.5)
	var se = main.seen
	var s := 0.0
	var told := 0
	while s < 17.0:
		await get_tree().physics_frame
		s += get_physics_process_delta_time()
		fire.light_energy = 4.5 + randf() * 1.6
		a.loop("wind", 1.0 + 2.0 * randf(), 1.6)
		eye.rotation = flat + Vector3(sin(s * 0.9) * 0.02, sin(s * 0.6) * 0.04, -0.30 * smoothstep(4.0, 7.0, s))
		if told == 0 and s > 2.0:
			told = 1
			main.ui.say("...I AM ALIVE.", 2.5)
		if told == 1 and s > 6.0:      # behind the flames somebody gets up
			told = 2
			se.visible = true
			se.show_anim("stare")
			se.global_position = T.at(Vector2(car.global_position.x, car.global_position.z) - Vector2(road_f.x, road_f.z) * 0.5 + Vector2(road_l.x, road_l.z) * 5.2)
			se.look_at(Vector3(eye.global_position.x, se.global_position.y, eye.global_position.z), Vector3.UP, true)
			a.play("sting", 0.35, 0, 1.5)
			main.ui.say("AND SO IS HE.", 2.5)
		if told == 2 and s > 9.5:      # far down the road, for a moment
			told = 3
			main.ui.drops.clear()
			var f := Vector2(road_f.x, road_f.z)
			main.shadow.appear(T.at(Vector2(eye.global_position.x, eye.global_position.z) + f * 48.0 - Vector2(road_l.x, road_l.z) * 5.0), eye, 5.0)
		if told == 3: eye.rotation.y -= 0.14 * smoothstep(9.8, 11.5, s)
	a.loop("wind", 1.0)
	a.loop("siren", 0.0)
	a.play("boom", 1.0)
	main.ui.black = 1.0
	se.visible = false
	main.shadow.vanish()

## ---- the end ----
func devoured() -> void:
	stage = "devoured"
	main.ui.goal = ""
	main.ui.note = "NO LIVES LEFT"
	var L: Vector3 = main.CaveScript.LAIR
	var pl = main.player
	var se = main.seen
	var at: Vector3 = main.floor_at(L + Vector3(0.6, 1.0, 0.0))
	pl.set_physics_process(false)
	pl.global_position = at
	pl.rotation = Vector3(0, PI / 2 + 0.25, 0)       # lying on the back, head propped up
	pl.cam.position = Vector3(0, 0.42, 0)
	pl.cam.rotation = Vector3(0.05, 0, 0.22)
	main.cave_k = 1.0
	pl.light.light_energy = 2.2
	pl.light.position = Vector3(0.9, 0.5, 0.3)
	var fwd: Vector3 = -pl.global_basis.z
	se.set_state("hold")
	se.inside = true
	se.global_position = main.floor_at(at + fwd * 5.0 + Vector3(0, 1.0, 0))
	se.rotation.y = atan2(-fwd.x, -fwd.z)
	se.show_anim("walk", 1.0)
	await get_tree().create_timer(1.8).timeout
	main.ui.note = ""
	var tw := create_tween()
	tw.tween_property(main.ui, "black", 0.0, 1.8)
	# look around: the others are here too
	var lk := create_tween()
	lk.tween_property(pl.cam, "rotation", Vector3(-0.12, 0.85, 0.3), 1.6).set_trans(Tween.TRANS_SINE).set_delay(0.8)
	lk.tween_property(pl.cam, "rotation", Vector3(-0.12, -0.75, 0.05), 2.0).set_trans(Tween.TRANS_SINE)
	lk.tween_property(pl.cam, "rotation", Vector3(0.12, 0.0, 0.16), 1.0).set_trans(Tween.TRANS_SINE)
	main.audio.play("whisper", 0.4, -0.5, 3.0, 1.0)
	await get_tree().create_timer(3.4).timeout
	var wk := create_tween()
	wk.tween_property(se, "global_position", main.floor_at(at + fwd * 1.75 + Vector3(0, 1.0, 0)), 2.6)
	for i in 5: main.audio.play("step", 0.8, 0, 0.3, i * 0.55)
	await wk.finished
	se.show_anim("eat", 0.7)
	wk = create_tween()
	wk.tween_property(se, "global_position", main.floor_at(at + fwd * 1.32 + Vector3(0, 1.0, 0)), 0.8)
	await get_tree().create_timer(0.9).timeout
	for i in 7:      # every bite: jolt, splash, crunch; the picture fades with your pulse
		main.ui.splash(4 + i)
		main.ui.hurt = 1.0
		pl.wounds = 2
		main.audio.play("crunch", 0.9, randf_range(-0.3, 0.3), 0.5)
		main.audio.play("heart", 0.8 - i * 0.08, 0, 0.5, 0.25)
		if i in [0, 2]: main.audio.play("scream", 0.35, 0, 0.8)
		var c: Vector3 = Vector3(0.12, 0, 0.16)
		pl.cam.rotation = c + Vector3(randf_range(0.05, 0.13), randf_range(-0.1, 0.1), randf_range(-0.12, 0.12))
		create_tween().tween_property(pl.cam, "rotation", c, 0.5).set_trans(Tween.TRANS_BACK)
		if i > 2: create_tween().tween_property(main.ui, "black", (i - 2) * 0.13, 0.7)
		await get_tree().create_timer(0.85 + i * 0.07).timeout
	# he looks up at you one last time
	se.show_anim("stare")
	main.ui.black = 0.25
	create_tween().tween_property(se, "global_position", main.floor_at(at + fwd * 1.05 + Vector3(0, 1.0, 0)) - Vector3(0, 1.35, 0), 1.3)
	await get_tree().create_timer(1.5).timeout
	main.audio.play("scream", 0.9, 0, 0.7)
	se.show_anim("scream", 2.2)
	await get_tree().create_timer(0.55).timeout
	main.ui.black = 1.0
	se.set_state("wait")
	main.ui.release_all()
	main.ui.over = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
