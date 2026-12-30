extends Node
## Opens the two screens and turns buttons into actions.

const Access := preload("res://src/access.gd")
const App := preload("res://src/app.gd")
const Art := preload("res://src/art.gd")
const Game := preload("res://src/game.gd")
const Glass := preload("res://src/glass.gd")
const History := preload("res://src/history.gd")
const Idle := preload("res://src/idle.gd")
const Launch := preload("res://src/launch.gd")
const Library := preload("res://src/library.gd")
const Look := preload("res://src/look.gd")
const Media := preload("res://src/media.gd")
const Notes := preload("res://src/notes.gd")
const Plunger := preload("res://src/plunger.gd")
const Prepare := preload("res://src/prepare.gd")
const Resume := preload("res://src/resume.gd")
const Runner := preload("res://src/runner.gd")
const Settings := preload("res://src/settings.gd")
const Sound := preload("res://src/sound.gd")
const Store := preload("res://src/store.gd")
const PINBALLX := "C:/PinballX"
const PICTURES := "user://pictures"
## The PinballX folder from the command line, for reading the lists again.
var _pinballx := PINBALLX
## How far the trackball or the spinner turns for one step, and how fast that is forgotten.
const ROLL := 42.0
const ROLL_REST := 0.25
## Both are the same mouse for Godot. The spinner only moves sideways, and nobody rolls a ball
## so straight that less than this part of its way goes up or down.
const STRAIGHT := 0.02
## The button that ended a table must not also close the menu under it.
const EXIT_REST := 1500
## Start can be wired to the VirtuaPin plunger controller, USB 1234:0111. Godot has no names for
## the buttons of this device and counts them from 0, so its button 9 is 8 here.
const CONTROLLER := "3412000011010000"
const CONTROLLER_START := 8
## The plunger itself: 0 at rest, 1 all the way back.
const PLUNGER_AXIS := 2
## Holding Launch pulls without a plunger: milliseconds until it begins, and until it is all the
## way back.
const HOLD_LAUNCH := 500
const FULL_LAUNCH := 1500
## Worn contacts also open for some milliseconds while the button is held.
const FLICKER := 40
## While a table runs, Inlane only waits. This is its pause between looks.
const SLEEP_IN_GAME := 50000

var access: Access
var app: App
var art: Art
var glass: Glass
var library := Library.new()
var prepare: Prepare
var runner := Runner.new()
var settings := Settings.new()
var sound := Sound.new()
var notes: Notes
var _cabinet := true
var _companion: Window
var _version := {}
var _game_open := false
var _exit_after := 0
var _idle := Idle.new()
## The minute in which the clock was read last, and whether the night print is up.
var _minute := -1
var _night := false
## Another program in front is no rest. Tests have no focus and replace this.
var _in_front := func() -> bool: return get_window().has_focus()
## Picture preparation has to be planned again after a table or a spoiled cache file.
var _pictures_wait := false
## Why no table can be started at all, or "".
var _no_play := ""
var _missing := {}
var _menu := []
## Where the playfield window was before a game.
var _window_was := Rect2i()
var _roll := Vector2.ZERO
## All movement since the last rest, whatever its direction.
var _way := Vector2.ZERO
var _rolled_at := 0
var _start_moved := 0
var _plunger := Plunger.new()
## When Launch was pressed, or -1.
var _launch_at := -1
var _shift_flippers := true
var _shown := ""
var _planning := -1


static func _option(args: PackedStringArray, name: String, fallback: String) -> String:
	var at := args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else fallback


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := _option(args, "--pinballx", PINBALLX)
	_pinballx = folder
	var pictures := _option(args, "--pictures", ProjectSettings.globalize_path(PICTURES))
	library.open(folder)
	prepare = Prepare.new(pictures, Media.new(folder, library.titles))
	if "--prepare" in args:
		# No windows, input, idle clock or audio players on the batch path.
		set_process(false)
		set_process_input(false)
		sound.free()
		_prepare_only()
		return
	app = App.new()
	art = Art.new()
	glass = Glass.new()
	art.folder = pictures
	add_child(art)
	art.spoiled.connect(func(file): prepare.suspect(file); _pictures_wait = true)
	app.library = library
	app.art = art
	app.store = Store.new()
	app.resume = Resume.new()
	app.history = History.new()
	app.sheet.ask = _refusal
	# Kept here, because a Callable does not keep its object.
	notes = Notes.new(library.titles)
	app.sheet.advise = notes.about
	for game in library.games:
		game.has_note = notes.has(game)
	app.play.connect(_play)
	app.leave.connect(_ask_for_pinballx)
	app.shutdown.connect(_ask_for_shutdown)
	glass.art = art
	app.lit.connect(glass.show_table)
	app.leaving.visibility_changed.connect(func(): glass.door(app.leaving.visible))
	glass.count = func():
		var books := Glass.Books.new(app.library.games)
		app.leaving.book_summary = books.summary() if books.starts else ""
		app.leaving.queue_redraw()
		access.invalidate()
		return books
	app.changed.connect(glass.refresh)
	app.says.connect(_say_lit)
	app.lamps.connect(glass.light)
	app.tilt.connect(glass.tilt)
	add_child(sound)
	app.heard.connect(_on_heard)
	app.sound_wanted.connect(_turn_sound)
	app.setting_wanted.connect(_turn_display)
	art.arrived.connect(func(_id, size): if size in Art.LARGE: glass.refresh())
	_cabinet = "--desktop" not in args
	runner.said.connect(_on_runner)
	_menu = [folder.replace("/", "\\") + "\\PinballX.exe"]
	var test_runner := _option(args, "--runner", "")
	if test_runner:
		runner.open(test_runner, _menu)
	elif _cabinet:
		runner.open("", _menu)
	app.can_play = runner.is_open()
	if not app.can_play:
		_no_play = "Game starter missing. Reinstall Inlane."
	settings.system_defaults()
	_apply_settings()
	_open_screens(_cabinet)
	if not _companion:
		glass.hide()
		glass.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(glass)
	access = Access.new()
	add_child(access)
	access.watch(app, _act)
	access.sync()
	# The lamps come on, as on a machine that has just been switched on.
	app.wall.dusk = 0.0
	app.dim(1.0, 0.6)
	Input.joy_connection_changed.connect(_say_controller)
	Input.joy_connection_changed.connect(func(_device, _connected): _find_plunger())
	_find_plunger()
	# Deferred, because the app has to finish the shot first.
	app.ball.landed.connect(_pull_on, CONNECT_DEFERRED)
	for device in Input.get_connected_joypads():
		_say_controller(device, true)
	if runner.is_open():
		var handles := PackedStringArray(["windows"])
		for window: Window in [get_window(), _companion]:
			handles.append(str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE, window.get_window_id()) if window else 0))
		runner.send("\t".join(handles))
		runner.send("takeover\tstartup" if "--startup" in args else "takeover")
	if not library.games.is_empty():
		_start_preparing.call_deferred()


## Fills the picture folder without opening a window, then ends.
func _prepare_only() -> void:
	if library.games.is_empty():
		printerr(library.problem)
		get_tree().quit(1)
		return
	var work := prepare.plan(library.games)
	print("%d tables, %d pictures to prepare" % [library.games.size(), work])
	for source in ["IPDB", "PinballX", ""]:
		var count := library.games.filter(func(game): return game.rating_source == source).size()
		print("%s: %d" % [source + " ratings" if source else "Unrated", count])
	prepare.start()
	var said := 0
	while not prepare.poll():
		if prepare._done >= said + 100:
			said = prepare._done
			print("%d of %d" % [said, work])
		OS.delay_msec(100)
	print("Finished. %d could not be read." % prepare.problems.size())
	for path in prepare.problems:
		print("  ", path)
	var missing := 0
	for game in library.games:
		if not prepare.has(game, "table") and not prepare.has(game, "logo") and not prepare.has(game, "glass"):
			missing += 1
			print("No artwork for ", game.title)
	print("Tables without artwork: ", missing)
	get_tree().quit()


func _apply_settings() -> void:
	_shift_flippers = settings.read("input", "shift_flippers")
	app.set_large(settings.read("display", "large_print"))
	_idle.show = settings.read("idle", "show")
	app.leaving.parade = _idle.show
	_idle.after = settings.read("idle", "after")
	_idle.each = settings.read("idle", "each")
	_idle.sleep = settings.read("idle", "sleep")
	var still: bool = settings.read("motion", "reduced")
	app.leaving.still = still
	app.leaving.timer_off = _idle.after == 0
	app.wall.still = still
	app.sheet.still = still
	glass.still = still
	sound.quiet = [settings.read("sound", "quiet_from"), settings.read("sound", "quiet_to")]
	app.leaving.quiet = "%d:00 to %d:00" % sound.quiet if sound.quiet[0] != sound.quiet[1] else ""
	_say_sound()
	_read_clock()


func _turn_display(section: String, key: String, value: bool) -> void:
	var result := settings.write(section, key, value)
	_apply_settings()
	app.leaving.problem = "" if result == OK else "Changed until Inlane closes."
	app.leaving.queue_redraw()


func _say_sound() -> void:
	sound.on = settings.read("sound", "on")
	app.leaving.sound = sound.on
	app.leaving.queue_redraw()


func _on_heard(event: String) -> void:
	if not _game_open:
		sound.tell(event)


## The answer to turning it on has to be heard, also at night.
func _turn_sound(on: bool) -> void:
	var saved := settings.write("sound", "on", on) == OK
	_say_sound()
	app.leaving.problem = "" if saved else "Changed until Inlane closes."
	if on:
		sound.ring("chime_mid")


## In a dark room the light apron would glare, so the night has its own print.
func _read_clock() -> void:
	var time := Time.get_time_dict_from_system()
	if time.minute == _minute:
		return
	_minute = time.minute
	var night := Settings.between(time.hour, settings.read("night", "from"), settings.read("night", "to"))
	if night == _night:
		return
	_night = night
	Look.set_night(night)
	app.reprint()
	glass.refresh()


func _say_lit(rows: PackedStringArray) -> void:
	glass.word = rows
	glass.refresh()


## Comparing thousands of files takes a moment, so it happens on the side.
func _start_preparing() -> void:
	_planning = WorkerThreadPool.add_task(prepare.plan.bind(library.games), false, "Compare pictures")


func _open_screens(cabinet: bool) -> void:
	var window := get_window()
	window.title = "Inlane"
	add_child(app)
	if not cabinet:
		window.size = Vector2i(540, 960)
		_fit()
		window.size_changed.connect(_fit)
		if "--single" not in OS.get_cmdline_user_args():
			_open_glass(Rect2i(window.position + Vector2i(560, 0), Vector2i(720, 720)), false)
		return
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var primary := DisplayServer.get_primary_screen()
	window.current_screen = primary
	window.mode = Window.MODE_FULLSCREEN
	window.size_changed.connect(_fit)
	_fit()
	for screen in DisplayServer.get_screen_count():
		if screen != primary:
			_open_glass(Rect2i(DisplayServer.screen_get_position(screen), DisplayServer.screen_get_size(screen)), true)
			break
	window.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_glass(area: Rect2i, cabinet: bool) -> void:
	var companion := Window.new()
	companion.visible = false
	companion.initial_position = Window.WINDOW_INITIAL_POSITION_ABSOLUTE
	companion.title = "Inlane Backglass"
	companion.unfocusable = true
	companion.borderless = cabinet
	companion.position = area.position
	companion.size = area.size
	add_child(companion)
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	companion.add_child(glass)
	companion.show()
	_companion = companion


## A game may have turned the screen or changed its size.
func _place_screens() -> void:
	if not _cabinet:
		return
	var window := get_window()
	var primary := DisplayServer.get_primary_screen()
	if Rect2i(window.position, window.size) != _window_was:
		window.mode = Window.MODE_WINDOWED
		window.current_screen = primary
		window.mode = Window.MODE_FULLSCREEN
	_fit()
	for screen in DisplayServer.get_screen_count():
		if screen != primary and _companion:
			_companion.position = DisplayServer.screen_get_position(screen)
			_companion.size = DisplayServer.screen_get_size(screen)
			break


## The cabinet's screen lies on its side: the top of the table is at the left
## edge of the Windows screen, the player stands at the right edge.
func _fit() -> void:
	place(app, Vector2(get_window().size))
	if access:
		access.invalidate()


static func place(app: Control, area: Vector2) -> void:
	if area.x > area.y:
		var scale := minf(area.y / App.SIZE.x, area.x / App.SIZE.y)
		app.rotation = -PI / 2
		app.scale = Vector2.ONE * scale
		app.position = Vector2((area.x - App.SIZE.y * scale) / 2, (area.y + App.SIZE.x * scale) / 2)
	else:
		var scale := minf(area.x / App.SIZE.x, area.y / App.SIZE.y)
		app.rotation = 0.0
		app.scale = Vector2.ONE * scale
		app.position = (area - App.SIZE * scale) / 2


func _process(_delta: float) -> void:
	runner.poll()
	_hold_launch()
	_read_clock()
	_rest()
	if _planning >= 0 and not _game_open and WorkerThreadPool.is_task_completed(_planning):
		_finish_planning()
		prepare.start()
	if prepare == null or not prepare.is_running():
		if _pictures_wait and not _game_open and _planning < 0:
			_pictures_wait = false
			_start_preparing()
		return
	var over := prepare.poll()
	var note := "" if over else "Pictures %d%%" % floori(100.0 * prepare._done / maxi(1, prepare._jobs.size()))
	if over or note != _shown:
		_shown = note
		app.console.note = note
		app.console.queue_redraw()
		art.forget_missing()
		app.wall.queue_redraw()
		app.sheet.queue_redraw()
		glass.refresh()


## Dresses up as other tables when nobody is there, and goes dark in the end.
func _rest() -> void:
	var may: bool = not _game_open and _launch_at < 0 and app.may_rest() and _in_front.call()
	match _idle.tick(Time.get_ticks_msec() / 1000.0, may, app.sheet.reading):
		Idle.SHOW:
			app.show_off()
		Idle.SLEEP:
			app.sleep()
			glass.asleep = true
			glass.refresh()
			OS.low_processor_usage_mode_sleep_usec = SLEEP_IN_GAME
		Idle.WAKE:
			if app.is_resting() or glass.asleep:
				_end_rest(false)
			else:
				app.cancel_show()
	# Without pictures there is nothing to dress up as, and the wall stays.
	if not app.is_resting() and not glass.asleep:
		return
	var time := Time.get_time_dict_from_system()
	var clock := "%02d%02d" % [time.hour, time.minute]
	if clock != glass.clock:
		glass.clock = clock
		_say_lit(PackedStringArray(["GAME", "OVER"]))


func _end_rest(keep: bool) -> void:
	glass.clock = ""
	glass.asleep = false
	_say_lit(PackedStringArray())
	OS.low_processor_usage_mode_sleep_usec = ProjectSettings.get_setting("application/run/low_processor_mode_sleep_usec")
	if keep:
		app.take()
	else:
		app.wake()


## Everything a player does comes through here, after worn contacts and small movements have
## been filtered out. The first touch after a rest only ends it.
func _act(action: String) -> bool:
	if _game_open:
		return false
	if access:
		access.invalidate()
	if _launch_at >= 0 and action != "launch":
		_forget_launch()
	_idle.touch(Time.get_ticks_msec() / 1000.0)
	if app.is_resting() or glass.asleep:
		_end_rest(action == "start" and not glass.asleep)
		return false
	if app.is_pulled():
		# Any button is a change of mind, except Launch while the real plunger is pulled: see _launch().
		# Exit does nothing else.
		_stop_pull()
		if action == "exit":
			return false
	# On the empty screen Start retries, but never while the Cabinet menu is open over it.
	if app.problem and action == "start" and not app.leaving.visible:
		_retry_library()
		return true
	return app.act(action)


## Start on the empty screen reads the lists again: PinballX may have been set up meanwhile.
func _retry_library() -> void:
	library.open(_pinballx)
	app.load_library()
	for game in library.games:
		game.has_note = notes.has(game)
	if not library.games.is_empty() and _planning < 0:
		_start_preparing.call_deferred()


## A plunger that is still pulled has to go back first before it counts again. If Launch pulled,
## the plunger is at rest and says nothing until the next pull, so that one has to count.
func _stop_pull() -> void:
	app.pull(0.0)
	if _plunger.is_pulled():
		_plunger.ignore()
	_forget_launch()


func _type(letter: String) -> void:
	if access:
		access.invalidate()
	if _launch_at >= 0:
		_forget_launch()
	_idle.touch(Time.get_ticks_msec() / 1000.0)
	if app.is_resting() or glass.asleep:
		_end_rest(false)
		return
	if app.is_pulled():
		_stop_pull()
	if app.sheet.is_open() or app.leaving.visible or app.problem or app.sheet.busy or app.ball.flying:
		return
	app.type_letter(letter)


## The next pull may begin while the ball still flies. It counts from the landing on.
func _pull_on() -> void:
	if _plunger.is_pulled():
		app.pull(_plunger.pull)


func _plunge(what: int) -> void:
	if what == Plunger.NOTHING:
		return
	_idle.touch(Time.get_ticks_msec() / 1000.0)
	app.cancel_show()
	if app.is_resting() or glass.asleep:
		_end_rest(false)
		_plunger.ignore()
		return
	match what:
		Plunger.PULL:
			# The physical plunger took over; clear any held Launch so it
			# cannot reappear after the plunger is released or eased.
			_forget_launch()
			app.pull(_plunger.pull)
		Plunger.SHOT:
			app.shoot(_plunger.held)
		Plunger.EASED:
			app.pull(0.0)


func _find_plunger() -> void:
	_plunger_available(Array(Input.get_connected_joypads()).any(func(device): return is_controller(Input.get_joy_guid(device))))


func _plunger_available(available: bool) -> void:
	if app.console.has_plunger and not available:
		_stop_pull()
		_plunger.forget()
	app.console.has_plunger = available
	app.console.queue_redraw()


## A tap changes the order when it is let go. Holding Launch pulls like the plunger.
func _launch(pressed: bool) -> void:
	if pressed:
		_idle.touch(Time.get_ticks_msec() / 1000.0)
		app.cancel_show()
		if app.is_resting() or glass.asleep:
			_end_rest(false)
		elif app.ball.flying:
			app.act("launch")
		elif app.leaving.visible or app.sheet.busy or app.problem:
			return
		elif app.is_pulled() and _plunger.is_pulled():
			# A real plunger pull wins; Launch does nothing while it is pulled. On an open table the
			# plunger pulls nothing, and Launch still opens Details.
			return
		else:
			_launch_at = Time.get_ticks_msec()
			app.console.pressed = not app.sheet.is_open()
			app.console.queue_redraw()
	elif _launch_at >= 0:
		var held := Time.get_ticks_msec() - _launch_at
		_forget_launch()
		if app.is_pulled() and _plunger.is_pulled():
			# The plunger took over while Launch was held; its own release shoots.
			return
		if held < HOLD_LAUNCH:
			_act("launch")
		elif app.is_pulled():
			_idle.touch(Time.get_ticks_msec() / 1000.0)
			app.shoot(_launch_pull(held))


func _hold_launch() -> void:
	# A real plunger pull wins over a held Launch; the plates must not jump.
	if _launch_at >= 0 and not _plunger.is_pulled() and not app.sheet.is_open() \
			and Time.get_ticks_msec() - _launch_at >= HOLD_LAUNCH:
		app.pull(_launch_pull(Time.get_ticks_msec() - _launch_at))


static func _launch_pull(held: int) -> float:
	return clampf(remap(held, HOLD_LAUNCH, FULL_LAUNCH, Plunger.SLACK, 1.0), Plunger.SLACK, 1.0)


func _forget_launch() -> void:
	_launch_at = -1
	if app.console.pressed:
		app.console.pressed = false
		app.console.queue_redraw()


func _finish_planning() -> void:
	if _planning >= 0:
		WorkerThreadPool.wait_for_task_completion(_planning)
		_planning = -1


static func refusal_text(version: Dictionary, reason: String) -> String:
	if version.get("broken", ""):
		return version.broken
	if reason.begins_with("The table file is missing"):
		return "Table file missing. Choose another table."
	if "no program" in reason:
		return "No program set in PinballX. Choose another table."
	return "Table unavailable. Choose another table."


## Why this version of a table cannot be started, or "".
func _refusal(version: Dictionary) -> String:
	if _no_play:
		return _no_play
	var plan := Launch.plan(version, library.settings)
	var name_in_history := History.name_of(version)
	if name_in_history in _missing:
		# A drive or a program can return without the cabinet restarting.
		var program: String = plan.get("exe", "")
		if program.is_empty() or not FileAccess.file_exists(program):
			return "Program missing. Choose another table."
		_missing.erase(name_in_history)
	var reason: String = plan.get("problem", "")
	if not reason:
		return ""
	# Keep the diagnostic for the opened machine, without logging every idle candidate.
	if app.sheet.game and version in app.sheet.game.versions:
		print("Launch refused: ", reason)
	return refusal_text(version, reason)


func _play(_game: Game, version: Dictionary) -> void:
	# Recheck right before sending. A file or the helper can disappear on the sheet.
	var plan := Launch.plan(version, library.settings)
	if "problem" in plan or not runner.is_open():
		app.forget_refusals()
		print("Launch refused: ", plan.get("problem", "Runner unavailable"))
		if not runner.is_open():
			_cannot("Game starter stopped. Restart Inlane.")
		app.sheet.busy = ""
		app.sheet.revalidate()
		if not app.sheet.refusal:
			app.sheet.problem = "Version unavailable. Choose another version."
		return
	_version = version
	_game_open = true
	# From now on nobody hears when a button is let go.
	app.let_go()
	_forget_launch()
	_window_was = Rect2i(get_window().position, get_window().size)
	if prepare.is_running():
		_pictures_wait = true
		prepare.pause()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if _cabinet else Input.MOUSE_MODE_VISIBLE
	if not runner.send(Launch.line(plan)):
		_over(0, "Game did not open. Press Start to retry.")


func _on_runner(event: PackedStringArray) -> void:
	match event[0]:
		"playing":
			_say_busy("Playing")
			if _game_open:
				app.step_aside(true)
			OS.low_processor_usage_mode_sleep_usec = SLEEP_IN_GAME
		"closing":
			_say_busy("Closing")
		"ended":
			if _game_open:
				_over(event[1].to_int(), _reason(event[2]))
		"lost":
			_cannot("Game starter stopped. Restart Inlane.")
			if _game_open:
				_over(0, "Inlane lost track of this table.")
			elif app.leaving.visible:
				app.stay("Inlane lost its connection. Press Exit to stay here.")
		"took":
			if event.size() > 1:
				_cannot("PinballX is still open. Restart the PC.")
		"pinballx":
			match event[1]:
				"failed":
					app.stay("PinballX did not open. Try once more, or press Exit to stay here.")
				"ready", "here":
					_leave(true)
		"shutdown":
			if event[1] == "failed":
				app.stay("The PC is still on. Try again or press Exit to stay here.")


func _cannot(reason: String) -> void:
	_no_play = reason
	app.can_play = false
	app.queue_redraw()
	app.forget_refusals()
	if app.sheet.is_open():
		app.sheet.revalidate()


func _say_busy(text: String) -> void:
	if _game_open:
		app.sheet.busy = text
		app.sheet.patience = ""
		app.sheet.queue_redraw()


func _reason(how: String) -> String:
	var result := how.get_slice(" ", 0)
	if result in ["missing", "never", "early", "stuck"]:
		print("Runner: ", _version.engine, " ", how)
		if result == "stuck":
			return "Game still open. Restart the PC if it stays on screen."
		if how in ["missing 2", "missing 3"]:
			_missing[History.name_of(_version)] = true
			app.sheet.revalidate()
			return "Program missing. Choose another table." if app.sheet.refusal else "Program missing. Choose another version."
		return "Game did not open. Press Start to retry."
	return ""


func _over(seconds: int, reason: String) -> void:
	_game_open = false
	_plunger.forget()
	_exit_after = Time.get_ticks_msec() + EXIT_REST
	OS.low_processor_usage_mode_sleep_usec = ProjectSettings.get_setting("application/run/low_processor_mode_sleep_usec")
	app.step_aside(false)
	app.played(_version, seconds, reason)
	if app.sheet.refusal == reason:
		app.sheet.problem = ""
	_place_screens()
	if _cabinet:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if _game_open:
		return
	if event is InputEventKey:
		if event.keycode not in [KEY_SHIFT, KEY_TAB, KEY_BACKSPACE, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_CTRL, KEY_ALT, KEY_1, KEY_KP_1, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Q, KEY_ESCAPE]:
			if event.pressed and not event.echo and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed \
					and event.keycode >= KEY_A and event.keycode <= KEY_Z:
				_type(char(event.keycode))
				get_viewport().set_input_as_handled()
			elif event.is_action("ui_accept"):
				get_viewport().set_input_as_handled()
			return
		if not event.echo:
			_key(event)
	elif event is InputEventMouseMotion:
		_turn(event.relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_act("start")
	elif event is InputEventJoypadButton and event.button_index == CONTROLLER_START \
			and event.device in Input.get_connected_joypads() \
			and is_controller(Input.get_joy_guid(event.device)):
		_controller_start(event.pressed)
	elif event is InputEventJoypadMotion and event.axis == PLUNGER_AXIS and is_controller(Input.get_joy_guid(event.device)):
		_plunge(_plunger.move(event.axis_value, Time.get_ticks_msec()))
	elif not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	# Native accessibility controls must not inherit Godot's default gamepad bindings.
	get_viewport().set_input_as_handled()


## Only for the log, in case a cabinet's Start button does nothing.
func _say_controller(device: int, connected: bool) -> void:
	if connected:
		var guid := Input.get_joy_guid(device)
		print("%s: %s, %s" % ["Start button on" if is_controller(guid) else "Controller", Input.get_joy_name(device), guid])


static func is_controller(guid: String) -> bool:
	return CONTROLLER in guid


func _controller_start(pressed: bool) -> void:
	var now := Time.get_ticks_msec()
	var flickers := now - _start_moved < FLICKER
	_start_moved = now
	if not flickers:
		_press("start", pressed)


func _key(event: InputEventKey) -> void:
	var right := event.location == KEY_LOCATION_RIGHT
	match event.keycode:
		KEY_SHIFT:
			if _shift_flippers:
				_flipper(1 if right else -1, event.pressed)
		KEY_TAB:
			if not (_shift_flippers and (event.shift_pressed or Input.is_key_pressed(KEY_SHIFT))):
				_press("reverse" if event.shift_pressed else "tab", event.pressed)
		KEY_BACKSPACE:
			_press("reverse", event.pressed)
		KEY_LEFT:
			_press("slide_left", event.pressed)
		KEY_RIGHT:
			_press("slide_right", event.pressed)
		KEY_UP:
			_press("up", event.pressed)
		KEY_DOWN:
			_press("down", event.pressed)
		KEY_CTRL:
			_tilt(-1, event.pressed)
		KEY_ALT:
			_tilt(1, event.pressed)
		KEY_1, KEY_KP_1, KEY_ENTER, KEY_KP_ENTER:
			_press("start", event.pressed)
		KEY_SPACE:
			_launch(event.pressed)
		KEY_Q, KEY_ESCAPE:
			if event.pressed and event.keycode == KEY_ESCAPE and app.console.find:
				app._clear_find()
				_idle.touch(Time.get_ticks_msec() / 1000.0)
				return
			if event.pressed and Time.get_ticks_msec() >= _exit_after:
				_act("exit")


func _press(action: String, pressed: bool) -> void:
	if pressed:
		_act(action)


func _flipper(direction: int, pressed: bool) -> void:
	if pressed:
		if _act("right" if direction > 0 else "left"):
			app.hold(direction)
	else:
		app.release(direction)


func _tilt(direction: int, pressed: bool) -> void:
	if pressed:
		if _act("next" if direction > 0 else "previous"):
			app.hold(direction, true)
	else:
		app.release(direction, true)


## The trackball moves in all directions, the spinner from table to table like a held flipper.
func _turn(by: Vector2) -> void:
	_rolled(by, Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


## The same, with the pointer's state said here, so that it can be tried without a pointer.
func _rolled(by: Vector2, captured: bool) -> void:
	if by == Vector2.ZERO or not captured:
		return
	var now := Time.get_ticks_msec()
	if now - _rolled_at > ROLL_REST * 1000:
		_roll = Vector2.ZERO
		_way = Vector2.ZERO
	_rolled_at = now
	_roll += by
	_way += by.abs()
	if absf(_roll.x) >= ROLL and absf(_roll.x) > absf(_roll.y):
		var how := "spin" if _way.y <= _way.x * STRAIGHT else "slide"
		_act(how + ("_right" if _roll.x > 0 else "_left"))
		_roll = Vector2.ZERO
	elif absf(_roll.y) >= ROLL * 1.4:
		_act("down" if _roll.y > 0 else "up")
		_roll = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_leave(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and app:
		app._clear_find()
		app.cancel_show()
		app.let_go()
		app.pull(0.0)
		_forget_launch()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_plunger.forget()


## The runner opens PinballX first, so that the screens are never empty.
func _ask_for_pinballx() -> void:
	if not runner.is_open() and _cabinet:
		runner.open("", _menu)
	if not runner.send("pinballx"):
		_leave(true)


## On success Windows closes both programs. A normal exit would reopen PinballX.
func _ask_for_shutdown() -> void:
	if not runner.send("shutdown"):
		app.stay("Could not request shutdown. Press Exit to stay here.")


## Without a word to the runner, it opens PinballX when Inlane is gone.
func _leave(on_purpose: bool) -> void:
	_finish_planning()
	if prepare and prepare.is_running():
		prepare.stop()
	if on_purpose:
		runner.send("bye")
	get_tree().quit()
