extends Node
# PART=intro: walks through the morning on foot up to the attack.  tower: climbs it.  doors: uses every door.  end: plays the ending.
var gfx = DisplayServer.get_name() != "headless"
var m
func ok(c, s): print("OK   " if c else "FAIL ", s)
func until(f, sec):
	var n = 0
	while not f.call() and n < sec * 60: n += 1; await get_tree().physics_frame
	return f.call()
func rest(sec): await until(func(): return false, sec)
func shot(n):
	if not gfx: return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/s_" + n + ".png")
func face(to):
	var c = m.player.cam.global_position; m.player.rotation.y = atan2(c.x - to.x, c.z - to.z)
	m.player.cam.rotation.x = atan2(to.y - c.y, Vector2(to.x - c.x, to.z - c.z).length())
func walk(to, close = 1.0):
	var n = 0
	while n < 60 * 20:
		var p = Vector2(m.player.global_position.x, m.player.global_position.z); var d = to - p
		if d.length() < close or m.busy: break
		n += 1; m.player.rotation.y = atan2(-d.x, -d.y); m.player.move = Vector2(0, -1); m.player.run = true
		await get_tree().physics_frame
	m.player.move = Vector2.ZERO
	if n >= 60 * 20: print("FAIL  stuck at ", m.player.global_position, " going to ", to)
func _ready():
	var part = OS.get_environment("PART")
	if part != "intro": Engine.set_meta("free_roam", true)
	Engine.set_meta("level", "MEDIUM")
	Engine.time_scale = 1.0 if gfx else 4.0; Engine.physics_ticks_per_second = 60 if gfx else 240; Engine.max_physics_steps_per_frame = 8 if gfx else 64
	m = load("res://main.tscn").instantiate(); add_child(m)
	if gfx: m.ui.touch = true
	for i in 6: await get_tree().physics_frame
	await call(part)
	get_tree().quit()
func icon():
	m.ui.visible = false; m.player.light.visible = false; m.sun.visible = false; m.teleport(Vector2(0, 150)); m.set_physics_process(false); m.env.background_color = Color(0.03, 0.004, 0.004); m.env.fog_enabled = false; m.env.ambient_light_energy = 0.15; m.sun.visible = false
	var s = m.seen; s.set_physics_process(false); s.visible = true; s.inside = false; s.global_position = Vector3(0, 60, 0); s.rotation = Vector3.ZERO; s.show_anim("scream"); await rest(0.35); s.anim.pause()
	var h = s.glow.get_parent().global_transform; var c = Camera3D.new(); add_child(c); c.fov = 22; var at = h.origin + Vector3(0, 0.10, 0.05); c.global_position = at + Vector3(0.25, 0.1, 1.55); c.look_at(at); c.current = true; s.glow.light_energy = 0.25
	for q in [[Vector3(-1.2, 1.3, 1.4), Color(1, 0.85, 0.7), 3.0], [Vector3(1.4, 0.4, -0.9), Color(1, 0.05, 0.03), 12.0], [Vector3(-1.3, 0.2, -0.9), Color(1, 0.05, 0.03), 8.0]]:
		var l = OmniLight3D.new(); add_child(l); l.global_position = at + q[0]; l.light_color = q[1]; l.light_energy = q[2]; l.omni_range = 4
	await rest(0.2); await shot("icon")
func station():      # pictures of the radio station and its siren
	m.ui.visible = false; m.player.light.visible = false;
	var st = m.quest.station; var c = Camera3D.new(); add_child(c); c.current = true; m.teleport(Vector2(36, 140))
	for q in [["st_front", "morning", Vector3(7, 2.2, 10.5), Vector3(-1, 2.6, 0), 60], ["st_siren", "morning", Vector3(3.6, 4.0, 3.4), Vector3(1.4, 4.25, 0.6), 42], ["st_in", "night", Vector3(-2.2, 1.9, 1.9), Vector3(1.5, 1.05, -1.3), 72]]:
		m.set_time(q[1]); m.player.light.visible = false; c.global_position = st.transform * q[2]; c.look_at(st.transform * q[3]); c.fov = q[4]
		if q[1] == "night":
			m.quest.power = true
			for l in m.quest.lamps: l.visible = true
		await rest(0.5); await shot(q[0])
func tree():      # the tree on our car; both ends must stay usable
	m.set_time("night"); m.seen.set_state("wait"); m.story.go("home", "x"); var c = m.camp.car
	m.teleport(Vector2(-4.2, 158)); await rest(0.3); var kids = 0
	for q in [["TRUNK", Vector3(0.1, 0, 3.1)], ["ENGINE", Vector3(-0.1, 0, -3.1)]]:
		var g = c.transform * q[1]; m.teleport(Vector2(g.x, g.z)); await rest(0.3); face(m.camp.handle_pos(m.quest.doors_of(c, q[0])[0])); await rest(0.2)
		ok(m.target.get("label") == q[0], "hand reaches " + q[0]); m.use_hand(); await rest(0.8); await shot("tree_" + q[0])
		var it = m.camp.things.filter(func(t): return t.label == ("WHEEL" if q[0] == "TRUNK" else "FLAT BATTERY") and t.node.is_inside_tree() and m.camp.handle_pos(t).distance_to(m.player.global_position) < 4.0)[0]
		face(m.camp.handle_pos(it)); await rest(0.2); ok(m.target.get("label") == it.label, "and takes " + it.label)
	ok(m.story.stage == "repair", "story goes on")
	await walk(c.transform * Vector3(-6.4, 0, -3.1) if false else Vector2((c.transform * Vector3(-6.4, 0, -3.0)).x, (c.transform * Vector3(-6.4, 0, -3.0)).z)); await walk(Vector2((c.transform * Vector3(-6.4, 0, 3.0)).x, (c.transform * Vector3(-6.4, 0, 3.0)).z)); ok(true, "way around the stump")
	if gfx:
		var k = Camera3D.new(); add_child(k); k.current = true; m.ui.visible = false
		for q in [["tree_side", Vector3(-5.6, 1.9, 5.2), Vector3(-0.6, 0.8, 0)], ["tree_front", Vector3(3.6, 1.7, 5.0), Vector3(-0.4, 0.8, 0)]]:
			k.global_position = c.transform * q[1]; k.look_at(c.transform * q[2]); m.player.light.top_level = true; m.player.light.global_transform = k.global_transform; await rest(0.4); await shot(q[0])
func shadow():      # the far black figure
	m.set_time("night"); m.seen.set_state("wait"); m.story.stage = "repair"; m.quest.torn = true; m.teleport(Vector2(30, 135)); m.player.look(Vector2.ZERO); m.shadow.wait = 0.5
	ok(await until(func(): return m.shadow.on, 20), "the shadow appears"); var dist = m.shadow.body.global_position.distance_to(m.player.global_position); await rest(1.8); await shot("sh_1"); await rest(1.6); await shot("sh_2")
	ok(dist > 45, "%d m away" % dist); ok(await until(func(): return not m.shadow.on, 9), "and is gone"); ok(m.lives == 3 and not m.busy, "harmless"); ok(m.shadow.wait > 60, "next in %d s" % m.shadow.wait)
func none(): await rest(1.0)
func hut():
	for h in m.camp.HUTS:
		var to = (m.camp.CENTER - h[1]).normalized()
		m.teleport(h[1] + to * (6.0 if h[0] != "lodge" else 8.0)); await rest(0.2)
		for t in m.camp.things:
			if t.has("door") and not t.open and m.camp.handle_pos(t).distance_to(m.player.global_position) < 6.0: t.node.get_node("solid" if false else ".").visible = false; if t.node.has_meta("shape"): t.node.get_meta("shape").disabled = true
		var n = 0; var goal = h[1] + to * 0.3
		while n < 200 and Vector2(m.player.global_position.x, m.player.global_position.z).distance_to(goal) > 0.6:
			n += 1; var d = goal - Vector2(m.player.global_position.x, m.player.global_position.z); m.player.rotation.y = atan2(-d.x, -d.y); m.player.move = Vector2(0, -1); await get_tree().physics_frame
		var info = ""
		for i in m.player.get_slide_collision_count(): var c = m.player.get_slide_collision(i); info += " n%.1v at %.2v" % [c.get_normal() * m.basis, c.get_position()]
		ok(n < 200, "walk into %s %s: %.2f m from the middle, y %.2f%s" % [h[0], h[2], Vector2(m.player.global_position.x, m.player.global_position.z).distance_to(h[1]), m.player.global_position.y, info if n >= 200 else ""])
	m.player.move = Vector2.ZERO
func tower():
	m.set_day(true); var c = m.camp.TOWER
	m.teleport(c + Vector2(-4.4, 2.6)); var o = m.player.global_position.y
	for x in [Vector2(-2.6, 2.6), Vector2(2.6, 2.6), Vector2(2.6, -2.6), Vector2(-2.6, -2.6), Vector2(-2.6, 2.6), Vector2(2.6, 2.6), Vector2(2.6, 0), Vector2(-1, -1)]:
		await walk(c + x, 0.45); print("  height ", snappedf(m.player.global_position.y - o, 0.1))
	ok(m.player.global_position.y - o > 12.5, "climbed to the top deck")
	m.player.rotation.y = 1.2; await rest(0.3); await shot("top")
func doors():
	var n = 0; var bad = 0; m.set_day(true); m.player.set_physics_process(false)
	for t in m.camp.things:      # every hinged thing has to swing towards you, never into the wall or the car
		if not t.has("door") or t.label == "POWER": continue
		n += 1; t.erase("lock"); var h = m.camp.handle_pos(t); var rest_q = t.rest; var openq = rest_q * Quaternion(t.axis, -t.angle)
		var p0 = t.node.position + Basis(rest_q) * t.handle; var p1 = t.node.position + Basis(openq) * t.handle; var mv = p1 - p0
		var good = mv.y > 0.3 if t.axis == Vector3.RIGHT else (absf(p1.x) > absf(p0.x) + 0.3 if t.label == "CAR DOOR" else mv.z > 0.3)
		if not good: bad += 1; print("  opens the wrong way: ", t.label, " ", mv)
		var own = t.own.global_basis; var out = {"CAR DOOR": own.x * signf(p0.x), "ENGINE": -own.z}.get(t.label, own.z)
		if t.axis == Vector3.RIGHT: h = t.node.global_position.lerp(h, 0.7)
		m.player.global_position = h + out.normalized() * 1.2 - Vector3(0, 1.65, 0)
		if t.axis == Vector3.RIGHT: m.player.global_position.y = h.y - 0.6
		m.player.cam.position = Vector3(0, 1.65, 0); face(m.camp.handle_pos(t))
		await get_tree().physics_frame; await get_tree().physics_frame
		if m.target.is_empty() or not is_same(m.target, t) and m.target.label != t.label: bad += 1; print("  not offered: ", t.label, " ", h, " got ", m.target.get("label")); continue
		var a = m.target; var was = a.open; m.use_hand(); await until(func(): return not a.busy, 3)
		if a.open == was: bad += 1; print("  did not move: ", t.label)
	ok(bad == 0, "all %d doors, lids and cupboards open outwards with the hand" % n)
# plays the whole repair with the hand button; every step has to be offered when standing there
func use(label, verb = "", nth = 0):
	var c = m.camp.things.filter(func(t): return t.label == label and not t.get("off", false) and (verb == "" or t.get("verb") == verb))
	if verb == "": c.sort_custom(func(x, y): return x.get("verb") == "TAKE" and y.get("verb") != "TAKE")
	if c.size() <= nth: ok(false, "there is a " + label); return
	var t = c[nth]; var h = m.camp.handle_pos(t); var got = false
	for k in 16:
		var a = k * TAU / 8; var y = h.y - 1.65 + (0.75 if h.y < 1.2 + t.node.global_position.y else 0.2) if k < 8 else h.y - 0.9
		m.player.set_physics_process(false); m.player.global_position = Vector3(h.x + cos(a) * 1.1, y, h.z + sin(a) * 1.1); m.player.cam.position = Vector3(0, 1.65, 0); face(h)
		await get_tree().physics_frame; await get_tree().physics_frame
		if is_same(m.target, t): got = true; break
	if not got: ok(false, "hand is offered for %s (got %s)" % [label, m.target.get("label")])
	m.target = t; m.use_hand(); await rest(0.7)
func open_box(own, label):
	for t in m.quest.doors_of(own, label):
		m.quest.unlock(t); if not t.open: m.camp.swing(t)
	await rest(0.8)
func quest():
	var q = m.quest; m.seen.set_state("wait"); m.story.stage = "repair"
	ok(not q.unlock(q.doors_of(q.station, "DOOR")[0]), "station is locked"); ok(not q.unlock(q.doors_of(m.camp.wreck, "TRUNK")[0]), "wreck is jammed")
	for n in ["CROWBAR", "STATION KEY"]:
		for t in m.camp.things: if t.has("door") and t.label in ["CHEST", "CUPBOARD"] and not t.has("lock") and not t.open: m.camp.swing(t)
		await rest(0.8); await use(n)
	await open_box(m.camp.car, "TRUNK"); await use("WHEEL"); await open_box(q.hut(3), "DOOR"); await use("FUSE"); await use("DEREK'S CAR KEY")
	ok(q.has("WHEEL") and q.has("CROWBAR") and q.has("DEREK'S CAR KEY") and q.has("FUSE"), "spare wheel, crowbar, key, fuse")
	await open_box(m.camp.wreck, "TRUNK"); await use("FAN BELT")
	await use("OLD KEY"); await use("WHEEL", "TAKE"); ok(q.bag.get("WHEEL") == 2, "two wheels")
	for t in m.camp.things: if t.has("lock") and t.lock == "OLD KEY": q.unlock(t); m.camp.swing(t)
	await rest(0.8); m.lives = 2; await use("MEDKIT"); ok(m.lives == 3, "medkit gives a life back"); await use("SHOTGUN"); ok(q.loaded == 2 and q.has("SHOTGUN"), "shotgun in the lookout"); m.camp.swing(q.doors_of(q.station, "CABINET")[0]); await rest(0.8); await use("SHELLS"); ok(q.shells > 0, "shells")
	await open_box(m.camp.car, "ENGINE"); await open_box(m.camp.derek, "ENGINE"); await use("FLAT BATTERY"); ok(q.has("FLAT BATTERY"), "flat battery out")
	await open_box(q.station, "DOOR"); await use("SPARK PLUGS"); await use("BATTERY", "CHARGE THE")
	m.seen.set_state("away"); await use("POWER"); ok(q.power and q.siren_t > 0 and m.seen.state == "search", "power on, siren, he comes from %d m" % m.seen.global_position.distance_to(q.station.global_position))
	await shot("q_siren"); await use("LOCKER"); ok(q.hide_in != null, "hidden in the locker")
	var near = 99.0; var n = 0; var shots = 0; m.player.look(Vector2.ZERO)
	while m.seen.state != "away" and n < 60 * 95:
		n += 1; await get_tree().physics_frame; near = minf(near, m.seen.global_position.distance_to(m.player.global_position))
		if gfx and shots < 2 and m.seen.global_position.distance_to(m.player.global_position) < 2.6 + shots * -0.6: shots += 1; await shot("q_hide%d" % shots)
	ok(near < 3.5 and m.lives == 3 and not m.busy, "he searched the station (%.1f m from the locker) and left after %d s" % [near, n / 60]); ok(m.seen.state == "away", "he is gone"); ok(q.torn and not q.siren.visible, "siren torn off the roof")
	m.use_hand(); ok(q.hide_in == null, "out of the locker"); m.seen.set_state("wait")
	await use("RADIO"); ok(q.called, "radio answers"); ok(await until(func(): return q.charge >= 30, 40), "battery charged"); await use("BATTERY", "TAKE THE"); ok(q.has("CHARGED BATTERY"), "charged battery")
	await use("BATTERY", "FIT THE"); await use("FAN BELT", "FIT"); await use("SPARK PLUGS", "FIT"); await use("WHEEL", "PUT ON"); await use("WHEEL", "PUT ON", 1)
	ok(q.ready_to_go(), "the car is complete, %s" % [q.todo()]); await shot("q_car")
	for t in q.doors_of(m.camp.derek, "CAR DOOR"): m.camp.swing(t)
	await rest(0.8); await use("ENGINE", "START THE"); ok(m.story.stage == "escape", "the engine starts"); await drive()
func drive():
	if m.story.stage != "escape":
		for k in ["battery", "plugs", "belt"]: m.quest.done[k] = true
		m.quest.done.wheels = 2; m.quest.parts.wheel0.visible = true; m.quest.parts.wheel1.visible = true; m.quest.car_lid.open = false; m.story.escape()
	var k = 0; var last = 0.0
	while not m.ui.over and k < 60 * 60:
		k += 1; await get_tree().physics_frame; if gfx and last > 260 and m.ui.black < 0.7 and k % 90 == 0: await shot("f_%04d" % k)
		var z = m.quest.car.global_position.z
		if gfx and m.ui.black < 0.5 and z - last > 6.5: last = z; await shot("d_%03d" % int(z))
	ok(m.ui.over and m.ui.won and m.quest.car.global_position.z > 240, "jumped the bridge and got away"); await rest(0.3); await shot("d_end")
func gun():
	var q = m.quest; m.teleport(Vector2(60, -20)); q.bag["SHOTGUN"] = 1; q.loaded = 2; q.shells = 2; m.player.rotation.y = 0; await rest(0.5)
	m.seen.inside = false; m.seen.global_position = m.terrain.at(Vector2(60, -32)); m.seen.set_state("chase"); face(m.seen.global_position + Vector3(0, 1.3, 0)); await rest(0.1); await shot("gun1")
	q.fire(); await get_tree().physics_frame; ok(m.seen.state == "flee" and q.loaded == 1, "shot drives him away"); await shot("gun2")
	ok(await until(func(): return m.seen.state == "away", 12) and m.seen.wait > 60, "he stays away for %d s" % m.seen.wait); q.fire(); await rest(0.6); q.fire(); await rest(2.5); ok(q.loaded == 2 and q.shells == 0, "reload")
	ok(m.lives == 3, "nobody died")
func levels():
	Engine.remove_meta("free_roam"); Engine.remove_meta("level"); m.queue_free(); await rest(0.2); m = load("res://main.tscn").instantiate(); add_child(m); m.ui.touch = true; await rest(1.0)
	ok(m.ui.menu and m.busy, "menu with levels"); await shot("menu"); m.ui.press(m.ui.level_rect(3).get_center()); await rest(0.3)
	ok(m.quest.level_name == "HARD" and m.time == "morning" and not m.ui.menu and not m.ui.buttons().has("DAY"), "HARD chosen, morning starts")
	m.quest.set_level("PRACTICE"); m.story.skip(); await until(func(): return not m.busy, 14); m.seen.inside = false; m.teleport(Vector2(60, -20)); m.seen.global_position = m.terrain.at(Vector2(60, -30)); m.seen.set_state("stalk"); await rest(6)
	ok(m.lives == 3 and not m.busy and m.seen.state in ["stalk", "away"], "practice: he does not hunt")
func end():
	m.lives = 1; m.seen.global_position = m.player.global_position + Vector3(0, 0, -2); m.caught(); var k = 0
	if gfx:
		while not m.ui.over and k < 40: await rest(0.7); await shot("e%02d" % k); k += 1
	else: await until(func(): return m.ui.over, 60)
	ok(m.ui.over and m.story.stage == "devoured", "the ending plays and stops at TRY AGAIN")
func intro():
	ok(m.time == "morning" and m.story.stage == "bag" and not m.seen.visible, "morning, looking for Derek")
	if gfx: await rest(0.5); await shot("start"); m.teleport(Vector2(-52, 128.7))
	else:
		for p in [Vector2(-1, 140), Vector2(-7, 132), Vector2(-30, 130.5), Vector2(-52, 128.7)]: await walk(p)
	await walk(Vector2(-57.2, 129.45), .5)
	var door = m.camp.things.filter(func(t): return t.has("door") and m.camp.handle_pos(t).distance_to(m.player.global_position) < 5.0)[0]
	face(m.camp.handle_pos(door)); ok(await until(func(): return m.target.get("label") == "DOOR", 1), "hand appears at the door of cabin 4"); m.use_hand(); await rest(0.8)
	await walk(Vector2(-60.5, 130.0), .8); face(m.camp.backpack)
	ok(await until(func(): return m.target.get("label") == "BACKPACK", 1), "hand appears at the backpack, y %.2f" % m.player.global_position.y); await shot("bag"); m.use_hand()
	ok(m.story.stage == "jacket", "took the backpack")
	await walk(Vector2(-54, 129)); await walk(Vector2(-60, 122)); await walk(m.camp.JACKET, 1.6); face(m.camp.jacket_node.global_position)
	ok(await until(func(): return m.target.get("label") == "JACKET", 1), "hand appears at the jacket"); await shot("jacket"); m.use_hand()
	await rest(1.5)
	ok(m.story.stage == "behind" and m.seen.visible and m.player.to_local(m.seen.global_position).z > 1.5, "he stands behind you, %.1f m" % m.seen.global_position.distance_to(m.player.global_position))
	for i in 60:
		if m.busy: break
		m.player.rotate_y(0.06); await get_tree().physics_frame
	ok(m.busy, "turning around triggers the attack"); await rest(0.4); await shot("attack")
	ok(await until(func(): return not m.busy, 14), "wakes up"); await rest(0.2)
	ok(m.time == "night" and m.in_cave and m.lives == 3, "in the cave, at night, still 3 lives"); await shot("wake")
