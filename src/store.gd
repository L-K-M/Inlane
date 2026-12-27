extends RefCounted
## Favourites changed in Inlane. PinballX's own favourites count as well, but
## its files stay untouched.

const Game := preload("res://src/game.gd")
const History := preload("res://src/history.gd")

var _path := ""
var _file := ConfigFile.new()


func _init(path := "user://favourites.cfg") -> void:
	_path = path
	_file.load(_path)


func apply(games: Array[Game]) -> void:
	for game in games:
		if _file.has_section_key("favourites", game.id):
			var value: Variant = _file.get_value("favourites", game.id)
			if value is bool:
				game.favourite = value


func set_favourite(game: Game, on: bool) -> Error:
	var before: Variant = _file.get_value("favourites", game.id) if _file.has_section_key("favourites", game.id) else null
	_file.set_value("favourites", game.id, on)
	var result := History.write_safely(_path, _file.encode_to_text())
	if result == OK:
		game.favourite = on
	else:
		# null removes a previously absent override, preserving PinballX's default.
		_file.set_value("favourites", game.id, before)
	return result
