extends SceneTree
## Runs along the wall with every control and measures how much of the wall flashes, after WCAG 2.2, 2.3.1.
## Needs a screen: godot --path . --fixed-fps 60 -s tests/flash.gd -- PINBALLX_FOLDER PICTURES
## A list such as "held,tilt" after that runs only these parts, so that several can run side by side.
## This is a rough check with our own code and not a certified test such as Harding's.

const App := preload("res://src/app.gd")
const Art := preload("res://src/art.gd")
const Library := preload("res://src/library.gd")
const Store := preload("res://src/store.gd")
## Three times halved, so that every pixel counts.
const CELL := 8
const GRID := Vector2i(1080 / CELL, 1552 / CELL)
## Ten degrees of the player's view are about 288 pixels wide near the apron.
const FIELD := 18
## Seconds after the press, and what the flipper does then.
const PARTS := [[0.37, 1.3, "slow"], [1.35, 2.8, "fast"], [2.85, 4.8, "fastest"]]
## Frames between two steps, again and again: tapping a flipper, Launch, the spinner from a slow
## turn to a hard spin and by an uneven hand, short spins with pauses, and the trackball.
## Each limit where the wall changes its light has a run on both sides.
const RUNS := [
	["tapping", "right", [12]], ["launch", "launch", [15]],
	["slow spinner", "spin_right", [15]], ["calm spinner", "spin_right", [12]], ["steady spinner", "spin_right", [11]],
	["browsing", "spin_right", [10]], ["running spinner", "spin_right", [9]],
	["reversing", "reverse_spin", [10]], ["fast reversing", "reverse_spin", [9]],
	["reversing across sections", "reverse_spin", [3]],
	["brisk spinner", "spin_right", [8]], ["spinner", "spin_right", [7]], ["quick spinner", "spin_right", [5]],
	["fast spinner", "spin_right", [3]], ["hard spinner", "spin_right", [2]], ["wild spinner", "spin_right", [1]],
	["uneven spinner", "spin_right", [2, 7, 3, 9, 4, 5]], ["short spins", "spin_right", [2, 2, 2, 2, 2, 2, 2, 20]],
	["slow trackball", "down", [16]], ["calm trackball", "down", [11]], ["trackball", "down", [9]], ["fast trackball", "down", [6]], ["wild trackball", "down", [3]],
]
const ALL := ["held", "tilt", "plunger", "shots"]
## Parts of the way along the wall. Some places are much brighter than others.
const PLACES := [0.25, 0.5, 0.75]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var all := ALL + RUNS.map(func(run): return run[0])
	var only: Array = Array(args[2].split(",")) if args.size() > 2 else all
	if only.any(func(part): return part not in all):
		printerr("FAIL unknown part, there are ", all)
		quit(1)
		return
	var library := Library.new()
	library.open(args[0])
	if library.games.is_empty():
		printerr("FAIL no tables in ", args[0])
		quit(1)
		return
	var art := Art.new()
	art.folder = args[1]
	root.add_child(art)
	var app := App.new()
	app.library = library
	app.art = art
	app.store = Store.new("user://flash-favourites.cfg")
	app.sheet.ask = func(version): return version.broken
	var screen := SubViewport.new()
	screen.size = Vector2i(1080, 1920)
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen.add_child(app)
	root.add_child(screen)
	app.show_view(app.Views.LETTERS)
	app.settle()
	for cell in app.wall.cells:
		for size in ["tile", "mark"]:
			art.texture(cell.game, size)
	while not (art._waiting.is_empty() and art._loading.is_empty() and art._loaded.is_empty()):
		await process_frame
	var frames: Array[PackedFloat32Array] = []
	var failed := false
	if "held" in only:
		app.wall.select(app.wall.cells.size() / 2)
		app.settle()
		app.act("right")
		app.hold(1)
		for i in 290:
			await process_frame
			frames.append(_luminance(screen.get_texture().get_image()))
		for part in PARTS:
			failed = _judge(part[2], _worst_field(frames.slice(int(part[0] * 60), int(part[1] * 60)))) or failed
		app.let_go()
	if "tilt" in only:
		app.wall.select(0)
		app.settle()
		for i in 60:
			await process_frame
		frames.clear()
		app.act("next")
		app.hold(1, true)
		for i in 150:
			await process_frame
			frames.append(_luminance(screen.get_texture().get_image()))
		failed = _judge("tilt", _worst_field(frames)) or failed
		app.let_go()
	# Moving the plunger to and fro four times a second, and one shot after another.
	for part in [["plunger", 8, 15], ["shots", 20, 75]]:
		if part[0] not in only:
			continue
		app.settle()
		for i in 60:
			await process_frame
		frames.clear()
		for i in 240:
			if i % part[2] == 0:
				app.pull(0.9)
			elif i % part[2] == part[1]:
				if part[0] == "shots":
					app.shoot(0.9)
				else:
					app.pull(0.0)
			await process_frame
			frames.append(_luminance(screen.get_texture().get_image()))
		failed = _judge(part[0], _worst_field(frames)) or failed
	for run in RUNS.filter(func(run): return run[0] in only):
		var worst := 0.0
		for place in PLACES:
			app._process(1.0)
			var start := int(app.wall.cells.size() * place)
			# Repeatedly cross the same row boundary.
			if run[1] == "reverse_spin" and start > 0:
				start -= app.wall.cells[start].column
				if run[0] == "reversing across sections":
					while start > 0 and app.wall.cells[start - 1].section == app.wall.cells[start].section:
						start -= 1
			app.wall.select(start)
			app.settle()
			for i in 20:
				await process_frame
			frames.clear()
			var steps := 0
			var next := 0
			for i in 180:
				if i == next:
					if run[1] == "reverse_spin":
						app.act("spin_left" if steps % 2 == 0 else "spin_right")
					else:
						app.act(run[1])
					next += run[2][steps % run[2].size()]
					steps += 1
				await process_frame
				frames.append(_luminance(screen.get_texture().get_image()))
			worst = maxf(worst, _worst_field(frames))
		failed = _judge(run[0], worst) or failed
	quit(int(failed))


func _judge(what: String, share: float) -> bool:
	print("%s: %d%% of a 10 degree field flashes more than 3 times a second, 25%% is the limit" % [what, roundi(share * 100)])
	return share > 0.25


func _luminance(image: Image) -> PackedFloat32Array:
	var row := image.get_region(Rect2i(0, 0, GRID.x * CELL, GRID.y * CELL))
	# Godot converts to linear light in eight bits only, so that comes first.
	row.convert(Image.FORMAT_RGB8)
	row.srgb_to_linear()
	row.convert(Image.FORMAT_RGBF)
	for i in 3:
		row.shrink_x2()
	var light := PackedFloat32Array()
	var data := row.get_data().to_float32_array()
	for i in GRID.x * GRID.y:
		light.append(data[i * 3] * 0.2126 + data[i * 3 + 1] * 0.7152 + data[i * 3 + 2] * 0.0722)
	return light


## A flash is a pair of opposite changes of at least a tenth, with the darker side below 0.8.
func _worst_field(frames: Array[PackedFloat32Array]) -> float:
	var often := PackedByteArray()
	for at in GRID.x * GRID.y:
		var turn := frames[0][at]
		var way := 0
		var changes := 0
		for frame in frames:
			var now := frame[at]
			if way <= 0 and now - turn >= 0.1 and turn < 0.8 or way >= 0 and turn - now >= 0.1 and now < 0.8:
				way = 1 if now > turn else -1
				changes += 1
				turn = now
			elif way > 0:
				turn = maxf(turn, now)
			elif way < 0:
				turn = minf(turn, now)
		often.append(int(changes / 2.0 / (frames.size() / 60.0) > 3.0))
	var worst := 0.0
	for y in range(FIELD, GRID.y - FIELD, 6):
		for x in range(FIELD, GRID.x - FIELD, 6):
			var inside := 0
			var flashing := 0
			for v in range(-FIELD, FIELD + 1):
				for u in range(-FIELD, FIELD + 1):
					if u * u + v * v <= FIELD * FIELD:
						inside += 1
						flashing += often[(y + v) * GRID.x + x + u]
			worst = maxf(worst, float(flashing) / inside)
	return worst
