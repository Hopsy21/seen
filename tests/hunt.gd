extends Node
# Plays the whole loop: hunted in the forest, wake up in the cave, found again, last life, end, restart.
var log_t = 0.0
func ok(c, s): print("OK   " if c else "FAIL ", s)
func until(f, sec):
	var n = 0
	while not f.call() and n < sec * 60: n += 1; await get_tree().physics_frame
	return f.call()
func tap(p):
	for d in [true, false]:
		var e = InputEventScreenTouch.new(); e.index = 0; e.pressed = d; e.position = get_tree().root.get_final_transform() * p; Input.parse_input_event(e)
		await get_tree().process_frame; await get_tree().process_frame
func shot(n):
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/h_" + n + ".png")
func _ready():
	Engine.set_meta("free_roam", true)
	var gfx = DisplayServer.get_name() != "headless"
	Engine.time_scale = 1.0 if gfx else 6.0; Engine.physics_ticks_per_second = 60 if gfx else 360; Engine.max_physics_steps_per_frame = 8 if gfx else 64
	get_tree().set_deferred("current_scene", null)      # so changing scenes does not delete this test
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")
	await until(func(): return get_tree().current_scene != null and get_tree().current_scene.get("seen") != null, 5)
	var m = get_tree().current_scene
	await get_tree().physics_frame
	ok(m.lives == 3 and m.seen.state == "away" and not m.seen.visible, "start: 3 lives, SEEN not around")
	m.seen.state_t = 999
	ok(await until(func(): return m.seen.state == "stalk", 3), "he appears in the forest, distance %d" % m.seen.global_position.distance_to(m.player.global_position))
	if gfx: m.seen.global_position = m.terrain.at(Vector2(m.player.global_position.x, m.player.global_position.z) + Vector2(2, -18)); m.player.rotation.y = 0; 
	ok(await until(func(): return m.seen.state == "chase", 60), "notices and chases")
	await shot("1chase")
	ok(await until(func(): return m.busy, 30), "catches the player")
	await until(func(): return false, 0.5); await shot("2caught")
	ok(m.lives == 2, "2 lives left")
	await until(func(): return m.ui.black >= 1.0, 5); await until(func(): return false, 0.3); await shot("3black")
	ok(await until(func(): return not m.busy, 12), "wakes up")
	await until(func(): return false, 0.3); await shot("4awake")
	ok(m.in_cave and m.player.wounds == 1 and m.player.is_on_floor(), "in the cave, wounded, on the floor, SEEN is %d m away" % m.seen.global_position.distance_to(m.player.global_position))
	if gfx: get_tree().quit(); return
	ok(m.seen.state == "patrol" and m.seen.inside, "he patrols the cave")
	# he must be able to reach any point of the cave
	var bad = 0
	m.seen.grace = 9999
	for id in m.seen.graph.get_point_ids():
		if id == 0: continue
		var g = m.seen.graph.get_point_position(id); m.seen.goal = g; m.seen.state_t = 0; m.seen.set_physics_process(false)
		var n = 0
		while Vector2(g.x - m.seen.global_position.x, g.z - m.seen.global_position.z).length() > 1.4 and n < 2400:
			n += 1; m.seen.move_to(g, 7.0, 1.0 / 60); 
			if n % 40 == 0: await get_tree().physics_frame
		if n >= 2400: bad += 1; print("  cannot reach ", g, " from ", m.seen.global_position)
		if absf(m.seen.global_position.y - g.y) > 1.6: bad += 1; print("  wrong height at ", g, " ", m.seen.global_position)
	ok(bad == 0, "he can reach all %d cave points" % (m.seen.graph.get_point_count() - 1))
	m.seen.set_physics_process(true); m.seen.grace = 0
	# the player sits still: patrol has to find him sooner or later; help by sending him over
	ok(await until(func():
		if m.seen.state == "patrol": m.seen.goal = m.player.global_position; m.seen.state_t = 0
		return m.busy, 120), "finds and catches the player in the cave"); ok(m.lives == 1, "last life")
	ok(await until(func(): return not m.busy, 12) and m.in_cave and m.player.wounds == 2, "second wake-up, badly wounded")
	# chase out of the cave
	m.teleport(Vector2(112, -170)); m.seen.global_position = Vector3(86, 0.2, -182); m.seen.inside = true; m.seen.set_state("chase")
	await get_tree().physics_frame; await get_tree().physics_frame
	ok(await until(func(): return not m.seen.inside or m.busy, 10), "follows the player out of the cave")
	ok(await until(func(): return m.ui.over, 60), "third catch ends the game"); ok(m.lives == 0, "0 lives")
	await tap(m.ui.again_pos())
	await until(func(): return get_tree().current_scene != null and get_tree().current_scene != m, 5)
	await until(func(): return get_tree().current_scene.get("seen") != null, 5)
	ok(get_tree().current_scene.lives == 3 and not get_tree().current_scene.ui.over, "TRY AGAIN starts over with 3 lives")
	get_tree().quit()
