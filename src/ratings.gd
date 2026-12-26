extends RefCounted
## IPDB rates the machine. PinballX can also have stars for individual versions.

const Game := preload("res://src/game.gd")
const Titles := preload("res://src/titles.gd")
const EXTRA := "user://ipdb.txt"

var _titles: Titles
var _machines := {}


func _init(titles: Titles) -> void:
	_titles = titles


## PinballX's IPDB List.txt has title, maker, year, type, IPDB number and
## fun rating. A more precise local list can replace scores by IPDB number.
func read(text: String) -> void:
	for line in text.split("\n", false):
		var fields := line.strip_edges().split("|||")
		if fields.size() != 6 or not fields[2].is_valid_int() or not fields[4].is_valid_int():
			continue
		if not fields[5].is_valid_float():
			continue
		var score := fields[5].to_float()
		var year := fields[2].to_int()
		var key := _titles.key(fields[0])
		if score <= 0 or score > 10 or year <= 0 or key.is_empty() or fields[1].is_empty():
			continue
		var at := "%s-%d" % [key, year]
		var matches: Dictionary = _machines.get_or_add(at, {})
		matches[fields[4]] = {"maker": _titles.fix_maker(fields[1]), "score": score}


func apply(game: Game) -> void:
	if game.maker and game.year and game.kind != "arcade game":
		var at := "%s-%d" % [_titles.key(game.title), game.year]
		var matches: Array = _machines.get(at, {}).values().filter(
			func(item): return _titles.same_maker(item.maker, game.maker, game.year)
		)
		# Don't guess between two editions with the same name.
		if matches.size() == 1:
			game.rating = snappedf(matches[0].score, 0.1)
			game.rating_source = "IPDB"
			return
	var stars := 0
	var count := 0
	for version in game.versions:
		var value: String = version.get("rating", "")
		if value.is_valid_int() and value.to_int() in range(1, 6):
			stars += value.to_int()
			count += 1
	if count:
		game.rating = snappedf(2.0 * stars / count, 0.1)
		game.rating_source = "PinballX"
