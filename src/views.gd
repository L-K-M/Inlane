extends RefCounted
## The ways to arrange the wall. Each one is a list of named sections. The
## program that runs a table is never one of them.

const Game := preload("res://src/game.gd")
const Library := preload("res://src/library.gd")
const NAMES := ["My tables", "A to Z", "Decades", "Makers", "Ratings", "Arcade"]
enum { MINE, LETTERS, DECADES, MAKERS, RATINGS, ARCADE }
const FAVOURITES := "Favourites"
const RECENTLY := "Recently played"
const ARCADE_SHORTCUT := "Arcade games"
const RECENT := 12
## A letter of the arcade games should fill a row of the wall, otherwise most of it is headings.
const ROW := 4
## Smaller makers share a section at the end.
const SMALLEST_MAKER := 4


## The orders that this library can use. Video games only have their own if there are any.
static func offered(games: Array[Game]) -> Array[int]:
	var views: Array[int] = [MINE, LETTERS, DECADES, MAKERS, RATINGS]
	if games.any(func(game): return game.is_arcade()):
		views.append(ARCADE)
	return views


static func arrange(view: int, games: Array[Game]) -> Array[Dictionary]:
	match view:
		ARCADE:
			return _arcade(games)
		MINE:
			return _mine(games)
		LETTERS:
			return _grouped(games, func(game): return game.letter)
		DECADES:
			return _decades(games)
		MAKERS:
			return _makers(games)
	# One person's stars must not outrank the machines that hundreds of people rated.
	return _grouped(_in_order(games, func(game): return _rank(game) * 100.0 - game.rating), _band)


## The library is in alphabetical order already. Sorting the few different values and keeping that
## order within each one is much faster than comparing every pair of tables again.
static func _in_order(games: Array, value_of: Callable) -> Array[Game]:
	var groups := {}
	for game in games:
		groups.get_or_add(value_of.call(game), []).append(game)
	var values := groups.keys()
	values.sort()
	var sorted: Array[Game] = []
	for value in values:
		sorted.append_array(groups[value])
	return sorted


static func _rank(game: Game) -> int:
	return 2 if game.rating == 0 else int(game.rating_source != "IPDB")


static func _band(game: Game) -> String:
	if game.rating == 0:
		return "Unrated"
	if game.rating_source != "IPDB":
		return "PinballX stars"
	if game.rating >= 9:
		return "9–10"
	if game.rating < 6:
		return "Under 6"
	var whole := floori(game.rating)
	return "%d–%d.9" % [whole, whole]


static func _section(name: String, games: Array) -> Dictionary:
	return {"name": name, "games": games}


static func _played(games: Array) -> Array:
	var played := games.filter(func(game): return game.last_played > 0)
	# Keep library order when several tables have the same play time.
	return _in_order(played, func(game): return -game.last_played)


## Video games only. The ones played last come first and are in their place in the alphabet too.
static func _arcade(games: Array[Game]) -> Array[Dictionary]:
	var arcade := games.filter(func(game): return game.is_arcade())
	var sections: Array[Dictionary] = []
	var played := _played(arcade)
	if not played.is_empty():
		sections.append(_section(RECENTLY, played.slice(0, RECENT)))
	var letters := _grouped(arcade, func(game): return game.letter)
	if arcade.size() >= letters.size() * ROW:
		sections.append_array(letters)
	else:
		sections.append(_section("All games", arcade))
	return sections


static func _mine(games: Array[Game]) -> Array[Dictionary]:
	var played := _played(games)
	var sections: Array[Dictionary] = [
		_section(FAVOURITES, games.filter(func(game): return game.favourite)),
		_section(RECENTLY, played.slice(0, RECENT)),
		_section("Played earlier", played.slice(RECENT)),
		_section("Never played", games.filter(func(game): return game.last_played == 0)),
	]
	# Like Favourites, this is a shortcut to the very same machines. On a
	# mixed cabinet one left Tilt from the first section wraps straight here.
	var arcade := games.filter(func(game): return game.is_arcade())
	if not arcade.is_empty() and arcade.size() < games.size():
		sections.append(_section(ARCADE_SHORTCUT, arcade))
	return sections.filter(func(section): return not section.games.is_empty())


static func _grouped(games: Array, name_of: Callable) -> Array[Dictionary]:
	var sections: Array[Dictionary] = []
	var by_name := {}
	for game in games:
		var name: String = name_of.call(game)
		if name not in by_name:
			by_name[name] = _section(name, [])
			sections.append(by_name[name])
		by_name[name].games.append(game)
	return sections


static func _decades(games: Array[Game]) -> Array[Dictionary]:
	var dated := games.filter(func(game): return game.year > 0)
	var sections := _grouped(_in_order(dated, func(game): return game.year), decade_name)
	var undated := games.filter(func(game): return game.year == 0)
	if not undated.is_empty():
		sections.append(_section("Unknown", undated))
	return sections


static func decade_name(game: Game) -> String:
	return "%ds" % game.decade() if game.year else "Unknown"


static func _makers(games: Array[Game]) -> Array[Dictionary]:
	var all := _grouped(games, func(game): return game.maker)
	var large: Array[Dictionary] = []
	var rest: Array[Game] = []
	for section in all:
		if section.games.size() >= SMALLEST_MAKER and section.name:
			large.append(section)
		else:
			rest.append_array(section.games)
	large.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0)
	rest.sort_custom(
		func(a, b):
			if (a.maker == "") != (b.maker == ""):
				return b.maker == ""
			var order: int = a.maker.naturalnocasecmp_to(b.maker)
			return order < 0 if order != 0 else Library.before(a, b)
	)
	if not rest.is_empty():
		large.append(_section("Others", rest))
	return large

## Build once from merged machines. Within Others the section alone says nothing
## about whether two machines share a maker. Keep each exact maker's wall order.
static func peers(games: Array[Game]) -> Dictionary:
	var result := {}
	for view in [MAKERS, DECADES]:
		var groups := {}
		for section in arrange(view, games):
			for game: Game in section.games:
				var key := game.maker.strip_edges().to_lower() if view == MAKERS else decade_name(game) if game.year else ""
				if key:
					groups.get_or_add(key, {})[game.id] = true
		for group: Dictionary in groups.values():
			if group.size() < 2:
				continue
			var ids := group.keys()
			for i in ids.size():
				result.get_or_add(ids[i], {})[view] = ids[(i + 1) % ids.size()]
	return result
