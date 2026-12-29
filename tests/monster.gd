extends Node3D
func _ready():
	var we = WorldEnvironment.new(); var e = Environment.new(); we.environment = e; e.background_mode = 1; e.background_color = Color(0.30, 0.33, 0.37); e.ambient_light_source = 2; e.ambient_light_color = Color(0.7, 0.8, 1); e.ambient_light_energy = 0.55; e.tonemap_mode = 2; add_child(we)
	var s = DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, 40, 0); s.shadow_enabled = true; s.light_energy = 1.9; add_child(s)
	var g = MeshInstance3D.new(); g.mesh = PlaneMesh.new(); g.mesh.size = Vector2(120, 120); var gm = StandardMaterial3D.new(); gm.albedo_color = Color(0.16, 0.17, 0.12); g.material_override = gm; add_child(g)
	var man = MeshInstance3D.new(); man.mesh = CapsuleMesh.new(); man.mesh.radius = 0.3; man.mesh.height = 1.8; man.position = Vector3(3.2, 0.9, 1); add_child(man)
	var n = load("res://models/siren_head.glb").instantiate(); add_child(n); var a = n.find_children("*", "AnimationPlayer", true, false)[0]
	var c = Camera3D.new(); add_child(c); c.current = true; var k = 0
	for q in [["idle", 0.0, 25, 19, 6, 40], ["idle", 1.5, 200, 19, 6, 40], ["walk", 0.5, 80, 20, 6, 40], ["howl", 2.2, 20, 20, 6.5, 40], ["grab", 1.3, 60, 19, 4.5, 40], ["idle", 0.0, 15, 5.5, 11.0, 40], ["howl", 2.2, 70, 5.5, 11.3, 40], ["idle", 0.0, 30, 6, 7.6, 40]]:
		a.play(q[0]); a.seek(q[1], true); a.pause(); c.fov = q[5]; var r = deg_to_rad(q[2]); c.position = Vector3(sin(r) * q[3], q[4] + 0.5, cos(r) * q[3]); c.look_at(Vector3(0, q[4], 0.2))
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/m_%d.png" % [OS.get_environment("OUT"), k]); k += 1
	get_tree().quit()
