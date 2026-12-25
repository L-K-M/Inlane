extends RefCounted
## The tables inside Tiltburst. PinballX has one entry for the whole game, and
## Inlane shows its tables instead. Each is a folder in the installed game, so
## a new one appears by itself.

const PROGRAM := "tiltburst.exe"
## A painting of the whole playfield, twice as high as wide.
const PAINTING := "cabinet.png"


static func runs(section: Dictionary) -> bool:
	return String(section.get("executable", "")).get_file().to_lower() == PROGRAM


## A backglass from PinballX's folders may have the same file name.
static func is_painting(path: String) -> bool:
	return path.get_file() == PAINTING and FileAccess.file_exists(path.get_base_dir().path_join("table.json"))


## What differs from table to table, or nothing if the game is not there.
static func tables(section: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var place := String(section.get("workingpath", "")).replace("\\", "/")
	var root := place.path_join("tables")
	if place.is_empty() or not DirAccess.dir_exists_absolute(root):
		return found
	for name in DirAccess.get_directories_at(root):
		var folder := root.path_join(name)
		var facts := _facts(folder.path_join("table.json"))
		if facts.is_empty():
			continue
		var title: String = facts.name if facts.get("name") is String and facts.name else name
		var table := {
			"file": name,
			"description": title,
			"title": title,
			"maker": str(facts.get("author", "")),
			"record": {},
			"arguments": "--table \"%s\"" % name,
			"pictures": {},
		}
		if FileAccess.file_exists(folder.path_join(PAINTING)):
			table.pictures = {"table": folder.path_join(PAINTING), "glass": folder.path_join(PAINTING)}
		found.append(table)
	return found


## Tiltburst leaves out a table that it cannot read, and so does Inlane.
static func _facts(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or json.data is not Dictionary:
		return {}
	var facts: Variant = json.data.get("meta")
	return facts if facts is Dictionary else {}
