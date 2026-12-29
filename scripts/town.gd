extends "res://scripts/camp.gd"
## Everything standing in chapter 2. Yaw 0 looks along +Z.
const Map := preload("res://scripts/town_map.gd")
const HOUSES := [      # model, place, side of the street it looks to
	["house_grey", Vector2(10.5, 34), -PI / 2], ["house_yellow", Vector2(-10.5, 34), PI / 2], ["house_red", Vector2(10.5, 54), -PI / 2], ["house_grey", Vector2(-10.5, 54), PI / 2],
	["house_yellow", Vector2(10.5, 76), -PI / 2], ["house_red", Vector2(-10.5, 76), PI / 2], ["house_red", Vector2(10.5, -36), -PI / 2], ["house_yellow", Vector2(10.5, -56), -PI / 2],
	["house_grey", Vector2(12.5, -78), -PI / 2], ["house_red", Vector2(-9.5, -78), PI / 2], ["house_grey", Vector2(-56.5, -20), PI / 2], ["house_red", Vector2(-56.5, -42), PI / 2],
	["house_yellow", Vector2(-56.5, 22), PI / 2], ["house_grey", Vector2(-56.5, 44), PI / 2], ["house_red", Vector2(-35.5, 36), -PI / 2], ["house_yellow", Vector2(-35.5, 56), -PI / 2],
	["house_yellow", Vector2(56.5, 20), -PI / 2], ["house_red", Vector2(56.5, 42), -PI / 2], ["house_grey", Vector2(35.5, 44), PI / 2], ["house_yellow", Vector2(56.5, -24), -PI / 2],
	["house_red", Vector2(56.5, -46), -PI / 2], ["house_yellow", Vector2(35.5, -46), PI / 2],
]
const BLOCKS := [["block_a", Vector2(24, -14), 0.0], ["block_b", Vector2(-24, -13), 0.0], ["block_a", Vector2(-23, 14), PI]]
const SHOP := Vector2(23, 13)
const CHURCH := Vector2(-22, -44)
const POLES := [Vector2(5, 9), Vector2(-5, -7), Vector2(5, 64), Vector2(-5, 92), Vector2(41, 7), Vector2(51, -34), Vector2(-41, -6), Vector2(-51, 33), Vector2(5, -46), Vector2(-5, -96), Vector2(-74, 12), Vector2(74, -12), Vector2(-150, 74), Vector2(5, 128)]
## Where he stands still and pretends to be one more pole
const STILL := [Vector2(-5.5, 44), Vector2(41, 31), Vector2(-41, 24), Vector2(6, -67), Vector2(51, 9), Vector2(-6, 112)]
const MED := Vector2(-3, 0)      # hospital tent: column and row
var solids := []          # what he walks around: centre, radius
var tents := []
var med: Node3D
var shop: Node3D
var fire: OmniLight3D

func path(file: String) -> String:
	var p := "res://models/town/%s.glb" % file
	return p if ResourceLoader.exists(p) else super(file)

func tent_xf(i: float, row: float) -> Array:
	var along := Vector2(60, -16).normalized()
	var side := Vector2(-along.y, along.x)
	var s := signf(row)
	var p: Vector2 = Map.CAMP + along * i * 10.5 + side * s * (9.5 + (absf(row) - 1.0) * 13.5)
	return [p, atan2(-side.x * s, -side.y * s)]

func build() -> void:
	var old := mat(Color.WHITE, 0.6)
	for h in HOUSES:
		huts.append(put(h[0], on(h[1], 0.02), h[2], old, 150.0))
		solids.append([h[1], 5.5])
	for b in BLOCKS:
		put(b[0], on(b[1]), b[2], old, 0.0)
		solids.append([b[1], 10.0])
	shop = put("shop", on(SHOP, 0.02), PI, old, 170.0)
	text("G R O C E R Y", shop, Vector3(0, 3.0, 4.15), 0.62, Color(0.72, 0.68, 0.56))
	solids.append([SHOP, 7.0])
	put("church", on(CHURCH), 0.0, old, 0.0)
	solids.append([CHURCH + Vector2(0, -4), 8.0])
	for p in POLES:
		put("pole", on(p), 0.0, old, 200.0)
		put("siren", on(p, 9.6), p.x * 1.7 + p.y, old, 200.0)
	# ---- army camp
	for row in [-2, -1, 1, 2]:
		for i in range(-4, 4):
			if absf(row) == 1 and i == 3: continue
			var x := tent_xf(i, row)
			if row == 1 and i == 0: continue      # open place with the trucks
			var kind := "tent_torn" if (i * 3 + row * 5) % 4 == 0 else "tent"
			if row == -1 and i == -2: kind = "tent_med"
			var n := put(kind, on(x[0], 0.03), x[1], old, 130.0)
			tents.append(n)
			if kind == "tent_med": med = n
	var c := Map.CAMP
	for i in 52:
		var a := TAU * i / 52.0
		var p := c + Vector2(cos(a), sin(a)) * 50.0
		if absf(main.terrain.road_at(p).x) < 6.0 or main.terrain.trail_dist(p) < 4.0: continue
		put("fence", on(p, -0.1), PI / 2 - a, old, 90.0)
	var gate := Vector2(-124, 41)
	for q in [["sandbags", gate + Vector2(3, 6), 1.0], ["sandbags", gate + Vector2(-3, -7), 1.2], ["sign", gate + Vector2(4, -5), 0.9], ["bus", tent_xf(0.2, 1.2)[0], 1.1], ["drums", tent_xf(3.0, 1.1)[0], 0.3], ["drums", c + Vector2(-24, -4), 2.0], ["barrier", gate, 1.05]]:
		put(q[0], on(q[1]), q[2], old, 120.0)
	for i in 9: put("crate", on(c + Vector2(cos(i * 2.1) * (14 + i), sin(i * 2.1) * 5.5 + 3.0)), i * 1.3, old, 60.0)
	# ---- streets: wrecks, bodies, roadblocks
	for q in [["car", Vector2(2.2, 26), 0.3], ["car", Vector2(-2.4, -28), 2.9], ["car", Vector2(30, 1.8), 1.7], ["car", Vector2(-44, 40), 0.1], ["car", Vector2(47.5, -38), 3.4], ["car", Vector2(-72, 5.5), 1.2], ["car_fix", Vector2(98, -20), 2.2]]:
		put(q[0], on(q[1], -0.12), q[2], mat([Color(0.3, 0.28, 0.24), Color(0.10, 0.16, 0.13), Color(0.32, 0.07, 0.05)][int(absf(q[1].x)) % 3], 0.95), 130.0)
	for q in [["bus", Vector2(-1.0, 99), 0.95], ["sandbags", Vector2(3.5, 108), 0.2], ["sign", Vector2(-6.5, 118), 0.1], ["sign", Vector2(82, -14), -1.3], ["sign", Vector2(108, -44), -1.0], ["drums", Vector2(112, -40), 0.4], ["sign", Vector2(4, -112), PI], ["remains", Vector2(3.4, 60), 0.6], ["remains", Vector2(-28, 2.8), 2.0], ["skeleton", Vector2(-3.6, -52), 1.0], ["skeleton", Vector2(118, -58), 0.4], ["bones", Vector2(44, 12), 0.0]]:
		put(q[0], on(q[1]), q[2], null if q[0] in ["remains", "skeleton", "bones"] else old, 120.0)
	# ---- the forest lies flat around the crater, every trunk points away from it
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for i in 90:
		var a := r.randf() * TAU
		var d: float = Map.CRATER_R * r.randf_range(1.35, 2.35)
		var p: Vector2 = Map.CRATER + Vector2(cos(a), sin(a)) * d
		if absf(p.x) > 285 or absf(p.y) > 285 or absf(main.terrain.road_at(p).x) < 7.0: continue
		var n := put("log", on(p, -0.08), -a + r.randf_range(-0.2, 0.2), old, 110.0)
		n.scale = Vector3.ONE * r.randf_range(0.7, 1.5)
	# ---- Derek's car, still burning
	put("car", on(Vector2(7.5, 249), -0.05), 0.7, mat(Color(0.03, 0.04, 0.06), 0.9), 0.0)
	fire = OmniLight3D.new()
	fire.light_color = Color(1, 0.45, 0.12)
	fire.omni_range = 15.0
	main.add_child(fire)
	fire.position = on(Vector2(7.0, 248.4), 2.3)
	flames(on(Vector2(6.3, 247.7), 0.8))

func flames(at: Vector3) -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.98, 0.5)
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0, Color.WHITE)
	tex.gradient.set_color(1, Color(1, 1, 1, 0))
	for smoke in [false, true]:
		var p := CPUParticles3D.new()
		p.amount = 14 if smoke else 24
		p.lifetime = 3.5 if smoke else 0.9
		p.preprocess = 3.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.5, 0.05, 0.4)
		p.direction = Vector3.UP
		p.spread = 12.0
		p.gravity = Vector3(0.3, 1.5, 0)
		p.initial_velocity_min = 0.8
		p.initial_velocity_max = 1.9
		p.scale_amount_min = 1.2 if smoke else 0.5
		p.scale_amount_max = 2.6 if smoke else 1.1
		var c := Gradient.new()
		c.set_color(0, Color(0.05, 0.045, 0.04, 0.0) if smoke else Color(1, 0.75, 0.25, 0.9))
		c.set_color(1, Color(0.03, 0.03, 0.03, 0.0) if smoke else Color(0.8, 0.06, 0.0, 0.0))
		c.add_point(0.35, Color(0.05, 0.045, 0.04, 0.55) if smoke else Color(1, 0.32, 0.05, 0.7))
		p.color_ramp = c
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.9)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if smoke else BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = tex
		m.disable_fog = true
		q.material = m
		p.mesh = q
		p.visibility_range_end = 120.0
		main.add_child(p)
		p.position = at + Vector3(0, 1.0 if smoke else 0.0, 0)
