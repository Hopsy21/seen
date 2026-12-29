extends RefCounted
## The whole map layout lives here. Edit the lists below to reshape the world.
## x = east, z = south, heights in metres.
const HALF := 320.0
const N := 256
const CELL := HALF * 2.0 / N
const WATER_Y := -1.5

# Raised (or sunken) pieces: centre, radii, height. Later ones sit on top of earlier ones.
const PLATEAUS := [
	{"c": Vector2(-40, 127), "r": Vector2(36, 27), "h": 0.0, "soft": 14.0},      # the camp
	{"c": Vector2(38, 126), "r": Vector2(15, 12), "h": 0.0, "soft": 9.0},        # radio station
	{"c": Vector2(-150, 60), "r": Vector2(55, 45), "h": 10.0},     # West Hill
	{"c": Vector2(150, 40), "r": Vector2(65, 50), "h": 14.0},      # East Ridge
	{"c": Vector2(178, 22), "r": Vector2(24, 20), "h": 23.0},      # Lookout (on the ridge)
	{"c": Vector2(-10, -95), "r": Vector2(70, 32), "h": 9.0},      # North terrace
	{"c": Vector2(-5, -180), "r": Vector2(95, 55), "h": 21.0},     # North Plateau, the cave is inside
	{"c": Vector2(-190, -100), "r": Vector2(45, 45), "h": -6.0, "soft": 22.0},   # lake bed
	{"c": Vector2(165, 190), "r": Vector2(55, 48), "h": -13.0},    # Old Quarry
	{"c": Vector2(200, -90), "r": Vector2(30, 24), "h": 12.0},
	{"c": Vector2(-210, 170), "r": Vector2(32, 26), "h": 9.0},
	{"c": Vector2(-60, 170), "r": Vector2(20, 15), "h": 6.0},
	{"c": Vector2(-75, 20), "r": Vector2(16, 13), "h": 5.0},
	{"c": Vector2(109, -75), "r": Vector2(18, 14), "h": 7.0},
	{"c": Vector2(146, -170), "r": Vector2(20, 18), "h": 8.0},
	{"c": Vector2(62, 203), "r": Vector2(13, 11), "h": 4.0},
]
# Ramps connect two levels: [point on one level, point on the other]
const RAMPS := [
	[Vector2(-108, 75), Vector2(-72, 88)],
	[Vector2(98, 50), Vector2(52, 75)],
	[Vector2(160, 28), Vector2(128, 40)],
	[Vector2(10, -72), Vector2(28, -36)],
	[Vector2(-45, -140), Vector2(-20, -98)],
	[Vector2(-88, -185), Vector2(-150, -160)],
	[Vector2(135, 175), Vector2(85, 150)],
	[Vector2(185, -78), Vector2(145, -60)],
	[Vector2(-195, 160), Vector2(-160, 145)],
	[Vector2(-50, 165), Vector2(-25, 158)],
	[Vector2(-68, 14), Vector2(-52, -2)],
	[Vector2(-70, 227), Vector2(-86, 197)],                           # out of the river gorge
	[Vector2(114, -66), Vector2(132, -45)],
]
# Paths painted on the ground; trees keep away from them
const TRAILS := [
	[Vector2(-3, 133), Vector2(-22, 129), Vector2(-40, 127), Vector2(-59, 125), Vector2(-71, 119)],      # camp
	[Vector2(-40, 127), Vector2(-38, 114)],
	[Vector2(-86, 197), Vector2(-94, 170), Vector2(-88, 147), Vector2(-71, 135), Vector2(-71, 119)],
	[Vector2(0, 110), Vector2(-40, 95), Vector2(-72, 88), Vector2(-108, 75), Vector2(-132, 66)],
	[Vector2(0, 90), Vector2(52, 75), Vector2(98, 50), Vector2(128, 40), Vector2(160, 28), Vector2(172, 24)],
	[Vector2(0, 40), Vector2(28, -36), Vector2(10, -72), Vector2(-20, -98), Vector2(-45, -140), Vector2(-14, -172)],
	[Vector2(0, 40), Vector2(-32, 5), Vector2(-95, -45), Vector2(-135, -75), Vector2(-138, -130), Vector2(-150, -160), Vector2(-88, -185), Vector2(-16, -180)],
	[Vector2(0, 130), Vector2(85, 150), Vector2(135, 175), Vector2(160, 188)],
	[Vector2(37, 139), Vector2(36.8, 130)],
	[Vector2(28, -36), Vector2(68, -52), Vector2(78, -98), Vector2(104, -145), Vector2(105, -182), Vector2(92, -182)],
]
## The old asphalt road, south to north. It is straight where the bridge crosses the gorge.
const ROAD := [Vector2(9, 330), Vector2(6, 285), Vector2(0, 252), Vector2(0, 222), Vector2(0, 196), Vector2(-6, 168), Vector2(-2, 132), Vector2(6, 98), Vector2(3, 66), Vector2(0, 40)]
const RIVER := [Vector2(-330, 236), Vector2(-100, 230), Vector2(-30, 223), Vector2(30, 222), Vector2(62, 240), Vector2(130, 266), Vector2(330, 272)]
const BRIDGE := Vector2(0, 222)
const DECK := 0.35            # height of the road on the bridge
const BED := -7.0
const PLACES := [
	{"name": "START", "p": Vector2(-1, 160)},
	{"name": "CAMP", "p": Vector2(-30, 129)},
	{"name": "RADIO STATION", "p": Vector2(36.8, 133)},
	{"name": "BRIDGE", "p": Vector2(0, 204)},
	{"name": "WEST HILL", "p": Vector2(-132, 66)},
	{"name": "EAST RIDGE", "p": Vector2(118, 46)},
	{"name": "LOOKOUT", "p": Vector2(172, 24)},
	{"name": "NORTH PLATEAU", "p": Vector2(-14, -172)},
	{"name": "CAVE", "p": Vector2(105, -178)},
	{"name": "LAKE", "p": Vector2(-135, -80)},
	{"name": "OLD QUARRY", "p": Vector2(158, 187)},
	{"name": "EAST ROCK", "p": Vector2(195, -86)},
	{"name": "WEST ROCK", "p": Vector2(-203, 166)},
]
## Heightmap cells in here are left out; the baked cave mesh fills the gap (cliff + entrance)
const MOUTH := Rect2(77.5, -195.0, 30.0, 25.0)
const BAKED := "res://baked/terrain.res"
var places: Array = PLACES
var mouth := MOUTH
var baked := BAKED
var trail := PackedFloat32Array()
var road := PackedVector2Array()      # per vertex: metres sideways from the road centre, metres along it (0 = no road)
var road_pts := PackedVector2Array()
var grid := PackedFloat32Array()
var base_noise := FastNoiseLite.new()
var edge_noise := FastNoiseLite.new()
var ramp_h: Array = []

func _init() -> void:
	setup()

## Chapter 2 has its own layout in town_map.gd
func setup() -> void:
	base_noise.seed = 1994
	base_noise.frequency = 0.012
	edge_noise.seed = 413
	edge_noise.frequency = 0.035
	for i in ROAD.size() - 1:      # smooth curve through the points
		for k in 8:
			road_pts.append(ROAD[i].cubic_interpolate(ROAD[i + 1], ROAD[maxi(i - 1, 0)], ROAD[mini(i + 2, ROAD.size() - 1)], k / 8.0))
	road_pts.append(ROAD[-1])
	# Working out the heights takes a few seconds, so the result is stored by tools/bake.gd.
	# If the lists above were edited since, it is computed again.
	if ResourceLoader.exists(baked):
		var r := load(baked)
		if r.get_meta("key") == layout_key():
			grid = r.get_meta("grid")
			trail = r.get_meta("trail")
			road = r.get_meta("road")
			return
	compute()

func layout_key() -> int:
	return hash([PLATEAUS, RAMPS, TRAILS, ROAD, RIVER, DECK, N, 4])     # raise the last number when the formulas change

func compute() -> void:
	ramp_h.clear()
	for r in RAMPS:      # ramp ends take the height of the level they touch
		ramp_h.append([_shape(r[0]), _shape(r[1])])
	grid.resize((N + 1) * (N + 1))
	trail.resize(grid.size())
	road.resize(grid.size())
	for zi in N + 1:
		for xi in N + 1:
			var p := Vector2(-HALF + xi * CELL, -HALF + zi * CELL)
			grid[zi * (N + 1) + xi] = _full(p)
			trail[zi * (N + 1) + xi] = trail_dist(p)
			var rd := road_at(p)
			road[zi * (N + 1) + xi] = Vector2(clampf(rd.x, -30, 30), rd.y + 1.0) if absf(p.x) < 60.0 else Vector2(30, 0)

## x = signed distance from the middle of the road, y = metres along it
func road_at(p: Vector2) -> Vector2:
	var best := Vector2(999, 0)
	var len := 0.0
	for i in road_pts.size() - 1:
		var a := road_pts[i]
		var ab := road_pts[i + 1] - a
		var l := ab.length()
		var t := (p - a).dot(ab) / (l * l)
		var d := p.distance_to(a + ab * clampf(t, 0.0, 1.0))
		if d < absf(best.x):
			var beyond := i == road_pts.size() - 2 and t > 1.0
			best = Vector2(999.0 if beyond else d * (1.0 if ab.cross(p - a) > 0.0 else -1.0), len + clampf(t, 0.0, 1.0) * l)
		len += l
	return best

func road_point(along: float) -> Array:      # position and direction
	for i in road_pts.size() - 1:
		var l := road_pts[i].distance_to(road_pts[i + 1])
		if along <= l: return [road_pts[i].lerp(road_pts[i + 1], along / l), (road_pts[i + 1] - road_pts[i]).normalized()]
		along -= l
	return [road_pts[-1], Vector2(0, -1)]

func river_dist(p: Vector2) -> float:
	var best := 999.0
	for i in RIVER.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, RIVER[i], RIVER[i + 1])))
	return best

func _gorge(p: Vector2) -> float:      # 1 on the river bed, 0 above the edge
	var calm := smoothstep(6.0, 25.0, absf(p.x))      # clean edges under the bridge
	return 1.0 - smoothstep(6.2, 9.8, river_dist(p) + edge_noise.get_noise_2dv(p * 1.5) * 4.0 * calm)

func _shape(p: Vector2) -> float:
	var h := base_noise.get_noise_2dv(p) * 2.5
	h *= smoothstep(6.0, 22.0, p.distance_to(Vector2(0, 150)))      # flat ground at the car
	var wob := edge_noise.get_noise_2dv(p) * 7.0
	for pl in PLATEAUS:
		var r: Vector2 = pl["r"]
		var d: float = (((p - pl["c"]) / r).length() - 1.0) * minf(r.x, r.y) + wob
		var k := 1.0 - smoothstep(0.0, pl.get("soft", 3.5), d)
		h = lerpf(h, pl["h"] + base_noise.get_noise_2dv(p * 2.0) * 0.4, k)
	return lerpf(h, BED + base_noise.get_noise_2dv(p * 4.0) * 0.5, _gorge(p))

func _full(p: Vector2) -> float:
	var h := _shape(p)
	var rd := road_at(p)
	if absf(rd.x) < 14.0:      # the road bed is level sideways, and flat before the bridge
		var c: Vector2 = road_point(rd.y)[0]
		var rh := lerpf(DECK, base_noise.get_noise_2dv(c) * 1.4, smoothstep(16.0, 45.0, c.distance_to(BRIDGE)) * smoothstep(5.0, 40.0, c.distance_to(Vector2(-3, 135))))
		h = lerpf(h, rh, (1.0 - smoothstep(4.5, 11.0, absf(rd.x))) * (1.0 - _gorge(p)))
	for i in RAMPS.size():
		var a: Vector2 = RAMPS[i][0]
		var b: Vector2 = RAMPS[i][1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		h = lerpf(h, lerpf(ramp_h[i][0], ramp_h[i][1], t), 1.0 - smoothstep(4.5, 9.0, d))
	var edge := maxf(absf(p.x), absf(p.y)) + base_noise.get_noise_2dv(p * 1.3) * 22.0
	var m := smoothstep(262.0, 320.0, edge)
	var pass_k := smoothstep(6.0, 26.0, absf(p.x)) if p.y > 0 else 1.0     # the road leaves through a gap
	m *= 1.0 - _gorge(p)
	return h + m * (50.0 + base_noise.get_noise_2dv(p * 0.9) * 45.0 + edge_noise.get_noise_2dv(p) * 12.0) * pass_k

## Exact height of the rendered triangle under (x, z)
func height(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / CELL, 0.0, N - 0.001)
	var fz := clampf((z + HALF) / CELL, 0.0, N - 0.001)
	var xi := int(fx)
	var zi := int(fz)
	fx -= xi
	fz -= zi
	var i := zi * (N + 1) + xi
	if fx + fz <= 1.0:
		return grid[i] + (grid[i + 1] - grid[i]) * fx + (grid[i + N + 1] - grid[i]) * fz
	return grid[i + N + 2] + (grid[i + N + 1] - grid[i + N + 2]) * (1.0 - fx) + (grid[i + 1] - grid[i + N + 2]) * (1.0 - fz)

func at(p: Vector2) -> Vector3:
	return Vector3(p.x, height(p.x, p.y), p.y)

func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - CELL, z) - height(x + CELL, z), 2.0 * CELL, height(x, z - CELL) - height(x, z + CELL)).normalized()

func trail_dist(p: Vector2) -> float:
	var best := 999.0
	for tr in TRAILS:
		for i in tr.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, tr[i], tr[i + 1])))
	return best

func ramp_dist(p: Vector2) -> float:
	var best := 999.0
	for r in RAMPS:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])))
	return best

func dress(_mat: ShaderMaterial) -> void:
	pass

func build(parent: Node3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("noise", load("res://baked/noise.res"))
	dress(mat)
	var body := StaticBody3D.new()
	parent.add_child(body)
	var C := 32     # cells per chunk, so off-screen ground is culled
	for cz in range(0, N, C):
		for cx in range(0, N, C):
			var v := PackedVector3Array()
			var nr := PackedVector3Array()
			var uv := PackedVector2Array()
			var uv2 := PackedVector2Array()
			var idx := PackedInt32Array()
			for zi in range(cz, cz + C + 1):
				for xi in range(cx, cx + C + 1):
					var x := -HALF + xi * CELL
					var z := -HALF + zi * CELL
					v.append(Vector3(x, grid[zi * (N + 1) + xi], z))
					nr.append(normal(x, z))
					uv.append(Vector2(trail[zi * (N + 1) + xi], 0))
					uv2.append(road[zi * (N + 1) + xi])
			for z in C:
				for x in C:
					if mouth.has_point(Vector2(-HALF + (cx + x + 0.5) * CELL, -HALF + (cz + z + 0.5) * CELL)): continue
					var i := z * (C + 1) + x
					idx.append_array([i, i + 1, i + C + 1, i + 1, i + C + 2, i + C + 1])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nr
			arr[Mesh.ARRAY_TEX_UV] = uv
			arr[Mesh.ARRAY_TEX_UV2] = uv2
			arr[Mesh.ARRAY_INDEX] = idx
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new()
			mi.mesh = am
			mi.material_override = mat
			parent.add_child(mi)
			var gs := CollisionShape3D.new()
			gs.shape = am.create_trimesh_shape()
			body.add_child(gs)
	for w in [[Vector3(0, 40, -300), Vector3(640, 200, 2)], [Vector3(0, 40, 300), Vector3(640, 200, 2)],
			[Vector3(-300, 40, 0), Vector3(2, 200, 640)], [Vector3(300, 40, 0), Vector3(2, 200, 640)]]:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = w[1]
		c.shape = b
		c.position = w[0]
		body.add_child(c)

## Relief map for the MAP screen
func map_image() -> Image:
	var img := Image.create(N + 1, N + 1, false, Image.FORMAT_RGB8)
	for zi in N + 1:
		for xi in N + 1:
			var x := -HALF + xi * CELL
			var z := -HALF + zi * CELL
			var h := grid[zi * (N + 1) + xi]
			var n := normal(x, z)
			var c := Color(0.20, 0.25, 0.16).lerp(Color(0.62, 0.58, 0.42), clampf(h / 24.0, 0.0, 1.0))
			if h < -3.0: c = Color(0.24, 0.19, 0.16)
			if absf(x) > 262.0 or absf(z) > 262.0: c = c.lerp(Color(0.3, 0.3, 0.32), 0.7)
			if h < WATER_Y and Vector2(x, z).distance_to(Vector2(-190, -100)) < 70.0: c = Color(0.12, 0.25, 0.38)
			if river_dist(Vector2(x, z)) < 9.0 and h < -5.5: c = Color(0.12, 0.25, 0.38)
			c *= clampf(0.35 + n.dot(Vector3(-0.5, 0.65, -0.55)) * 0.95, 0.2, 1.4)
			if trail[zi * (N + 1) + xi] < 2.2: c = Color(0.80, 0.70, 0.50)
			if absf(road[zi * (N + 1) + xi].x) < 3.0 and road[zi * (N + 1) + xi].y > 0.0: c = Color(0.36, 0.36, 0.38) if h > -1.5 else Color(0.5, 0.1, 0.08)
			img.set_pixel(xi, zi, Color(c.r, c.g, c.b))
	return img
