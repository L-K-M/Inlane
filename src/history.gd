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


## A damaged entry must neither stop the import nor poison the next save.
## Keep the original on disk until this particular version is played again.
func _record(version: Dictionary) -> Dictionary:
	var play: Variant = _plays.get(name_of(version))
	if play is Dictionary:
		for key in ["starts", "seconds", "last"]:
			var value: Variant = play.get(key)
			# JSON numbers arrive as floats. Bound counters and timestamps
			# before conversion (the last second of year 9999).
			if not (value is int or value is float) or not is_finite(value) \
					or value < 0 or value > 253402300799 or value != floor(value):
				return {}
		if play.starts > 0 and play.last > 0:
			return play
	return {}


## Adds to what the games already know. Call it once after reading the lists.
func apply(games: Array[Game]) -> void:
	for game in games:
		for version in game.versions:
			var play := _record(version)
			if play:
				_add(game, version, int(play.starts), int(play.seconds), int(play.last))


func _add(game: Game, version: Dictionary, starts: int, seconds: int, last: int) -> void:
	game.starts += starts
	game.seconds += seconds
	game.last_played = maxi(game.last_played, last)
	version.last = maxi(version.get("last", 0), last)


## Returns false if it could not be saved. The visit counts until Inlane ends.
func add(game: Game, version: Dictionary, seconds: int, now := now_here()) -> bool:
	if seconds < SHORTEST:
		return true
	_add(game, version, 1, seconds, now)
	if _blocked:
		return false
	var play := _record(version)
	play.starts = int(play.get("starts", 0)) + 1
	play.seconds = int(play.get("seconds", 0)) + seconds
	play.last = maxi(int(play.get("last", 0)), now)
	_plays[name_of(version)] = play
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
