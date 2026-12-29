extends Node
# Triangles, draw calls and frame time in a few typical views (software rendering: only good for comparing versions)
func _ready():
	Engine.set_meta("free_roam", true); var two = OS.get_environment("PART") == "2"
	var m = load("res://chapter2.tscn" if two else "res://main.tscn").instantiate(); add_child(m); m.ui.touch = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 5: await get_tree().physics_frame
	for q in [["town street", Vector2(0, 90), 0.0, "night"], ["town square", Vector2(0, 14), 0.6, "night"], ["army camp", Vector2(-130, 44), 1.9, "night"], ["burnt woods", Vector2(120, -60), -1.0, "night"]] if two else [["road morning", Vector2(-1, 160), 0.0, "morning"], ["camp morning", Vector2(-20, 128), 1.4, "morning"], ["woods night", Vector2(60, -20), 0.6, "night"], ["camp night", Vector2(-20, 128), 1.4, "night"]]:
		m.set_time(q[3]); m.teleport(q[1]); m.player.rotation.y = q[2]
		for i in 6: await get_tree().process_frame
		var t = Time.get_ticks_usec(); var scr = 0.0
		for i in 8: await RenderingServer.frame_post_draw; scr += Performance.get_monitor(Performance.TIME_PROCESS)
		print("%-14s tris %7d  draws %5d  frame %4d ms" % [q[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), (Time.get_ticks_usec() - t) / 8000])
	get_tree().quit()
