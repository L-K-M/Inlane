extends SceneTree
## Both Tilt buttons at once: godot --headless --path . -s tests/tilt.gd

const Access := preload("res://src/access.gd")
const App := preload("res://src/app.gd")
const Art := preload("res://src/art.gd")
const Game := preload("res://src/game.gd")
const Glass := preload("res://src/glass.gd")
const Library := preload("res://src/library.gd")
const Store := preload("res://src/store.gd")
const Views := preload("res://src/views.gd")
const STEP := 1.0 / 60
var checks := 0
var failures := 0
var app := App.new()
var glass := Glass.new()
var told := []


func _same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var library := Library.new()
	for i in 60:
		var game := Game.new()
		game.id = "table-%d" % i
		game.title = "%s Table %d" % ["ABCDEF"[i % 6], i]
		game.sort_key = game.title.to_lower()
		game.letter = game.title.left(1)
		game.year = 1960 + i
		game.versions.append({"system": "S", "section": "S", "engine": "E", "file": str(i), "note": ""})
		library.games.append(game)
	library.games.sort_custom(Library.before)
	var folder := DirAccess.create_temp("inlane-tilt")
	app.library = library
	app.art = Art.new()
	app.art.folder = "/nonexistent"
	app.store = Store.new(folder.get_current_dir().path_join("inlane.cfg"))
	app.can_play = true
	glass.art = app.art
	app.lit.connect(glass.show_table)
	app.lamps.connect(glass.light)
	app.tilt.connect(glass.tilt)
	app.tilt.connect(func(on): told.append(on))
	for part in [app.art, app, glass]:
		root.add_child(part)
	await process_frame
	# From here on the test alone moves the time on.
	for part: Node in [app, app.wall, app.sheet, glass]:
		part.set_process(false)
	app.show_view(Views.LETTERS)
	app.settle()
	glass.settle()

	_press(-1)
	_press(1)
	var at := app.wall.index
	_pass(0.9)
	_same([app.wall.index, app.tilted, told], [at, false, []], "both hold the wall still, and nothing happens yet")
	_pass(0.6)
	_same([app.tilted, app.console.tilted, glass._is_tilted(), told], [true, true, true, [true]], "TILT")
	_same([app.wall.index, app.wall.dusk < 0.2, app.may_rest()], [at, true, false], "the lamps are out and the wall stands still")
	app.release(1, true)
	_pass(0.3)
	_same([app.tilted, app.console.tilted, glass.tilted, glass._on, told], [false, false, false, true, [true, false]], "letting go of one is enough")
	_same(app.wall.dusk, 1.0, "the light is back")
	_pass(1.0)
	_same(app.wall.index != at, true, "the other button goes on through the sections")
	app.release(-1, true)

	# Shaking on and off must not flash.
	told.clear()
	for i in 20:
		_press(-1)
		_press(1)
		_pass(0.2)
		app.release(1, true)
		app.release(-1, true)
		_pass(0.05)
	_same([told, app.wall.dusk], [[], 1.0], "short presses never touch the lamps")

	_press(-1)
	_press(1)
	_pass(1.2)
	app.type_letter("B")
	_same([app.tilted, app.console.find], [false, "B"], "typing ends a tilt")
	_press(-1)
	_press(1)
	_pass(1.2)
	app.act("start")
	_same([app.tilted, app.sheet.is_open()], [false, true], "any other button ends it and does its work")
	_pass(1.5)
	_same([app.tilted, app.wall.dusk], [false, 1.0], "it needs both buttons again")
	app.hold(-1, true)
	app.hold(1, true)
	_pass(1.5)
	_same(app.tilted, false, "not on an opened table")
	app.let_go()
	app.act("exit")
	_pass(1.0)

	var access := Access.new()
	access.app = app
	_press(-1)
	_press(1)
	_pass(1.2)
	_same(access._layer(), "tilt", "screen readers hear of it")
	app.pull(0.9)
	_pass(0.5)
	_same([app.tilted, glass.tilted, app.is_pulled(), app.wall.dusk], [false, false, true, App.AIMING], "a pull ends it and keeps its own light")
	_same(access._layer(), "pull", "and offers the shots")
	access.free()
	app.pull(0.0)
	_pass(1.0)
	_same(app.wall.dusk, 1.0, "and gives the light back")
	_press(-1)
	_press(1)
	_pass(1.2)
	app.let_go()
	_pass(0.3)
	_same([app.tilted, app.wall.dusk], [false, 1.0], "another window in front ends it")
	for part in [app, glass, app.art]:
		part.queue_free()
	await process_frame
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _press(direction: int) -> void:
	if app.act("next" if direction > 0 else "previous"):
		app.hold(direction, true)


func _pass(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		app._process(STEP)
		app.sheet._process(STEP)
		glass._process(STEP)
