extends RefCounted
## What the owner wants players to know about a table, from %APPDATA%\Inlane\notes.cfg:
##
##   [Jurassic Park]
##   text="Takes 40 seconds to load. Then press Start."
##   program="Pinball Arcade"
##
## The file is written by hand, so every note is read on its own. A mistake only costs the note
## it is in, and a table can have several notes with the same heading, one for each program.

const Game := preload("res://src/game.gd")
const Titles := preload("res://src/titles.gd")

## Headings that could not be read.
var wrong := PackedStringArray()
var _titles: Titles
var _notes := {}


func _init(titles: Titles, path := "user://notes.cfg") -> void:
	_titles = titles
	if not FileAccess.file_exists(path):
		return
	var note := PackedStringArray()
	var quoted := false
	# Some editors begin a file with an invisible mark, which would hide the first heading.
	for line in FileAccess.get_file_as_string(path).trim_prefix("\ufeff").split("\n"):
		if line.begins_with("[") and not quoted:
			_add("\n".join(note))
			note.clear()
		note.append(line)
		quoted = _quoted(line, quoted)
	_add("\n".join(note))


## Whether a line ends inside a quoted value. Quotes in it have to be escaped.
static func _quoted(line: String, inside: bool) -> bool:
	var at := 0
	if not inside:
		if line.strip_edges().begins_with(";"):
			return false
		var equal := line.find("=")
		if equal < 0:
			return false
		var quote := line.find("\"", equal + 1)
		if quote < 0 or not line.substr(equal + 1, quote - equal - 1).strip_edges().is_empty():
			return false
		at = quote + 1
	var escaped := false
	for i in range(at, line.length()):
		var letter := line.unicode_at(i)
		if escaped:
			escaped = false
		elif letter == 92:
			escaped = true
		elif letter == 34:
			return false
	return true


func _add(note: String) -> void:
	if not note.begins_with("["):
		return
	var file := ConfigFile.new()
	var failed := file.parse(note) != OK or file.get_sections().is_empty()
	var title := note.get_slice("\n", 0).strip_edges() if failed else file.get_sections()[0]
	var text: Variant = "" if failed else file.get_value(title, "text", "")
	var program: Variant = "" if failed else file.get_value(title, "program", "")
	if failed or text is not String or text.strip_edges().is_empty() or program is not String:
		wrong.append(title)
		print("notes.cfg: the note for %s could not be read." % title)
		return
	var key := _titles.key(title)
	if key not in _notes:
		_notes[key] = {}
	_notes[key][program.strip_edges().to_lower()] = " ".join(text.split("\n", false)).strip_edges()


## The note for this version of a table, or "". One for its program comes first.
func about(game: Game, version: Dictionary) -> String:
	var notes: Dictionary = _notes.get(_titles.key(game.title), {})
	return notes.get(version.get("engine", "").to_lower(), notes.get("", ""))


## Whether this table has any note at all, for the wall indicator.
func has(game: Game) -> bool:
	return game.versions.any(func(version): return about(game, version) != "")
