extends "res://tests/intro.gd"
# Chapter 2. PART=look: pictures, story: the whole way, hunt: chase, hiding indoors, three catches
func _ready():
	var part = OS.get_environment("PART"); Engine.set_meta("free_roam", true); Engine.set_meta("level", "MEDIUM")
	m = load("res://chapter2.tscn").instantiate(); add_child(m); await rest(0.4); await call(part); get_tree().quit()
func cam(n, p, to, fov = 65):
	var k = Camera3D.new(); add_child(k); k.fov = fov; k.global_position = p; k.look_at(to); k.current = true; m.player.light.top_level = true; m.player.light.global_transform = k.global_transform
	await rest(0.4); await shot(n); m.player.light.top_level = false; m.player.light.transform = Transform3D(Basis(), Vector3(0.2, -0.2, 0)); m.player.cam.current = true; k.queue_free()
func look():
	m.ui.visible = false; var T = m.terrain; m.giant.global_position = T.at(Vector2(-5.5, 44)); m.giant.set_state("still")
	m.set_time("day")
	for q in [["t_air", Vector3(60, 62, 120), Vector3(0, 0, 0), 60], ["t_street", Vector3(1.5, 2.5, 66), Vector3(0, 4, 20), 70], ["t_camp", Vector3(-118, 14, 30), Vector3(-172, 1, 66), 65], ["t_crater", Vector3(112, 20, -50), Vector3(172, -8, -96), 70]]: m.teleport(Vector2(q[1].x, q[1].z)); await cam(q[0], q[1], q[2], q[3])
	m.set_time("night"); m.player.light.visible = true
	for q in [["t_n_street", Vector3(1.5, 2.0, 84), Vector3(0, 5, 44), 70], ["t_n_shop", Vector3(18, 1.8, 0.5), Vector3(23, 2, 9), 70], ["t_n_house", m.camp.huts[0].transform * Vector3(-3.0, 1.9, 2.6), m.camp.huts[0].transform * Vector3(2.0, 0.9, -0.6), 78], ["t_n_tent", m.camp.med.transform * Vector3(0.3, 1.8, 7.5), m.camp.med.transform * Vector3(0, 1.0, 0), 70], ["t_n_crater", Vector3(128, 4, -66), Vector3(172, -10, -96), 70]]: m.teleport(Vector2(q[1].x, q[1].z)); await cam(q[0], q[1], q[2], q[3])
	m.ui.visible = true
func grab_thing(n):
	var t = m.camp.things.filter(func(q): return q.label == n and q.node.visible)[0]; var h = m.camp.handle_pos(t); m.player.global_position = h + (t.node.get_parent().transform.basis.z if false else Vector3(0, 0, 0)) + Vector3(0.0, 0.2, 0.0); return [t, h]
func story():
	var s = m.story; s.go("town"); await walk(Vector2(8, 215)); await walk(Vector2(-3, 150)); await walk(Vector2(3, 116)); await walk(Vector2(5.4, 96)); await walk(Vector2(3, 80)); ok(s.stage == "shop", "reached the town on foot")
	await walk(Vector2(0, 45)); await walk(Vector2(0, 2)); await walk(Vector2(22.4, 3)); var d = m.quest.doors_of(m.camp.shop, "DOOR")[0]; face(m.camp.handle_pos(d)); await walk(Vector2(22.6, 7.0), .4); face(m.camp.handle_pos(d)); await rest(.2)
	ok(m.target.get("label") == "DOOR", "hand at the shop door"); m.use_hand(); await rest(.8); await walk(Vector2(23, 10.8), .4); await walk(Vector2(20.1, 9.5), .4)
	var g = m.camp.things.filter(func(q): return q.label == "GEIGER COUNTER")[0]; face(m.camp.handle_pos(g)); await rest(.2); ok(m.target.get("label") == "GEIGER COUNTER", "hand at the geiger counter"); await shot("t_geiger"); m.use_hand(); ok(s.stage == "camp" and m.ui.dose >= 0, "counter runs")
	var o = m.camp.things.filter(func(q): return q.label == "MILITARY ORDER")[0]; var f = m.camp.med.transform * Vector3(0, 0, 8); m.teleport(Vector2(f.x, f.z)); f = m.camp.med.transform * Vector3(0.6, 0, 0.6); await walk(Vector2(f.x, f.z), .5); face(m.camp.handle_pos(o)); await rest(.2)
	ok(m.target.get("label") == "MILITARY ORDER", "walked into the tent, hand at the order"); await shot("t_order"); m.use_hand(); ok(s.stage == "crater", "go to the crater")
	m.teleport(Vector2(116, -50)); await walk(Vector2(130, -67)); await walk(m.terrain.CRATER + Vector2(-1, 0), 1.2); o = m.camp.things.filter(func(q): return q.label == "DEREK'S TAPE")[0]; face(m.camp.handle_pos(o)); await rest(.2)
	ok(m.target.get("label") == "DEREK'S TAPE", "in the crater, radiation %d %%" % (m.dose * 100)); await shot("t_tape"); m.use_hand(); ok(s.stage == "run", "run"); await walk(Vector2(130, -67)); ok(m.dose < 0.9, "out again, %d %%" % (m.dose * 100))
	m.teleport(Vector2(-22, -20)); await walk(Vector2(-22, -36), 2.0); await rest(3); ok(m.ui.over, "chapter ends in the church"); await shot("t_end")
	m.set_physics_process(true)
func hunt():
	var g = m.giant; m.story.stage = "shop"; g.hide_among_poles(); ok(g.state == "still" and g.flat().distance_to(g.you()) > 40, "pretends to be a pole %d m away" % g.flat().distance_to(g.you()))
	var h = m.camp.huts[0]; var at = h.transform * Vector3(1.0, 0, 9.0); g.global_position = m.terrain.at(Vector2(0, 66)); g.set_state("still"); m.teleport(Vector2(0, 46)); ok(await until(func(): return g.state == "howl", 5), "wakes up and howls"); await rest(1.6); face(g.global_position + Vector3(0, 7, 0)); await shot("t_howl"); ok(m.ui.ears > 0.1, "ears hurt %.2f, shake %.2f" % [m.ui.ears, m.player.shake])
	ok(await until(func(): return g.state == "chase", 5), "hunts"); var e0 = m.ui.ears
	var i = h.transform * Vector3(-3.0, 0.4, -1.5); m.player.global_position = i; await rest(0.6); ok(m.indoors, "inside a house"); ok(await until(func(): return g.state == "search", 14), "loses you"); ok(m.lives == 3, "house protects"); ok(await until(func(): return g.state in ["roam", "still", "look"], 25), "goes away")
	for n in [2, 1, 0]:
		m.teleport(Vector2(0, 20)); g.global_position = m.terrain.at(Vector2(0, 36)); g.last = g.you(); g.set_state("chase"); ok(await until(func(): return m.busy, 8), "catches"); var e = m.ui.ears
		if n == 0: for k in 6: await rest(1.15); await shot("t_lift%d" % k)
		else: await rest(2.2); await shot("t_catch%d" % n)
		ok(await until(func(): return m.ui.over if n == 0 else not m.busy, 16), "over" if n == 0 else "wakes up"); ok(m.lives == n, "%d lives" % n)
func voice():
	var g = m.giant; m.story.stage = "shop"; g.hide_among_poles(); ok(g.clips.size() == 20 and g.clips.values().all(func(c): return c != null and c.get_length() > 1.0), "%d voice clips" % g.clips.size())
	g.talk_t = 0.0; await rest(.3); ok(g.talking() or g.breath.playing, "pole speaks: " + g.said); g.hush()
	g.speak("whisper"); await rest(.1); ok(g.breath.playing and g.breath.global_position.distance_to(m.player.cam.global_position) < 2.5, "whisper behind you: " + g.said); g.hush()
	g.global_position = m.terrain.at(Vector2(0, 90)); m.teleport(Vector2(0, 40)); g.last = g.you(); g.set_state("howl"); await until(func(): return g.state == "chase", 6); ok(g.said in g.WORDS["found"] and g.talking(), "found: " + g.said)
	g.set_state("search"); g.hush(); await rest(1.0 + .2); ok(g.said in g.WORDS["search"] or g.state != "search", "search: " + g.said)
	m.quiet(); ok(not g.talking() and not g.breath.playing, "silent when off")
func head():
	m.ui.visible = false; var g = m.giant; g.global_position = m.terrain.at(Vector2(0, 40)); g.rotation.y = 0; g.set_state("still"); m.teleport(Vector2(0, 60)); await rest(.3)
	var h = g.horn(); print("horn ", h, " bone ", g.skel.get_bone_global_pose(g.skel.find_bone("head")))
	await cam("h0", h[0] + h[1] * 4.0, h[0]); await cam("h1", g.global_position + Vector3(0, 10.5, 5), g.global_position + Vector3(0, 10.5, 0))
	for n in g.find_children("*", "MeshInstance3D", true, false): for i in n.mesh.get_surface_count(): var mm = n.mesh.surface_get_material(i); print(mm.resource_name, " ", mm.albedo_color, " vc ", mm.vertex_color_use_as_albedo, " cull ", mm.cull_mode, " srgb ", mm.vertex_color_is_srgb, " met ", mm.metallic)
	for n in g.find_children("*", "MeshInstance3D", true, false): var mm = n.mesh.surface_get_material(1); mm.cull_mode = 0; mm.metallic = 0.0; mm.roughness = 0.9
	await cam("h2", h[0] + h[1] * 4.0, h[0])
func lift():
	m.story.stage = "shop"; m.lives = 1; m.teleport(Vector2(0, 20)); var g = m.giant; g.global_position = m.terrain.at(Vector2(0, 30)); g.last = g.you(); g.set_state("chase"); await until(func(): return m.busy, 8)
	for k in 6: await rest(1.15); print("light ", m.player.light.visible, " ", get_viewport().get_camera_3d().get_children().map(func(q): return [q, q.global_rotation_degrees, q.visible]), get_viewport().get_camera_3d().global_rotation_degrees); await shot("t_lift%d" % k)
