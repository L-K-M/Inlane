extends RefCounted
## Where the player was: the arrangement, section and table on the wall.
## Written only after the wall settles, because the cabinet is often just
## switched off. PinballX knows nothing of this file.

const History := preload("res://src/history.gd")

var _path := ""
var _file := ConfigFile.new()


func _init(path := "user://resume.cfg") -> void:
	_path = path
	History.recover(path, History.complete_settings)
	_file.load(_path)


## What was stored, or {} when there is nothing usable.
func read() -> Dictionary:
	var view: Variant = _file.get_value("position", "view", "")
	var section: Variant = _file.get_value("position", "section", "")
	var game: Variant = _file.get_value("position", "game", "")
	if not (view is String) or not (section is String) or not (game is String):
		return {}
	if view.is_empty() or game.is_empty():
		return {}
	return {"view": view, "section": section, "game": game}


func write(view: String, section: String, game: String) -> Error:
	_file.set_value("position", "view", view)
	_file.set_value("position", "section", section)
	_file.set_value("position", "game", game)
	return History.write_safely(_path, _file.encode_to_text())
