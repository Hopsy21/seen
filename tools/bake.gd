extends Node
# Rebuilds baked/ after the layout in terrain.gd or cave.gd was changed. Open tools/bake.tscn and press F6.
func _ready() -> void:
	var t = preload("res://scripts/terrain.gd").new()
	t.compute()
	var r := Resource.new()
	r.set_meta("key", t.layout_key())
	r.set_meta("grid", t.grid)
	r.set_meta("trail", t.trail)
	r.set_meta("road", t.road)
	print("terrain ", error_string(ResourceSaver.save(r, "res://baked/terrain.res", ResourceSaver.FLAG_COMPRESS)))
	print("mouth ground ", t.height(98, -182), " cliff ", t.height(80, -182))
	var t2 = preload("res://scripts/town_map.gd").new()
	t2.compute()
	r = Resource.new()
	r.set_meta("key", t2.layout_key())
	r.set_meta("grid", t2.grid)
	r.set_meta("trail", t2.trail)
	r.set_meta("road", t2.road)
	print("town ", error_string(ResourceSaver.save(r, "res://baked/town.res", ResourceSaver.FLAG_COMPRESS)))
	var c = preload("res://scripts/cave.gd").new(t)
	print("cave ", error_string(ResourceSaver.save(c.bake(), "res://baked/cave.res", ResourceSaver.FLAG_COMPRESS)))
	print("sounds ", error_string(ResourceSaver.save(preload("res://tools/make_sounds.gd").new().bake(), "res://baked/sounds.res", ResourceSaver.FLAG_COMPRESS)))
	print("noise ", error_string(ResourceSaver.save(noise(), "res://baked/noise.res", ResourceSaver.FLAG_COMPRESS)))
	get_tree().quit()

## Smooth random texture used by the ground and prop shaders: 64 x 64 random cells, tiles seamlessly
func noise() -> ImageTexture:
	seed(1994)
	var cell := PackedFloat32Array()
	for i in 4096: cell.append(randf())
	var img := Image.create(512, 512, false, Image.FORMAT_RH)
	for y in 512:
		for x in 512:
			var fx := smoothstep(0.0, 1.0, (x % 8) / 8.0)
			var fy := smoothstep(0.0, 1.0, (y % 8) / 8.0)
			var a := x / 8
			var b := y / 8
			var a1 := (a + 1) % 64
			var b1 := (b + 1) % 64
			var v := lerpf(lerpf(cell[b * 64 + a], cell[b * 64 + a1], fx), lerpf(cell[b1 * 64 + a], cell[b1 * 64 + a1], fx), fy)
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
