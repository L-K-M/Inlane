extends SceneTree
## Sample the complete apron and glass at 60 fps for tests/flash_windows.py.
## godot --fixed-fps 60 -s tests/windows.gd -- LIB ART OUT
const App := preload("res://src/app.gd")
const Art := preload("res://src/art.gd")
const Glass := preload("res://src/glass.gd")
const Library := preload("res://src/library.gd")
const Store := preload("res://src/store.gd")


func _initialize() -> void:
	_run.call_deferred()


func _screen(content: Control, width: int) -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(width, 1920)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(content)
	root.add_child(view)
	return view


func _sample(screen: SubViewport, file: FileAccess, apron: bool) -> void:
	var image := screen.get_texture().get_image()
	if apron:
		image = image.get_region(Rect2i(0, 1552, 1080, 368))
	image.convert(Image.FORMAT_RGB8)
	image.srgb_to_linear()
	for i in 3:
		image.shrink_x2()
	image.linear_to_srgb()
	file.store_buffer(image.get_data())


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "night" in args:
		App.Look.set_night(true)
	var art := Art.new()
	art.folder = args[1]
	root.add_child(art)
	var app := App.new()
	app.library = Library.new()
	app.library.open(args[0])
	if app.library.games.is_empty():
		printerr("FAIL no tables in ", args[0])
		quit(1)
		return
	app.art = art
	app.store = Store.new("user://screen-test.cfg")
	var glass := Glass.new()
	glass.art = art
	if "reduced" in args:
		glass.still = true
		app.wall.still = true
		app.sheet.still = true
	glass.size = Vector2(1920, 1920)
	app.lit.connect(glass.show_table)
	var field := _screen(app, 1080)
	var back := _screen(glass, 1920)
	app.show_view(app.Views.LETTERS)
	app.settle()
	for i in 60:
		await process_frame
	var strip := FileAccess.open(args[2].path_join("apron-135x46.rgb"), FileAccess.WRITE)
	var upright := FileAccess.open(args[2].path_join("glass-240x240.rgb"), FileAccess.WRITE)
	for i in 240:
		if i < 120 and i % 2 == 0:
			app.act("spin_right")
		elif i >= 120 and i % 11 == 0:
			app.act("next")
		await process_frame
		_sample(field, strip, true)
		_sample(back, upright, false)
	strip.close()
	upright.close()
	app.set_large(true)
	for i in 60:
		await process_frame
	var big := FileAccess.open(args[2].path_join("large-135x240.rgb"), FileAccess.WRITE)
	for i in 180:
		if i % 2 == 0:
			app.act("spin_right")
		await process_frame
		_sample(field, big, false)
	big.close()
	quit()
