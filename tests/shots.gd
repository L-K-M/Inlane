extends SceneTree
## Plays a list of actions and saves both screens after each shot:
## godot -s tests/shots.gd -- PINBALLX_FOLDER PICTURES OUT "right right shot:a start shot:b"

const App := preload("res://src/app.gd")
const Art := preload("res://src/art.gd")
const Glass := preload("res://src/glass.gd")
const Library := preload("res://src/library.gd")
const Main := preload("res://src/main.gd")
const Look := preload("res://src/look.gd")
const Store := preload("res://src/store.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var library := Library.new()
	library.open(args[0])
	var art := Art.new()
	art.folder = args[1]
	root.add_child(art)
	var app := App.new()
	app.library = library
	app.art = art
	app.store = Store.new("user://shots-favourites.cfg")
	var glass := Glass.new()
	glass.art = art
	app.can_play = true
	app.setting_wanted.connect(func(section, _key, value):
		match section:
			"display": app.set_large(value)
			"motion":
				app.wall.still = value
				app.sheet.still = value
				app.leaving.still = value
				glass.still = value
			"idle": app.leaving.parade = value
		app.leaving.queue_redraw())
	# Tables with "broken" in the list show the reason, all others show Play.
	app.sheet.ask = func(version): return version.broken
	app.lit.connect(glass.show_table)
	app.leaving.visibility_changed.connect(func(): glass.door(app.leaving.visible))
	glass.count = func(): return Glass.Books.new(app.library.games)
	app.lamps.connect(glass.light)
	app.tilt.connect(glass.tilt)
	art.arrived.connect(func(_id, size): if size in Art.LARGE: glass.refresh())
	var area := Vector2i(1080, 1920)
	var square := Vector2i(1920, 1920)
	if args.size() > 4:
		match args[4]:
			"rotated": area = Vector2i(1920, 1080)
			"4k": area = Vector2i(3840, 2160)
			"desktop":
				area = Vector2i(540, 960)
				square = Vector2i(720, 720)
	var field := _screen(app, area)
	Main.place(app, area)
	var back := _screen(glass, square)
	glass.size = square
	for action in args[3].split(" ", false):
		if action.begins_with("shot:"):
			app.settle()
			glass.settle()
			# A new wall may need several rounds of requests, including
			# fallbacks. Capture only after two quiet frames have been drawn.
			var quiet := 0
			var until := Time.get_ticks_msec() + 5000
			while quiet < 2 and Time.get_ticks_msec() < until:
				glass.queue_redraw()
				await process_frame
				if art._waiting.is_empty() and art._loading.is_empty() and art._loaded.is_empty():
					quiet += 1
				else:
					quiet = 0
			if quiet < 2:
				push_warning("Pictures still loading for " + action)
			field.get_texture().get_image().save_png(args[2].path_join(action.substr(5) + "-playfield.png"))
			back.get_texture().get_image().save_png(args[2].path_join(action.substr(5) + "-backglass.png"))
		elif action.begins_with("id:"):
			var target := app._by_id(action.substr(3))
			if not target:
				printerr("FAIL unknown id ", action)
				quit(1)
				return
			app.show_view(app.view, target)
		elif action == "large":
			app.set_large(true)
		elif action == "tilt":
			app.hold(-1, true)
			app.hold(1, true)
		elif action == "display":
			app.leaving.open(app.Leave.OPTIONS)
		elif action == "timeroff":
			app.leaving.timer_off = true
		elif action == "details":
			app.act("launch")
		elif action.begins_with("frame:"):
			var fields := action.split(":")
			for i in int(fields[1]):
				await process_frame
			field.get_texture().get_image().save_png(args[2].path_join(fields[2] + "-playfield.png"))
			back.get_texture().get_image().save_png(args[2].path_join(fields[2] + "-backglass.png"))
		elif action.begins_with("go:"):
			for game in library.games:
				if game.title.to_lower().begins_with(action.substr(3).replace("_", " ")):
					app.show_view(app.view, game)
					break
		elif action.begins_with("say:"):
			app.sheet.busy = ""
			app.sheet.problem = action.substr(4).replace("_", " ")
		elif action.begins_with("busy:"):
			app.sheet.busy = action.substr(5)
		elif action.begins_with("after:"):
			app.sheet.after = int(action.substr(6))
			app.sheet.rebuild()
			app.sheet.queue_redraw()
			glass.word = ["GAME", "OVER"]
		elif action.begins_with("advice:"):
			app.sheet.advice = action.substr(7).replace("_", " ")
			app.sheet.queue_redraw()
		elif action == "idle":
			app.act("start")
			app.sheet.idle = true
			glass.clock = "2147"
			glass.word = ["GAME", "OVER"]
		elif action.begins_with("pull:"):
			app.pull(action.substr(5).to_float())
		elif action == "plunger":
			app.console.has_plunger = true
		elif action == "rush":
			# As if the flipper had been held for two seconds, without the next step.
			app.hold(1)
			app._due = INF
			app.wall.pace = app.wall.Pace.RUSH
			app.wall.gloom = 1.0
			app.wall.rush = 1.0
			app.wall.queue_redraw()
		elif action == "night":
			Look.set_night(true)
			for part: Control in [app.console, app.leaving, app.sheet, glass]:
				part.queue_redraw()
		elif action == "day":
			Look.set_night(false)
			for part: Control in [app.console, app.leaving, app.sheet, glass]:
				part.queue_redraw()
		elif action == "stuck":
			app.stay("PinballX did not open. Press Start to try opening PinballX again, or press Exit to stay here.")
		else:
			app.act(action)
			await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://shots-favourites.cfg"))
	quit()


func _screen(content: Control, size: Vector2i) -> SubViewport:
	var screen := SubViewport.new()
	screen.size = size
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen.add_child(content)
	root.add_child(screen)
	return screen
