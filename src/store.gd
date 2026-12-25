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
			game.favourite = _file.get_value("favourites", game.id)


func set_favourite(game: Game, on: bool) -> Error:
	game.favourite = on
	_file.set_value("favourites", game.id, on)
	return History.write_safely(_path, _file.encode_to_text())
