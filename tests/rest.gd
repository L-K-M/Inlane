extends SceneTree
## Counts how often the screens are drawn. The menu stands open for hours, so at rest it must
## not draw at all. Needs a screen:
## godot --path . -s tests/rest.gd -- --desktop --pinballx FOLDER --pictures FOLDER
## "--only wall,run" runs only these parts, so that several can run side by side.

const ALL := ["wall", "run", "table", "details", "display", "large", "idle", "dark"]
var main: Node
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


## Waits and returns how many frames were drawn meanwhile.
func _drawn(seconds: float) -> int:
	var before := Engine.get_frames_drawn()
	await create_timer(seconds).timeout
	return Engine.get_frames_drawn() - before


func _expect(good: bool, what: String) -> void:
	print("ok   " if good else "FAIL ", what)
	failures += int(not good)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var only: Array = Array(args[args.find("--only") + 1].split(",")) if "--only" in args else ALL
	_expect(only.all(func(part): return part in ALL), "parts: %s" % ", ".join(only))
	AudioServer.set_bus_mute(0, true)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	# Pictures are compared and loaded first.
	await create_timer(1.0).timeout
	var quiet := 0
	while quiet < 30:
		await create_timer(0.02).timeout
		var busy: bool = main._planning >= 0 or main.prepare.is_running() or not (main.art._waiting.is_empty() and main.art._loading.is_empty() and main.art._loaded.is_empty())
		quiet = 0 if busy else quiet + 1
	if "wall" in only:
		var still: int = await _drawn(2.0)
		_expect(still <= 2, "%d frames in two seconds on the wall at rest" % still)
	if "run" in only:
		main.app.act("right")
		main.app.hold(1)
		var running: int = await _drawn(4.0)
		main.app.release(1)
		print("     %d frames a second while a flipper is held" % (running / 4))
		await create_timer(3.0).timeout
		var still: int = await _drawn(2.0)
		_expect(still <= 2, "%d frames in two seconds after a fast run" % still)
	if "table" in only:
		main.app.act("start")
		await create_timer(3.0).timeout
		var still: int = await _drawn(2.0)
		_expect(still <= 2, "%d frames in two seconds on an opened table" % still)
		main.app.act("exit")
	for page in ["details", "display", "large"]:
		if page not in only:
			continue
		match page:
			"details":
				main.app.act("start")
				main.app.act("launch")
			"display": main.app.leaving.open(main.app.Leave.OPTIONS)
			"large": main.app.set_large(true)
		# The bookkeeping comes to the backglass a moment after the menu.
		await create_timer(2.0 if page == "display" else 1.0).timeout
		var still: int = await _drawn(2.0)
		_expect(still <= 2, "%d frames in two seconds on %s" % [still, page])
		match page:
			"large": main.app.set_large(false)
			_:
				main.app.act("exit")
				main.app.act("exit")
	if "idle" in only or "dark" in only:
		# Time a stationary pair. Random candidates without pictures can spend
		# the start of the measurement still waiting for a different machine.
		main.app.sheet.ask = func(_version: Dictionary) -> String: return ""
		for game in main.library.games:
			if main.prepare.has(game, "table") and main.prepare.has(game, "glass") and main.app._can_be_suggested(game):
				main.app._parade.assign([game])
				break
		if main.app._parade.is_empty():
			_expect(false, "fixture needs a prepared playfield and glass pair")
			quit(1)
			return
		main._in_front = func() -> bool: return true
		# The usual times, whatever this computer has in its settings.
		main._idle.after = 180.0
		main._idle.each = 45.0
		main._idle.sleep = 2700.0
		main._idle._touched = Time.get_ticks_msec() / 1000.0 - main._idle.after
		await create_timer(3.0).timeout
	if "idle" in only:
		_expect(main.app.sheet.idle and main.glass._game == main.app.sheet.game, "both screens reached the idle table before sampling")
		# The clock may turn over in between, on both screens.
		var still: int = await _drawn(2.0)
		_expect(main.app.sheet.idle and still <= 4, "%d frames in two seconds as another table" % still)
	if "dark" in only:
		main._idle._touched = Time.get_ticks_msec() / 1000.0 - main._idle.sleep
		await create_timer(1.0).timeout
		var still: int = await _drawn(2.0)
		_expect(main.glass.asleep and still <= 4, "%d frames in two seconds in the dark" % still)
	quit(failures)
