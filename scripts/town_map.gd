extends "res://scripts/terrain.gd"
## Map of chapter 2: the evacuated town in the middle, the army camp in the west, the crater in the east, forest around.
const CRATER := Vector2(172, -96)
const CRATER_R := 46.0
const TOWN := Vector2(0, 0)
const CAMP := Vector2(-172, 66)
const STREETS := [      # the asphalt; the first one is the way in
	[Vector2(6, 330), Vector2(8, 262), Vector2(0, 200), Vector2(-4, 150), Vector2(0, 100), Vector2(0, 40), Vector2(0, -50), Vector2(4, -104), Vector2(-14, -170), Vector2(-10, -330)],
	[Vector2(-210, 74), Vector2(-150, 58), Vector2(-104, 26), Vector2(-60, 0), Vector2(0, 0), Vector2(60, 0), Vector2(96, -22), Vector2(128, -66)],
	[Vector2(-46, 60), Vector2(-46, 0), Vector2(-46, -58)],
	[Vector2(46, 62), Vector2(46, 0), Vector2(46, -56)],
]
const PATHS := [
	[Vector2(-210, 74), Vector2(-172, 66), Vector2(-160, 100), Vector2(-196, 108)],
	[Vector2(-46, -58), Vector2(-90, -110), Vector2(-150, -140), Vector2(-196, -90), Vector2(-206, 10), Vector2(-210, 74)],
	[Vector2(4, -104), Vector2(70, -150), Vector2(140, -178), Vector2(196, -170)],
	[Vector2(46, 62), Vector2(96, 110), Vector2(150, 150), Vector2(196, 90), Vector2(190, 0), Vector2(150, -40)],
	[Vector2(-160, 100), Vector2(-110, 160), Vector2(-40, 186), Vector2(0, 200)],
]
const SPOTS := [
	{"name": "BURNING CAR", "p": Vector2(3, 246)}, {"name": "TOWN SQUARE", "p": Vector2(4, 14)}, {"name": "GROCERY", "p": Vector2(20, 5)},
	{"name": "CHURCH", "p": Vector2(-20, -30)}, {"name": "ARMY CAMP", "p": Vector2(-150, 62)}, {"name": "CRATER", "p": Vector2(120, -62)},
	{"name": "NORTH ROAD", "p": Vector2(-12, -190)}, {"name": "BURNT WOODS", "p": Vector2(150, -185)}, {"name": "EAST HILL", "p": Vector2(172, 110)}, {"name": "WEST WOODS", "p": Vector2(-150, -138)},
]
var curves := []

func setup() -> void:
	places = SPOTS
	mouth = Rect2(9999, 9999, 0, 0)
	baked = "res://baked/town.res"
	base_noise.seed = 1986
	base_noise.frequency = 0.011
	edge_noise.seed = 77
	edge_noise.frequency = 0.035
	for st in STREETS:
		var c := PackedVector2Array()
		for i in st.size() - 1:
			for k in 8: c.append(st[i].cubic_interpolate(st[i + 1], st[maxi(i - 1, 0)], st[mini(i + 2, st.size() - 1)], k / 8.0))
		c.append(st[-1])
		curves.append(c)
	road_pts = curves[0]
	if ResourceLoader.exists(baked):
		var r := load(baked)
		if r.get_meta("key") == layout_key():
			grid = r.get_meta("grid")
			trail = r.get_meta("trail")
			road = r.get_meta("road")
			return
	compute()

func layout_key() -> int:
	return hash([STREETS, PATHS, CRATER, CRATER_R, CAMP, N, 5])

func dress(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("burn", Vector4(CRATER.x, CRATER.y, CRATER_R, 1.0))

func compute() -> void:
	grid.resize((N + 1) * (N + 1))
	trail.resize(grid.size())
	road.resize(grid.size())
	for zi in N + 1:
		for xi in N + 1:
			var p := Vector2(-HALF + xi * CELL, -HALF + zi * CELL)
			var i := zi * (N + 1) + xi
			grid[i] = _full(p)
			trail[i] = trail_dist(p)
			var rd := road_at(p)
			road[i] = Vector2(clampf(rd.x, -30, 30), rd.y + 1.0)

func road_at(p: Vector2) -> Vector2:
	var best := Vector2(999, 0)
	for c in curves:
		var len := 0.0
		for i in c.size() - 1:
			var ab: Vector2 = c[i + 1] - c[i]
			var l := ab.length()
			var t := clampf((p - c[i]).dot(ab) / (l * l), 0.0, 1.0)
			var d := p.distance_to(c[i] + ab * t)
			if d < absf(best.x): best = Vector2(d * (1.0 if ab.cross(p - c[i]) > 0.0 else -1.0), len + t * l)
			len += l
	return best

func river_dist(_p: Vector2) -> float: return 999.0
func ramp_dist(_p: Vector2) -> float: return 999.0

func trail_dist(p: Vector2) -> float:
	var best := 999.0
	for tr in PATHS:
		for i in tr.size() - 1: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, tr[i], tr[i + 1])))
	return best

func _hills(p: Vector2) -> float:
	var h := base_noise.get_noise_2dv(p) * 9.0 + edge_noise.get_noise_2dv(p) * 1.0
	h += 13.0 * (1.0 - smoothstep(20.0, 62.0, p.distance_to(Vector2(178, 112))))
	h += 9.0 * (1.0 - smoothstep(15.0, 50.0, p.distance_to(Vector2(-120, -190))))
	h = lerpf(0.0, h, smoothstep(72.0, 118.0, (p / Vector2(1.0, 0.95)).length()))      # the town is flat
	return lerpf(1.5, h, smoothstep(44.0, 72.0, p.distance_to(CAMP)))

func _full(p: Vector2) -> float:
	var h := _hills(p)
	var rd := road_at(p)
	h = lerpf(h, h * 0.45, 1.0 - smoothstep(5.0, 16.0, absf(rd.x)))
	var q := p.distance_to(CRATER) + edge_noise.get_noise_2dv(p * 0.8) * 5.0      # bowl with a raised rim
	h = lerpf(1.0, h, smoothstep(CRATER_R * 1.1, CRATER_R * 2.0, q))
	h += 5.0 * exp(-pow((q - CRATER_R) / 9.0, 2.0)) + edge_noise.get_noise_2dv(p * 3.0) * 1.2 * exp(-pow((q - CRATER_R) / 22.0, 2.0))
	h -= 17.0 * (1.0 - smoothstep(6.0, CRATER_R, q))
	var ramp := Geometry2D.get_closest_point_to_segment(p, Vector2(128, -66), CRATER)      # washed-out way down
	h = lerpf(h, lerpf(1.0, -16.0, smoothstep(4.0, 46.0, Vector2(128, -66).distance_to(ramp))), 1.0 - smoothstep(4.0, 10.0, p.distance_to(ramp)))
	var edge := maxf(absf(p.x), absf(p.y)) + base_noise.get_noise_2dv(p * 1.3) * 22.0
	return h + smoothstep(258.0, 320.0, edge) * (46.0 + base_noise.get_noise_2dv(p * 0.9) * 40.0)

func map_image() -> Image:
	var img := Image.create(N + 1, N + 1, false, Image.FORMAT_RGB8)
	for zi in N + 1:
		for xi in N + 1:
			var p := Vector2(-HALF + xi * CELL, -HALF + zi * CELL)
			var i := zi * (N + 1) + xi
			var c := Color(0.17, 0.21, 0.14).lerp(Color(0.5, 0.48, 0.38), clampf(grid[i] / 22.0, 0.0, 1.0))
			c = c.lerp(Color(0.07, 0.06, 0.06), 1.0 - smoothstep(CRATER_R, CRATER_R * 2.2, p.distance_to(CRATER)))
			c *= clampf(0.35 + normal(p.x, p.y).dot(Vector3(-0.5, 0.65, -0.55)) * 0.95, 0.2, 1.4)
			if trail[i] < 2.0: c = Color(0.66, 0.58, 0.42)
			if absf(road[i].x) < 3.2: c = Color(0.40, 0.40, 0.42)
			img.set_pixel(xi, zi, Color(c.r, c.g, c.b))
	return img
