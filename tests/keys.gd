extends SceneTree
## Sends real key and trackball events to the whole program. Needs a window,
## because headless Godot drops input:
## INLANE_TEST_LOG=FILE godot -s tests/keys.gd -- --desktop --pinballx FOLDER --pictures FOLDER --runner tests/fake_runner.py

const Views := preload("res://src/views.gd")
var failures := 0
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func same(got: Variant, wanted: Variant, what: String) -> void:
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])


func key(code: Key, pressed: bool, location := KEY_LOCATION_UNSPECIFIED, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.location = location
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code: Key, location := KEY_LOCATION_UNSPECIFIED) -> void:
	key(code, true, location)
	key(code, false, location)


func _run() -> void:
	# Nobody at this computer has to listen to the test.
	AudioServer.set_bus_mute(0, true)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var app: Control = main.app
	var wall: Control = app.wall
	same(wall.index, 0, "start")
	tap(KEY_SHIFT, KEY_LOCATION_RIGHT)
	same(wall.index, 1, "right flipper")
	tap(KEY_SHIFT, KEY_LOCATION_LEFT)
	same(wall.index, 0, "left flipper")
	tap(KEY_ALT, KEY_LOCATION_LEFT)
	same(wall.section(), 1, "right tilt")
	tap(KEY_CTRL, KEY_LOCATION_LEFT)
	same(wall.section(), 0, "left tilt")
	key(KEY_ALT, true, KEY_LOCATION_LEFT)
	same([app._held, app._by_section], [1, true], "tilt is held")
	key(KEY_ALT, false, KEY_LOCATION_LEFT)
	same(app._held, 0, "and let go")
	tap(KEY_CTRL, KEY_LOCATION_LEFT)
	key(KEY_1, true, KEY_LOCATION_UNSPECIFIED, true)
	same(app.sheet.is_open(), false, "repeated key is ignored")
	tap(KEY_1)
	same(app.sheet.is_open(), true, "start")
	key(KEY_SPACE, true)
	main._launch_at -= 550
	key(KEY_SPACE, false)
	same(app.sheet.reading, false, "long Launch on a sheet does nothing")
	tap(KEY_SPACE)
	tap(KEY_1)
	same([app.sheet.reading, app.sheet.busy], [true, ""], "Details blocks Start")
	tap(KEY_Q)
	same([app.sheet.reading, app.sheet.is_open()], [false, true], "Exit closes only Details")
	key(KEY_SPACE, true)
	tap(KEY_Q)
	key(KEY_SPACE, false)
	same([app.sheet.is_open(), app.view], [false, 0], "pending Launch is consumed at a transition")
	await _controller(app)
	for i in Views.NAMES.size():
		tap(KEY_SPACE)
		same(app.view, (i + 1) % Views.NAMES.size(), "launch")
		if app.view == Views.RATINGS:
			same(wall.index, 0, "ratings start at the top")
	await _plunger(app)
	key(KEY_SHIFT, true, KEY_LOCATION_RIGHT)
	same(app._held, 1, "holding")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	same(app._held, 0, "losing the focus lets go")
	key(KEY_SHIFT, false, KEY_LOCATION_RIGHT)
	var before: int = wall.index
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main._roll = Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		main._turn(Vector2(0, 0))
		same(wall.index, before, "empty trackball reports do nothing")
		main._turn(Vector2(0, 70))
		same(wall.cells[wall.index].row > wall.cells[before].row, true, "trackball down")
		main._turn(Vector2(0, -70))
		main._turn(Vector2(5, 0))
		same(wall.cells[wall.index].row, wall.cells[before].row, "and up")
		await _turning(app)
	else:
		print("no trackball test without a screen")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _night(app)
	await _resting(app)
	await _playing(app)
	_sound(app)
	await _shutdown(app)
	main.sound.on = false
	for player in main.sound._players.values():
		player.stop()
	await create_timer(0.15).timeout
	print("keys: %d failures" % failures)
	tap(KEY_Q)
	same(app.leaving.visible, true, "exit asks")
	tap(KEY_SHIFT, KEY_LOCATION_RIGHT)
	tap(KEY_1)
	await create_timer(3.0).timeout
	printerr("FAIL did not leave")
	quit(1)


## Launch as a button and as a plunger, and the plunger itself. No device is needed for that.
func _plunger(app: Control) -> void:
	app.sheet.ask = func(_version: Dictionary) -> String: return ""
	# Launch is pressed further back below than a program that has just started can remember.
	await create_timer(1.0).timeout
	var view: int = app.view
	key(KEY_SPACE, true)
	same([app.view, app.console.pressed], [view, true], "launch waits until it is let go")
	key(KEY_SPACE, false)
	same([app.view, app.console.pressed], [(view + 1) % Views.NAMES.size(), false], "a tap changes the order")
	view = app.view
	key(KEY_SPACE, true)
	# Not by waiting: any other window that opens meanwhile would take the focus and cancel it.
	main._launch_at -= 750
	main._hold_launch()
	same(app.is_pulled() and app.console.pull < 0.6, true, "holding it pulls")
	key(KEY_SPACE, false)
	same([app.ball.flying, app.view], [true, view], "letting go shoots")
	tap(KEY_1)
	same([app.ball.flying, app.sheet.is_open()], [false, false], "a press only ends the flight")
	key(KEY_SPACE, true)
	main._launch_at -= 600
	main._hold_launch()
	same(app.is_pulled(), true, "pulled again")
	tap(KEY_Q)
	same([app.is_pulled(), app.leaving.visible], [false, false], "exit cancels the pull")
	key(KEY_SPACE, false)
	same([app.ball.flying, app.view], [false, view], "and letting go does nothing then")
	main._plunger = main.Plunger.new()
	key(KEY_SPACE, true)
	main._launch_at -= 600
	main._hold_launch()
	tap(KEY_Q)
	key(KEY_SPACE, false)
	var now := Time.get_ticks_msec()
	plunge(now, [[0.15, 0], [0.5, 100], [0.9, 200]])
	same(app.is_pulled(), true, "the plunger pulls, also after Launch was cancelled")
	plunge(now, [[0.5, 900], [0.0, 916]])
	same(app.ball.flying, true, "and shoots")
	tap(KEY_SPACE)
	same([app.ball.flying, app.view], [false, view], "launch ends the flight and nothing else")
	# Pulled while a table was open: the pull was not shown, so letting go must not shoot.
	tap(KEY_1)
	now += 3000
	plunge(now, [[0.15, 0], [0.9, 200]])
	tap(KEY_Q)
	same([app.sheet.is_open(), app.is_pulled()], [false, false], "a pull behind an open table does not count")
	plunge(now, [[0.4, 900], [0.0, 916]])
	same(app.ball.flying, false, "and neither does its shot")
	# The next pull may begin while the ball still flies.
	now += 3000
	plunge(now, [[0.15, 0], [0.9, 200], [0.4, 900], [0.0, 916]])
	plunge(now + 2000, [[0.15, 0], [0.9, 200]])
	same([app.ball.flying, app.is_pulled()], [true, false], "pulled during the flight")
	app.ball._process(app.Ball.DOWN)
	await process_frame
	await process_frame
	same([app.ball.flying, app.is_pulled()], [false, true], "it counts when the ball has landed")
	plunge(now + 2000, [[0.4, 900], [0.0, 916]])
	same(app.ball.flying, true, "and shoots the next ball")
	tap(KEY_SPACE)
	main._plunger_available(true)
	app.pull(0.7)
	main._plunger_available(false)
	same([app.is_pulled(), app.ball.flying], [false, false], "loss of controller cancels the pull")
	app.sheet.ask = main._refusal
	app.settle()


## What the plunger reports, as [position, milliseconds after the start].
func plunge(start: int, reports: Array) -> void:
	for report in reports:
		main._plunge(main._plunger.move(report[0], start + report[1]))


## The hours of the night print are in the settings.
func _night(app: Control) -> void:
	var usual: ConfigFile = main.settings._file
	for hours in [[0, 24, true], [8, 8, false]]:
		main.settings._file = ConfigFile.new()
		main.settings._file.set_value("night", "from", hours[0])
		main.settings._file.set_value("night", "to", hours[1])
		main._minute = -1
		await process_frame
		await process_frame
		same(main.Look.enamel.v < 0.3, hours[2], "night from %d to %d" % [hours[0], hours[1]])
	main.settings._file = usual
	main._minute = -1
	await create_timer(1.0).timeout
	same(app.wall.dusk, 1.0, "the lamps are on")


## As if nobody had been there for three minutes.
func _resting(app: Control) -> void:
	# The input test needs a real pair, even in a library with one illustrated game.
	# tests/run.gd controls missing and late arrivals separately.
	for game in app.library.games:
		if main.prepare.has(game, "table") and main.prepare.has(game, "glass") and app._can_be_suggested(game):
			app._parade.assign([game, game])
			break
	if app._parade.is_empty():
		same(false, true, "fixture needs one playable table with prepared playfield and glass")
		return
	app.show_view(Views.DECADES)
	await create_timer(0.3).timeout
	var at: int = app.wall.index
	main._in_front = func() -> bool: return true
	main._idle.state = main.Idle.SHOWING
	main._idle._touched = Time.get_ticks_msec() / 1000.0
	main._idle._shown = main._idle._touched
	app.show_off()
	await create_timer(1.5).timeout
	same(app.sheet.is_open() and app.sheet.idle, true, "another table is shown")
	same(main.glass.clock.length(), 4, "the reels show the time")
	tap(KEY_SHIFT, KEY_LOCATION_RIGHT)
	same([app.sheet.is_open(), app.wall.index, app._held, main.glass.clock], [false, at, 0, ""], "the first press only wakes")
	tap(KEY_SHIFT, KEY_LOCATION_RIGHT)
	same(app.wall.index, at + 1, "the second one counts")
	main._idle.state = main.Idle.SHOWING
	main._idle._shown = Time.get_ticks_msec() / 1000.0
	app.show_off()
	await create_timer(1.5).timeout
	same(app.is_resting(), true, "again another table")
	main._plunger._deaf_until = 0
	for report in [[0.15, 5000], [0.5, 5100], [0.9, 5200], [0.4, 5900], [0.0, 5916]]:
		main._plunge(main._plunger.move(report[0], Time.get_ticks_msec() + report[1]))
	same([app.is_resting(), app.is_pulled(), app.ball.flying], [false, false, false], "a pull only wakes")


## The switch in the exit menu, with settings that belong to nobody.
func _sound(app: Control) -> void:
	var usual: RefCounted = main.settings
	var path := OS.get_cache_dir().path_join("inlane-sound-%d.cfg" % OS.get_process_id())
	main.settings = main.Settings.new(path)
	main._apply_settings()
	same([main.sound.on, app.leaving.sound, app.leaving.quiet], [true, true, "22:00 to 8:00"], "sound is on")
	for code in [KEY_Q, KEY_RIGHT, KEY_RIGHT, KEY_1]:
		tap(code)
	same([app.leaving.visible, app.leaving.label(app.Leave.SOUND), main.sound.on], [true, "Turn sound on", false], "turned off at once")
	same(main.Settings.new(path).read("sound", "on"), false, "and saved")
	tap(KEY_1)
	same([app.leaving.label(app.Leave.SOUND), main.sound.on, main.sound._players.chime_mid.playing], ["Turn sound off", true, true], "on again, with a chime at any hour")
	main.settings._path = "/nowhere/settings.cfg"
	tap(KEY_1)
	same([main.sound.on, app.leaving.problem.is_empty()], [false, false], "says so if it cannot be saved")
	tap(KEY_Q)
	DirAccess.remove_absolute(path)
	main.settings = usual
	main._apply_settings()


func _shutdown(app: Control) -> void:
	tap(KEY_ESCAPE)
	tap(KEY_SHIFT, KEY_LOCATION_RIGHT)
	tap(KEY_SHIFT, KEY_LOCATION_RIGHT)
	tap(KEY_SHIFT, KEY_LOCATION_RIGHT)
	tap(KEY_1)
	same(app.leaving.choice, app.Leave.CANCEL, "shutdown asks first")
	tap(KEY_RIGHT)
	tap(KEY_Q)
	same(app.leaving.visible, false, "Exit cancels shutdown")
	# Only the Python stand-in may receive a confirmed shutdown in this test.
	var args := OS.get_cmdline_user_args()
	if "--runner" not in args or args[args.find("--runner") + 1] != ProjectSettings.globalize_path("res://tests/fake_runner.py"):
		return
	for code in [KEY_Q, KEY_RIGHT, KEY_RIGHT, KEY_RIGHT, KEY_ENTER, KEY_RIGHT, KEY_ENTER]:
		tap(code)
	same(app.leaving.waiting, true, "waiting for Windows")
	for i in 120:
		if not app.leaving.waiting:
			break
		await process_frame
	same([app.leaving.choice, app.leaving.problem.is_empty()], [app.Leave.STAY, false], "the runner reports a refused shutdown")
	tap(KEY_1)
	same(app.leaving.visible, false, "the wall still works")


func roll(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## The spinner runs through the whole wall and back. The trackball stays in its row.
func _turning(app: Control) -> void:
	var wall: Control = app.wall
	app.show_view(1)
	wall.select(0)
	var last: int = wall.cells.size() - 1
	await _still()
	var strays := 0
	for i in last:
		roll(Vector2(45, 0))
		strays += int(wall.index != i + 1)
	same(Input.mouse_mode, Input.MOUSE_MODE_CAPTURED, "no other window took the pointer meanwhile")
	same([strays, wall.index], [0, last], "the spinner reaches every table")
	roll(Vector2(45, 0))
	same(wall.index, last, "and stops at the last one")
	for i in last:
		roll(Vector2(-45, 0))
		strays += int(wall.index != last - i - 1)
	roll(Vector2(-45, 0))
	same([strays, wall.index], [0, 0], "and the same way back")
	await _still()
	for i in 8:
		roll(Vector2(45, 3))
	var end: Dictionary = wall.cells[wall.index]
	same([end.row, wall.index + 1 == wall.cells.size() or wall.cells[wall.index + 1].row > end.row], [0, true], "the trackball stops at the end of the row")
	await _still()
	roll(Vector2(45, 0))
	same(wall.cells[wall.index].row, mini(1, wall.cells[last].row), "where the spinner goes on")
	app.act("start")
	for i in 9:
		roll(Vector2(45, 0))
	same([app.sheet.is_open(), app.sheet.choice], [true, app.sheet.choices().size() - 1], "it also moves on an open table")
	app.act("exit")
	app.show_view(0)


## A pause, and nothing left of a real pointer that moved in it.
func _still() -> void:
	await create_timer(0.3).timeout
	main._roll = Vector2.ZERO
	main._way = Vector2.ZERO


## Start on the plunger controller. Its contacts flicker, and each press counts once.
func _controller(app: Control) -> void:
	var button := InputEventJoypadButton.new()
	button.device = 7
	button.button_index = 8 as JoyButton
	button.pressed = true
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	same(app.sheet.is_open(), false, "the same button of another device does nothing")
	for pressed in [true, false, true, false, true]:
		main._controller_start(pressed)
	same([app.sheet.is_open(), app.sheet.busy], [true, ""], "a flickering press counts once")
	await create_timer(0.1).timeout
	for pressed in [false, true, false]:
		main._controller_start(pressed)
	same([app.sheet.is_open(), app.sheet.busy], [true, ""], "and so does letting go")
	tap(KEY_Q)
	same(app.sheet.is_open(), false, "closed again")


## The stand-in for the runner plays every table for half a second.
func _playing(app: Control) -> void:
	for game in app.library.games:
		if app.sheet.ask.call(game.versions[0]) == "":
			app.show_view(1, game)
			break
	var game: RefCounted = app.wall.current()
	var starts: int = game.starts
	main.notes._notes[app.library.titles.key(game.title)] = {"": "Mind the ramp."}
	tap(KEY_1)
	same(app.sheet.advice, "Mind the ramp.", "the owner's note is on the table")
	app.hold(1, true)
	tap(KEY_1)
	same(app.sheet.busy, "Starting", "start twice plays")
	same(app._held, 0, "and lets go of Tilt, because the game hears it from now on")
	tap(KEY_Q)
	same(app.sheet.is_open(), true, "the exit button belongs to the game")
	var seen := []
	for i in 300:
		if app.sheet.busy not in seen:
			seen.append(app.sheet.busy)
		if app.sheet.busy == "":
			break
		await process_frame
	same(seen.has("Playing"), true, "playing")
	same([app.sheet.busy, app.sheet.problem, game.starts], ["", "", starts + 1], "played")
	tap(KEY_Q)
	same(app.sheet.is_open(), true, "a late press of exit does nothing")
	await create_timer(1.7).timeout
	tap(KEY_1)
	tap(KEY_1)
	same(app.sheet.busy, "Starting", "a fresh Start plays again")
	await create_timer(0.9).timeout
	same([app.sheet.busy, game.starts], ["", starts + 2], "one return per launch")
	await create_timer(1.6).timeout
	tap(KEY_Q)
	same(app.sheet.is_open(), false, "and then it closes the table")
