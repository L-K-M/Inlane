extends RefCounted
## How to start one version of a table. PinballX's own settings say it, so a
## change there also counts here.

## What PinballX calls a "system type": the program completes the file name.
const ENDINGS := {
	"VisualPinball": [".vpt", ".vpx"],
	"FuturePinball": [".fpt"],
	"1": [".vpx", ".vpt"],
	"2": [".fpt"],
}
const VISUAL_PINBALL := ["VisualPinball", "1"]
## Pinball Arcade cannot be told which table to open. Its menu is a grid, and
## PinballX's list knows the column and row of each table in it.
const MENU_WALK := "PinballArcade"
## Start is 1 in most games. Pinball FX has no key for it, and Enter starts a game in its menus.
const START := {"PinballFX3": ENTER, "PinballFX2": ENTER}
const ENTER := 13
const RIGHT := 39
const DOWN := 40
## Milliseconds between two steps in the grid.
const STEP := 200
const MENU_LIMIT := 20


## The fields for the runner, or {"problem": text}.
static func plan(version: Dictionary, settings: Dictionary, exists := _exists) -> Dictionary:
	var section: Dictionary = settings.get(version.section, {})
	if version.get("broken", ""):
		return {"problem": version.broken}
	if section.get("executable", "").is_empty():
		return {"problem": "PinballX has no program set for %s." % version.engine}
	var kind: String = version.section if version.section in ENDINGS else section.get("systemtype", "")
	var folder: String = section.get("tablepath", "")
	var file: String = version.file
	if kind in ENDINGS:
		file = _complete(folder, file, ENDINGS[kind], exists)
		if file.is_empty():
			return {"problem": "The table file is missing: %s" % _join(folder, version.file)}
	var program: String = version.get("program", "")
	if program:
		# Some tables need another version of their program, such as the 64-bit
		# one. PinballX expects it in the same folder.
		section = section.duplicate()
		var usual: String = section.executable
		section.executable = _join(usual.get_base_dir(), program) if "\\" in usual and not _rooted(program) else program
	var fields := _command(section, "", folder, file)
	fields.args = (fields.args + " " + version.get("arguments", "")).strip_edges()
	for step in ["before", "after"]:
		var part: String = "launch" + step
		if section.get(part + "enabled", "").to_lower() != "true":
			continue
		if section.get(part + "executable", "").is_empty():
			continue
		fields.merge(_command(section, part, folder, file, step + "_"))
		fields[step + "_hide"] = _flag(section, part + "hidewindow")
		fields[step + "_wait"] = _flag(section, part + "waitforexit")
	var process: String = section.get("waitforprocess", section.get("process", ""))
	if process:
		fields["process"] = process
	if version.section in START:
		fields["start"] = START[version.section]
	if version.section == MENU_WALK:
		fields["keys"] = walk(version.get("grid", ""), section.get("waitforselect", "50").to_int())
		if fields["keys"].is_empty():
			return {"problem": "PinballX's list does not say where Pinball Arcade keeps this table."}
	if kind in VISUAL_PINBALL:
		# The exit button is Visual Pinball's own key too. Version 9 leaves the
		# table, version 10.8 opens a menu that only a mouse can use well.
		fields["own_exit"] = "800"
		# Large tables take several seconds to save and close.
		fields["polite"] = "15000"
		fields["helpers"] = "1"
	elif version.section == "FuturePinball":
		# The starter handles the exit button. Stopping it would lose the scores.
		fields["own_exit"] = "45000"
	return fields


static func _command(section: Dictionary, part: String, folder: String, file: String, prefix := "") -> Dictionary:
	var place: String = section.get(part + "workingpath", "")
	var program: String = section.get(part + "executable", "")
	var words: String = section.get(part + "parameters", "")
	words = words.replacen("[TABLEPATH]", folder).replacen("[TABLEFILEWOEXT]", file.get_basename())
	words = words.replacen("[TABLEFILE]", file)
	return {
		prefix + "exe": program if _rooted(program) else _join(place, program),
		prefix + "args": words,
		prefix + "dir": place,
	}


## Pairs of a pause and a key for the runner. Enter leaves the title. The main menu
## opens on "Recently played", with "Arcade" one row below. There the first table is
## lit. Its card has a start button, which loads the table.
static func walk(grid: String, seconds: int) -> String:
	var place := grid.split("x")
	if place.size() != 2:
		return ""
	var column := _grid_number(place[0])
	var row := _grid_number(place[1])
	if column < 1 or column > MENU_LIMIT or row < 1 or row > MENU_LIMIT:
		return ""
	var steps := PackedStringArray([
		"%d %d" % [seconds * 1000, ENTER], "2500 %d" % DOWN, "700 %d" % ENTER, "2500 0"])
	for i in column - 1:
		steps.append("%d %d" % [STEP, RIGHT])
	for i in row - 1:
		steps.append("%d %d" % [STEP, DOWN])
	steps.append("700 %d" % ENTER)
	steps.append("1200 %d" % ENTER)
	steps.append("4000 0")
	return " ".join(steps)


static func _grid_number(text: String) -> int:
	if text.is_empty():
		return 0
	for at in text.length():
		if text.unicode_at(at) < 48 or text.unicode_at(at) > 57:
			return 0
	return text.to_int()


static func _rooted(path: String) -> bool:
	# A drive or a leading separator (including a UNC share) must not be joined to the working path.
	return ":" in path or path.begins_with("/") or path.begins_with("\\")


static func _flag(section: Dictionary, name: String) -> String:
	return "1" if section.get(name, "").to_lower() == "true" else "0"


static func _complete(folder: String, file: String, endings: Array, exists: Callable) -> String:
	for ending in endings:
		if file.to_lower().ends_with(ending) and exists.call(_join(folder, file)):
			return file
	for ending in endings:
		if exists.call(_join(folder, file + ending)):
			return file + ending
	return ""


static func _join(folder: String, file: String) -> String:
	return folder.trim_suffix("\\") + "\\" + file if folder else file


static func _exists(path: String) -> bool:
	return FileAccess.file_exists(path)


## One line for the runner. A tab or line break in a name would end a field.
static func line(fields: Dictionary) -> String:
	var parts := PackedStringArray(["play"])
	for key in fields:
		parts.append("%s=%s" % [key, str(fields[key]).replace("\t", " ").replace("\n", " ").replace("\r", " ")])
	return "\t".join(parts)
