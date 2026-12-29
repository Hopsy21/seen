extends Node
func _ready():
	Engine.set_meta("free_roam", true)
	var m = load("res://main.tscn").instantiate(); add_child(m)
	var out = OS.get_environment("OUT")
	var half = int(OS.get_environment("HALF"))
	m.ui.touch = true
	m.seen.set_physics_process(false); m.seen.visible = true
	m.seen.global_position = Vector3(-49, -4, -172)
	var c = Camera3D.new(); add_child(c); c.far = 1500; c.fov = 60
	var T = m.terrain
	var shots = [
		["a_over", true, Vector3(0, 190, 330), Vector3(-10, 0, 130)],
		["b_camp", "morning", Vector3(-4, 9, 150), Vector3(-42, 0, 125)],
		["c_fire", "morning", T.at(Vector2(-33, 124)) + Vector3(0, 1.8, 0), T.at(Vector2(-57, 134)) + Vector3(0, 1.4, 0)],
		["d_bridge", "morning", Vector3(17, 3.5, 209), Vector3(-2, -3, 224)],
		["e_road", "morning", T.at(Vector2(1, 172)) + Vector3(0, 1.8, 0), T.at(Vector2(-4, 140)) + Vector3(0, 1, 0)],
		["f_gate", "morning", T.at(Vector2(-2, 134)) + Vector3(0, 1.7, 0), T.at(Vector2(-25, 130)) + Vector3(0, 1.8, 0)],
		["g_tower", true, T.at(Vector2(165, 30)) + Vector3(0, 2, 0), T.at(Vector2(182, 21)) + Vector3(0, 8, 0)],
		["h_barrier", "morning", T.at(Vector2(1, 201)) + Vector3(0, 1.7, 0), Vector3(0, .8, 222)],
		["i_campn", false, Vector3(-30, 0.3, 129), Vector3(-53, 0, 141)],
		["j_lair", false, Vector3(-42.5, -3.6, -177.5), Vector3(-50, 0, -171.5)],
		["k_wreck", "morning", T.at(Vector2(1, 87)) + Vector3(0, 1.7, 0), T.at(Vector2(7, 78)) + Vector3(0, .6, 0)],
		["l_map", false, Vector3(0, 0.3, 152), Vector3(0, 0, 100)]]
	for i in 4: await get_tree().physics_frame
	for si in shots.size():
		if si % 2 != half: continue
		var s = shots[si]
		if s[1] is String: m.set_time(s[1])
		else: m.set_day(s[1])
		m.ui.visible = s[1] is bool and not s[1]
		if m.ui.visible:
			m.player.active = false
			m.player.velocity = Vector3.ZERO
			m.player.global_position = s[2]; m.player.look_at(Vector3(s[3].x, s[2].y, s[3].z))
			m.player.cam.current = true
		else:
			c.global_position = s[2]; c.look_at(s[3]); c.current = true
		if s[0] == "l_map": m.show_map(true)
		for i in 3: await get_tree().physics_frame
		if "seen" in s[0] or "lair" in s[0]: m.seen.rotation.y = atan2(s[2].x - s[3].x, s[2].z - s[3].z); m.seen.anim.play("stare"); m.seen.anim.advance(1.0)
		m.cave_k = 1.0 if m.in_cave else 0.0
		if s[0] == "a_over": m.env.fog_enabled = false
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		m.env.fog_enabled = true
		get_viewport().get_texture().get_image().save_png(out + "/" + s[0] + ".png")
	get_tree().quit()
