extends RefCounted
## Favourites changed in Inlane. PinballX's own favourites count as well, but
## its files stay untouched.

const Game := preload("res://src/game.gd")
const History := preload("res://src/history.gd")

var _path := ""
var _file := ConfigFile.new()
var _blocked := false


func _init(path := "user://favourites.cfg") -> void:
	_path = path
	History.recover(path, History.complete_settings)
	_blocked = FileAccess.file_exists(_path) and _file.load(_path) != OK


static func _key(game: Game) -> String:
	return game.favourite_id if game.favourite_id else game.id


func apply(games: Array[Game]) -> void:
	if _blocked:
		return
	# Old keys had no machine kind. Never guess when several games claim one.
	var claims := {}
	for game in games:
		for key in game.legacy_ids:
			claims[key] = int(claims.get(key, 0)) + 1
	var migrated := false
	for game in games:
		var value: Variant = _file.get_value("machines", _key(game), null) if _file.has_section_key("machines", _key(game)) else null
		if value is bool:
			game.favourite = value
			continue
		for key in game.legacy_ids:
			if claims[key] != 1 or not _file.has_section_key("favourites", key):
				continue
			value = _file.get_value("favourites", key)
			if value is bool:
				game.favourite = value
				_file.set_value("machines", _key(game), value)
				_file.erase_section_key("favourites", key)
				migrated = true
				break
	if migrated:
		History.write_safely(_path, _file.encode_to_text())


func set_favourite(game: Game, on: bool) -> Error:
	if _blocked:
		return ERR_FILE_CORRUPT
	var before: Variant = _file.get_value("machines", _key(game)) if _file.has_section_key("machines", _key(game)) else null
	_file.set_value("machines", _key(game), on)
	var result := History.write_safely(_path, _file.encode_to_text())
	if result == OK:
		game.favourite = on
	else:
		# null removes a previously absent override, preserving PinballX's default.
		_file.set_value("machines", _key(game), before)
	return result
