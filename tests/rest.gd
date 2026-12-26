extends SceneTree
## Counts how often the screens are drawn. The menu stands open for hours, so at rest it must
## not draw at all. Needs a screen:
## godot --path . -s tests/rest.gd -- --desktop --pinballx FOLDER --pictures FOLDER
## "--only wall,run" runs only these parts, so that several can run side by side.

const ALL := ["wall", "run", "table"]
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
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	# Pictures are compared and loaded first.
	await create_timer(6.0).timeout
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
	quit(failures)
