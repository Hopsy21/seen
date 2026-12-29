extends CharacterBody3D
const WALK := 3.6
const RUN := 7.2
const LIGHT := 9.0
var cam := Camera3D.new()
var light := SpotLight3D.new()
var move := Vector2.ZERO        # from the touch stick
var run := false
var active := true
var want_jump := false
signal step
var wounds := 0            # 0 to 2: slower, limping, breathing heavily
var roll := 0.0            # lying on the ground after waking up
var low := 0.0
var pin := INF             # hiding: which way the locker faces
var bob := 0.0
var shake := 0.0             # tremor of the ground, 1 = very strong; fades by itself
var bob_k := 0.0

func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	floor_max_angle = deg_to_rad(42)
	floor_snap_length = 0.5
	cam.fov = 72
	cam.far = 700
	add_child(cam)
	light.spot_range = 48
	light.spot_attenuation = 0.6
	light.spot_angle = 38
	light.spot_angle_attenuation = 0.7
	light.light_energy = LIGHT
	light.light_color = Color(1, 0.93, 0.8)
	light.shadow_enabled = true
	light.light_specular = 0.2
	light.position = Vector3(0.2, -0.2, 0)
	cam.add_child(light)

func look(rel: Vector2) -> void:
	if not active: return
	rotate_y(-rel.x * 0.0028)
	if pin != INF: rotation.y = pin + clampf(angle_difference(pin, rotation.y), -0.55, 0.55)
	cam.rotation.x = clampf(cam.rotation.x - rel.y * 0.0028, -1.4, 1.4)

func _physics_process(d: float) -> void:
	shake = maxf(0.0, shake - d * 0.75)
	cam.h_offset = randf_range(-0.11, 0.11) * shake
	cam.v_offset = randf_range(-0.13, 0.13) * shake
	var on_floor := is_on_floor()
	if not on_floor: velocity.y -= 14.0 * d
	var inp := Vector2.ZERO
	if active:
		var k := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		inp = (k + move).limit_length(1.0)
		if want_jump and on_floor: velocity.y = 5.2
	want_jump = false
	var sp := RUN if run or Input.is_physical_key_pressed(KEY_SHIFT) else WALK
	sp *= 1.0 - 0.13 * wounds
	var dir := basis * Vector3(inp.x, 0, inp.y) * sp
	velocity.x = lerpf(velocity.x, dir.x, minf(1.0, d * 10.0))
	velocity.z = lerpf(velocity.z, dir.z, minf(1.0, d * 10.0))
	move_and_slide()
	# heavy side-to-side sway while walking
	var hs := Vector2(velocity.x, velocity.z).length()
	bob_k = lerpf(bob_k, clampf(hs / WALK, 0.0, 1.5) if on_floor else 0.0, minf(1.0, d * 6.0))
	var was := bob
	bob += hs * d * 1.9
	if floorf(bob / PI) != floorf(was / PI) and on_floor: step.emit()
	var limp := 0.05 * wounds * maxf(0.0, sin(bob)) * bob_k      # one leg gives way
	var breath := sin(Time.get_ticks_msec() * 0.0021 * (1.0 + wounds * 0.4)) * 0.006 * (1 + 2 * wounds)
	cam.position = Vector3(sin(bob) * 0.06 * bob_k, lerpf(1.65 + sin(bob * 2.0) * 0.045 * bob_k - limp + breath, 0.3, low), 0)
	cam.rotation.z = sin(bob) * 0.02 * bob_k + limp * 0.7 + roll
