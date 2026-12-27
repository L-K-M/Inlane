extends SceneTree
## The orders of the wall against a plain comparison of every pair:
## godot --headless --path . -s tests/orders.gd

const Game := preload("res://src/game.gd")
const Library := preload("res://src/library.gd")
const Views := preload("res://src/views.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	for amount in [0, 1, 40, 3000]:
		_compare(amount)
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _compare(amount: int) -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = 7
	var games: Array[Game] = []
	for i in amount:
		var game := Game.new()
		# Many share a name, a year and a rating, so that every tie is there.
		game.sort_key = "table %d" % chance.randi_range(0, maxi(1, amount / 4))
		game.id = "%s-%d" % [game.sort_key, i]
		game.year = [0, chance.randi_range(1948, 2026)][int(chance.randf() > 0.1)]
		game.rating = [0.0, chance.randi_range(10, 100) / 10.0][int(chance.randf() > 0.3)]
		game.rating_source = "" if game.rating == 0 else ["IPDB", "PinballX"][chance.randi_range(0, 1)]
		games.append(game)
	games.sort_custom(Library.before)
	var by_rating := games.duplicate()
	by_rating.sort_custom(func(a, b):
		if Views._rank(a) != Views._rank(b):
			return Views._rank(a) < Views._rank(b)
		return a.rating > b.rating if a.rating != b.rating else Library.before(a, b))
	_same(Views.RATINGS, games, by_rating)
	var by_year := games.filter(func(game): return game.year > 0)
	by_year.sort_custom(func(a, b): return a.year < b.year if a.year != b.year else Library.before(a, b))
	_same(Views.DECADES, games, by_year + games.filter(func(game): return game.year == 0))


func _same(view: int, games: Array[Game], wanted: Array) -> void:
	var got := []
	for section in Views.arrange(view, games):
		got.append_array(section.games)
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s with %d tables" % [Views.NAMES[view], games.size()])
