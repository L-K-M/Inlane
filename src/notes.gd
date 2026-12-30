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
	var chunks: Array[String] = []
	var note := PackedStringArray()
	# Some editors begin a file with an invisible mark, which would hide the first heading.
	for line in FileAccess.get_file_as_string(path).trim_prefix("\ufeff").split("\n"):
		if line.begins_with("["):
			chunks.append("\n".join(note))
			note.clear()
		note.append(line)
	chunks.append("\n".join(note))
	var at := 0
	while at < chunks.size():
		var end := at + 1
		var merged := chunks[at]
		var valid := _parses(merged)
		# A bracketed line can be the text of a multiline value. Join chunks until
		# ConfigFile agrees, but never swallow a following section that already reads
		# as one: that is how a malformed note ends and the next one is saved.
		if chunks[at].begins_with("[") and not valid:
			var scan := at + 1
			while scan < chunks.size():
				if _parses(chunks[scan]):
					break
				merged += "\n" + chunks[scan]
				if _parses(merged):
					valid = true
					end = scan + 1
					break
				scan += 1
			if end == at + 1:
				merged = chunks[at]
		_add(merged, valid)
		at = end


static func _parses(text: String) -> bool:
	if not _syntax_complete(text):
		return false
	var file := ConfigFile.new()
	return file.parse(text) == OK and file.get_sections().size() == 1


## Enough ConfigFile syntax to know whether trial chunks are whole, without logging parse errors
## for brackets that are only text inside a multiline value.
static func _syntax_complete(text: String) -> bool:
	var inside := false
	for line in text.split("\n"):
		if inside:
			var end := _closing_quote(line, 0)
			if end < 0:
				continue
			inside = false
			continue
		var stripped := line.strip_edges()
		if stripped.is_empty() or stripped.begins_with(";"):
			continue
		if stripped.begins_with("["):
			if stripped.find("]") < 0:
				return false
			continue
		var equal := line.find("=")
		if equal < 0:
			return false
		var quote := line.find("\"", equal + 1)
		if quote < 0 or not line.substr(equal + 1, quote - equal - 1).strip_edges().is_empty():
			continue
		var end := _closing_quote(line, quote + 1)
		if end < 0:
			inside = true
	return not inside


static func _closing_quote(line: String, at: int) -> int:
	var escaped := false
	for i in range(at, line.length()):
		var letter := line.unicode_at(i)
		if escaped:
			escaped = false
		elif letter == 92:
			escaped = true
		elif letter == 34:
			return i + 1
	return -1


func _add(note: String, valid: bool) -> void:
	if not note.begins_with("["):
		return
	var file := ConfigFile.new()
	var failed := true
	if valid:
		failed = file.parse(note) != OK or file.get_sections().is_empty()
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
