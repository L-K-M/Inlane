extends SceneTree
## The order for video games: godot --headless --path . -s tests/arcade.gd

const App := preload("res://src/app.gd")
const Art := preload("res://src/art.gd")
const Console := preload("res://src/console.gd")
const Game := preload("res://src/game.gd")
const History := preload("res://src/history.gd")
const Library := preload("res://src/library.gd")
const Store := preload("res://src/store.gd")
const Views := preload("res://src/views.gd")
var checks := 0
var failures := 0


func _same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])


func _initialize() -> void:
	_run.call_deferred()


func _game(title: String, arcade: bool, played := 0) -> Game:
	var game := Game.new()
	game.id = title.to_lower()
	game.title = title
	game.sort_key = title.to_lower()
	game.letter = title.left(1).to_upper()
	game.kind = Game.ARCADE if arcade else "solid state"
	game.year = 1982
	game.maker = "Williams"
	game.last_played = played
	game.versions.append({"system": "MAME" if arcade else "VPX", "section": "S", "engine": "E", "file": title, "note": ""})
	return game


func _names(sections: Array[Dictionary]) -> Array:
	return sections.map(func(section): return section.name)


func _run() -> void:
	var tables: Array[Game] = [_game("Firepower", false, 9), _game("Pharaoh", false)]
	_same(Views.offered(tables).has(Views.ARCADE), false, "no video games, no order for them")
	var few := tables + ([_game("Defender", true, 5), _game("Joust", true), _game("Robotron", true, 7), _game("Sinistar", true)] as Array[Game])
	few.sort_custom(Library.before)
	_same(Views.offered(few), [0, 1, 2, 3, 4, 5] as Array[int], "it follows the others")
	var sections := Views.arrange(Views.ARCADE, few)
	_same(_names(sections), ["Recently played", "All games"], "a few games are one section")
	_same(sections[0].games.map(func(game): return game.title), ["Robotron", "Defender"], "played last comes first")
	_same(sections[1].games.map(func(game): return game.title), ["Defender", "Joust", "Robotron", "Sinistar"], "all of them, in alphabetical order")
	_same(Views.arrange(Views.LETTERS, few).reduce(func(sum, section): return sum + section.games.size(), 0), 6, "they stay in the other orders")
	var many: Array[Game] = []
	for i in 40:
		many.append(_game("ABCDE"[i % 5] + " Game %02d" % i, true))
	many.sort_custom(Library.before)
	_same(_names(Views.arrange(Views.ARCADE, many)), ["A", "B", "C", "D", "E"], "many games have their letters")
	await _on_the_wall(few)
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _on_the_wall(games: Array[Game]) -> void:
	var library := Library.new()
	library.games = games
	var app := App.new()
	app.library = library
	app.art = Art.new()
	app.art.folder = "/nonexistent"
	root.add_child(app.art)
	var folder := DirAccess.create_temp("inlane-arcade")
	app.store = Store.new(folder.get_current_dir().path_join("inlane.cfg"))
	app.history = History.new(folder.get_current_dir().path_join("history.json"))
	app.can_play = true
	root.add_child(app)
	await process_frame
	_same(app.wall._headings.map(func(heading): return heading.word), ["table", "table", "game"], "a mixed section has tables")
	var seen := []
	for i in 6:
		app.act("launch")
		seen.append(app.view)
	_same(seen, [1, 2, 3, 4, 5, 0], "Launch goes through all six orders")
	app.pull(0.9)
	_same([app.console.pull_text(), app._pools.any(func(pool): return pool.any(func(game): return game.is_arcade()))], ["Release to pick a table", false], "elsewhere the plunger picks a table")
	app.pull(0.0)
	app.show_view(Views.ARCADE)
	_same(app.wall._headings.map(func(heading): return heading.word), ["game", "game"], "here are games")
	app.pull(0.9)
	_same([app.console.pull_text(), app._pools.all(func(pool): return pool.all(func(game): return game.is_arcade()))], ["Release to pick a game", true], "here it picks a game")
	_same(app.console.eligible(), "2 eligible games", "and says how many")
	app.shoot(0.9)
	app.act("start")
	_same([app.wall.current().is_arcade(), app.wall.current().last_played], [true, 0], "a full pull lands on a game that nobody has played")
	# After a visit the game is the first one, and the light goes with it.
	var game := app.wall.current()
	app.wall.settle()
	app.act("start")
	app.sheet.busy = "Playing"
	app.played(game.versions[0], 200)
	_same([app.view, app.wall.sections[0].games[0], app.wall.current()], [Views.ARCADE, game, game], "a visit counts at once")
	app.act("exit")
	_same(app._line_up().any(func(candidate): return candidate.is_arcade()), false, "the idle show stays with tables")
	app.sheet.ask = func(_version): return "Gone."
	app.pull(0.9)
	_same([app.console.shots.size(), app.console.pull_text()], [0, "No playable arcade games"], "nothing to pick")
	app.pull(0.0)
	library.games = games.filter(func(candidate): return not candidate.is_arcade())
	library.revision += 1
	app.show_view(Views.MINE)
	_same(app.console.views.size(), 5, "without video games the order goes")
	app.art.queue_free()
	app.free()
