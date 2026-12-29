extends "res://scripts/main.gd"
## SEEN, chapter 2. Uses the player, hand, sounds and screen of chapter 1 with a new map, new buildings and Siren Head.
const MapScript := preload("res://scripts/town_map.gd")
var giant
var dose := 0.0              # radiation, 1 costs a life
var geiger_t := 0.0
var indoors := false
var roof_t := 0.0

func _ready() -> void:
	chapter = 2
	trees = {"spruce_dead": 0.30, "dead": 0.22, "pine": 0.28, "birch": 0.12, "oak": 0.08}
	shadow.free()
	rng.seed = 1986
	get_viewport().scaling_3d_scale = 0.65 if DisplayServer.is_touchscreen_available() else 1.0
	Engine.max_fps = 60
	terrain = MapScript.new()
	terrain.build(self)
	_sky()
	camp = preload("res://scripts/town.gd").new()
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
	quest = preload("res://scripts/quest2.gd").new()
	quest.main = self
	quest.set_level(Engine.get_meta("level", "MEDIUM"))
	add_child(quest)
	quest.build()
	player.step.connect(func(): audio.play("step", 0.3, randf_range(-0.2, 0.2), 0.25))
	teleport(terrain.places[0]["p"])
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = UIScript.new()
	ui.main = self
	ui.touch = DisplayServer.is_touchscreen_available()
	ui.map_tex = ImageTexture.create_from_image(terrain.map_image())
	ui.grain = 0.16
	layer.add_child(ui)
	giant = preload("res://scripts/giant.gd").new()
	giant.main = self
	giant.player = player
	add_child(giant)
	story = preload("res://scripts/story2.gd").new()
	story.main = self
	add_child(story)
	var glow := OmniLight3D.new()      # something in the crater still shines
	glow.light_color = Color(0.45, 1.0, 0.45)
	glow.light_energy = 7.0
	glow.omni_attenuation = 0.7
	glow.omni_range = 62.0
	add_child(glow)
	glow.position = terrain.at(terrain.CRATER) + Vector3(0, 11, 0)
	set_time("night")
	begin.call_deferred()

func begin() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if Engine.get_meta("free_roam", false): return
	await wake(0, "CHAPTER 2", "I HAVE TO GET AWAY FROM THE FIRE")
	story.go("town")
	giant.hide_among_poles()

func set_time(what: String) -> void:
	super(what)
	if what != "night": return
	sky = Color(0.060, 0.072, 0.066)      # smoke and ash in the air
	env.ambient_light_color = Color(0.20, 0.25, 0.24)
	env.fog_density = 0.0095
	sun.light_color = Color(0.62, 0.78, 0.74)

func blocked(p: Vector2, g: Vector3) -> bool:
	if absf(terrain.road_at(p).x) < 7.5 or terrain.trail_dist(p) < 3.5: return true
	if (p / Vector2(80, 98)).length() < 1.0 or p.distance_to(terrain.CAMP) < 55.0 or p.distance_to(terrain.CRATER) < terrain.CRATER_R * 1.5: return true
	if p.distance_to(terrain.CRATER) < terrain.CRATER_R * 2.4 and rng.randf() < 0.75: return true
	return terrain.normal(p.x, p.y).y < 0.86 or g.y > 40.0

func tree_at(p: Vector2, type: String) -> String:
	return "dead" if p.distance_to(terrain.CRATER) < terrain.CRATER_R * 2.9 else type

func quiet() -> void:
	giant.set_state("off")
	for s in ["siren", "ring", "heart"]: if audio.loops.has(s): audio.loop(s, 0.0)
	ui.ears = 0.0

func _physics_process(d: float) -> void:
	target = {} if busy or not player.active else camp.pick()
	if hand.grab_t < 0.0: hand.visible = false
	var p: Vector3 = player.global_position
	if player.is_on_floor(): last_safe = p
	if p.y < -60.0:
		player.velocity = Vector3.ZERO
		player.global_position = last_safe + Vector3(0, 0.5, 0)
	env.ambient_light_energy = 0.9
	env.background_color = sky
	env.fog_light_color = sky * (1.0 if day else 0.75)
	sun.light_energy = 1.5 if day else 0.5
	camp.fire.light_energy = 4.0 + randf() * 1.5
	roof_t -= d
	if roof_t < 0.0:
		roof_t = 0.25
		indoors = not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.9, 0), p + Vector3(0, 7.5, 0), 0xFFFFFFFF, [player.get_rid()])).is_empty()
	if not ui.over: _pain(d)
	_radiation(d, Vector2(p.x, p.z).distance_to(terrain.CRATER))
	_quality(d)

## Closer and closer: the ground trembles, the ears ring, the picture turns red
func _pain(_d: float) -> void:
	var k: float = giant.near if giant.state != "still" else 0.0
	var wall := 0.6 if indoors else 1.0
	if giant.state == "off": return
	player.shake = maxf(player.shake, k * 0.45)
	ui.ears = clampf(k * k * 1.1 * wall + giant.howl * k * 0.35, 0.0, 1.0)
	audio.loop("ring", 0.20 * ui.ears)
	var far: float = clampf(1.0 - giant.flat().distance_to(giant.you()) / 240.0, 0.06, 1.0)
	audio.loop("siren", 0.36 * giant.howl * far * wall * (0.35 if giant.talking() else 1.0), 0.72)
	heart_t -= _d
	if k > 0.04 and heart_t <= 0.0 and not busy:
		heart_t = lerpf(1.1, 0.42, k)
		audio.play("heart", 0.35 + 0.5 * k)
		ui.beat = 1.0

func _radiation(d: float, r: float) -> void:
	var k: float = clampf(1.0 - (r - 12.0) / (terrain.CRATER_R * 1.7), 0.0, 1.0)
	if busy: return
	dose = clampf(dose + (k * k * 0.034 - (0.012 if k < 0.05 else 0.0)) * d, 0.0, 1.0)
	if ui.dose >= 0.0:
		ui.dose = dose
		geiger_t -= d * (0.4 + 26.0 * k * k)
		if geiger_t < 0.0:
			geiger_t = randf_range(0.3, 1.7)
			audio.play("geiger", 0.10 + 0.25 * k)
	if dose >= 1.0:
		dose = 0.0
		if quest.level["life"]: lives -= 1
		busy = true
		player.active = false
		ui.hurt = 1.0
		var tw := create_tween().set_parallel()
		tw.tween_property(player, "low", 1.0, 1.2)
		tw.tween_property(player, "roll", 1.2, 1.2)
		tw.tween_property(ui, "black", 1.0, 1.8)
		await tw.finished
		if lives <= 0: over("THE AIR ATE YOU", "YOU DID NOT EVEN FEEL IT")
		else:
			player.wounds = LIVES - lives
			await wake(1, "TOO MUCH RADIATION", "SOMEBODY CARRIED ME TO THE CAMP")
			giant.hide_among_poles()

func over(a: String, b: String) -> void:
	quiet()
	ui.black = 1.0
	ui.ending = [a, b]
	ui.over = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## 0 = beside the burning car, 1 = on a bed in the hospital tent, 2 = in the burnt woods
func wake(spot: int, first: String, second: String) -> void:
	busy = true
	ui.black = 1.0
	ui.note = first
	player.active = false
	player.velocity = Vector3.ZERO
	var at: Vector3 = [terrain.at(terrain.places[0]["p"]), camp.med.transform * Vector3(0, 0.1, 1.0), terrain.at(Vector2(150, -185))][spot]
	player.global_position = at + Vector3(0, 0.4, 0)
	player.rotation.y = {0: 0.0, 1: camp.med.rotation.y + PI, 2: 2.4}[spot]
	player.cam.rotation.x = 0.0
	last_safe = player.global_position
	player.cam.current = true
	player.low = 1.0
	player.roll = 1.2
	audio.play("whisper", 0.5, 0.4, 2.5, 0.5)
	await get_tree().create_timer(2.6).timeout
	ui.note = ""
	ui.say(second, 4.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(ui, "black", 0.0, 2.0)
	tw.tween_property(player, "low", 0.0, 2.2).set_delay(1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "roll", 0.0, 2.2).set_delay(1.2).set_trans(Tween.TRANS_SINE)
	await tw.finished
	player.active = true
	busy = false

func caught() -> void:
	if busy: return
	busy = true
	show_map(false)
	if quest.level["life"]: lives -= 1
	player.active = false
	player.run = false
	player.velocity = Vector3.ZERO
	await _lift(lives <= 0)
	if lives <= 0:
		over("HE HEARD YOU", "NOW YOUR VOICE IS IN THE SIREN")
		return
	player.wounds = LIVES - lives
	giant.set_state("off")
	quiet()
	await wake(1 if lives == 2 else 2, "%d LIVES LEFT" % lives if lives > 1 else "LAST LIFE", "HE DROPPED ME... WHY?" if lives == 2 else "NEXT TIME HE WILL NOT LET ME GO")
	giant.hide_among_poles()

## The hand comes down and picks you up. The third time it holds you right in front of the horn.
func _lift(last: bool) -> void:
	story.stage = "lifted" if last else story.stage
	var c := Camera3D.new()
	c.fov = 72
	add_child(c)
	c.global_transform = player.cam.global_transform
	var torch := SpotLight3D.new()      # the torch is still in your hand
	torch.spot_range = 30.0
	torch.spot_angle = 48.0
	torch.spot_attenuation = 0.7
	torch.light_energy = 7.0
	torch.light_color = Color(1, 0.93, 0.8)
	torch.shadow_enabled = true
	c.add_child(torch)
	player.light.visible = false
	c.current = true
	var to: Vector2 = giant.flat() - giant.you()
	if to.length() < 0.5: to = Vector2(0, 1)
	giant.global_position = terrain.at(giant.you() + to.normalized() * 6.4)
	giant.rotation.y = atan2(-to.x, -to.y)
	giant.set_state("grab")
	giant.hush()
	giant.speak("scream_short" if last else "scream", true)
	giant.anim.speed_scale = 1.0
	audio.play("scream", 0.5, 0, 1.5, 0.9)
	var start := c.global_transform
	var s := 0.0
	var length := 7.6 if last else 2.6
	var steps := [[2.2, "i_see_you" if randf() < 0.5 else "found_you"], [5.6, "scream_long"]] if last else []
	while s < length:
		await get_tree().process_frame
		s += get_process_delta_time()
		if not steps.is_empty() and s > steps[0][0]: giant.speak(steps.pop_front()[1], true)
		if s > 2.0 and giant.anim.current_animation == "grab": giant.anim.play("idle", 0.7)
		var h: Array = giant.horn()
		var held: Vector3 = h[0] + h[1] * 3.0      # in front of the horn
		var k := smoothstep(1.1, 4.0 if last else 3.6, s)
		var q: Vector3 = start.origin.lerp(held, k)
		q += Vector3(sin(s * 7.0), cos(s * 9.0), sin(s * 5.0)) * 0.12 * k
		if last: q = q.lerp(h[0] - h[1] * 0.25, smoothstep(5.0, 7.4, s))      # closer, into the teeth
		c.global_position = q
		torch.light_energy = lerpf(7.0, 0.35, smoothstep(4.6, 6.8, s))
		var look: Vector3 = giant.global_position + Vector3(0, 9.0, 0) if s < 1.1 else h[0] - h[1] * 1.5
		var want := Basis.looking_at(look - q)
		c.global_basis = Basis(c.global_basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), minf(1.0, get_process_delta_time() * 6.0)))
		var pain := smoothstep(0.0, 3.0, s)
		c.h_offset = randf_range(-0.08, 0.08) * pain
		c.v_offset = randf_range(-0.08, 0.08) * pain
		ui.ears = pain
		audio.loop("ring", 0.28 * pain)
		audio.loop("siren", (0.25 + 0.75 * pain) * (0.4 if giant.talking() else 1.0), 0.7 + 0.35 * smoothstep(3.0, 7.0, s))
		giant.howl = 1.0
	ui.black = 1.0
	audio.play("crunch", 1.0)
	audio.play("crunch", 0.9, 0, 0.5, 0.35)
	quiet()
	player.light.visible = true
	player.cam.current = true
	c.queue_free()
	await get_tree().create_timer(1.4).timeout
