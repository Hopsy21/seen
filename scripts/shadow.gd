extends Node3D
## A hallucination: far away a huge black figure stands still, the siren on its neck goes round,
## it howls for a few seconds and is gone. It never comes closer and never hurts anyone.
const FAR := 62.0
var main
var body: Node3D
var haze: MeshInstance3D
var on := false
var wait := 1e9          # seconds to the next one; set when the siren is torn off
var t := 0.0
var length := 6.0
var eye: Camera3D
var haze_mat := StandardMaterial3D.new()

func _ready() -> void:
	body = load("res://models/siren_head.glb").instantiate()
	add_child(body)
	body.scale = Vector3.ONE * 1.35
	body.visible = false
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.002, 0.002, 0.003)
	black.disable_fog = true
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	for n in body.find_children("*", "MeshInstance3D", true, false):
		n.material_override = black
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var a: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	a.get_animation("turn").loop_mode = Animation.LOOP_LINEAR
	a.play("turn")
	# pale mist behind him, so that the black outline can be seen against the night
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color.WHITE)
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	g.gradient.add_point(0.45, Color(1, 1, 1, 0.55))
	haze_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze_mat.disable_fog = true
	haze_mat.albedo_texture = g
	haze = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(36, 34)
	q.material = haze_mat
	haze.mesh = q
	haze.visible = false
	add_child(haze)

func appear(pos: Vector3, from: Camera3D, sec := 6.0) -> void:
	on = true
	t = 0.0
	length = sec
	eye = from
	var to := Vector3(eye.global_position.x, pos.y, eye.global_position.z)
	body.global_position = pos - Vector3(0, 0.3, 0)
	body.global_basis = Basis.looking_at(to - pos, Vector3.UP, true).scaled(Vector3.ONE * 1.35)
	haze.global_position = pos + (pos - to).normalized() * 4.0 + Vector3(0, 9.0, 0)
	haze.global_basis = Basis.looking_at(to - pos, Vector3.UP, true)
	body.visible = true
	haze.visible = true

func vanish() -> void:
	if not on: return
	on = false
	body.visible = false
	haze.visible = false
	wait = randf_range(100.0, 180.0)
	main.audio.loop("siren", 0.0)

func _process(d: float) -> void:
	if on:
		t += d
		haze_mat.albedo_color = Color(0.17, 0.21, 0.30, 0.85 * smoothstep(0.0, 1.2, t) * smoothstep(length, length - 0.5, t))
		main.audio.loop("siren", 0.16 * smoothstep(0.2, 1.6, t) * smoothstep(length, length - 1.2, t), 0.55 + 0.2 * smoothstep(0.0, 2.5, t))
		if t > length or body.global_position.distance_to(eye.global_position) < 34.0:
			main.audio.play("static", 0.12, 0, 0.3)
			vanish()
		return
	wait -= d
	if wait > 0.0 or main.busy or main.in_cave or main.day or main.quest.hide_in or main.quest.siren_t > 0.0: return
	if main.story.stage != "repair" or main.seen.state in ["chase", "scream", "search"]: return
	wait = 0.7      # try again soon when there is no good place in view
	var cam: Camera3D = main.player.cam
	var p := Vector2(cam.global_position.x, cam.global_position.z)
	var f := -Vector2(cam.global_basis.z.x, cam.global_basis.z.z).normalized()
	for i in 6:
		var at: Vector2 = p + f.rotated(randf_range(-0.45, 0.45)) * randf_range(FAR - 8.0, FAR + 8.0)
		if clear(cam.global_position, main.terrain.at(at)):
			appear(main.terrain.at(at), cam, randf_range(5.0, 7.0))
			main.player.shake = maxf(main.player.shake, 0.12)
			return

## Can the upper half of the figure be seen from here?
func clear(from: Vector3, feet: Vector3) -> bool:
	if absf(feet.y - from.y) > 16.0: return false
	var space := get_viewport().world_3d.direct_space_state
	var seen := 0
	for h in [8.0, 10.5, 14.0]:
		var to := feet + Vector3(0, h, 0)
		for k in 12:      # hills
			var q := from.lerp(to, (k + 1) / 13.0)
			if main.terrain.height(q.x, q.z) > q.y: return false
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to)): seen += 1
	return seen >= 2
