extends Node
## Chapter 2: the town -> geiger counter in the shop -> order in the army camp -> tape in the crater -> run to the church
var main
var stage := ""
var t := 0.0
const GOALS := {"town": "FIND HELP IN THE TOWN", "shop": "SEARCH THE GROCERY SHOP", "camp": "FIND THE ARMY CAMP IN THE WEST", "crater": "GO DOWN INTO THE CRATER", "run": "RUN! HIDE IN THE CHURCH"}

func target() -> Vector3:
	if not main.quest.level["hints"]: return Vector3.INF
	return {"town": main.terrain.at(Vector2(2, 20)), "shop": main.terrain.at(Vector2(20, 9)), "camp": main.camp.med.global_position if main.camp.med else Vector3.INF, "crater": main.terrain.at(main.terrain.CRATER), "run": main.terrain.at(Vector2(-22, -36))}.get(stage, Vector3.INF)

func go(s: String) -> void:
	stage = s
	t = 0.0
	main.ui.goal = GOALS.get(s, "")

func skip() -> void: pass

func found(what: String) -> void:
	match what:
		"GEIGER COUNTER":
			main.ui.dose = main.dose
			main.ui.say("A GEIGER COUNTER. IT STILL WORKS.\nWHY WOULD A VILLAGE SHOP NEED ONE?", 6.0)
			if stage in ["town", "shop"]: go("camp")
		"MILITARY ORDER":
			main.ui.say("\"CAMP MAPLE, 6 DECEMBER. THE TARGET CANNOT BE SHOT.\nIT CALLS WITH OUR OWN SIRENS. THE BOMB FALLS AT 6:00.\"", 9.0)
			go("crater")
		"DEREK'S TAPE":
			main.ui.say("DEREK'S VOICE: \"IT DID NOT DIE. IT ONLY WOKE UP.\nIF YOU HEAR ONE SIREN... DO NOT LISTEN. RUN.\"", 8.0)
			go("run")
			main.giant.hear(main.player.global_position)

func _physics_process(d: float) -> void:
	t += d
	if stage == "" or main.busy: return
	var p := Vector2(main.player.global_position.x, main.player.global_position.z)
	match stage:
		"town":
			if p.length() < 84.0:
				main.ui.say("NOT A SINGLE LIGHT. ONLY SIRENS ON EVERY CORNER.\nONE OF THEM IS BREATHING.", 6.0)
				go("shop")
		"run":
			if p.distance_to(Vector2(-22, -36)) < 5.0: finish()

func finish() -> void:
	stage = "end"
	main.busy = true
	main.player.active = false
	main.ui.goal = ""
	main.audio.play("slam", 0.9)
	main.ui.black = 1.0
	main.quiet()
	await get_tree().create_timer(2.2).timeout
	main.audio.play("boom", 0.8)
	main.audio.play("whisper", 0.4, 0, 2.5, 1.0)
	main.ui.ending = ["TO BE CONTINUED", "THE CHURCH DOOR CLOSED. SOMEONE WAS ALREADY INSIDE."]
	main.ui.over = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
