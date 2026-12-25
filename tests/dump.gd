extends SceneTree
## Prints what the lists turned into: godot --headless -s tests/dump.gd -- FOLDER

const Library := preload("res://src/library.gd")


func _initialize() -> void:
	var library := Library.new()
	var start := Time.get_ticks_msec()
	library.open(OS.get_cmdline_user_args()[0])
	print("%d entries, %d games, %d ms %s" % [library.entries, library.games.size(), Time.get_ticks_msec() - start, library.problem])
	for game in library.games:
		var names := PackedStringArray()
		for version in game.versions:
			names.append(version.system + ":" + version.description)
		print("%s | %s | %s | %s | %s | fav=%s starts=%d last=%d | %s" % [game.letter, game.title, game.origin(), game.kind, game.id, game.favourite, game.starts, game.last_played, " + ".join(names)])
	quit()
