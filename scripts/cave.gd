extends RefCounted
## Our own cave under the North Plateau. Change the lists, then run tools/bake.tscn.
## Tunnel points: x, z, floor height, radius
const TUNNELS := [
	[[98, -182, 0.0, 3.0], [86, -182, 0.0, 2.7], [74, -185, -0.3, 2.3], [61, -181, -1.0, 2.6]],            # entrance
	[[42, -186, -1.0, 2.5], [30, -195, -3.5, 2.0], [18, -193, -6.0, 2.2], [6, -197, -8.0, 2.6]],            # down to the pool
	[[-16, -193, -8.0, 2.5], [-26, -186, -6.5, 2.2], [-35, -185, -5.4, 2.2], [-43, -178, -4.0, 2.5]],       # squeeze to the far chamber
	[[-46, -168, -4.0, 2.4], [-30, -160, -3.0, 2.0], [-8, -164, -2.0, 2.0], [12, -160, -1.5, 2.1], [28, -168, -1.0, 2.0], [41, -175, -1.0, 2.5]],   # way back
	[[12, -160, -1.5, 2.0], [14, -172, -2.5, 1.7], [8, -177, -3.0, 2.4]],                                    # dead end
]
## Chambers: x, z, floor height, radius x, height, radius z
const CHAMBERS := [
	[51, -180, -1.0, 13.0, 8.5, 10.0],      # great hall
	[-6, -198, -8.0, 14.0, 9.0, 12.0],      # pool
	[-49, -172, -4.0, 9.0, 6.0, 9.0],       # far chamber: the lair of SEEN
]
const POOL := Vector3(-8, -8.35, -201)
const LAIR := Vector3(-49, -4, -172)      # SEEN will live here
const WAKE := [Vector3(-3, -7.5, -190), Vector3(9, -2.6, -176)]      # where the caught player comes to
const OUTSIDE := Vector3(105, 0, -182)
const LO := Vector3(-64, -13, -216)
const HI := Vector3(110, 27, -152)
const V := 0.8            # voxel size
var terrain
var rough := FastNoiseLite.new()

func _init(t) -> void:
	terrain = t
	rough.seed = 66
	rough.frequency = 0.11

## Distance to the cave wall: negative inside the open space
func cave(p: Vector3) -> float:
	var best := 99.0
	var fl := 0.0
	for tun in TUNNELS:
		for i in tun.size() - 1:
			var a: Array = tun[i]
			var b: Array = tun[i + 1]
			var pa := Vector2(a[0], a[1])
			var ab := Vector2(b[0], b[1]) - pa
			var t := clampf((Vector2(p.x, p.z) - pa).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var r := lerpf(a[3], b[3], t)
			var f := lerpf(a[2], b[2], t)
			var flat := (Vector2(p.x, p.z) - pa - ab * t).length()
			var d := maxf(Vector2(flat, p.y - f - r * 0.75).length() - r, f - p.y)
			if d < best:
				best = d
				fl = f
	for c in CHAMBERS:
		var q := Vector3((p.x - c[0]) / c[3], (p.y - c[2]) / c[4], (p.z - c[1]) / c[5])
		var d: float = (q.length() - 1.0) * minf(c[3], minf(c[4], c[5]))
		var f: float = c[2]
		if c[1] == -198: f -= 1.5 * (1.0 - smoothstep(3.0, 9.0, Vector2(p.x - POOL.x, p.z - POOL.z).length()))
		d = maxf(d, f - p.y)
		if d < best:
			best = d
			fl = f
	if best > 3.0: return best
	# rugged walls and ceiling, but a floor you can walk on
	var k := lerpf(0.3, 1.0, smoothstep(0.4, 1.6, p.y - fl))
	return best + k * (rough.get_noise_3dv(p) * 1.1 + rough.get_noise_3dv(p * 3.0) * 0.3)

func ground(p: Vector3) -> float:
	return (terrain.height(p.x, p.z) - p.y) * terrain.normal(p.x, p.z).y

## Positive = rock
func solid(p: Vector3) -> float:
	return minf(ground(p), cave(p))

## Turns the field into a mesh (surface nets). Slow, so only done when baking.
func bake() -> Resource:
	var n := Vector3i(((HI - LO) / V).ceil())
	var nx := n.x + 1
	var nxy := nx * (n.y + 1)
	var f := PackedFloat32Array()
	f.resize(nxy * (n.z + 1))
	for z in n.z + 1:
		for y in n.y + 1:
			for x in nx:
				f[z * nxy + y * nx + x] = solid(LO + Vector3(x, y, z) * V)
	var vid := PackedInt32Array()
	vid.resize(f.size())
	vid.fill(-1)
	var pos := PackedVector3Array()
	var corners := [0, 1, nx, nx + 1, nxy, nxy + 1, nxy + nx, nxy + nx + 1]
	var off := [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)]
	var edges := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	for z in n.z:
		for y in n.y:
			for x in n.x:
				var i := z * nxy + y * nx + x
				var pos_n := 0
				for c in corners:
					if f[i + c] > 0.0: pos_n += 1
				if pos_n == 0 or pos_n == 8: continue
				var s := Vector3.ZERO
				var k := 0
				for e in edges:
					var a := f[i + corners[e[0]]]
					var b := f[i + corners[e[1]]]
					if (a > 0.0) != (b > 0.0):
						s += off[e[0]].lerp(off[e[1]], a / (a - b))
						k += 1
				vid[i] = pos.size()
				pos.append(LO + (Vector3(x, y, z) + s / k) * V)
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var is_cave := PackedByteArray()
	for p in pos:
		var e := 0.4
		var g := Vector3(solid(p - Vector3(e, 0, 0)) - solid(p + Vector3(e, 0, 0)), solid(p - Vector3(0, e, 0)) - solid(p + Vector3(0, e, 0)), solid(p - Vector3(0, 0, e)) - solid(p + Vector3(0, 0, e)))
		nrm.append(g.normalized())
		var inside := cave(p) < ground(p)
		is_cave.append(1 if inside else 0)
		uv.append(Vector2(terrain.trail_dist(Vector2(p.x, p.z)), smoothstep(0.0, 3.0, ground(p))))
	# quads across every edge where rock meets air, split into 35 m wide pieces for culling
	var parts := {}
	var keep: Rect2 = terrain.MOUTH.grow(0.5)
	var step := [1, nx, nxy]
	for z in range(1, n.z):
		for y in range(1, n.y):
			for x in range(1, n.x):
				var i := z * nxy + y * nx + x
				for ax in 3:
					if (f[i] > 0.0) == (f[i + step[ax]] > 0.0): continue
					var u: int = step[(ax + 1) % 3]
					var w: int = step[(ax + 2) % 3]
					var q := [vid[i], vid[i - u], vid[i - u - w], vid[i - w]]
					if q.min() < 0: continue
					var mid: Vector3 = (pos[q[0]] + pos[q[2]]) / 2.0
					# open ground outside the entrance is already covered by the normal terrain
					if is_cave[q[0]] + is_cave[q[1]] + is_cave[q[2]] + is_cave[q[3]] < 2 and not keep.has_point(Vector2(mid.x, mid.z)): continue
					var key := int((mid.x - LO.x) / 35.0)
					if not parts.has(key): parts[key] = PackedInt32Array()
					var o := q
					if (pos[q[1]] - pos[q[0]]).cross(pos[q[2]] - pos[q[0]]).dot(nrm[q[0]] + nrm[q[2]]) > 0.0: o = [q[0], q[3], q[2], q[1]]
					parts[key].append_array([o[0], o[1], o[2], o[0], o[2], o[3]])
	var meshes := []
	for key in parts:
		var remap := {}
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var u2 := PackedVector2Array()
		var i2 := PackedInt32Array()
		for i in parts[key]:
			if not remap.has(i):
				remap[i] = v2.size()
				v2.append(pos[i])
				n2.append(nrm[i])
				u2.append(uv[i])
			i2.append(remap[i])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v2
		arr[Mesh.ARRAY_NORMAL] = n2
		arr[Mesh.ARRAY_TEX_UV] = u2
		arr[Mesh.ARRAY_INDEX] = i2
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		meshes.append(am)
		print("cave part ", key, ": ", i2.size() / 3, " triangles")
	var res := Resource.new()
	res.set_meta("meshes", meshes)
	res.set_meta("spikes", _spikes())
	return res

func _spikes() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var out := []
	for i in 6000:
		if out.size() >= 230: break
		var p := Vector3(rng.randf_range(LO.x, 80), 0, rng.randf_range(LO.z, HI.z))
		var start := 99.0
		for y in range(-9, 4):      # find open space here
			if cave(Vector3(p.x, y, p.z)) < -0.5: start = y
		if start > 50.0: continue
		p.y = start
		var up := p
		while cave(up) < 0.0: up.y += 0.2
		var dn := p
		while cave(dn) < 0.0: dn.y -= 0.2
		var gap := up.y - dn.y
		if gap < 3.4: continue
		var hang := minf(rng.randf_range(0.5, 2.2), gap - 2.6)      # leave headroom
		out.append([up + Vector3(0, 0.35, 0), -hang - 0.35, 0.1 + hang * 0.13])
		# stalagmites only off the walking line
		if _route_dist(Vector2(p.x, p.z)) > 3.0 and rng.randf() < 0.6 and dn.y > POOL.y:
			var h := rng.randf_range(0.4, 1.8)
			out.append([dn - Vector3(0, 0.3, 0), h + 0.3, 0.15 + h * 0.18])
	return out

func _route_dist(p: Vector2) -> float:
	var best := 99.0
	for r in routes():
		for i in r.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[i], r[i + 1])))
	return best

## Lines through the whole cave, kept free of obstacles and used by the walking test
func routes() -> Array:
	var loop := [Vector2(105, -182)]
	for i in 4:
		for q in TUNNELS[i]: loop.append(Vector2(q[0], q[1]))
		if i == 1: loop.append(Vector2(-4, -190))
	loop.append(Vector2(61, -181))
	var dead := []
	for q in TUNNELS[4]: dead.append(Vector2(q[0], q[1]))
	return [loop, dead]

## Points SEEN can walk between inside the cave. OUTSIDE is always point 0.
func graph() -> AStar3D:
	var g := AStar3D.new()
	g.add_point(0, OUTSIDE)
	var rooms := [[Vector3(51, -1, -180), 14.0], [Vector3(-4, -8, -190), 15.0], [LAIR, 11.0]]
	for r in rooms: g.add_point(g.get_available_point_id(), r[0])
	for tun in TUNNELS:
		var last := -1
		for q in tun:
			var p := Vector3(q[0], q[2], q[1])
			var id := g.get_closest_point(p)
			if g.get_point_position(id).distance_to(p) > 1.5:
				id = g.get_available_point_id()
				g.add_point(id, p)
			if last >= 0: g.connect_points(last, id)
			last = id
		for q in [tun[0], tun[-1]]:
			var e := Vector3(q[0], q[2], q[1])
			for i in rooms.size():
				if e.distance_to(rooms[i][0]) < rooms[i][1] and g.get_closest_point(e) != i + 1: g.connect_points(i + 1, g.get_closest_point(e))
	g.connect_points(0, g.get_closest_point(Vector3(98, 0, -182)))
	return g
