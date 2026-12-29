extends RefCounted
## What was played from Inlane. PinballX keeps its own history, and the wall
## shows both together.

const Game := preload("res://src/game.gd")
## A shorter visit was a look or a table that did not work.
const SHORTEST := 45
## What a save leaves beside a file: the new text until it has its name, and the save before
## until the next save.
const FRESH := ".new"
const ASIDE := ".old"
## Files whose whole save before could not be put back at the last start. It stays aside.
static var _unsettled := {}

var _path := ""
var _plays := {}
var _blocked := false


func _init(path := "user://history.json") -> void:
	_path = path
	recover(path, complete_history)
	if FileAccess.file_exists(_path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(_path)) == OK and json.data is Dictionary:
			_plays = json.data
		else:
			_blocked = keep_damaged(_path) == ""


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


## Whether the bytes of a file hold a whole history, for recover().
static func complete_history(bytes: PackedByteArray) -> bool:
	var json := JSON.new()
	return json.parse(bytes.get_string_from_utf8()) == OK and json.data is Dictionary


## Settings accept almost any text, so a line that was cut short cannot be told from a whole one.
## recover() looks for what a power cut leaves, which no file of ours has: no bytes at all, or
## zeros. Text that stops and goes on with zeros reads as whole, so the bytes are looked at.
static func complete_settings(bytes: PackedByteArray) -> bool:
	return ConfigFile.new().parse(bytes.get_string_from_utf8()) == OK


## Whole is what a file of ours holds: not empty, no zeros, and readable to its end.
static func _whole(file: String, complete: Callable) -> bool:
	if not FileAccess.file_exists(file):
		return false
	var bytes := FileAccess.get_file_as_bytes(file)
	return not bytes.is_empty() and not bytes.has(0) and complete.call(bytes)


## Moves a damaged file out of the way, beside the good one, under a name that is free.
## Returns that name, or "" when it could not be moved.
static func keep_damaged(path: String) -> String:
	var damaged := path + ".damaged"
	if FileAccess.file_exists(damaged):
		damaged += "." + str(Time.get_unix_time_from_system())
	return damaged if DirAccess.rename_absolute(path, damaged) == OK else ""


## Only a file that is there goes. Nothing else is touched.
static func _remove(file: String) -> void:
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)


## Ends what a power cut interrupted, before the file is read. A save writes the new text beside
## the file, puts the old file aside, and then gives the new text its name. Whatever stopped it,
## the file that is there counts if it is whole, else the text beside it, else the old file.
## A text left beside a whole file has lost and goes: else it would come back when the file is
## taken away on purpose later. A file that is there but damaged gives way to the newest one that
## is surely whole, and is kept beside it. When a whole save cannot be put back, everything stays where it is and
## the file is remembered: write_safely() saves nothing over it until a start can put it back.
static func recover(path: String, complete: Callable) -> void:
	var aside := path + ASIDE
	var fresh := path + FRESH
	_unsettled.erase(path)
	var saved := _whole(aside, complete)
	if FileAccess.file_exists(path):
		if _whole(path, complete):
			# The power went after the new text was written and before the old file was moved.
			_remove(fresh)
		elif _whole(fresh, complete) and (not saved or complete == complete_history):
			# The file is damaged, and the text beside it is newer than the old file. The power may
			# have gone while it was written. A history cut short cannot be read, but settings can:
			# they only count when there is no whole old file.
			_replace_damaged(path, fresh)
		elif saved:
			# The file is there, but what it holds did not reach the disk.
			if _replace_damaged(path, aside):
				_remove(fresh)
	elif FileAccess.file_exists(fresh):
		# The old file is aside already, and the new text has no name yet.
		if _whole(fresh, complete):
			if DirAccess.rename_absolute(fresh, path) != OK:
				_unsettled[path] = true
		elif saved:
			if DirAccess.rename_absolute(aside, path) == OK:
				_remove(fresh)
			else:
				_unsettled[path] = true


## Puts a whole save in the place of a damaged file, which is kept. If that fails, everything is as
## it was, so that the next start can try again.
static func _replace_damaged(path: String, whole: String) -> bool:
	var damaged := keep_damaged(path)
	if damaged and DirAccess.rename_absolute(whole, path) == OK:
		return true
	if damaged:
		DirAccess.rename_absolute(damaged, path)
	_unsettled[path] = true
	return false


## The cabinet is often just switched off. The new text is written beside the file first. On
## Windows the old file has to go before the new one can take its name, so it is put aside instead
## and stays there until the next save. A power cut during a save or soon after it leaves one of
## the two complete.
static func write_safely(path: String, text: String) -> Error:
	# A whole save lies beside this file and could not be put back. Writing now would bury it:
	# the old file under a rotation, or a text that waits under the new one.
	if _unsettled.has(path):
		return ERR_FILE_CANT_WRITE
	# A text beside a missing file means a save whose new name could not be given. What lies
	# beside is then the last good save, not something that somebody took away from.
	var waiting := not FileAccess.file_exists(path) and FileAccess.file_exists(path + FRESH)
	var file := FileAccess.open(path + FRESH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	var first := not FileAccess.file_exists(path)
	if not first and DirAccess.rename_absolute(path, path + ASIDE) != OK:
		# The old file could not be moved. Then it is replaced as before.
		return DirAccess.rename_absolute(path + FRESH, path)
	error = DirAccess.rename_absolute(path + FRESH, path)
	if error != OK:
		if not first:
			DirAccess.rename_absolute(path + ASIDE, path)
		return error
	_unsettled.erase(path)
	if first and not waiting and FileAccess.file_exists(path + ASIDE):
		# Taken away on purpose, with no save waiting. What was aside must not come back later.
		DirAccess.remove_absolute(path + ASIDE)
	return error
