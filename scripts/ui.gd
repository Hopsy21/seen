extends Control
## HUD, touch controls and the MAP screen (tap a place to jump there).
const FONT := preload("res://fonts/Creepster-Regular.ttf")
const RED := Color(0.75, 0.08, 0.06)
var main
var touch := false
var map_open := false
var map_tex: Texture2D
var stick_id := -1
var look_id := -1
var stick_from := Vector2.ZERO
var stick_at := Vector2.ZERO
var held := {}
var hint_t := 9.0
var black := 0.0
var hurt := 0.0
var beat := 0.0
var note := ""
var over := false
var goal := ""
var menu := false
var won := false
var ending := []             # headline and line below it, when a chapter brings its own
var next := 1                # chapter picked in the menu
var dose := -1.0             # radiation 0 to 1, shown in chapter 2
var ears := 0.0              # pain in the ears: the picture shivers
var logo := preload("res://logo.png")
var said := ""
var say_t := 0.0
var drops := []               # blood on the lens: position, size, age
var blood: GradientTexture2D
var film := ShaderMaterial.new()      # grain over the picture, under the buttons
var grain := 0.10

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var g := ColorRect.new()
	film.shader = preload("res://shaders/grain.gdshader")
	g.material = film
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.show_behind_parent = true
	add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blood = GradientTexture2D.new()      # red closing in from the edges
	blood.fill = GradientTexture2D.FILL_RADIAL
	blood.fill_from = Vector2(0.5, 0.5)
	blood.fill_to = Vector2(1.0, 1.0)
	blood.gradient = Gradient.new()
	blood.gradient.set_color(0, Color(0.35, 0, 0, 0))
	blood.gradient.set_color(1, Color(0.22, 0, 0, 1))
	blood.gradient.add_point(0.4, Color(0.4, 0, 0, 0))

func _process(d: float) -> void:
	hint_t = maxf(0.0, hint_t - d)
	say_t = maxf(0.0, say_t - d)
	for q in drops: q[4] = minf(1.0, q[4] + d * 0.35)
	hurt = move_toward(hurt, 0.0, d * 0.6)
	beat = move_toward(beat, 0.0, d * 3.0)
	film.set_shader_parameter("strength", grain + hurt * 0.12 + ears * 0.04 + maxf(0.0, dose) * 0.18)
	film.set_shader_parameter("grain", maxf(1.5, size.y / 400.0))
	queue_redraw()

func buttons() -> Dictionary:       # name -> [centre, radius]
	var s := size
	var b := {"MAP": [Vector2(s.x - 100, 80), 50.0], "DAY": [Vector2(s.x - 220, 80), 50.0]}
	if main.quest.hide_in: return {"HAND": [Vector2(s.x - 330, s.y * 0.5), 66.0]}
	if main.time == "morning": b = {"MAP": b["MAP"], "SKIP": b["DAY"]}
	elif main.day: b = {"MAP": b["MAP"], "NIGHT": b["DAY"]}
	if not practice(): 
		b.erase("DAY")
		b.erase("NIGHT")
	if touch:
		if main.quest.has("SHOTGUN"): b["FIRE"] = [Vector2(s.x - 455, s.y - 130), 62.0]
		b["JUMP"] = [Vector2(s.x - 130, s.y - 130), 72.0]
		b["RUN"] = [Vector2(s.x - 300, s.y - 105), 58.0]
		b["LIGHT"] = [Vector2(s.x - 115, s.y - 290), 54.0]
	if not main.target.is_empty(): b["HAND"] = [Vector2(s.x - 330, s.y * 0.5), 66.0]
	return b

## Travelling by map and switching day and night is only for practice
func practice() -> bool:
	return main.quest.level_name == "PRACTICE" or Engine.get_meta("free_roam", false)

func next_rect() -> Rect2:
	return Rect2(size.x / 2 - 190, size.y * 0.545, 380, 62)

func chapter_rect(i: int) -> Rect2:
	return Rect2(size.x - 232, 28 + i * 84, 204, 70)

func level_rect(i: int) -> Rect2:
	return Rect2(size.x / 2 - 610 + i * 308, size.y - 150, 296, 104)

func say(s: String, sec: float) -> void:
	said = s
	say_t = sec

func splash(n: int) -> void:
	for i in n:
		var c := Vector2(randf() * size.x, randf() * size.y * 0.85)
		var pts := PackedVector2Array()
		var r := randf_range(14, 75)
		for k in 18: pts.append(c + Vector2.from_angle(TAU * k / 18.0) * r * randf_range(0.65, 1.12))
		drops.append([pts, c, r, randf_range(20, 130), 0.0])

func again_pos() -> Vector2:
	return Vector2(size.x / 2 - 120, size.y * 0.76)

func level_pos() -> Vector2:
	return Vector2(size.x / 2 + 120, size.y * 0.76)

## Bony hand with long claws, slowly flexing
func _hand(c: Vector2, r: float) -> void:
	var col := Color(0.80, 0.76, 0.66)
	var u := r / 66.0
	var t := Time.get_ticks_msec() * 0.002
	draw_line(c + Vector2(-2, 52) * u, c + Vector2(0, 14) * u, col, 17 * u)
	var palm := PackedVector2Array()
	for q in [Vector2(-19, -4), Vector2(-9, -9), Vector2(8, -9), Vector2(19, -3), Vector2(17, 18), Vector2(8, 30), Vector2(-10, 30), Vector2(-18, 18)]: palm.append(c + q * u)
	draw_colored_polygon(palm, col)
	var i := 0
	for f in [[Vector2(-15, -3), -0.30, 33.0], [Vector2(-5, -7), -0.09, 41.0], [Vector2(6, -7), 0.10, 39.0], [Vector2(16, -1), 0.32, 30.0], [Vector2(-17, 15), -1.0, 27.0]]:
		var a: float = f[1] + sin(t + i * 0.9) * 0.05
		var p: Vector2 = c + f[0] * u
		var w := 8.0
		for k in 3:
			var n: Vector2 = p + Vector2(sin(a), -cos(a)) * f[2] * float([0.45, 0.33, 0.28][k]) * u
			if k < 2:
				draw_line(p, n, col, w * u)
				draw_circle(n, w * 0.60 * u, col)
			else:      # claw
				var sd: Vector2 = (n - p).orthogonal().normalized() * w * 0.5 * u
				draw_colored_polygon(PackedVector2Array([p + sd, n, p - sd]), Color(0.45, 0.05, 0.04))
			p = n
			w -= 1.8
			a += (0.10 if f[1] > 0.0 else -0.10) + sin(t * 1.3 + i) * 0.05
		i += 1

func heart(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(c + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * r / 16.0)
	draw_colored_polygon(pts, col)

func map_rect() -> Rect2:
	var k := size.y - 90.0
	return Rect2((size.x - k) / 2.0, 70, k, k)

func to_map(p: Vector2) -> Vector2:
	var r := map_rect()
	return r.position + (p + Vector2.ONE * 320.0) / 640.0 * r.size

func press(at: Vector2) -> String:
	if menu:
		for i in 2:
			if chapter_rect(i).has_point(at): next = i + 1
		for i in 4:
			if level_rect(i).has_point(at) and next == 2:
				Engine.set_meta("level", main.quest.LEVELS.keys()[i])
				main.open_chapter(2)
			elif level_rect(i).has_point(at): main.story.choose(main.quest.LEVELS.keys()[i])
		return "menu"
	if over:
		if won and main.chapter == 1 and next_rect().has_point(at): main.open_chapter(2)
		elif at.distance_to(again_pos()) < 95.0: main.restart()
		elif at.distance_to(level_pos()) < 95.0: main.pick_level()
		return "over"
	if main.busy: return "busy"
	if map_open:
		for pl in main.terrain.places:
			if practice() and to_map(pl["p"]).distance_to(at) < 30.0:
				main.teleport(pl["p"])
				break
		main.show_map(false)
		return "map"
	var bs := buttons()
	for k in bs:
		if at.distance_to(bs[k][0]) < bs[k][1] + 10.0:
			match k:
				"MAP": main.show_map(true)
				"SKIP": main.story.skip()
				"DAY", "NIGHT": main.set_day(not main.day)
				"HAND": main.use_hand()
				"FIRE": main.quest.fire()
				"JUMP": main.player.want_jump = true
				"RUN": main.player.run = not main.player.run
				"LIGHT": main.player.light.visible = not main.player.light.visible
			return k
	return ""

func release_all() -> void:
	stick_id = -1
	look_id = -1
	held.clear()
	main.player.move = Vector2.ZERO

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		touch = true
		if e.pressed:
			var k := press(e.position)
			if k != "":
				held[e.index] = k
			elif e.position.x < size.x * 0.45 and stick_id < 0:
				stick_id = e.index
				stick_from = e.position
				stick_at = e.position
			elif look_id < 0:
				look_id = e.index
		else:
			held.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				main.player.move = Vector2.ZERO
			if e.index == look_id: look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			stick_at = e.position
			main.player.move = ((stick_at - stick_from) / 110.0).limit_length(1.0)
		elif e.index == look_id:
			main.player.look(e.relative * 1.5)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: main.quest.fire()
		elif press(e.position) == "":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		main.player.look(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ENTER: if over: main.restart()
			KEY_M: if not main.busy: main.show_map(not map_open)
			KEY_N: if main.time != "morning" and practice(): main.set_day(not main.day)
			KEY_K: main.story.skip()
			KEY_E: main.use_hand()
			KEY_R: main.quest.reload()
			KEY_F: main.player.light.visible = not main.player.light.visible
			KEY_SPACE: if not main.busy: main.player.want_jump = true
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func txt(at: Vector2, s: String, fs: int, c: Color, centre := true) -> void:
	var w := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at + Vector2(-w / 2.0 if centre else 0.0, fs * 0.35)
	draw_string_outline(FONT, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.85))
	draw_string(FONT, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func _draw() -> void:
	var pp: Vector3 = main.player.global_position
	var me := Vector2(pp.x, pp.z)
	var w := clampf(main.player.wounds * (0.42 if main.story.stage != "lifted" else 0.12) + beat * 0.12 * main.player.wounds + hurt + ears * (0.24 + 0.12 * sin(Time.get_ticks_msec() * 0.011)), 0.0, 1.0)
	if w > 0.0: draw_texture_rect(blood, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, w))
	for q in drops:      # splashes that slowly run down the screen
		draw_colored_polygon(q[0], Color(0.23, 0.0, 0.0, 0.86))
		draw_rect(Rect2(q[1] - Vector2(q[2] * 0.12, 0), Vector2(q[2] * 0.24, q[2] + q[3] * q[4])), Color(0.23, 0.0, 0.0, 0.86))
		draw_circle(q[1] + Vector2(0, q[2] + q[3] * q[4]), q[2] * 0.15, Color(0.23, 0.0, 0.0, 0.86))
	if black > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, black))
	if menu:
		var lw := size.y * 0.98
		draw_texture_rect(logo, Rect2(size.x / 2 - lw / 2, 6, lw, lw * 640.0 / 1400.0), false)
		for i in 4:
			var lr := level_rect(i)
			var k: String = main.quest.LEVELS.keys()[i]
			draw_rect(lr, Color(0.05 + 0.07 * i, 0.01, 0.01, 0.86))
			draw_rect(lr, RED, false, 3.0)
		for i in 2:
			draw_rect(chapter_rect(i), Color(0.28, 0.01, 0.01, 0.9) if next == i + 1 else Color(0.03, 0.01, 0.01, 0.8))
			draw_rect(chapter_rect(i), RED, false, 3.0)
			txt(chapter_rect(i).get_center(), "CHAPTER %d" % (i + 1), 32, Color(0.95, 0.9, 0.82))
		txt(Vector2(size.x / 2, size.y - 178), "HOW DANGEROUS SHOULD HE BE?", 26, Color(0.85, 0.8, 0.72))
		for i in 4:
			var lr := level_rect(i)
			var k: String = main.quest.LEVELS.keys()[i]
			txt(lr.get_center() - Vector2(0, 14), k, 40, Color(0.95, 0.9, 0.82))
			var words: PackedStringArray = main.quest.LEVELS[k]["info"].split(". ", false, 1)
			txt(lr.get_center() + Vector2(0, 28), words[0].trim_suffix("."), 18, Color(0.75, 0.7, 0.62))
		return
	if over:
		if ending.size() == 2:
			txt(Vector2(size.x / 2, size.y * 0.32), ending[0], 104, RED)
			txt(Vector2(size.x / 2, size.y * 0.50), ending[1], 40, Color(0.85, 0.8, 0.72))
		else:
			txt(Vector2(size.x / 2, size.y * 0.32), "END OF CHAPTER 1" if won else "SEEN ATE YOU ALIVE", 104, RED)
			txt(Vector2(size.x / 2, size.y * 0.50), "THE THING ON THE ROAD WAS WEARING DEREK'S WATCH" if won else "NOBODY WILL EVER FIND YOUR BONES", 40, Color(0.85, 0.8, 0.72))
		draw_circle(level_pos(), 88, Color(0.05, 0.01, 0.01))
		draw_arc(level_pos(), 88, 0, TAU, 48, RED, 3.0, true)
		txt(level_pos(), "LEVEL", 32, Color(0.93, 0.88, 0.8))
		if won and main.chapter == 1:
			draw_rect(next_rect(), Color(0.2, 0.01, 0.01))
			draw_rect(next_rect(), RED, false, 3.0)
			txt(next_rect().get_center(), "CHAPTER 2", 40, Color(0.95, 0.9, 0.82))
		draw_circle(again_pos(), 88, Color(0.2, 0.01, 0.01))
		draw_arc(again_pos(), 88, 0, TAU, 48, RED, 3.0, true)
		txt(again_pos(), "PLAY AGAIN" if won else "TRY AGAIN", 32, Color(0.93, 0.88, 0.8))
		return
	if dose >= 0.0 and not menu:
		var br := Rect2(size.x / 2 - 170, 40, 340, 16)
		txt(Vector2(size.x / 2, 22), "RADIATION", 22, Color(0.65, 0.85, 0.35) if dose < 0.6 else RED)
		draw_rect(br, Color(0, 0, 0, 0.5))
		draw_rect(Rect2(br.position, Vector2(br.size.x * clampf(dose, 0.0, 1.0), br.size.y)), Color(0.45, 0.75, 0.15).lerp(Color(0.8, 0.1, 0.05), dose))
		draw_rect(br, Color(0.65, 0.85, 0.35, 0.6), false, 2.0)
	if note != "": txt(Vector2(size.x / 2, size.y * 0.42), note, 48, Color(0.85, 0.16, 0.12))
	if main.busy and main.story.stage == "escape" and say_t > 0.0: txt(Vector2(size.x / 2, size.y * 0.27), said, 44, Color(0.92, 0.88, 0.78, minf(1.0, say_t * 2.0)))
	if main.busy:
		if main.story.stage not in ["attacked", "escape", "lifted"] and note != "NIGHT" and note != "" and black > 0.5:
			for i in main.LIVES: heart(Vector2(size.x / 2 + (i - 1) * 70, size.y * 0.56), 24, RED if i < main.lives else Color(0.16, 0.05, 0.05))
		return
	if map_open:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.01, 0.92))
		var r := map_rect()
		draw_texture_rect(map_tex, r, false)
		draw_rect(r, RED, false, 3.0)
		txt(Vector2(size.x / 2, 36), "TAP A PLACE TO GO THERE" if practice() else "TAP TO CLOSE", 30, Color(0.85, 0.8, 0.72))
		for pl in main.terrain.places:
			var m := to_map(pl["p"])
			draw_circle(m, 8, RED)
			txt(m + Vector2(0, -20), pl["name"], 22, Color(0.98, 0.94, 0.86))
		var a := to_map(me)
		var f3: Vector3 = -main.player.basis.z
		var f := Vector2(f3.x, f3.z).normalized()
		var sd := f.orthogonal() * 8.0
		draw_colored_polygon(PackedVector2Array([a + f * 18.0, a - f * 8.0 + sd, a - f * 8.0 - sd]), Color.WHITE)
		return
	if main.quest.hide_in:      # looking out through the slits
		var sh := size.y / 13.0
		draw_rect(Rect2(0, 0, size.x, sh * 2.4), Color(0.004, 0.006, 0.006))
		draw_rect(Rect2(0, size.y - sh * 2.6, size.x, sh * 2.6), Color(0.004, 0.006, 0.006))
		draw_rect(Rect2(0, 0, size.x * 0.10, size.y), Color(0.004, 0.006, 0.006))
		draw_rect(Rect2(size.x * 0.90, 0, size.x * 0.10, size.y), Color(0.004, 0.006, 0.006))
		for i in 6: draw_rect(Rect2(0, sh * (2.9 + i * 1.35), size.x, sh * 0.62), Color(0.012, 0.016, 0.015))
	var near := ""
	var best := 45.0
	for pl in main.terrain.places:
		if me.distance_to(pl["p"]) < best:
			best = me.distance_to(pl["p"])
			near = pl["name"]
	if main.in_cave: near = "CAVE"
	txt(Vector2(50, 60), near if near != "" else "THE WOODS", 38, Color(0.9, 0.85, 0.78), false)
	txt(Vector2(50, 100), "HEIGHT %d m    %d FPS" % [roundi(pp.y), Engine.get_frames_per_second()], 24, Color(0.75, 0.7, 0.64), false)
	if say_t > 0.0:
		var ln := said.split("\n")
		for i in ln.size(): txt(Vector2(size.x / 2, size.y * 0.27 + i * 40), ln[i], 32, Color(0.92, 0.88, 0.78, minf(1.0, say_t)))
	if goal != "":
		var g := goal
		var tg: Vector3 = main.story.target()
		if tg != Vector3.INF: g += "   %d m" % Vector2(tg.x - pp.x, tg.z - pp.z).length()
		txt(Vector2(50, 186), g, 26, Color(0.82, 0.2, 0.14), false)
	if main.time != "morning":
		for i in main.LIVES: heart(Vector2(66 + i * 44, 142), 16, RED if i < main.lives else Color(0.16, 0.05, 0.05, 0.8))
	var qu = main.quest
	if main.story.stage == "repair":      # what the car still needs, and what you carry
		var y := 226.0
		for t in qu.todo():
			draw_rect(Rect2(52, y - 9, 18, 18), Color(0.8, 0.2, 0.14), false, 2.0)
			if t[1]: draw_polyline(PackedVector2Array([Vector2(54, y - 2), Vector2(60, y + 6), Vector2(74, y - 14)]), Color(0.55, 0.8, 0.4), 4.0)
			txt(Vector2(82, y), t[0], 22, Color(0.55, 0.62, 0.45) if t[1] else Color(0.85, 0.8, 0.72), false)
			y += 29
	var carry := []
	for k in qu.bag:
		if k != "SHOTGUN": carry.append(k + (" x%d" % qu.bag[k] if qu.bag[k] > 1 else ""))
	if carry.size() > 0: txt(Vector2(50, 380), "BAG: " + ", ".join(carry), 20, Color(0.75, 0.68, 0.5), false)
	if qu.gun.visible:
		draw_circle(size / 2, 3, Color(0.9, 0.2, 0.15, 0.9))
		draw_arc(size / 2, 16, 0, TAU, 24, Color(0.9, 0.85, 0.8, 0.35), 1.5, true)
		txt(Vector2(size.x - 455, size.y - 212) if touch else Vector2(size.x - 120, size.y - 60), "%d / %d" % [qu.loaded, qu.shells], 32, Color(0.93, 0.88, 0.8))
	if hint_t > 0.0 and not touch:
		txt(Vector2(size.x / 2, size.y - 60), "WASD  SHIFT RUN  SPACE JUMP  E HAND  F LIGHT  CLICK FIRE  R RELOAD  M MAP  N DAY/NIGHT", 26, Color(0.85, 0.8, 0.72, minf(1.0, hint_t)))
	var bs := buttons()
	for k in bs:
		var on: bool = held.values().has(k) or (k == "RUN" and main.player.run) or (k == "LIGHT" and main.player.light.visible)
		draw_circle(bs[k][0], bs[k][1], Color(0.35, 0.02, 0.02, 0.6) if on else Color(0, 0, 0, 0.45))
		draw_arc(bs[k][0], bs[k][1], 0, TAU, 40, RED, 3.0, true)
		if k == "HAND":
			_hand(bs[k][0], bs[k][1])
			var t: Dictionary = main.target
			var verb: String = t["verb"] + " " if t.has("verb") else ("CLOSE " if t["open"] else "OPEN ") if t.has("door") else "TAKE "
			txt(bs[k][0] + Vector2(0, bs[k][1] + 24), verb + t["label"] + ("" if touch else "  [E]"), 24, Color(0.93, 0.88, 0.8))
		else: txt(bs[k][0], k, 26, Color(0.93, 0.88, 0.8))
	if touch:
		var o := stick_from if stick_id >= 0 else Vector2(200, size.y - 190)
		var kn := o + (stick_at - stick_from).limit_length(110) if stick_id >= 0 else o
		draw_circle(o, 110, Color(0, 0, 0, 0.35))
		draw_arc(o, 110, 0, TAU, 48, RED, 3.0, true)
		draw_circle(kn, 46, Color(0.45, 0.04, 0.03, 0.7))
