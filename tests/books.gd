extends SceneTree
## The bookkeeping on the backglass: godot --headless --path . -s tests/books.gd

const Art := preload("res://src/art.gd")
const Books := preload("res://src/books.gd")
const Game := preload("res://src/game.gd")
const Glass := preload("res://src/glass.gd")
var checks := 0
var failures := 0


func _same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])


func _initialize() -> void:
	_totals()
	_door()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _game(title: String, starts := 0, seconds := 0, kind := "solid state") -> Game:
	var game := Game.new()
	game.id = title
	game.title = title
	game.sort_key = title.to_lower()
	game.starts = starts
	game.seconds = seconds
	game.last_played = 100 if starts else 0
	game.kind = kind
	return game


func _totals() -> void:
	var games := [_game("B", 2, 600), _game("A", 1, 600), _game("C"), _game("Old", 3), _game("Maze", 4, 9000, "arcade game")]
	var books := Books.new(games)
	_same([books.starts, books.seconds, books.tried, books.tables], [10, 10200, 3, 4], "all games count, and tables are tables")
	_same(books.longest.map(func(game): return game.title), ["Maze", "A", "B"], "the longest first, ties by name, none without a time")
	_same(books.summary(), "10 games · 2 h 50 min · 3 of 4 tables tried", "spoken and single-screen totals")
	_same([books.year, books.maker], [10, "games played"], "the reels count the games")
	_same(Books.new([_game("A", 1, 60)]).maker, "game played", "one game")
	books = Books.new([_game("A", 12345, 60)])
	_same([books.year, books.maker], [0, "12,345 games played"], "more than the reels can show")
	var many := []
	for i in 9:
		many.append(_game(str(i), 1, 100 + i))
	_same(Books.new(many).longest.size(), 5, "five are enough")
	_same([20, 3540, 3600, 7260, 359940, 360000, 5000000].map(Books.time), ["1 min", "59 min", "1 h", "2 h 1 min", "99 h 59 min", "100 h", "1,389 h"], "lengths")


func _door() -> void:
	var glass := Glass.new()
	glass.art = Art.new()
	var one := _game("One", 3, 600)
	var two := _game("Two")
	glass.count = func(): return Books.new([one, two])
	glass.show_table(one)
	glass.settle()
	glass.door(true)
	_wait(glass, 0.5)
	_same(glass._game, one, "not at once")
	_wait(glass, 0.8)
	_same([glass._game is Books, glass._reels[3]], [true, 3.0], "then the bookkeeping")
	glass.show_table(two)
	_wait(glass, 1.0)
	_same(glass._game is Books, true, "it stays while the menu is open")
	glass.door(false)
	_wait(glass, 1.0)
	_same(glass._game, two, "and the table of the wall comes back")
	for i in 20:
		glass.door(true)
		_wait(glass, 0.2)
		glass.door(false)
		_wait(glass, 0.1)
		_same([glass._game, glass._warm[0]], [two, 1.0], "hammering Exit does not touch the lamps")
	one.starts = 0
	glass.door(true)
	_wait(glass, 2.0)
	_same(glass._game, two, "nothing played, nothing to read")
	glass.art.free()
	glass.free()


func _wait(glass: Glass, seconds: float) -> void:
	for i in roundi(seconds * 60):
		glass._process(1.0 / 60)
