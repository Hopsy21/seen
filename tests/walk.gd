extends Node
# A bot walks trails, ramps and the cave with the real player body.  PART=trails|ramps|cave|seen|lod
func _ready():
	Engine.set_meta("free_roam", true)
	var part = OS.get_environment("PART")
	var m = load("res://main.tscn").instantiate(); add_child(m)
	await get_tree().physics_frame
	var T = m.terrain
	var routes = []
	if part == "trails":
		for tr in T.TRAILS: routes.append(tr.duplicate())
		routes.append([Vector2(2.2, 204), Vector2(-1, 168), Vector2(3, 132), Vector2(9, 98), Vector2(6, 90), Vector2(1, 60), Vector2(0, 48)])     # road
		routes.append([Vector2(-8, 226), Vector2(-40, 225), Vector2(-70, 227), Vector2(-86, 197), Vector2(-94, 170), Vector2(-88, 147), Vector2(-71, 135)])   # climb out of the gorge
	elif part == "ramps":
		for r in T.RAMPS: routes.append([r[1], r[0]]); routes.append([r[0], r[1]])
	else:
		var cr = m.CaveScript.new(T).routes()
		var back = cr[0].duplicate(); back.reverse()
		routes = [cr[0], back.slice(0, back.size()), cr[1]]
		if part == "seen":
			for c in m.player.get_children():
				if c is CollisionShape3D: c.shape.height = 2.5; c.shape.radius = 0.5; c.position.y = 1.25
	m.seen.set_physics_process(false); m.seen.visible = false
	Engine.time_scale = 8.0; Engine.physics_ticks_per_second = 480; Engine.max_physics_steps_per_frame = 64
	var bad = 0
	for i in routes.size():
		var rt = routes[i]
		if part in ["cave", "seen"] and i > 0:
			# start inside: put the bot on the cave floor
			var fl = 99.0
			var sp = m.get_world_3d().direct_space_state
			var y0 = {1: 0.0, 2: 0.0}[i]
			var hit = sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(rt[0].x, y0 + 0.8, rt[0].y), Vector3(rt[0].x, -30, rt[0].y)))
			if hit.is_empty(): print("NO FLOOR at ", rt[0]); bad += 1; continue
			m.player.velocity = Vector3.ZERO
			m.player.global_position = hit.position + Vector3(0, 0.3, 0)
		else: m.teleport(rt[0])
		for j in range(1, rt.size()):
			var n = 0
			var limit = int(rt[j-1].distance_to(rt[j]) / 7.2 * 60 * 2.0) + 240
			while true:
				var p = Vector2(m.player.global_position.x, m.player.global_position.z)
				if p.distance_to(rt[j]) < 1.5: break
				n += 1
				if n > limit: break
				var d = rt[j] - p
				m.player.rotation.y = atan2(-d.x, -d.y)
				m.player.move = Vector2(0, -1); m.player.run = true
				await get_tree().physics_frame
			if n > limit:
				bad += 1; print("STUCK route ", i, " leg ", j, " at ", m.player.global_position, " target ", rt[j]); break
			if part == "cave" and i == 0 and j % 3 == 0: print("  y ", snappedf(m.player.global_position.y, 0.1), " in_cave ", m.in_cave)
	print(part, ": routes ", routes.size(), " stuck ", bad)
	get_tree().quit()
