extends "res://scripts/quest.gd"
## Things to find in chapter 2.
func build() -> void:
	camp = main.camp
	gun = Node3D.new()      # no gun here
	gun.visible = false
	add_child(gun)
	var town = main.camp
	item("GEIGER COUNTER", "geiger", town.shop, Vector3(2.9, 1.21, 2.2), 0.4)
	item("MILITARY ORDER", "paper", town.med, Vector3(1.75, 0.46, 0.2), 0.3)
	item("DEREK'S TAPE", "geiger", null, main.terrain.at(main.terrain.CRATER) + Vector3(0, 0.03, 0), 0.8)
	for q in [[town.huts[1], Vector3(2.0, 1.0, 1.1)], [town.huts[12], Vector3(2.4, 1.0, 1.2)], [town.huts[20], Vector3(2.1, 1.0, 1.2)], [town.tents[9], Vector3(1.75, 0.47, 0.0)]]:
		item("MEDKIT", "medkit", q[0], q[1], 0.5)

func take(t: Dictionary) -> void:
	super(t)
	if t["label"] in ["GEIGER COUNTER", "MILITARY ORDER", "DEREK'S TAPE"]: main.story.found(t["label"])

func todo() -> Array: return []
func hint() -> Array: return ["", Vector3.INF]
