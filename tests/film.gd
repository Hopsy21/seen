extends Node
# Records the ending: godot --write-movie end.avi --fixed-fps 24 res://tests/film.tscn
func _ready():
	if OS.get_environment("PART") == "horn": await horn(); return
	Engine.set_meta("free_roam", true); Engine.set_meta("level", "MEDIUM")
	var m = load("res://main.tscn").instantiate(); add_child(m); m.ui.black = 1.0
	for i in 8: await get_tree().physics_frame
	m.seen.set_state("wait"); m.story.stage = "repair"; m.camp.drop_tree(); var q = m.quest
	q.bag["DEREK'S CAR KEY"] = 1; q.done = {"battery": true, "plugs": true, "belt": true, "wheels": 2}
	for k in q.parts: q.parts[k].visible = true
	q.parts["battery"].transform = q.car.transform * Transform3D(Basis(), q.BATTERY)
	var g = q.car.transform * Vector3(2.6, 0, 1.6); m.teleport(Vector2(g.x, g.z)); m.ui.touch = false
	var c = m.player.global_position + Vector3(0, 1.6, 0); var to = q.car.global_position + Vector3(0, 0.8, 0)
	m.player.rotation.y = atan2(c.x - to.x, c.z - to.z); m.player.cam.rotation.x = -0.25
	for i in 12: await get_tree().physics_frame
	create_tween().tween_property(m.ui, "black", 0.0, 0.8)
	await get_tree().create_timer(2.0).timeout
	m.story.escape()
	while not m.ui.over: await get_tree().physics_frame
	await get_tree().create_timer(3.5).timeout
	get_tree().quit()

func horn():      # chapter 2: the third death
	Engine.set_meta("free_roam", true); Engine.set_meta("level", "MEDIUM")
	var m = load("res://chapter2.tscn").instantiate(); add_child(m); m.ui.black = 1.0; m.ui.touch = false; m.ui.hint_t = 0.0
	for i in 8: await get_tree().physics_frame
	m.lives = 1; m.player.wounds = 2; m.story.stage = "shop"; m.teleport(Vector2(0, 58)); m.player.rotation.y = 0.0; m.player.cam.rotation.x = 0.16
	m.giant.global_position = m.terrain.at(Vector2(-5.5, 24)); m.giant.rotation.y = 0.1; m.giant.set_state("still")
	create_tween().tween_property(m.ui, "black", 0.0, 1.0)
	await get_tree().create_timer(3.0).timeout
	m.giant.hear(m.player.global_position)
	while not m.ui.over: await get_tree().physics_frame
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()
