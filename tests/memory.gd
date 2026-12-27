extends SceneTree
## Which pictures stay in memory: godot --headless --path . -s tests/memory.gd

const Art := preload("res://src/art.gd")
const Game := preload("res://src/game.gd")
const Prepare := preload("res://src/prepare.gd")
const TABLES := 30
var checks := 0
var failures := 0
var art := Art.new()


func _initialize() -> void:
	_run.call_deferred()


func _same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])


## Asks for pictures like the wall does, and waits until they are there.
func _show(games: Array, sizes := ["tile", "mark"]) -> bool:
	for i in 500:
		var there := true
		for game: Game in games:
			for size in sizes:
				there = art.texture(game, size) != null and there
		await process_frame
		if there:
			return true
	return false


func _names(size: String) -> int:
	return art._ready_ones.keys().filter(func(name): return name.ends_with(Art.FILES[size])).size()


func _run() -> void:
	art.folder = OS.get_cache_dir().path_join("inlane-memory-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(art.folder)
	var picture := Image.create_empty(24, 36, false, Image.FORMAT_RGBA8)
	picture.fill(Color.CORAL)
	var games: Array[Game] = []
	for i in TABLES:
		var game := Game.new()
		game.id = "table-%d" % i
		games.append(game)
		for size: String in ["tile", "full", "glass"]:
			picture.save_jpg(art.folder.path_join(Prepare.file_id(game) + Art.FILES[size]))
		picture.save_webp(art.folder.path_join(Prepare.file_id(game) + Art.FILES.mark))
	root.add_child(art)
	art.keep_small = 24
	for at in range(0, TABLES, 2):
		_same(await _show(games.slice(at, at + 4)), true, "tables %d and on are there" % at)
		_same(art._small.size() <= art.keep_small, true, "%d small pictures are not too many" % art._small.size())
	_same(games.slice(-4).all(func(game): return art._ready_ones.has(Prepare.file_id(game) + Art.FILES.tile)), true, "what is on the screen stays")
	_same(art._shadows.size(), _names("mark"), "a shadow goes with its logo")
	_same([art._ready_ones.has(Prepare.file_id(games[0]) + Art.FILES.tile), await _show([games[0]])], [false, true], "an old one is read again")
	_same(art.may_have(games[0], "tile"), true, "and never counts as missing")
	var arrivals := {}
	art.arrived.connect(func(id, size): arrivals[id + size] = arrivals.get(id + size, 0) + 1)
	_same(await _show(games.slice(0, 5), ["full", "glass"]), true, "large pictures")
	_same([art._recent.size(), arrivals.values().max()], [10, 1], "are read once, also when many arrive together")
	art.keep_only(games[3])
	_same([_names("full"), _names("glass"), art._recent.size(), art._waiting.size()], [1, 1, 2, 0], "a running table keeps its own")
	_same(art._ready_ones.keys().all(func(name): return name.begins_with(Prepare.file_id(games[3]))), true, "and nothing else")
	_same([art._small.size(), art._shadows.size()], [_names("tile") + _names("mark"), _names("mark")], "nothing is left behind")
	_same(await _show(games.slice(0, 4), ["tile", "mark", "full"]), true, "afterwards all come back")
	for file in DirAccess.get_files_at(art.folder):
		DirAccess.remove_absolute(art.folder.path_join(file))
	DirAccess.remove_absolute(art.folder)
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
