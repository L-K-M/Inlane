extends SceneTree
## The way from the cabinet's controls to actions, without a screen, a pointer or a device:
## godot --headless --path . -s tests/input.gd
## tests/keys.gd sends real events to a real window, which the runners on GitHub do not have. Here
## the same functions are given the events they would get, so the bindings are checked on every push.

const Access := preload("res://src/access.gd")
const App := preload("res://src/app.gd")
const Art := preload("res://src/art.gd")
const Ball := preload("res://src/ball.gd")
const Console := preload("res://src/console.gd")
const Game := preload("res://src/game.gd")
const Glass := preload("res://src/glass.gd")
const Library := preload("res://src/library.gd")
const Look := preload("res://src/look.gd")
const Main := preload("res://src/main.gd")
const Media := preload("res://src/media.gd")
const Notes := preload("res://src/notes.gd")
const Plunger := preload("res://src/plunger.gd")
const Prepare := preload("res://src/prepare.gd")
const Runner := preload("res://src/runner.gd")
const Settings := preload("res://src/settings.gd")
const Store := preload("res://src/store.gd")
const Views := preload("res://src/views.gd")
const TITLES := ["Fish Tales", "Getaway", "Medieval Madness", "Night Ferry", "Taxi", "Whirlwind"]
var checks := 0
var failures := 0
var main: Main
var app: App
var glass: Glass
var heard: Array[String] = []
var said: Array[String] = []


## Main in the tree, but without its screens: _ready() is what opens them.
class Harness extends Main:
	func _ready() -> void:
		pass


## Says yes to every launch and remembers what it was told.
class Starter extends Runner:
	var lines := PackedStringArray()

	func is_open() -> bool:
		return true

	func poll() -> void:
		pass

	func send(line: String) -> bool:
		lines.append(line)
		return true


func same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])


func check(good: bool, what: String) -> void:
	checks += 1
	if not good:
		failures += 1
		printerr("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func key(code: Key, pressed: bool, where := KEY_LOCATION_UNSPECIFIED, echo := false, shift := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.location = where
	event.pressed = pressed
	event.echo = echo
	event.shift_pressed = shift
	return event


func tap(code: Key, where := KEY_LOCATION_UNSPECIFIED) -> void:
	main._input(key(code, true, where))
	main._input(key(code, false, where))


## One report of the mouse, as from a caught pointer. The clock is pinned first, so that a slow
## runner cannot let the rest time of a quarter of a second pass between two turns.
func turn(by: Vector2) -> void:
	main._rolled_at = Time.get_ticks_msec()
	main._rolled(by, true)


func _run() -> void:
	var folder := DirAccess.create_temp("inlane-input")
	var library := Library.new()
	for i in TITLES.size():
		var game := Game.new()
		game.id = TITLES[i].to_lower().replace(" ", "")
		game.title = TITLES[i]
		game.sort_key = game.title.to_lower()
		game.letter = game.title.left(1)
		game.maker = "Williams"
		game.year = 1980 + i * 3
		game.versions.append({"system": "Pinball FX3", "section": "PinballFX3", "engine": "Pinball FX3", "file": game.id, "note": ""})
		library.games.append(game)
	library.games.sort_custom(Library.before)
	library.settings = {"PinballFX3": {"executable": "Fixture.exe", "parameters": "[TABLEFILE]"}}
	var art := Art.new()
	art.folder = "/nowhere"
	main = Harness.new()
	app = App.new()
	app.library = library
	app.art = art
	app.store = Store.new(folder.get_current_dir().path_join("favourites.cfg"))
	app.can_play = true
	app.play.connect(main._play)
	app.leave.connect(main._ask_for_pinballx)
	app.shutdown.connect(main._ask_for_shutdown)
	app.sheet.ask = main._refusal
	app.heard.connect(func(event): heard.append(event))
	app.says.connect(func(rows): said.append(" ".join(rows)))
	glass = Glass.new()
	glass.art = art
	app.lit.connect(glass.show_table)
	main.library = library
	main.app = app
	main.glass = glass
	main.settings = Settings.new(folder.get_current_dir().path_join("settings.cfg"))
	main.prepare = Prepare.new(folder.get_current_dir().path_join("pictures"), Media.new("/nowhere", library.titles))
	main.runner = Starter.new()
	root.add_child(app)
	root.add_child(main)
	await process_frame
	# From here on the test alone moves the time on.
	for part: Node in [main, app, app.wall, app.sheet, app.ball, glass]:
		part.set_process(false)
	app.show_view(Views.LETTERS)
	app.settle()
	_wall()
	_typed()
	_start()
	await _launch()
	await _launch_and_plunger()
	_trackball()
	_controller()
	_plunger()
	_rest()
	_runner()
	await _empty(folder.get_current_dir().path_join("pinballx"))
	root.remove_child(main)
	main.sound.free()
	main.free()
	glass.free()
	root.remove_child(app)
	app.free()
	_remove(folder.get_current_dir())
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


func _remove(path: String) -> void:
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	for inner in DirAccess.get_directories_at(path):
		_remove(path.path_join(inner))
	DirAccess.remove_absolute(path)


## Flippers, Tilt, arrows, Tab and Exit on the wall.
func _wall() -> void:
	same([app.wall.cells.size(), app.wall.current().title], [6, "Fish Tales"], "six tables, the first one lit")
	main._input(key(KEY_SHIFT, true, KEY_LOCATION_RIGHT))
	same(app._held, 1, "the right flipper is held")
	main._input(key(KEY_SHIFT, false, KEY_LOCATION_RIGHT))
	same([app.wall.current().title, app._held], ["Getaway", 0], "and let go: one table on")
	tap(KEY_SHIFT, KEY_LOCATION_LEFT)
	same(app.wall.current().title, "Fish Tales", "the left flipper goes back")
	var before := [app.view, app.wall.section(), app.wall.index]
	main._input(key(KEY_ALT, true, KEY_LOCATION_LEFT))
	same([app._held, app._by_section], [1, true], "Alt is the right Tilt and is held")
	main._input(key(KEY_ALT, false, KEY_LOCATION_LEFT))
	same(app._held, 0, "and let go")
	check([app.view, app.wall.section(), app.wall.index] != before, "right Tilt leaves the place")
	# The ordinary mistake, one section too far, and its correction.
	tap(KEY_CTRL, KEY_LOCATION_LEFT)
	same([app.view, app.wall.section(), app.wall.index], before, "left Tilt brings the same table back")
	app.wall.select(app.wall.cells.size() - 1)
	tap(KEY_SHIFT, KEY_LOCATION_RIGHT)
	same(app.wall.index, 0, "a single press goes round")
	tap(KEY_DOWN)
	same(app.wall.current().title, "Getaway", "down goes one letter down, for every letter is a row")
	tap(KEY_UP)
	same(app.wall.current().title, "Fish Tales", "up one row")
	tap(KEY_RIGHT)
	same(app.wall.current().title, "Fish Tales", "and a trackball rolled sideways stays in a row of one")
	# My tables has rows of four.
	app.show_view(Views.MINE)
	same([app.wall.sections.size(), app.wall.current().title], [1, "Fish Tales"], "one section of tables that nobody has played")
	tap(KEY_RIGHT)
	same(app.wall.index, 1, "the right arrow slides right")
	tap(KEY_LEFT)
	same(app.wall.index, 0, "and the left one back")
	tap(KEY_DOWN)
	same(app.wall.index, 4, "down goes one row down")
	tap(KEY_UP)
	same(app.wall.index, 0, "up one row")
	tap(KEY_TAB)
	same(app.wall.index, 1, "Tab steps forward")
	tap(KEY_BACKSPACE)
	same(app.wall.index, 0, "and Backspace back")
	app.wall.select(app.wall.cells.size() - 1)
	tap(KEY_TAB)
	same(app.wall.index, app.wall.cells.size() - 1, "Tab stops at the last table")
	app.wall.select(0)
	tap(KEY_BACKSPACE)
	same(app.wall.index, 0, "and Backspace at the first")
	tap(KEY_TAB)
	same(app.wall.index, 1, "Tab again")
	tap(KEY_BACKSPACE)
	same(app.wall.index, 0, "and back once more")
	# While Shift is a flipper, a Tab pressed with it does not step.
	main._input(key(KEY_TAB, true, KEY_LOCATION_UNSPECIFIED, false, true))
	main._input(key(KEY_TAB, false, KEY_LOCATION_UNSPECIFIED, false, true))
	same(app.wall.index, 0, "Shift+Tab is suppressed")
	# On an attached keyboard Shift can be left to the system.
	main.settings.write("input", "shift_flippers", false)
	main._apply_settings()
	app.wall.select(1)
	tap(KEY_SHIFT, KEY_LOCATION_RIGHT)
	same(app.wall.index, 1, "then Shift moves nothing")
	main._input(key(KEY_TAB, true, KEY_LOCATION_UNSPECIFIED, false, true))
	main._input(key(KEY_TAB, false, KEY_LOCATION_UNSPECIFIED, false, true))
	same(app.wall.index, 0, "and Shift+Tab goes back")
	main.settings.write("input", "shift_flippers", true)
	main._apply_settings()
	app.wall.select(0)
	app.settle()
	tap(KEY_Q)
	check(app.leaving.visible, "Exit on the wall opens Cabinet")
	tap(KEY_Q)
	check(not app.leaving.visible, "and again it closes Cabinet")
	same(app.wall.index, 0, "at the same table")


## Letters on an attached keyboard.
func _typed() -> void:
	app.wall.select(0)
	tap(KEY_W)
	same([app.wall.current().title, app.console.find], ["Whirlwind", "W"], "a letter jumps to a title")
	var control := key(KEY_T, true)
	control.ctrl_pressed = true
	main._input(control)
	same(app.wall.current().title, "Whirlwind", "Ctrl and a letter is no search")
	main._input(key(KEY_M, true, KEY_LOCATION_UNSPECIFIED, true))
	same(app.wall.current().title, "Whirlwind", "and a repeated key is none")
	# A wrong letter is corrected by the right one.
	tap(KEY_F)
	same([app.wall.current().title, app.console.find], ["Fish Tales", "F"], "a wrong letter is corrected by the next one")
	tap(KEY_ESCAPE)
	same([app.console.find, app.leaving.visible], ["", false], "Escape clears the search and nothing else")
	tap(KEY_Q)
	check(app.leaving.visible, "Q is Exit, with a search or without")
	tap(KEY_ESCAPE)
	check(not app.leaving.visible, "and closes Cabinet")
	main._input(key(KEY_F1, true))
	same(app.wall.current().title, "Fish Tales", "a key that is nothing does nothing")


## Every key that is Start opens the lit table, and Exit closes it again.
func _start() -> void:
	app.wall.select(0)
	for code in [KEY_1, KEY_KP_1, KEY_ENTER, KEY_KP_ENTER]:
		var called := OS.get_keycode_string(code)
		tap(code)
		same([app.sheet.is_open(), app.wall.current().title], [true, "Fish Tales"], called + " opens the table")
		tap(KEY_Q)
		same([app.sheet.is_open(), app.leaving.visible], [false, false], "and Exit closes it after " + called)


## Launch as a button and as the plunger.
func _launch() -> void:
	app.show_view(Views.LETTERS)
	var view: int = app.view
	main._input(key(KEY_SPACE, true))
	same([app.view, app.console.pressed], [view, true], "Launch waits until it is let go")
	main._launch_at = Time.get_ticks_msec()
	main._input(key(KEY_SPACE, false))
	same([app.view, app.console.pressed], [Views.DECADES, false], "a tap changes the order")
	view = app.view
	# Half a second is taken off the press, as if it had been held. The clock of the program has to
	# have run that long first, or the time of the press would lie before it began.
	while Time.get_ticks_msec() < Main.HOLD_LAUNCH + 200:
		await process_frame
	main._input(key(KEY_SPACE, true))
	main._launch_at -= Main.HOLD_LAUNCH + 100
	main._hold_launch()
	check(app.is_pulled(), "holding it pulls")
	main._input(key(KEY_SPACE, false))
	same([app.ball.flying, app.view], [true, view], "letting go shoots, and the order stays")
	main._act("right")
	check(not app.ball.flying, "any press ends the flight")
	same([Main._launch_pull(0), Main._launch_pull(Main.HOLD_LAUNCH), Main._launch_pull(Main.FULL_LAUNCH), Main._launch_pull(9000)],
		[Plunger.SLACK, Plunger.SLACK, 1.0, 1.0], "the pull begins at half a second and is whole at one and a half")
	check(absf(Main._launch_pull(1000) - 0.56) < 0.001, "and grows evenly in between")


## Launch and the real plunger together. The plunger wins, whichever came first, and Launch does
## nothing until it is home again.
func _launch_and_plunger() -> void:
	# As in _launch(), no press may lie before the program began.
	while Time.get_ticks_msec() < Main.FULL_LAUNCH + 200:
		await process_frame
	main._plunger_available(true)
	app.show_view(Views.LETTERS)
	app.settle()
	var view: int = app.view
	# Launch first, then the plunger.
	main._launch(true)
	_held(1200)
	check(app.console.pull > 0.5, "a held Launch pulls while the plunger is at rest")
	var clock := _moved(10000, [0.2, 0.7])
	same([app.console.pull, main._launch_at, app.console.pressed], [0.7, -1, false], "the plunger takes over from a held Launch")
	_held(1300)
	same(app.console.pull, 0.7, "the plates do not jump to where Launch was")
	# Eased back slowly, which is a change of mind.
	clock = _moved(clock, [0.64, 0.58, 0.52, 0.46, 0.4, 0.34, 0.28, 0.22, 0.16, 0.1, 0.04])
	same([app.is_pulled(), app.ball.flying], [false, false], "easing the plunger back ends the pull")
	_held(1500)
	check(not app.is_pulled(), "Launch, still held, does not pull again")
	main._launch(false)
	same([app.ball.flying, app.view], [false, view], "and letting it go neither shoots nor changes the order")
	# The plunger first, then Launch: held, and as a tap.
	for ms in [1200, 0]:
		var how := "a held Launch" if ms else "a tap on Launch"
		clock = _moved(clock + 3000, [0.2, 0.7])
		main._launch(true)
		_held(ms)
		same([app.console.pull, app.console.pressed], [0.7, false], how + " does not move a pulled plunger")
		main._launch(false)
		same([app.console.pull, app.ball.flying, app.view], [0.7, false, view], how + " neither shoots, cancels the pull nor changes the order")
		clock = _moved(clock + 300, [0.7])
		main._plunge(main._plunger.move(0.0, clock + 20))
		check(app.ball.flying, "after %s the plunger still shoots when it is let go" % how)
		app.act("launch")
		same([app.ball.flying, app.view], [false, view], "Launch ends the flight and nothing else")
	# On an open table the plunger pulls nothing, so Launch keeps its own job there.
	app.act("start")
	clock = _moved(clock + 3000, [0.2, 0.7])
	main._launch(true)
	main._launch(false)
	check(app.sheet.reading, "Launch opens Details while the plunger is pulled")
	app.act("exit")
	app.act("exit")
	_moved(clock, [0.64, 0.58, 0.52, 0.46, 0.4, 0.34, 0.28, 0.22, 0.16, 0.1, 0.04])
	check(not app.sheet.is_open() and not app.is_pulled(), "back on the wall with nothing pulled")
	# Another program was in front in the meantime. Launch works again at once.
	_moved(clock + 5000, [0.2, 0.7])
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	main._launch(true)
	_held(1200)
	check(app.is_pulled(), "after the focus came back a held Launch pulls")
	main._launch(false)
	check(app.ball.flying, "and shoots")
	app.act("launch")
	main._plunger = Plunger.new()


## Makes Launch as old as if it had been held for so long. A Launch that was forgotten stays so.
func _held(ms: int) -> void:
	if main._launch_at >= 0:
		main._launch_at = Time.get_ticks_msec() - ms
	main._hold_launch()


## Reports positions of the plunger, a tenth of a second apart. Returns the time of the last one.
func _moved(clock: int, positions: Array) -> int:
	for at: float in positions:
		clock += 100
		main._plunge(main._plunger.move(at, clock))
	return clock


## The spinner and the trackball, which Windows shows as one mouse.
func _trackball() -> void:
	app.show_view(Views.MINE)
	app.wall.select(0)
	app.settle()
	main._turn(Vector2(45, 0))
	same(app.wall.index, 0, "a pointer that is not caught does nothing")
	main._roll = Vector2.ZERO
	main._way = Vector2.ZERO
	turn(Vector2(30, 0))
	same(app.wall.index, 0, "half a turn is nothing yet")
	turn(Vector2(30, 0))
	same(app.wall.index, 1, "a turn is one table")
	# At the end of a row the spinner goes on and the trackball stays.
	app.wall.select(3)
	main._roll = Vector2.ZERO
	main._way = Vector2.ZERO
	turn(Vector2(30, 1))
	turn(Vector2(30, 1))
	same(app.wall.index, 3, "a trackball stops at the end of its row")
	main._roll = Vector2.ZERO
	main._way = Vector2.ZERO
	turn(Vector2(30, 0))
	turn(Vector2(30, 0))
	same(app.wall.index, 4, "a spinner goes on in the next row")
	main._roll = Vector2.ZERO
	turn(Vector2(0, -60))
	same(app.wall.cells[app.wall.index].row, 0, "up one row")
	main._roll = Vector2.ZERO
	turn(Vector2(0, 60))
	same(app.wall.cells[app.wall.index].row, 1, "down one row")
	var at: int = app.wall.index
	main._roll = Vector2(30, 0)
	main._rolled_at = Time.get_ticks_msec() - 1000
	main._rolled(Vector2(30, 0), true)
	same(app.wall.index, at, "after a rest the turn starts from nothing")
	# On an open table a spin takes the next action, and a trackball stays in the row.
	app.act("start")
	same(app.sheet.choice, 0, "Play is chosen")
	main._roll = Vector2.ZERO
	main._way = Vector2.ZERO
	turn(Vector2(45, 0))
	same(app.sheet.choice, 1, "a spin chooses the next action")
	app.act("exit")
	app.act("start")
	main._roll = Vector2.ZERO
	main._way = Vector2.ZERO
	turn(Vector2(45, 2))
	same(app.sheet.choice, 0, "a trackball rolled sideways stays with Play")
	app.act("exit")


## Start on the plunger's controller. Worn contacts open again while the button is held.
func _controller() -> void:
	app.wall.select(0)
	for pressed in [true, false, true, false, true]:
		main._controller_start(pressed)
	check(app.sheet.is_open(), "a flickering press opens once")
	main._start_moved = Time.get_ticks_msec()
	main._controller_start(false)
	main._start_moved = Time.get_ticks_msec()
	main._controller_start(true)
	same([app.sheet.is_open(), app.sheet.busy], [true, ""], "and the bouncing does nothing")
	app.act("exit")
	main._start_moved -= 100
	main._controller_start(false)
	main._start_moved -= 100
	main._controller_start(true)
	check(app.sheet.is_open(), "a fresh press opens again")
	app.act("exit")


## What the plunger reports: a pull, a shot and a change of mind.
func _plunger() -> void:
	main._plunger_available(true)
	main._plunger.pull = 0.6
	main._plunge(Plunger.PULL)
	check(app.is_pulled(), "a pull")
	main._plunge(Plunger.EASED)
	check(not app.is_pulled(), "eased back: a change of mind")
	main._plunger.pull = 0.9
	main._plunger.held = 0.9
	main._plunge(Plunger.PULL)
	main._plunge(Plunger.SHOT)
	check(app.ball.flying, "let go: a shot")
	app.ball._process(Ball.DOWN)
	check(not app.ball.flying, "it lands")
	app.pull(0.7)
	main._plunger_available(false)
	same([app.is_pulled(), app.console.has_plunger], [false, false], "losing the controller cancels the pull")
	main._plunger_available(true)
	same(app.console.has_plunger, true, "and finds it again")


## Asleep, and showing another table.
func _rest() -> void:
	glass.asleep = true
	glass.clock = "2147"
	main._plunger.pull = 0.8
	main._plunge(Plunger.PULL)
	same([glass.asleep, glass.clock, app.is_pulled()], [false, "", false], "a pull only wakes the cabinet")
	check(main._plunger._ignoring, "and does not count")
	glass.asleep = true
	tap(KEY_1)
	same([glass.asleep, app.sheet.is_open()], [false, false], "Start only wakes")
	app.wall.select(0)
	app.act("start")
	app.sheet.idle = true
	tap(KEY_1)
	same([app.sheet.is_open(), app.sheet.idle, app.sheet.busy], [true, false, ""], "Start keeps the table that is shown and does not play it")
	app.sheet.idle = true
	tap(KEY_RIGHT)
	same([app.sheet.is_open(), app.wall.index], [false, 0], "another control gives the wall back where it was")
	# While a game runs every button belongs to the game.
	app.act("start")
	main._game_open = true
	tap(KEY_1)
	tap(KEY_Q)
	same([main._act("exit"), app.sheet.is_open(), app.leaving.visible], [false, true, false], "no button reaches the menu")
	main._game_open = false
	app.act("exit")


## What the runner says, and what the player hears of it.
func _runner() -> void:
	app.show_view(Views.LETTERS, app._by_id("fishtales"))
	app.act("start")
	tap(KEY_1)
	same([main._game_open, app.sheet.busy], [true, "Starting"], "Start twice plays")
	var starter := main.runner as Starter
	same(starter.lines, PackedStringArray(["play\texe=Fixture.exe\targs=fishtales\tdir=\tstart=13"]), "one line for the runner, with Enter to start a game of Pinball FX")
	for step in [["playing", "Playing"], ["closing", "Closing"]]:
		main._on_runner(PackedStringArray([step[0]]))
		same(app.sheet.busy, step[1], "the runner says " + step[0])
	var game: Game = app.wall.current()
	main._on_runner(PackedStringArray(["ended", "120", "left"]))
	same([main._game_open, app.sheet.after, app.sheet.problem, said[-1]], [false, 2, "", "GAME OVER"], "a game of two minutes is over")
	check("over" in heard, "and it sounds")
	tap(KEY_Q)
	check(app.sheet.is_open(), "the button that ended the game does not close the table at once")
	main._exit_after = 0  # A second and a half have passed.
	tap(KEY_Q)
	check(not app.sheet.is_open(), "a moment later it does")
	# What did not go well.
	var version: Dictionary = game.versions[0]
	for step in [["never", "Game did not open. Press Start to retry."], ["stuck", "Game still open. Restart the PC if it stays on screen."], ["left", ""]]:
		app.act("start")
		main._game_open = true
		main._version = version
		main._on_runner(PackedStringArray(["ended", "0", step[0]]))
		same([main._game_open, app.sheet.after, app.sheet.problem], [false, 0, step[1]], "the runner says " + step[0])
		app.act("exit")
	same(said[-1], "", "without a game the backglass says nothing")
	main._exit_after = 0  # Each ending makes Exit wait again.
	app.act("start")
	main._game_open = true
	main._version = version
	main._on_runner(PackedStringArray(["ended", "0", "missing 2"]))
	same([main._missing.size(), app.sheet.refusal, app.sheet.choices()[0].lines[0]], [1, "Program missing. Choose another table.", "Back to the wall"], "a program that is gone")
	app.act("start")
	check(not app.sheet.is_open(), "Start twice does no harm there")
	main._missing.clear()
	app.forget_refusals()
	# Without the runner nothing can start, and the table says so.
	app.act("start")
	main._on_runner(PackedStringArray(["lost"]))
	same([app.can_play, main._no_play], [false, "Game starter stopped. Restart Inlane."], "the runner is gone")
	same(app.sheet.choices()[0].lines, ["Back to the wall"], "and Start can only go back")
	tap(KEY_1)
	check(not app.sheet.is_open() and not main._game_open, "Start after the loss is safe")
	main._no_play = ""
	app.can_play = true
	app.forget_refusals()
	# Leaving and shutting down go through the runner, and a refusal returns to Stay here.
	main._exit_after = 0
	starter.lines.clear()
	for code in [KEY_Q, KEY_RIGHT, KEY_1]:
		tap(code)
	same([app.leaving.waiting, starter.lines], [true, PackedStringArray(["pinballx"])], "Go to PinballX asks the runner")
	main._on_runner(PackedStringArray(["pinballx", "failed"]))
	same([app.leaving.waiting, app.leaving.choice, app.leaving.problem], [false, app.Leave.STAY, "PinballX did not open. Try once more, or press Exit to stay here."], "PinballX did not open")
	tap(KEY_Q)
	starter.lines.clear()
	for code in [KEY_Q, KEY_RIGHT, KEY_RIGHT, KEY_RIGHT, KEY_RIGHT, KEY_1, KEY_RIGHT, KEY_1]:
		tap(code)
	same([app.leaving.waiting, app.leaving.choice], [true, app.Leave.SHUT_DOWN], "only a right from Cancel and a fresh Start reaches the shutdown")
	same(starter.lines, PackedStringArray(["shutdown"]), "and asks the runner once")
	main._on_runner(PackedStringArray(["shutdown", "failed"]))
	same([app.leaving.waiting, app.leaving.choice, app.leaving.problem], [false, app.Leave.STAY, "The PC is still on. Try again or press Exit to stay here."], "Windows refused")
	tap(KEY_Q)
	check(not app.leaving.visible, "back on the wall")
	main._on_runner(PackedStringArray(["took", "failed"]))
	same([main._no_play, app.can_play], ["PinballX is still open. Restart the PC.", false], "two menus at once leave no room for a game")
	main._no_play = ""
	app.can_play = true
	app.forget_refusals()


## Without a table Start reads the lists again, by button and by screen reader, and Exit still leaves.
func _empty(pinballx: String) -> void:
	var list := pinballx.path_join("Databases/Visual Pinball/Visual Pinball.xml")
	_write(pinballx.path_join("Config/PinballX.ini"), "[VisualPinball]\nEnabled=True\n")
	_write(list, "<menu></menu>")
	_write(pinballx.path_join("notes.cfg"), "[Taxi]\ntext=\"Mind the ramp.\"\n")
	main._pinballx = pinballx
	main.notes = Notes.new(main.library.titles, pinballx.path_join("notes.cfg"))
	main.library.open(pinballx, "")
	app.load_library()
	check(app.problem != "" and not app.wall.visible, "no tables: the empty screen")
	var access := Access.new()
	root.add_child(access)
	access.watch(app, main._act)
	access.set_process(false)
	var revision: int = main.library.revision
	for large in [false, true]:
		var size := "200 %" if large else "100 %"
		app.set_large(large)
		access.sync()
		same(access.buttons.map(func(button): return button.accessibility_name), ["Start tries again", "Exit"], "a screen reader finds both commands at " + size)
		if access.buttons.size() == 2:
			var boxes := access.buttons.map(func(button): return button.get_rect())
			check(not boxes[0].intersects(boxes[1]), "each at its own place at " + size)
			if not large:
				for i in 2:
					var command: Dictionary = app.empty_commands()[i]
					var middle := Vector2(command.x + Look.key_width(command.key) / 2, App.SIZE.y - App.CONSOLE + Console.TITLE_Y)
					check(boxes[i].has_point(app.get_global_transform_with_canvas() * middle), "and over the %s that is drawn" % command.key)
			access.buttons[1].pressed.emit()
			same([app.leaving.visible, main.library.revision], [true, revision], "its Exit opens Cabinet at " + size)
		tap(KEY_1)
		same([app.leaving.visible, main.library.revision], [false, revision], "Start in Cabinet stays here and reads nothing at " + size)
	app.set_large(false)
	access.sync()
	access.buttons[0].pressed.emit()
	same([app.problem != "", main.library.revision, main._planning], [true, revision + 1, -1], "its Start reads the lists once, and there is still nothing")
	_write(list, "<menu><game name=\"taxi\"><description>Taxi (Williams 1988)</description><manufacturer>Williams</manufacturer><year>1988</year><enabled>True</enabled></game></menu>")
	tap(KEY_1)
	same([app.problem, app.wall.visible, main.library.games.size()], ["", true, 1], "with a table in the lists Start brings the wall")
	same([app.wall.current().title, app.wall.current().has_note, app.sheet.is_open()], ["Taxi", true, false], "with the owner's note, and opens nothing yet")
	await process_frame
	check(main._planning >= 0, "and its pictures are looked for")
	main._finish_planning()
	tap(KEY_1)
	same([app.sheet.is_open(), main.library.revision], [true, revision + 2], "the next Start opens the table")
	app.act("exit")
	access.free()
