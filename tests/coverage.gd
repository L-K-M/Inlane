extends SceneTree
## Which tables have no artwork: godot --headless -s tests/coverage.gd -- PINBALLX_FOLDER

const Library := preload("res://src/library.gd")
const Media := preload("res://src/media.gd")


func _initialize() -> void:
	var library := Library.new()
	library.open(OS.get_cmdline_user_args()[0])
	var media := Media.new(OS.get_cmdline_user_args()[0], library.titles)
	media.scan()
	for kind in Media.KINDS:
		var missing := PackedStringArray()
		var films := 0
		var shared := PackedStringArray()
		for game in library.games:
			var path := media.find(game, kind)
			if path.is_empty():
				missing.append("%s (%s)" % [game.title, game.origin()])
			else:
				films += int(Media.is_film(path))
				if not game.versions.any(func(v): return ("/%s/" % v.system) in path):
					shared.append("%s <- %s" % [game.title, path.get_slice("/Media/", 1)])
		print("== %s: missing %d, videos %d, borrowed %d\n%s\n  borrowed: %s" % [kind, missing.size(), films, shared.size(), ", ".join(missing), " ; ".join(shared).left(2600)])
	quit()
