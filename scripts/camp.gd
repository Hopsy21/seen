extends RefCounted
## Everything people built: road furniture, bridge, camp, cars - and what lies in SEEN's lair.
## Models come from tools/models_py. Yaw 0 looks along +Z.
const CENTER := Vector2(-40, 127)
const HUTS := [
	["hut_brown", Vector2(-24, 143), "1"], ["aframe", Vector2(-38, 148), "2"], ["hut_green", Vector2(-53, 143), "3"],
	["hut_brown", Vector2(-61, 130), "4"], ["aframe", Vector2(-57, 110), "5"], ["lodge", Vector2(-38, 107), ""],
	["hut_ruin", Vector2(-20, 113), "6"],
]
const CABIN4 := Vector2(-61, 130)
const JACKET := Vector2(-73, 119)
const TOWER := Vector2(182, 21)
const CAR := Vector2(-4.2, 151)
var main
var mats := {}
var backpack := Vector3.ZERO
var things := []          # everything the hand can use: {node, handle, label, act}
var bag_node: Node3D
var jacket_node: Node3D
var huts := []            # by number; 0 = lodge
var car: Node3D
var derek: Node3D
var wreck: Node3D
var tower: Node3D
var barrier: Node3D

func mat(paint := Color.WHITE, rust := 0.25) -> ShaderMaterial:
	var key := [paint, rust]
	if not mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/prop.gdshader")
		m.set_shader_parameter("noise", load("res://baked/noise.res"))
		m.set_shader_parameter("paint", paint)
		m.set_shader_parameter("rust", rust)
		mats[key] = m
	return mats[key]

func path(file: String) -> String:
	return "res://models/%s%s.glb" % ["" if file.begins_with("car") else "camp/", file]

func put(file: String, pos: Vector3, yaw := 0.0, m: Material = null, far := 120.0) -> Node3D:
	var n: Node3D = load(path(file)).instantiate()
	n.position = pos
	n.rotation.y = yaw
	main.add_child(n)
	n.get_node("body").material_override = m if m else mat()
	for c in n.get_children():
		if c is GeometryInstance3D and far > 0.0: c.visibility_range_end = far
	for c in n.get_children():
		if c.name.begins_with("door"): _door(c, n.get_node("body").material_override, far, n)
	if n.has_node("solid"):      # simple shapes for collision only
		var s: MeshInstance3D = n.get_node("solid")
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh: ConcavePolygonShape3D = s.mesh.create_trimesh_shape()
		sh.backface_collision = true
		cs.shape = sh
		body.add_child(cs)
		n.add_child(body)
		s.queue_free()
	return n

## A moving part. Its opening angle, handle and label come with the model (see kit.py)
func _door(d: Node3D, m: Material, far: float, own: Node3D) -> void:
	var info := d.name.split("_")      # door_<number>_<angle>_<starts open>_<handle x>_<y>_<z in cm>_<label>
	for c in d.get_children():
		if not c is MeshInstance3D: continue
		if c.name.ends_with("body"): c.material_override = m
		if far > 0.0: c.visibility_range_end = far
		if c.name.ends_with("solid"):
			var body := AnimatableBody3D.new()
			var cs := CollisionShape3D.new()
			var sh := ConvexPolygonShape3D.new()
			sh.points = c.mesh.get_faces()
			cs.shape = sh
			body.add_child(cs)
			body.sync_to_physics = false
			d.add_child(body)
			d.set_meta("shape", cs)
			c.queue_free()
	var t := {"node": d, "handle": Vector3(int(info[4]), int(info[5]), int(info[6])) / 100.0, "label": info[7], "open": info[3] == "1", "rest": d.quaternion, "angle": deg_to_rad(float(info[2])), "busy": false, "door": true, "own": own, "axis": Vector3.RIGHT if info.size() > 8 else Vector3.UP}
	if t["open"]: d.quaternion = t["rest"] * Quaternion(t["axis"], -t["angle"])
	things.append(t)

func handle_pos(t: Dictionary) -> Vector3:
	return t["node"].global_transform * t["handle"]

func swing(t: Dictionary, loud := 0.5) -> void:
	if t["busy"]: return
	t["busy"] = true
	t["open"] = not t["open"]
	var tin: bool = t["label"] in ["CAR DOOR", "TRUNK", "ENGINE", "POWER"]
	main.audio.play("creak" if not tin else "click", loud, 0, 0.7)
	if not t["open"] or tin: main.audio.play("slam", loud, 0, 0.35, 0.5)
	var cs: CollisionShape3D = t["node"].get_meta("shape") if t["node"].has_meta("shape") else null
	if cs: cs.disabled = true      # so it cannot push or trap anyone while it moves
	var to: Quaternion = t["rest"] * Quaternion(t["axis"], -t["angle"]) if t["open"] else t["rest"]
	var tw: Tween = main.create_tween()
	tw.tween_property(t["node"], "quaternion", to, 0.55).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if cs: cs.disabled = false
	t["busy"] = false

## What the hand would use right now, or {}
func pick() -> Dictionary:
	var cam: Camera3D = main.player.cam
	if main.quest.hide_in: return {"label": "LOCKER", "verb": "GET OUT OF THE", "act": main.quest.leave}
	var space := main.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var best := {}
	var score := 0.55
	for t in things:
		if not is_instance_valid(t["node"]) or not t["node"].visible or t.get("off", false): continue
		var v: Vector3 = handle_pos(t) - cam.global_position
		var dist := v.length()
		if dist > 2.4: continue
		if t.has("inside") and t["inside"].size() > 0 and not t["inside"].any(func(q): return q["open"]): continue
		var s: float = -cam.global_basis.z.dot(v / maxf(dist, 0.01)) + (0.5 if dist < 0.7 else 0.0) - dist * 0.06
		if s > score:
			if dist > 0.9:      # not through walls
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + v, 0xFFFFFFFF, [main.player.get_rid()]))
				if hit and hit.position.distance_to(cam.global_position + v) > 0.95: continue
			score = s
			best = t
	return best

func on(p: Vector2, dy := 0.0) -> Vector3:
	return main.terrain.at(p) + Vector3(0, dy, 0)

## Night: he broke a tree and dropped it on our car. The cabin is flat, the boot and the engine can still be opened.
var tree: Node3D
func drop_tree() -> void:
	if tree: return
	tree = put("fallen", car.position, car.rotation.y, null, 170.0)
	for n in car.find_children("*", "MeshInstance3D", true, false):
		if n.name.ends_with("glass"): n.visible = false
		elif n.name.ends_with("body"): _crush(n)
	for t in things:
		if t.has("door") and t["own"] == car and t["label"] == "CAR DOOR": t["off"] = true

func _crush(n: MeshInstance3D) -> void:
	var xf := car.global_transform.affine_inverse() * n.global_transform
	var inv := xf.affine_inverse()
	var out := ArrayMesh.new()
	for i in n.mesh.get_surface_count():
		var arr: Array = n.mesh.surface_get_arrays(i)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for j in v.size():
			var p := xf * v[j]
			var k := exp(-pow((p.z + 0.28) / 0.85, 2.0)) * smoothstep(0.45, 0.95, p.y)
			p.y -= maxf(0.0, p.y - 0.62) * 0.66 * k
			p.x *= 1.0 + 0.07 * k
			p.y += sin(p.x * 9.0 + p.z * 5.0) * 0.025 * k
			v[j] = inv * p
		arr[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	n.mesh = out

func text(s: String, parent: Node3D, pos: Vector3, px: float, col: Color, yaw := 0.0) -> void:
	var l := Label3D.new()
	l.text = s
	l.font = preload("res://fonts/Creepster-Regular.ttf")
	l.font_size = 96
	l.pixel_size = px / 96.0
	l.outline_size = 0
	l.modulate = col
	l.shaded = true
	l.double_sided = false
	l.position = pos
	l.rotation.y = yaw
	l.visibility_range_end = 60
	parent.add_child(l)

func build() -> void:
	var T = main.terrain
	huts.resize(7)
	for h in HUTS:
		var to: Vector2 = CENTER - h[1]
		var n := put(h[0], on(h[1], 0.02), atan2(to.x, to.y))
		huts[int(h[2])] = n
		if h[2] != "": text(h[2], n, Vector3(0, 2.86, 2.27) if h[0] != "aframe" else Vector3(0, 3.09, 2.56), 0.42, Color(0.75, 0.72, 0.62))
		if h[2] == "4":
			backpack = n.transform * Vector3(-1.28, 0.42 + 0.56, -0.9)
			bag_node = put("backpack", backpack, n.rotation.y + 0.5)
			things.append({"node": bag_node, "handle": Vector3(0, 0.3, 0), "label": "BACKPACK", "act": func(): main.story.take_bag()})
	put("firepit", on(Vector2(-42, 135.5)))
	put("picnic", on(Vector2(-31, 118)), 0.5)
	put("picnic", on(Vector2(-48, 120)), -0.4)
	put("pump", on(Vector2(-29, 121)), -0.8)
	put("latrine", on(Vector2(-65, 147)), 2.4)
	var g := put("gate", on(Vector2(-11, 132)), PI / 2 - 0.2)
	text("CAMP MAPLE", g, Vector3(0.15, 3.06, 0.085), 0.62, Color(0.07, 0.05, 0.04))
	jacket_node = put("jacket", on(JACKET, 0.02), 0.6)
	things.append({"node": jacket_node, "handle": Vector3(0, 0.1, 0), "label": "JACKET", "act": func(): main.story.take_jacket()})
	tower = put("tower", on(TOWER, 0.05), 0.0, null, 0.0)
	# cars
	car = put("car", on(CAR, -0.02), 0.12, mat(Color(0.55, 0.42, 0.13), 0.12))
	derek = put("car_fix", on(Vector2(-19, 124), -0.02), 2.4, mat(Color(0.10, 0.18, 0.32), 0.30))          # Derek's
	wreck = put("car", on(Vector2(6.5, 79), -0.14), 2.7, mat(Color(0.30, 0.055, 0.04), 0.95))
	wreck.rotation.z = 0.07
	var sunk := put("car", Vector3(3.4, T.BED + 0.35, 218), 0.7, mat(Color(0.36, 0.38, 0.36), 0.85))   # fell off the bridge
	sunk.rotation.x = 0.28
	sunk.rotation.z = -0.35
	things = things.filter(func(t): return t.get("own") != sunk)
	# bridge and road
	put("bridge", Vector3(T.BRIDGE.x, T.DECK + 0.03, T.BRIDGE.y), 0.0, null, 0.0)
	barrier = put("barrier", on(Vector2(0, 207)), PI)
	put("barrier", on(Vector2(0, 45)), 0.1)
	var last := []
	var total: float = T.road_at(T.ROAD[-1]).y
	var a := 30.0
	while a < total:
		var q: Array = T.road_point(a)
		var side: Vector2 = q[1].orthogonal()
		var p: Vector2 = q[0] + side * 6.2
		if T.river_dist(p) > 13.0 and absf(p.y) < 298.0:
			var n := put("pole", on(p), atan2(q[1].x, q[1].y), null, 200.0)
			n.rotation.z = main.rng.randf_range(-0.05, 0.05)
			var ends := [n.transform * Vector3(-0.7, 6.87, 0.05), n.transform * Vector3(0.75, 6.94, 0.05)]
			if last.size() > 0 and a != 180.0: _wires(last, ends)
			last = ends
		a += 30.0
	_river()
	_lair()

func _wires(a: Array, b: Array) -> void:
	var v := PackedVector3Array()
	for i in 2:
		for k in 12:
			for t in [k / 12.0, (k + 1) / 12.0]:
				v.append(a[i].lerp(b[i], t) - Vector3(0, 1.1 * 4.0 * t * (1.0 - t), 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.015, 0.015, 0.02)
	mi.material_override = m
	mi.visibility_range_end = 90
	main.add_child(mi)

func _river() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var R: Array = main.terrain.RIVER
	for i in R.size():
		var d: Vector2 = ((R[mini(i + 1, R.size() - 1)] - R[maxi(i - 1, 0)]) as Vector2).normalized().orthogonal() * 9.5
		for s in [1.0, -1.0]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(R[i].x + d.x * s, main.terrain.BED + 0.55, R[i].y + d.y * s))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = main.water_mat()
	main.add_child(mi)

## Bodies and bones around the place where he eats
func _lair() -> void:
	var L: Vector3 = main.CaveScript.LAIR
	var rng: RandomNumberGenerator = main.rng
	for q in [["bones", 5.2, 0.5], ["bones", 5.6, 2.9], ["remains", 3.6, 1.6], ["remains", 2.8, 4.2], ["bones", 5.8, 4.7], ["remains", 5.0, 5.6],
			["corpse", 3.3, 2.3], ["corpse", 4.4, 0.0], ["skeleton", 3.9, 3.4], ["skeleton", 4.6, 5.1], ["skeleton", 5.9, 1.1]]:
		main.floor_props.append([put(q[0], L + Vector3(cos(q[2]) * q[1], 0, sin(q[2]) * q[1]), rng.randf() * TAU, null, 45.0), 0.0])
	# a trail of leftovers through the tunnels
	for p in [Vector3(-33, -5, -184), Vector3(-14, -7.5, -191), Vector3(22, -4.5, -193), Vector3(47, -0.5, -174), Vector3(-26, -2.5, -161), Vector3(13, -2, -171)]:
		main.floor_props.append([put(["remains", "bones", "skeleton"][rng.randi() % 3], p, rng.randf() * TAU, null, 45.0), 0.0])
