extends RefCounted
## What was played from Inlane. PinballX keeps its own history, and the wall
## shows both together.

const Game := preload("res://src/game.gd")
## A shorter visit was a look or a table that did not work.
const SHORTEST := 45

var _path := ""
var _plays := {}
var _blocked := false


func _init(path := "user://history.json") -> void:
	_path = path
	if FileAccess.file_exists(_path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(_path)) == OK and json.data is Dictionary:
			_plays = json.data
		else:
			var damaged := _path + ".damaged"
			if FileAccess.file_exists(damaged):
				damaged += "." + str(Time.get_unix_time_from_system())
			_blocked = DirAccess.rename_absolute(_path, damaged) != OK


static func name_of(version: Dictionary) -> String:
	return "%s/%s" % [version.system, version.file]


## Adds to what the games already know. Call it once after reading the lists.
func apply(games: Array[Game]) -> void:
	for game in games:
		for version in game.versions:
			var play: Variant = _plays.get(name_of(version))
			if play is Dictionary:
				_add(game, version, _count(play.get("starts", 0)), _count(play.get("seconds", 0)), _count(play.get("last", 0)))


static func _count(value: Variant) -> int:
	if value is int:
		return maxi(0, value)
	if value is float and is_finite(value) and value == floor(value):
		return maxi(0, int(value))
	if value is String and value.is_valid_int():
		return maxi(0, value.to_int())
	return 0


func _add(game: Game, version: Dictionary, starts: int, seconds: int, last: int) -> void:
	game.starts += starts
	game.seconds += seconds
	game.last_played = maxi(game.last_played, last)
	version.last = maxi(version.get("last", 0), last)


## Returns false if it could not be saved. The visit counts until Inlane ends.
func add(game: Game, version: Dictionary, seconds: int, now := now_here()) -> bool:
	if _blocked:
		return false
	if seconds < SHORTEST:
		return true
	_add(game, version, 1, seconds, now)
	var key := name_of(version)
	var existing: Variant = _plays.get(key, {})
	var play: Dictionary = existing if existing is Dictionary else {}
	play.starts = _count(play.get("starts", 0)) + 1
	play.seconds = _count(play.get("seconds", 0)) + seconds
	play.last = maxi(_count(play.get("last", 0)), now)
	_plays[key] = play
	return write_safely(_path, JSON.stringify(_plays, "\t")) == OK


## PinballX writes local time, so both histories count in it.
static func now_here() -> int:
	return int(Time.get_unix_time_from_datetime_string(Time.get_datetime_string_from_system()))


## The cabinet is often just switched off. The old file stays until the new
## one is complete.
static func write_safely(path: String, text: String) -> Error:
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(path + ".new", path)
