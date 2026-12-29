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
var _editions := {}


func _init(titles: Titles, path := "user://notes.cfg") -> void:
	_titles = titles
	if not FileAccess.file_exists(path):
		return
	var note := PackedStringArray()
	# Some editors begin a file with an invisible mark, which would hide the first heading.
	for line in FileAccess.get_file_as_string(path).trim_prefix("\ufeff").split("\n"):
		if line.begins_with("["):
			_add("\n".join(note))
			note.clear()
		note.append(line)
	_add("\n".join(note))


func _add(note: String) -> void:
	if not note.begins_with("["):
		return
	var file := ConfigFile.new()
	var failed := file.parse(note) != OK or file.get_sections().is_empty()
	var title := note.get_slice("\n", 0).strip_edges() if failed else file.get_sections()[0]
	var text: Variant = "" if failed else file.get_value(title, "text", "")
	var program: Variant = "" if failed else file.get_value(title, "program", "")
	var year: Variant = 0
	var maker: Variant = ""
	if not failed and file.has_section_key(title, "year"):
		year = file.get_value(title, "year")
		failed = year is not int or year <= 0
	if not failed and file.has_section_key(title, "maker"):
		maker = file.get_value(title, "maker")
		failed = maker is not String or maker.strip_edges().is_empty()
	if failed or text is not String or text.strip_edges().is_empty() or program is not String:
		wrong.append(title)
		print("notes.cfg: the note for %s could not be read." % title)
		return
	var key := _titles.key(title)
	var message := " ".join(text.split("\n", false)).strip_edges()
	var engine: String = program.strip_edges().to_lower()
	if year or maker:
		if key not in _editions:
			_editions[key] = {}
		_editions[key][[year, maker.strip_edges().to_lower(), engine]] = message
	else:
		if key not in _notes:
			_notes[key] = {}
		_notes[key][engine] = message


## Prefer the most specific edition, then the program within that edition.
func about(game: Game, version: Dictionary) -> String:
	var key := _titles.key(game.title)
	var engine: String = version.get("engine", "").to_lower()
	if key in _editions:
		var choices: Dictionary = _editions[key]
		var maker := game.maker.strip_edges().to_lower()
		for edition: Array in [[game.year, maker], [game.year, ""], [0, maker]]:
			for program: String in [engine, ""]:
				var match_key := [edition[0], edition[1], program]
				if match_key in choices:
					return choices[match_key]
	var notes: Dictionary = _notes.get(key, {})
	return notes.get(engine, notes.get("", ""))


## Whether this table has any note at all, for the wall indicator.
func has(game: Game) -> bool:
	return game.versions.any(func(version): return about(game, version) != "")
