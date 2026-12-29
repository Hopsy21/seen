extends Node3D
## SEEN - map prototype. Terrain layout is in terrain.gd, this file dresses it.
const TerrainScript := preload("res://scripts/terrain.gd")
const CaveScript := preload("res://scripts/cave.gd")
const SeenScript := preload("res://scripts/seen.gd")
const AudioScript := preload("res://scripts/audio.gd")
const CampScript := preload("res://scripts/camp.gd")
const StoryScript := preload("res://scripts/story.gd")
const QuestScript := preload("res://scripts/quest.gd")
const HandScript := preload("res://scripts/hand.gd")
const PlayerScript := preload("res://scripts/player.gd")
const UIScript := preload("res://scripts/ui.gd")
var chapter := 1
var trees := {"pine": 0.42, "spruce_dead": 0.2, "dead": 0.12, "birch": 0.13, "oak": 0.13}
const TREE_COUNT := 3600
const CHUNK := 24.0
const NEAR := 25.0          # detailed trees up to here (a phone cannot draw many of them)
const SHADE := 45.0         # trees cast shadows up to here
const FAR := 140.0          # no trees beyond this
var terrain
var player
var seen
const LIVES := 3
var lives := LIVES
var busy := false              # a catch, waking up or the end screen is running
var audio
var heart_t := 0.0
var ui
var day := false
var time := "night"            # morning, day, night
var camp
var story
var quest
var shadow := preload("res://scripts/shadow.gd").new()
var hand
var target := {}               # what the hand can use now
var floor_props := []          # things to drop onto the cave floor once physics runs
var sky := Color.BLACK
var in_cave := false
var cave_k := 0.0
var cave_node := Node3D.new()      # drawn only near the entrance and inside
var last_safe := Vector3.ZERO
var env := Environment.new()
var sun := DirectionalLight3D.new()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 1994
	get_viewport().scaling_3d_scale = 0.65 if DisplayServer.is_touchscreen_available() else 1.0
	Engine.max_fps = 60
	terrain = TerrainScript.new()
	terrain.build(self)
	_sky()
	_water(Vector3(-190, terrain.WATER_Y, -100), 140)
	_water(CaveScript.POOL, 34)
	_cave()
	camp = CampScript.new()
	camp.main = self
	camp.build()
	_forest()
	player = PlayerScript.new()
	add_child(player)
	hand = HandScript.new()
	player.cam.add_child(hand)
	hand.visible = false
	audio = AudioScript.new()
	add_child(audio)
	quest = QuestScript.new()
	quest.main = self
	quest.set_level(Engine.get_meta("level", "MEDIUM"))
	add_child(quest)
	quest.build()
	player.step.connect(func(): audio.play("step", 0.3, randf_range(-0.2, 0.2), 0.25))
	teleport(terrain.PLACES[0]["p"])
	seen = SeenScript.new()
	seen.player = player
	seen.main = self
	seen.position = CaveScript.LAIR
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = UIScript.new()
	ui.main = self
	ui.touch = DisplayServer.is_touchscreen_available()
	ui.map_tex = ImageTexture.create_from_image(terrain.map_image())
	layer.add_child(ui)
	add_child(seen)
	story = StoryScript.new()
	story.main = self
	add_child(story)
	shadow.main = self
	add_child(shadow)
	set_time("night")
	begin.call_deferred()

func begin() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	for q in floor_props: q[0].position = floor_at(q[0].position + Vector3(0, 1.2, 0)) + Vector3(0, q[1] + 0.02, 0)
	if Engine.get_meta("free_roam", false): return      # used by tests
	if Engine.has_meta("level"): start_story()
	else: story.menu()

func start_story() -> void:
	if Engine.get_meta("intro_done", false):
		await wake(0, "NIGHT", "GET OUT")
		story.go("night", "GET OUT OF THE CAVE")
	else: story.morning()

func _physics_process(d: float) -> void:
	target = {} if busy or not player.active else camp.pick()
	if hand.grab_t < 0.0: hand.visible = false
	# heartbeat: louder when wounded or when he is near
	var fear := 0.0
	if seen.visible: fear = clampf(1.0 - seen.global_position.distance_to(player.global_position) / 30.0, 0.0, 1.0)
	heart_t -= d
	if story.stage == "devoured": heart_t = 1.0
	if heart_t <= 0.0 and not ui.over and maxf(fear, player.wounds * 0.25) > 0.05:
		heart_t = lerpf(1.2, 0.5, fear)
		audio.play("heart", 0.3 + 0.5 * maxf(fear, player.wounds * 0.3), 0, 0.5)
		ui.beat = 1.0
	# safety net if anything ever falls out of the world
	if player.is_on_floor(): last_safe = player.global_position
	if player.global_position.y < -40.0:
		player.velocity = Vector3.ZERO
		player.global_position = last_safe + Vector3(0, 0.5, 0)
	# no moonlight under the rock
	var p: Vector3 = player.global_position
	in_cave = p.y < terrain.height(p.x, p.z) - 3.0
	cave_node.visible = in_cave or story.stage == "devoured" or p.distance_to(CaveScript.OUTSIDE) < 150.0
	cave_k = move_toward(cave_k, 1.0 if in_cave else 0.0, d * 0.7)
	env.ambient_light_energy = lerpf(0.9, 0.45, cave_k)
	env.background_color = sky.lerp(Color(0.004, 0.004, 0.006), cave_k * (0.0 if day else 1.0))
	env.fog_light_color = (sky * (1.0 if day else 0.6)).lerp(Color(0.004, 0.004, 0.006), cave_k)
	sun.light_energy = (1.25 if time == "morning" else 1.5 if day else 0.5) * (1.0 - cave_k)
	sun.visible = cave_k < 0.99
	_quality(d)

## Jumpscare in the player's face, then black
func grab(sec: float) -> void:
	busy = true
	show_map(false)
	player.active = false
	player.run = false
	player.velocity = Vector3.ZERO
	player.cam.current = true
	var face: Vector3 = seen.global_position - player.global_position
	face.y = 0.0
	if face.length() < 0.05 or face.length() > 6.0: face = -player.basis.z
	face = face.normalized()
	player.rotation.y = atan2(-face.x, -face.z)
	player.cam.rotation.x = 0.0
	seen.set_state("hold")
	seen.global_position = player.global_position + face * 0.8 - Vector3(0, 0.45, 0)
	seen.rotation.y = atan2(-face.x, -face.z)
	seen.show_anim("scream")
	seen.anim.seek(0.25, true)
	player.light.light_energy = 1.1
	audio.play("scream", 0.9, 0, 1.5)
	audio.play("sting", 0.7, 0, 1.5)
	ui.hurt = 1.0
	await get_tree().create_timer(sec).timeout
	ui.black = 1.0
	player.light.light_energy = player.LIGHT

## Coming to on the cave floor. spot = index into cave.gd WAKE
func wake(spot: int, first: String, second: String) -> void:
	busy = true
	ui.black = 1.0
	ui.note = first
	player.light.visible = true
	player.active = false
	player.velocity = Vector3.ZERO
	player.global_position = CaveScript.WAKE[spot % CaveScript.WAKE.size()] + Vector3(0, 0.5, 0)
	player.rotation.y = randf() * TAU
	last_safe = player.global_position
	cave_k = 1.0
	seen.go_home()
	seen.grace = 14.0
	audio.play("whisper", 0.5, 0.4, 2.5, 0.5)
	player.low = 1.0
	player.roll = 1.2
	await get_tree().create_timer(2.6).timeout
	ui.note = second
	var tw := create_tween().set_parallel()
	tw.tween_property(ui, "black", 0.0, 2.0)
	tw.tween_property(player, "low", 0.0, 2.2).set_delay(1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "roll", 0.0, 2.2).set_delay(1.2).set_trans(Tween.TRANS_SINE)
	await tw.finished
	player.active = true
	busy = false
	ui.note = ""
	ui.say(second, 2.5)

## SEEN got the player during the night
func caught() -> void:
	if busy: return
	quest.leave()
	if quest.level["life"]: lives -= 1
	await grab(1.3)
	if lives <= 0:
		story.devoured()
		return
	player.wounds = LIVES - lives
	await wake(player.wounds - 1, "%d LIVES LEFT" % lives if lives > 1 else "LAST LIFE", "YOU ARE IN HIS CAVE AGAIN")
	story.go("night", "GET OUT OF THE CAVE")

func floor_at(p: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 9, 0), 0xFFFFFFFF, [player.get_rid()]))
	return hit.position if hit else p

## The hand button: open, close, take
func use_hand() -> void:
	if busy or target.is_empty(): return
	hand.visible = true
	hand.grab()
	if target.has("door") and not target.has("act"):
		if quest.unlock(target): camp.swing(target)
	else: target["act"].call()

## Lower the resolution when the phone cannot keep up, raise it again when it can
var fps_t := 0.0
var slow := 0
func _quality(d: float) -> void:
	fps_t += d
	if fps_t < 1.5: return
	fps_t = 0.0
	var fps := Engine.get_frames_per_second()
	var vp := get_viewport()
	if DisplayServer.get_name() == "headless" or not ui.touch or Engine.get_meta("free_roam", false): return
	if fps < 27: vp.scaling_3d_scale = maxf(0.42, vp.scaling_3d_scale - 0.08)
	elif fps > 50: vp.scaling_3d_scale = minf(0.85, vp.scaling_3d_scale + 0.04)
	slow = slow + 1 if fps < 22 and vp.scaling_3d_scale < 0.45 else 0
	if slow == 3:      # still too slow: no more shadows
		sun.shadow_enabled = false
		player.light.shadow_enabled = false

func pick_level() -> void:
	Engine.remove_meta("level")
	if chapter == 1: restart()
	else: open_chapter(1)

func open_chapter(n: int) -> void:
	AudioServer.set_bus_volume_db(0, 0.0)
	get_tree().change_scene_to_file("res://main.tscn" if n == 1 else "res://chapter2.tscn")

func restart() -> void:
	AudioServer.set_bus_volume_db(0, 0.0)
	get_tree().reload_current_scene()

func teleport(p: Vector2) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = terrain.at(p) + Vector3(0, 0.4, 0)

func show_map(on: bool) -> void:
	if on and busy: return
	ui.release_all()
	ui.map_open = on
	player.active = not on and not busy
	if not ui.touch:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED

func set_day(on: bool) -> void:
	set_time("day" if on else "night")

func set_time(what: String) -> void:
	time = what
	day = what != "night"
	sky = {"morning": Color(0.60, 0.585, 0.56), "day": Color(0.56, 0.62, 0.66), "night": Color(0.035, 0.048, 0.085)}[what]
	env.ambient_light_color = {"morning": Color(0.62, 0.62, 0.68), "day": Color(0.6, 0.66, 0.72), "night": Color(0.16, 0.2, 0.32)}[what]
	env.fog_density = {"morning": 0.013, "day": 0.0022, "night": 0.007}[what]
	sun.light_color = {"morning": Color(1, 0.80, 0.58), "day": Color(1, 0.95, 0.85), "night": Color(0.55, 0.66, 1.0)}[what]
	sun.rotation_degrees = Vector3(-17, 75, 0) if what == "morning" else Vector3(-38, 140, 0)
	player.light.visible = not day and quest.hide_in == null
	sun.shadow_enabled = day            # at night only the torch casts shadows

func _sky() -> void:
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 34
	add_child(sun)

func _water(at: Vector3, side: float) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(side, side)
	mi.mesh = pm
	mi.position = at
	mi.material_override = water_mat()
	add_child(mi)

func water_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.04, 0.09, 0.12, 0.88)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic_specular = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## Cave geometry comes ready-made from tools/bake.gd; edit the layout in cave.gd
func _cave() -> void:
	var data := load("res://baked/cave.res")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("noise", load("res://baked/noise.res"))
	var body := StaticBody3D.new()
	add_child(body)
	add_child(cave_node)
	for mesh in data.get_meta("meshes"):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		cave_node.add_child(mi)
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_trimesh_shape()
		body.add_child(cs)
	# dripstone: base point, height (negative hangs from the ceiling), radius
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 7
	cone.rings = 1
	var spikes: Array = data.get_meta("spikes")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	mm.instance_count = spikes.size()
	for i in spikes.size():
		var base: Vector3 = spikes[i][0]
		var h: float = spikes[i][1]
		var r: float = spikes[i][2]
		var b := Basis.from_scale(Vector3(r, absf(h), r))
		if h < 0.0: b = Basis(Vector3.RIGHT, PI) * b
		mm.set_instance_transform(i, Transform3D(b, base + Vector3(0, h / 2.0, 0)))
		if h > 0.0:
			var cs := CollisionShape3D.new()
			var cy := CylinderShape3D.new()
			cy.radius = r * 0.7
			cy.height = h
			cs.shape = cy
			cs.position = base + Vector3(0, h / 2.0, 0)
			body.add_child(cs)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.35, 0.3)
	m.roughness = 0.5
	mmi.material_override = m
	cave_node.add_child(mmi)

## The tree models come with a flat patch of ground around the trunk; drop those triangles
func _strip_ground(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			var a := v[idx[i]]
			var b := v[idx[i + 1]]
			var c := v[idx[i + 2]]
			var top := maxf(a.z, maxf(b.z, c.z))
			var rad := maxf(Vector2(a.x, a.y).length(), maxf(Vector2(b.x, b.y).length(), Vector2(c.x, c.y).length()))
			if top < 0.6 and rad > 0.9: continue
			keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out

func _tree_mesh(path: String) -> Mesh:
	var s: Node = load(path).instantiate()
	var mesh: Mesh = s.find_children("*", "MeshInstance3D", true, false)[0].mesh
	mesh = _strip_ground(mesh)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/tree_wind.gdshader")
	sm.set_shader_parameter("height", mesh.get_aabb().end.z)
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, sm)
	s.free()
	return mesh

## Places where no tree may stand
func blocked(p: Vector2, g: Vector3) -> bool:
	if g.y < -0.6 and p.distance_to(Vector2(-190, -100)) < 75.0: return true
	if terrain.normal(p.x, p.y).y < 0.86 or terrain.trail_dist(p) < 4.0 or terrain.ramp_dist(p) < 5.0: return true
	if absf(terrain.road_at(p).x) < 7.5 or terrain.river_dist(p) < 13.0: return true
	if ((p - CampScript.CENTER) / Vector2(33, 27)).length() < 1.0 or p.distance_to(CampScript.JACKET) < 5.0 or p.distance_to(CampScript.TOWER) < 9.0 or p.distance_to(QuestScript.STATION) < 14.0: return true
	if terrain.MOUTH.grow(3.0).has_point(p): return true
	if p.distance_to(Vector2(165, 190)) < 34.0: return true
	return false

func tree_at(_p: Vector2, type: String) -> String:
	return type

func _forest() -> void:
	var dens := FastNoiseLite.new()
	dens.seed = 7
	dens.frequency = 0.014
	var groups := {}
	var made := 0
	for i in 40000:
		if made >= TREE_COUNT: break
		var p := Vector2(rng.randf_range(-305, 305), rng.randf_range(-305, 305))
		if rng.randf() > clampf(dens.get_noise_2dv(p) * 1.6 + 0.6, 0.06, 1.0): continue
		var g: Vector3 = terrain.at(p)
		if blocked(p, g): continue
		var r := rng.randf()
		var type := "pine"
		for k in trees:
			r -= trees[k]
			if r < 0.0:
				type = k
				break
		type = tree_at(p, type)
		var sc := rng.randf_range(0.8, 1.35)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc) * Basis(Vector3.RIGHT, -PI / 2)
		var key := Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))
		if not groups.has(key): groups[key] = {}
		if not groups[key].has(type): groups[key][type] = []
		groups[key][type].append(Transform3D(b, g - Vector3(0, 0.1, 0)))
		made += 1
	var meshes := {}
	for k in trees:
		meshes[k] = [_tree_mesh("res://models/trees/%s_hi.glb" % k), _tree_mesh("res://models/trees/%s_lo.glb" % k)]
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.35
	trunk.height = 5
	for key in groups:
		var mid := Vector2(key.x + 0.5, key.y + 0.5) * CHUNK
		var origin: Vector3 = terrain.at(mid)
		var body := StaticBody3D.new()      # one body per chunk keeps collision checks cheap
		body.position = origin
		add_child(body)
		for k in groups[key]:
			var xf: Array = groups[key][k]
			for x in xf:
				var cs := CollisionShape3D.new()
				cs.shape = trunk
				cs.position = x.origin - origin + Vector3(0, 2.4, 0)
				body.add_child(cs)
			for lod in 3:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = meshes[k][mini(lod, 1)]
				mm.instance_count = xf.size()
				for i in xf.size():
					mm.set_instance_transform(i, Transform3D(xf[i].basis, xf[i].origin - origin))
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				# same box for both versions, so they swap at exactly the same distance
				mmi.custom_aabb = AABB(Vector3(-CHUNK / 2 - 6, -30, -CHUNK / 2 - 6), Vector3(CHUNK + 12, 60, CHUNK + 12))
				if lod == 0:
					mmi.visibility_range_end = NEAR
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				elif lod == 2:      # simple trees throw the shadows
					mmi.visibility_range_end = SHADE
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				else:
					mmi.visibility_range_begin = NEAR
					mmi.visibility_range_end = FAR
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.position = origin
				add_child(mmi)
	print("trees: ", made, "  chunks: ", groups.size())
