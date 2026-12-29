extends Node
## Getting out: repair the car, open what is locked, power up the radio station, the shotgun.
const STATION := Vector2(38, 126)
const LEVELS := {
	# speed: running, sight: notices you from, wait: seconds between visits, stun: gone for after a shot, life: a catch costs a life
	"PRACTICE": {"speed": 4.6, "sight": 12.0, "wait": [80, 120], "stun": 120.0, "life": false, "hunts": false, "hints": true, "ammo": 4, "info": "HE WATCHES BUT NEVER HUNTS. TRAVEL BY MAP, ALL HINTS."},
	"EASY": {"speed": 5.3, "sight": 14.0, "wait": [60, 95], "stun": 90.0, "life": true, "hunts": true, "hints": true, "ammo": 4, "info": "HE IS SLOWER THAN YOU. HINTS SHOW THE WAY."},
	"MEDIUM": {"speed": 6.4, "sight": 20.0, "wait": [35, 60], "stun": 55.0, "life": true, "hunts": true, "hints": false, "ammo": 2, "info": "HE HUNTS. YOU SEARCH ON YOUR OWN."},
	"HARD": {"speed": 7.0, "sight": 28.0, "wait": [18, 34], "stun": 28.0, "life": true, "hunts": true, "hints": false, "ammo": 1, "info": "HE IS AS FAST AS YOU AND SEES FAR."},
}
const NEED := ["CHARGED BATTERY", "SPARK PLUGS", "FAN BELT", "WHEEL", "WHEEL"]
var main
var camp
var level: Dictionary = LEVELS["MEDIUM"]
var level_name := "MEDIUM"
var bag := {}                 # what you carry: name -> how many
var spots := {}               # name -> where it lies (for hints)
var car: Node3D               # Derek's blue car in the camp: the one to repair
var car_lid := {}
var done := {"battery": false, "plugs": false, "belt": false, "wheels": 0}
var known := false            # you have seen what the car needs
var power := false
var siren_t := 0.0
var siren: Node3D            # on the station roof until something tears it off
var torn := false
var charge := -1.0
var called := false
var speaker_t := 0.0
var lamps := []
var station: Node3D
var hide_in: Node3D           # the locker you are standing in
var gun: Node3D
var loaded := 0
var shells := 0
var gun_t := 0.0
var flash: OmniLight3D
var start_t := {}
var parts := {}
var flat := {}
var slot := {}
const SIREN_AT := Vector3(1.4, 4.02, 0.6)
const BATTERY := Vector3(0.36, 0.41, -1.72)
var charger := {}
var radio := {}
var tannoy := {}

func set_level(n: String) -> void:
	level_name = n
	level = LEVELS[n]

func has(n: String) -> bool:
	return bag.get(n, 0) > 0

func take_from_bag(n: String) -> void:
	bag[n] -= 1
	if bag[n] <= 0: bag.erase(n)

func say(s: String, sec := 4.0) -> void:
	main.ui.say(s, sec)

## ---- building ----
func thing(node: Node3D, handle: Vector3, label: String, act: Callable, verb := "TAKE", inside := []) -> Dictionary:
	var t := {"node": node, "handle": handle, "label": label, "act": act, "verb": verb, "inside": inside}
	camp.things.append(t)
	return t

func item(label: String, file: String, parent: Node3D, local: Vector3, yaw := 0.0, inside := []) -> void:
	var xf := parent.transform * Transform3D(Basis(Vector3.UP, yaw), local) if parent else Transform3D(Basis(Vector3.UP, yaw), local)
	var n: Node3D = camp.put(file, xf.origin, 0.0, null, 40.0)
	n.basis = xf.basis
	var t := thing(n, Vector3(0, 0.06, 0), label, Callable(), "TAKE", inside)
	t["act"] = func(): take(t)
	if not spots.has(label): spots[label] = []
	spots[label].append(xf.origin)

func doors_of(n: Node3D, label: String) -> Array:
	return camp.things.filter(func(t): return t.has("door") and t["own"] == n and t["label"] == label)

func chest(parent: Node3D, local: Vector3, yaw: float) -> Array:
	var p: Vector3 = parent.transform * local if parent else local
	var c: Node3D = camp.put("chest", p, (parent.rotation.y if parent else 0.0) + yaw, null, 70.0)
	return [c, doors_of(c, "CHEST")]

func hut(num: int) -> Node3D:
	return camp.huts[num]

func build() -> void:
	camp = main.camp
	var T = main.terrain
	# ---- Derek's car: on bricks, two wheels gone. Ours only has a flat battery to give
	car = camp.derek
	car_lid = doors_of(car, "ENGINE")[0]
	var lid := [car_lid]
	parts["battery"] = _part("battery", BATTERY)
	parts["battery"].transform = camp.car.transform * Transform3D(Basis(), BATTERY)
	parts["belt"] = _part("belt", Vector3(-0.04, 0.52, -1.913))
	parts["plugs"] = _part("plugs", Vector3(-0.29, 0.60, -1.675))
	parts["belt"].visible = false
	parts["plugs"].visible = false
	parts["wheel0"] = _part("wheel", Vector3(0.70, 0.297, 1.30))
	parts["wheel1"] = _part("wheel", Vector3(-0.70, 0.297, -1.12), PI)
	flat = thing(camp.car, Vector3(0.36, 0.62, -1.72), "FLAT BATTERY", take_flat, "TAKE THE", doors_of(camp.car, "ENGINE"))
	slot = thing(car, Vector3(0.36, 0.62, -1.72), "BATTERY", use_battery, "FIT THE", lid)
	thing(car, Vector3(-0.04, 0.62, -1.95), "FAN BELT", func(): fit("belt", "FAN BELT"), "FIT", lid)
	thing(car, Vector3(-0.32, 0.64, -1.68), "SPARK PLUGS", func(): fit("plugs", "SPARK PLUGS"), "FIT", lid)
	for i in 2:
		parts["wheel%d" % i].visible = false
		thing(car, [Vector3(0.75, 0.4, 1.30), Vector3(-0.75, 0.4, -1.12)][i], "WHEEL", func(): fit_wheel(i), "PUT ON")
	start_t = thing(car, Vector3(0.34, 0.88, 0.47), "ENGINE", start_engine, "START THE", doors_of(car, "CAR DOOR"))
	# ---- the radio station
	station = camp.put("station", camp.on(STATION, 0.03), 0.0, null, 0.0)
	siren = camp.put("siren", station.transform * SIREN_AT, 0.0, null, 160.0)
	camp.text("RADIO MAPLE", station, Vector3(-1.2, 2.47, 2.545), 0.27, Color(0.08, 0.06, 0.05))
	doors_of(station, "DOOR")[0]["lock"] = "STATION KEY"
	var sw: Dictionary = doors_of(station, "POWER")[0]
	sw["act"] = func(): switch_power(sw)
	sw["verb"] = "SWITCH ON THE"
	charger = thing(station, Vector3(2.75, 1.05, 1.70), "BATTERY", use_charger, "CHARGE THE")
	radio = thing(station, Vector3(0.75, 1.25, -1.85), "RADIO", use_radio, "CALL ON THE")
	tannoy = thing(station, Vector3(1.85, 1.10, -1.85), "CAMP LOUDSPEAKER", use_speaker, "PLAY THE")
	for l in [[station, Vector3(-3.0, 0.12, 0.45), PI / 2], [hut(0), Vector3(4.0, 0.5, -2.45), 0.0]]:
		var n: Node3D = camp.put("locker", l[0].transform * l[1], l[0].rotation.y + l[2], null, 60.0)
		thing(n, Vector3(0, 1.2, 0.25), "LOCKER", func(): hide(n), "HIDE IN THE")
	for p in [Vector2(-13, 137), Vector2(47, 134)]: camp.put("speaker", camp.on(p), 0.6, null, 120.0)
	for q in [[station.transform * Vector3(0, 2.5, 0), 7.5], [station.transform * Vector3(-1.2, 3.1, 4.0), 9.0], [camp.on(Vector2(-13, 137), 5.0), 14.0]]:
		var o := OmniLight3D.new()
		o.position = q[0]
		o.omni_range = q[1]
		o.light_color = Color(1, 0.82, 0.55)
		o.light_energy = 0.0
		o.visible = false
		main.add_child(o)
		lamps.append(o)
	# ---- things to find
	var cab := doors_of(station, "CABINET")
	item("SPARK PLUGS", "plugs", station, Vector3(-2.45, 0.86, -1.95), PI / 2, cab)
	item("SHELLS", "shells", station, Vector3(-2.8, 0.83, -1.95), 0.2, cab)
	var cup := doors_of(hut(0), "CUPBOARD")
	item("STATION KEY", "key", hut(0), Vector3(-3.55, 1.37, -2.42), 0.4, cup)
	var c := chest(hut(1), Vector3(-1.38, 0.45, 1.2), PI / 2)
	item("SHELLS", "shells", c[0], Vector3(0.1, 0.05, 0), 0.4, c[1])
	c = chest(hut(2), Vector3(0.1, 0.37, -2.05), 0.0)
	item("MEDKIT", "medkit", c[0], Vector3(0, 0.05, 0), 0.2, c[1])
	c = chest(hut(3), Vector3(-1.38, 0.45, 1.2), PI / 2)
	item("FUSE", "fuse", c[0], Vector3(0.05, 0.05, 0.02), 0.6, c[1])
	item("DEREK'S CAR KEY", "key", c[0], Vector3(-0.2, 0.05, 0.02), 0.6, c[1])
	doors_of(hut(3), "DOOR")[0]["lock"] = "CROWBAR"
	c = chest(hut(5), Vector3(0.1, 0.37, -2.05), 0.0)
	item("CROWBAR", "crowbar", c[0], Vector3(0.0, 0.05, 0.02), 0.3, c[1])
	var boot := doors_of(camp.car, "TRUNK")      # our spare wheel
	item("WHEEL", "wheel", camp.car, Vector3(-0.12, 0.48, 1.40), 0.0, boot)
	camp.things[-1]["node"].rotate_object_local(Vector3.BACK, PI / 2)
	boot = doors_of(car, "TRUNK")
	boot[0]["lock"] = "DEREK'S CAR KEY"
	item("SHELLS", "shells", car, Vector3(-0.2, 0.40, 1.40), 0.3, boot)
	item("MEDKIT", "medkit", car, Vector3(0.2, 0.40, 1.35), 0.2, boot)
	boot = doors_of(camp.wreck, "TRUNK")
	boot[0]["lock"] = "CROWBAR"
	item("FAN BELT", "belt", camp.wreck, Vector3(0, 0.41, 1.4), 0.0, boot)
	main.camp.things[-1]["node"].rotate_object_local(Vector3.RIGHT, PI / 2)
	var scrap: Node3D = camp.put("scrap", camp.on(Vector2(163, 191), -0.02), 0.4)
	item("WHEEL", "wheel", scrap, Vector3(-1.9, 0.3, 0.9), 0.5)
	item("OLD KEY", "key", scrap, Vector3(1.0, 0.44, 0.1), 0.5)
	main.camp.things[-1]["node"].position.y = camp.on(Vector2(163, 191)).y + 0.46
	c = chest(null, camp.on(Vector2(-134, 68), 0.0), 0.8)
	c[1][0]["lock"] = "OLD KEY"
	item("MEDKIT", "medkit", c[0], Vector3(-0.2, 0.05, 0), 0.1, c[1])
	item("SHELLS", "shells", c[0], Vector3(0.2, 0.05, 0.05), 0.4, c[1])
	item("SHELLS", "shells", c[0], Vector3(0.2, 0.05, -0.12), 0.1, c[1])
	item("SHOTGUN", "shotgun", camp.tower, Vector3(1.3, 13.98, -1.9), -0.9)      # on the bench of the lookout
	main.camp.things[-1]["node"].position = camp.tower.transform * (Basis(Vector3.UP, TAU / 4 * 4) * Vector3(1.2, 13.49, 2.6))
	item("SHELLS", "shells", camp.tower, Vector3(1.75, 13.46, 2.6), 0.3)
	# the gun in your hands
	gun = camp.put("shotgun", Vector3.ZERO, 0.0, null, 0.0)
	main.remove_child(gun)
	main.player.cam.add_child(gun)
	gun.position = GUN_AT
	gun.visible = false
	flash = OmniLight3D.new()
	flash.light_color = Color(1, 0.75, 0.4)
	flash.omni_range = 16
	flash.position = Vector3(0, 0.05, -1.0)
	flash.visible = false
	gun.add_child(flash)

const GUN_AT := Vector3(0.15, -0.19, -0.42)

func _part(file: String, local: Vector3, yaw := 0.0) -> Node3D:
	var n: Node3D = camp.put(file, Vector3.ZERO, 0.0, null, 30.0)
	n.transform = car.transform * Transform3D(Basis(Vector3.UP, yaw), local)
	return n

## ---- picking things up, locks ----
func early() -> bool:
	if main.time == "morning":
		say("FIRST I HAVE TO FIND DEREK.", 2.5)
		return true
	return false

func take(t: Dictionary) -> void:
	if early(): return
	var n: String = t["label"]
	if n == "MEDKIT":
		if main.lives >= main.LIVES:
			say("I AM NOT HURT. I WILL COME BACK FOR IT.", 3.0)
			return
		main.lives += 1
		main.player.wounds = main.LIVES - main.lives
		say("ONE LIFE BACK", 3.0)
	elif n == "SHELLS":
		shells += level["ammo"]
		say("%d SHELLS" % level["ammo"], 2.5)
	elif n == "SHOTGUN":
		gun.visible = true
		loaded = 2
		bag[n] = 1
		say("A SHOTGUN. TWO SHELLS LOADED.\nIT WILL NOT KILL HIM. BUT IT WILL HURT.", 5.0)
	else:
		bag[n] = bag.get(n, 0) + 1
		say(n, 2.5)
	main.audio.play("take", 0.6)
	t["node"].visible = false
	t["off"] = true

## true when the thing may be opened
func unlock(t: Dictionary) -> bool:
	if not t.has("lock"): return true
	if early(): return false
	var k: String = t["lock"]
	if not has(k):
		main.audio.play("click", 0.8)
		main.audio.play("slam", 0.25, 0, 0.3, 0.12)
		say("JAMMED. I NEED SOMETHING TO FORCE IT OPEN." if k == "CROWBAR" else "LOCKED. I NEED THE " + k + ".", 3.5)
		return false
	t.erase("lock")
	if k == "CROWBAR": main.audio.play("crunch", 0.8)
	else:
		if k != "DEREK'S CAR KEY": take_from_bag(k)      # that one also starts the engine
		main.audio.play("click", 0.9)
	return true

## ---- the car ----
func take_flat() -> void:
	if early(): return
	parts["battery"].visible = false
	flat["off"] = true
	bag["FLAT BATTERY"] = 1
	main.audio.play("click", 0.8)
	say("FLAT. BUT IT WILL FIT DEREK'S CAR.\nTHERE MUST BE A CHARGER AT THE RADIO STATION.", 5.0)

func use_battery() -> void:
	if early(): return
	if done["battery"]: say("THE BATTERY IS IN.", 2.5)
	elif has("CHARGED BATTERY"):
		take_from_bag("CHARGED BATTERY")
		parts["battery"].transform = car.transform * Transform3D(Basis(), BATTERY)
		parts["battery"].visible = true
		done["battery"] = true
		fitted()
	else: say("THE BATTERY HAS TO BE CHARGED FIRST." if has("FLAT BATTERY") else "NO BATTERY AT ALL. MY CAR STILL HAS ONE.", 3.5)

func fit(part: String, n: String) -> void:
	if early(): return
	if done[part]: say("ALREADY DONE.", 2.0)
	elif not has(n): say(("THE FAN BELT IS TORN. I NEED ANOTHER ONE." if part == "belt" else "SOMEBODY TOOK THE SPARK PLUGS OUT."), 3.5)
	else:
		take_from_bag(n)
		parts[part].visible = true
		done[part] = true
		fitted()

func fit_wheel(i: int) -> void:
	if early(): return
	if parts["wheel%d" % i].visible: say("THIS ONE HOLDS.", 2.0)
	elif not has("WHEEL"): say("THE WHEEL IS GONE. I HAVE A SPARE IN MY BOOT.", 3.5)
	else:
		take_from_bag("WHEEL")
		parts["wheel%d" % i].visible = true
		done["wheels"] += 1
		fitted()

func fitted() -> void:
	main.audio.play("click", 0.9)
	main.audio.play("creak", 0.4, 0, 0.7, 0.2)
	say("DONE. DEREK'S CAR IS READY. START THE ENGINE!" if ready_to_go() else "THAT FITS.", 3.5)

func ready_to_go() -> bool:
	return done["battery"] and done["plugs"] and done["belt"] and done["wheels"] == 2

func start_engine() -> void:
	if early(): return
	if not ready_to_go():
		main.audio.play("click", 0.6)
		say("NOTHING HAPPENS. SOMETHING IS STILL MISSING.", 3.0)
		return
	if not has("DEREK'S CAR KEY"):
		say("I NEED DEREK'S CAR KEY.", 3.0)
		return
	main.story.escape()

## ---- the station ----
func switch_power(sw: Dictionary) -> void:
	if early(): return
	if power: say("THE POWER IS ON.", 2.0)
	elif not has("FUSE"): 
		main.audio.play("click", 0.7)
		say("DEAD. ONE FUSE IS MISSING.", 3.5)
	else:
		take_from_bag("FUSE")
		power = true
		camp.swing(sw, 0.6)
		sw["verb"] = "CHECK THE"
		main.audio.play("slam", 0.8)
		main.audio.play("static", 0.25, 0, 1.0, 0.3)
		for l in lamps: l.visible = true
		siren_t = 26.0
		say("THE SIREN! HE WILL HEAR IT.\nHIDE IN THE LOCKER!", 7.0)
		main.seen.lure(station.transform * Vector3(-1.2, 0, 3.6), [station.transform * Vector3(-1.2, 0, 1.2), station.transform * Vector3(-1.5, 0, 0.45), station.transform * Vector3(0.6, 0, 0.3), station.transform * Vector3(-0.9, 0, 0.0)], 62.0, 34.0)

## The siren stops in the middle of its howl: something tall rips it off the roof and walks away with it
func tear_off() -> void:
	var a = main.audio
	var p = main.player
	torn = true
	main.shadow.wait = 35.0      # from now on he can be glimpsed far away
	var near := func() -> float: return clampf(1.0 - p.global_position.distance_to(station.global_position) / 170.0, 0.12, 1.0)
	var k: float = near.call()
	a.play("tear", 0.9 * k)
	a.play("boom", 1.0 * k)
	p.shake = 1.0 * k
	var tw := create_tween().set_parallel()
	tw.tween_property(siren, "rotation:z", 0.9, 1.5).set_trans(Tween.TRANS_ELASTIC)
	tw.tween_property(siren, "position:y", siren.position.y + 9.0, 1.4).set_delay(1.5).set_ease(Tween.EASE_IN)
	for i in 14:
		await get_tree().create_timer(0.11).timeout
		p.shake = maxf(p.shake, 0.85 * k)
		for l in lamps: l.visible = randf() > 0.5
	a.play("crash", 1.0 * k)
	a.play("boom", 1.0 * k)
	p.shake = 1.5 * k
	for l in lamps: l.visible = true
	await get_tree().create_timer(1.6).timeout
	siren.visible = false
	say("SOMETHING TORE THE SIREN OFF THE ROOF...", 4.5)
	for i in 6:      # it leaves, every step weaker
		var v: float = near.call() * pow(0.72, i)
		a.play("boom", v)
		p.shake = maxf(p.shake, 0.8 * v)
		await get_tree().create_timer(1.35).timeout
	if not main.ui.over: say("THAT WAS NOT HIM. THAT WAS MUCH BIGGER.", 4.0)

func use_charger() -> void:
	if early(): return
	if charge >= 30.0:
		bag["CHARGED BATTERY"] = 1
		charge = -2.0
		parts["battery"].visible = false
		main.audio.play("take", 0.6)
		say("CHARGED. BACK TO THE CAR.", 3.5)
	elif charge >= 0.0: say("CHARGING... %d %%" % int(charge / 30.0 * 100.0) if power else "NO POWER. THE FUSE BOX IS ON THE WALL.", 3.0)
	elif charge < -1.5: say("THE BATTERY IS CHARGED ALREADY.", 2.5)
	elif has("FLAT BATTERY"):
		take_from_bag("FLAT BATTERY")
		charge = 0.0
		var b: Node3D = parts["battery"]
		b.transform = station.transform * Transform3D(Basis(), Vector3(2.55, 0.95, 1.72))
		b.visible = true
		main.audio.play("click", 0.8)
		say("CHARGING..." if power else "CONNECTED. NOW IT NEEDS POWER.", 3.5)
	else: say("A BATTERY CHARGER. MY CAR HAS A FLAT BATTERY.", 3.5)

func use_radio() -> void:
	if early(): return
	if not power:
		say("NO POWER.", 2.0)
		return
	main.audio.play("voice", 0.35, 0.2)
	if called: say("\"...THE BRIDGE... FULL SPEED... DO NOT STOP FOR HIM...\"", 5.0)
	else:
		called = true
		say("\"...MAPLE? NOBODY HAS CALLED FROM THERE SINCE 1991.\nTHE BRIDGE IS GONE. BUT A FAST CAR COULD JUMP THE GAP. DO NOT STOP FOR ANYONE.\"", 9.0)

func use_speaker() -> void:
	if early(): return
	if not power: say("NO POWER.", 2.0)
	elif speaker_t > 0.0: say("IT IS PLAYING.", 2.0)
	else:
		speaker_t = 45.0
		say("MUSIC OVER THE CAMP. THAT SHOULD KEEP HIM BUSY.", 4.0)
		var c: Vector3 = camp.on(camp.CENTER)
		main.seen.lure(c, [c + Vector3(8, 0, 6), c + Vector3(-9, 0, 5), c + Vector3(-6, 0, -8), c], 50.0, 45.0)

## ---- hiding ----
func hide(n: Node3D) -> void:
	if early(): return
	if hide_in:
		leave()
		return
	hide_in = n
	var pl = main.player
	pl.set_physics_process(false)
	pl.velocity = Vector3.ZERO
	pl.move = Vector2.ZERO
	pl.global_position = n.global_position - Vector3(0, 0.05, 0)
	pl.rotation.y = n.rotation.y + PI
	pl.cam.position = Vector3(0, 1.62, 0)
	pl.cam.rotation = Vector3.ZERO
	pl.pin = pl.rotation.y
	pl.light.visible = false
	n.visible = false
	main.audio.play("creak", 0.4)
	main.seen.player_hid()

func leave() -> void:
	if not hide_in: return
	var pl = main.player
	hide_in.visible = true
	pl.global_position = hide_in.global_transform * Vector3(0, 0.05, 0.85)
	pl.pin = INF
	pl.light.visible = not main.day
	pl.set_physics_process(true)
	hide_in = null
	main.audio.play("creak", 0.4)

## ---- shotgun ----
func fire() -> void:
	if not has("SHOTGUN") or main.busy or hide_in or gun_t > 0.0 or not main.player.active: return
	if loaded == 0:
		reload()
		return
	loaded -= 1
	gun_t = 0.45
	main.audio.play("shot", 1.0)
	flash.visible = true
	flash.light_energy = 6.0
	gun.position = GUN_AT + Vector3(0, 0.05, 0.16)
	gun.rotation.x = 0.28
	var tw := create_tween().set_parallel()
	tw.tween_property(gun, "position", GUN_AT, 0.35).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(gun, "rotation:x", 0.0, 0.35)
	tw.tween_property(flash, "light_energy", 0.0, 0.10)
	main.player.cam.rotation.x += 0.07
	var se = main.seen
	if se.visible and se.state not in ["hold", "wait", "away", "flee"]:
		var cam: Camera3D = main.player.cam
		var v: Vector3 = se.global_position + Vector3(0, 1.3, 0) - cam.global_position
		var ahead: float = v.dot(-cam.global_basis.z)
		var off: float = (v - -cam.global_basis.z * ahead).length()
		if ahead > 0.0 and ahead < 26.0 and off < 0.75 + ahead * 0.06 and se.sees(main.player.global_position): se.hit()
	elif se.state == "away": se.state_t += 12.0      # he heard that

func reload() -> void:
	if gun_t > 0.0 or loaded == 2: return
	if shells == 0:
		main.audio.play("click", 0.7)
		say("NO SHELLS", 1.5)
		gun_t = 0.3
		return
	gun_t = 1.6
	main.audio.play("creak", 0.3)
	main.audio.play("click", 0.8, 0, 0.1, 0.6)
	main.audio.play("click", 0.8, 0, 0.1, 0.95)
	main.audio.play("slam", 0.4, 0, 0.3, 1.35)
	var tw := create_tween()
	tw.tween_property(gun, "rotation:x", -0.7, 0.35)
	tw.tween_interval(0.85)
	tw.tween_property(gun, "rotation:x", 0.0, 0.3)
	await tw.finished
	while loaded < 2 and shells > 0:
		loaded += 1
		shells -= 1

func _physics_process(d: float) -> void:
	if not car: return
	gun_t = maxf(0.0, gun_t - d)
	gun.visible = has("SHOTGUN") and not main.busy and not hide_in and main.hand.grab_t < 0.0 and main.story.stage not in ["devoured", "escape"]
	var pp: Vector3 = main.player.global_position
	var far := pp.distance_to(station.global_position)
	if charge >= 0.0 and power: charge = minf(30.0, charge + d)
	if siren_t > 0.0:
		siren_t -= d
		main.audio.loop("siren", clampf(1.0 - far / 260.0, 0.05, 1.0) * 0.30 if siren_t > 0.0 else 0.0)
		if siren_t <= 0.0: tear_off()
	if speaker_t > 0.0:
		speaker_t -= d
		var s: float = minf(far, pp.distance_to(camp.on(Vector2(-13, 137))))
		main.audio.loop("tune", clampf(1.0 - s / 150.0, 0.0, 1.0) * 0.22 if speaker_t > 0.0 else 0.0)
	if power:
		main.audio.loop("hum", clampf(1.0 - far / 9.0, 0.0, 1.0) * 0.05)
		for l in lamps: l.light_energy = (1.5 if randf() > 0.02 else 0.4)
	# labels that depend on what you carry
	slot["verb"] = "CHECK THE" if done["battery"] else "FIT THE"
	charger["verb"] = "TAKE THE" if charge >= 30.0 else ("CHECK THE" if charge >= 0.0 or charge < -1.5 else "CHARGE THE")

## ---- what to do next (shown on Practice and Easy; otherwise only the list of parts) ----
func hint() -> Array:       # text, position
	var at := func(n: String): return spots[n][0]
	var car_at: Vector3 = car.global_position
	if ready_to_go() and has("DEREK'S CAR KEY"): return ["START THE ENGINE AND JUMP THE BRIDGE", car_at]
	if (has("SPARK PLUGS") or has("FAN BELT") or has("CHARGED BATTERY")): return ["FIT THE PARTS - ENGINE IS IN THE BACK", car_at]
	if has("WHEEL"): return ["PUT THE WHEEL ON DEREK'S CAR", car_at]
	if done["wheels"] < 1: return ["SPARE WHEEL - FRONT BOOT OF MY CAR", camp.car.global_position]
	if not flat.get("off", false): return ["TAKE MY FLAT BATTERY - ENGINE IS IN THE BACK", camp.car.global_position]
	if not has("CROWBAR"): return ["CROWBAR - CABIN 5", at.call("CROWBAR")]
	if not has("DEREK'S CAR KEY"): return ["DEREK'S CAR KEY - BREAK INTO CABIN 3", at.call("DEREK'S CAR KEY")]
	if not power:
		if not has("FUSE"): return ["FUSE - BREAK INTO CABIN 3", at.call("FUSE")]
		if doors_of(station, "DOOR")[0].has("lock") and not has("STATION KEY"): return ["STATION KEY - CUPBOARD IN THE LODGE", at.call("STATION KEY")]
		return ["POWER UP THE RADIO STATION", station.global_position]
	if not done["battery"]: return ["CHARGE THE BATTERY AT THE STATION", station.global_position]
	if not done["plugs"]: return ["SPARK PLUGS - CABINET IN THE STATION", station.global_position]
	if not done["belt"]: return ["FAN BELT - RED WRECK ON THE ROAD", camp.wreck.global_position]
	return ["WHEEL - SCRAP HEAP IN THE OLD QUARRY", spots["WHEEL"][1]]

func todo() -> Array:       # [text, done]
	return [["BATTERY", done["battery"]], ["SPARK PLUGS", done["plugs"]], ["FAN BELT", done["belt"]], ["WHEELS %d/2" % done["wheels"], done["wheels"] == 2], ["DEREK'S CAR KEY", has("DEREK'S CAR KEY")]]
