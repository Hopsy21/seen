extends Node3D
## Creepy first-person hand: thin, pale-grey, long knuckly fingers and dark nails.
## Idle twitching; grab() reaches forward and curls the fingers.
var fingers: Array = []      # each = Array of joint Node3D
var t := 0.0
var grab_t := -1.0
var rest := Vector3(-0.3, -0.33, -0.55)
var reach := Vector3(-0.05, -0.2, -0.85)

func _mat(c: Color, rough := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 3
	return c

func _ready() -> void:
	position = rest
	rotation = Vector3(0.25, 0.5, 0.3)
	var skin := _mat(Color(0.27, 0.235, 0.20))
	var dirt := _mat(Color(0.13, 0.10, 0.09))
	var nail := _mat(Color(0.08, 0.06, 0.05), 0.3)
	# wrist + palm
	var wrist := MeshInstance3D.new()
	wrist.mesh = _capsule(0.035, 0.22)
	wrist.rotation.x = PI / 2
	wrist.position = Vector3(0, 0, 0.12)
	wrist.material_override = skin
	add_child(wrist)
	var palm := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.06
	pm.height = 0.12
	palm.mesh = pm
	palm.scale = Vector3(1.0, 0.45, 1.1)
	palm.material_override = skin
	add_child(palm)
	# bulging veins / dirt spots
	for i in 3:
		var v := MeshInstance3D.new()
		v.mesh = _capsule(0.006, 0.12)
		v.rotation.x = PI / 2
		v.position = Vector3(-0.02 + i * 0.02, 0.025, 0.06)
		v.material_override = dirt
		add_child(v)
	# fingers: x offset, length scale, base z
	var specs := [[-0.042, 1.0, -0.05], [-0.014, 1.15, -0.06], [0.014, 1.1, -0.06], [0.04, 0.85, -0.05]]
	for sp in specs:
		fingers.append(_finger(Vector3(sp[0], 0, sp[2]), sp[1], skin, nail, Vector3(0, 0, 0)))
	# thumb
	fingers.append(_finger(Vector3(-0.06, -0.01, 0.0), 0.75, skin, nail, Vector3(0, 0.9, 0.3)))

func _finger(base: Vector3, s: float, skin: Material, nail: Material, rot: Vector3) -> Array:
	var joints := []
	var parent: Node3D = self
	var pos := base
	var lens := [0.06 * s, 0.05 * s, 0.04 * s]
	for i in 3:
		var j := Node3D.new()
		j.position = pos
		if i == 0: j.rotation = rot
		parent.add_child(j)
		var seg := MeshInstance3D.new()
		seg.mesh = _capsule(0.011 - i * 0.0015, lens[i] + 0.02)
		seg.rotation.x = PI / 2
		seg.position = Vector3(0, 0, -lens[i] / 2)
		seg.material_override = skin
		j.add_child(seg)
		# knuckle
		var k := MeshInstance3D.new()
		var km := SphereMesh.new()
		km.radius = 0.013
		km.height = 0.026
		k.mesh = km
		k.material_override = skin
		j.add_child(k)
		joints.append(j)
		parent = j
		pos = Vector3(0, 0, -lens[i])
	# long dark nail
	var n := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.008
	cm.height = 0.03
	n.mesh = cm
	n.rotation.x = -PI / 2
	n.position = Vector3(0, 0.004, -0.012)
	n.material_override = nail
	parent.add_child(n)
	return joints

func grab() -> void:
	grab_t = 0.0

func _process(d: float) -> void:
	t += d
	var curl := 0.15 + sin(t * 1.3) * 0.05
	var target := rest + Vector3(sin(t * 1.1) * 0.006, sin(t * 2.2) * 0.008, 0)
	if grab_t >= 0.0:
		grab_t += d
		var k: float = grab_t / 0.7
		var reach_amt: float = sin(clamp(k, 0.0, 1.0) * PI)
		target = rest.lerp(reach, reach_amt)
		curl = lerp(0.1, 1.1, smoothstep(0.35, 0.55, k)) * (1.0 - smoothstep(0.8, 1.0, k)) + 0.1
		if k >= 1.0:
			grab_t = -1.0
	position = position.lerp(target, clamp(d * 14.0, 0.0, 1.0))
	for fi in fingers.size():
		var tw := 0.0
		if randf() < d * 0.6:   # nervous twitch
			tw = randf_range(-0.4, 0.4)
		for ji in fingers[fi].size():
			var j: Node3D = fingers[fi][ji]
			var goal: float = -curl * (0.9 + ji * 0.25) - sin(t * 3.0 + fi) * 0.04 + tw
			j.rotation.x = lerp(j.rotation.x, goal, clamp(d * 12.0, 0.0, 1.0))
