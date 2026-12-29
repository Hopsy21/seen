extends SceneTree
# godot --headless -s res://tests/menu_run.gd : opens chapter 2 from the menu the way a finger does
func _initialize(): go()
func sec(s): await create_timer(s).timeout
func go():
	change_scene_to_file("res://main.tscn"); await sec(1.5)
	var ui = current_scene.ui; print("OK   menu" if ui.menu else "FAIL menu")
	ui.press(ui.chapter_rect(1).get_center()); ui.press(ui.level_rect(1).get_center()); await sec(9.0)
	var m = current_scene; print("OK   chapter 2 runs, stage town, level EASY" if m.chapter == 2 and m.story.stage == "town" and not m.busy and m.player.active and m.quest.level_name == "EASY" and m.giant.state != "off" else "FAIL chapter 2 %s" % m.story.stage)
	m.over("X", "Y"); m.ui.press(m.ui.level_pos()); await sec(2.0); print("OK   back in the menu" if current_scene.chapter == 1 and current_scene.ui.menu else "FAIL back"); quit()
