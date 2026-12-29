extends Node3D
func _ready():
	var we = WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = 1; we.environment.background_color = Color(0.5, 0.55, 0.6); we.environment.ambient_light_source = 2; we.environment.ambient_light_color = Color(0.8, 0.88, 1); we.environment.ambient_light_energy = 0.7; we.environment.tonemap_mode = 2; add_child(we)
	var s = DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 35, 0); s.shadow_enabled = true; s.light_energy = 1.6; add_child(s)
	var g = MeshInstance3D.new(); g.mesh = PlaneMesh.new(); g.mesh.size = Vector2(80, 80); var gm = StandardMaterial3D.new(); gm.albedo_color = Color(0.2, 0.22, 0.14); g.material_override = gm; add_child(g)
	var c = Camera3D.new(); c.fov = 45; add_child(c); var k = 0
	for q in [["camp/station", 20, 15, 2.2], ["camp/station", 200, 13, 2.2], ["camp/station", 0, 1.0, 1.7], ["car_fix", 35, 5.6, .7], ["car_fix", 200, 4.2, .9], ["car_fix", 181, 2.0, .7], ["car_fix", 5, 3.4, .9], ["camp/locker", 20, 4, 1], ["camp/chest", 25, 2.4, .3], ["camp/shotgun", 100, 1.6, 0.05], ["camp/scrap", 25, 5, .4], ["camp/speaker", 25, 8, 3]]:
		var n = load("res://models/" + q[0] + ".glb").instantiate(); add_child(n)
		var pm = ShaderMaterial.new(); pm.shader = load("res://shaders/prop.gdshader"); n.get_node("body").material_override = pm
		for d in n.get_children():
			if not d.name.begins_with("door"): continue
			for c2 in d.get_children():
				if c2.name.ends_with("body"): c2.material_override = pm
				if c2.name.ends_with("solid"): c2.visible = false
			var inf = d.name.split("_"); d.quaternion = d.quaternion * Quaternion(Vector3.RIGHT if inf.size() > 8 else Vector3.UP, -deg_to_rad(float(inf[2])))
		if n.has_node("solid"): n.get_node("solid").visible = false
		g.visible = q[0] != "camp/bridge"
		var a = deg_to_rad(q[1]); var t = Vector3(0, q[3], 0)
		c.position = t + Vector3(sin(a), 0.18 if q[2] != 2.0 else 0.75, cos(a)) * q[2]
		if q[2] == 1.0: c.position = Vector3(-1.6, 1.9, 1.9); t = Vector3(1.6, 1.1, -1.4); c.fov = 75
		else: c.fov = 45
		c.look_at(t)
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/g_%02d.png" % [OS.get_environment("OUT"), k]); k += 1; n.queue_free()
	get_tree().quit()
