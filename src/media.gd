extends RefCounted
## Finds the pictures that belong to a table in PinballX's Media folder.

const Game := preload("res://src/game.gd")
const Library := preload("res://src/library.gd")
const Titles := preload("res://src/titles.gd")
const STILLS := ["png", "jpg", "jpeg", "webp", "jfif"]
const FILMS := ["mp4", "f4v", "avi", "mkv", "flv"]
const KINDS := {
	"table": ["Table Images", "Table Videos"],
	"glass": ["Backglass Images", "Backglass Videos"],
	"logo": ["Wheel Images"],
}

var _root := ""
var _titles: Titles
var _own := {}
var _shared := {}
var _ignored: Array
var available := false
## Characters no Windows file name can have, and runs of spaces they can leave behind.
var _invalid := RegEx.create_from_string("[\\x00-\\x1f?*:\"<>|/\\\\]")
var _twice := RegEx.create_from_string("\\s{2,}")


func _init(root: String, titles: Titles) -> void:
	_root = root.path_join("Media")
	_titles = titles
	_ignored = titles.ignored_pictures


var _ambiguous := {}


func scan(games: Array[Game] = []) -> bool:
	_ambiguous.clear()
	var owners := {}
	for game in games:
		for version in game.versions:
			var key := ("%s/%s" % [version.system, version.title]).to_lower()
			if owners.get(key, game) != game:
				_ambiguous[key] = true
			owners[key] = game
	_own.clear()
	_shared.clear()
	available = DirAccess.dir_exists_absolute(_root)
	if not available:
		return false
	for system in DirAccess.get_directories_at(_root):
		for kind in KINDS:
			for folder: String in KINDS[kind]:
				_scan_folder(system, kind, folder)
		_drop_stand_ins(system)
	return true


func _scan_folder(system: String, kind: String, folder: String) -> void:
	var path := _root.path_join(system).path_join(folder)
	if not DirAccess.dir_exists_absolute(path):
		return
	for file in DirAccess.get_files_at(path):
		var type := file.get_extension().to_lower()
		var film := type in FILMS
		if not film and type not in STILLS:
			continue
		if "%s/%s/%s" % [system, folder, file] in _ignored:
			continue
		var name := file.get_basename()
		var shelf := "%s/%s/%s" % [system.to_lower(), kind, "film" if film else "still"]
		_own.get_or_add(shelf, {}).get_or_add(name.to_lower(), path.path_join(file))
		var read := _titles.read(name)
		if read.year > 0:
			var key := "%s/%s-%d" % [kind, _titles.key(read.title), read.year]
			_shared.get_or_add(key, []).append(
				{"path": path.path_join(file), "maker": read.maker, "film": film, "arcade": Library.is_arcade(system)}
			)


## Some folders hold one video many times, under the name of each table of a
## series. It shows the right table at most once, so none of them count.
func _drop_stand_ins(system: String) -> void:
	for kind: String in ["table", "glass"]:
		var shelf: Dictionary = _own.get("%s/%s/film" % [system.to_lower(), kind], {})
		var by_size := {}
		for name: String in shelf:
			by_size.get_or_add(FileAccess.get_size(shelf[name]), []).append(name)
		var discarded := {}
		for size: int in by_size:
			var names: Array = by_size[size]
			if names.size() < 3 or _are_variants(names):
				continue
			for name: String in names:
				discarded[shelf[name]] = true
				shelf.erase(name)
		if discarded.is_empty():
			continue
		for key: String in _shared:
			var kept := []
			for item: Dictionary in _shared[key]:
				if not discarded.has(item.path):
					kept.append(item)
			_shared[key] = kept


## "Spider-Man" and "Spider-Man Classic" may well share one picture.
func _are_variants(names: Array) -> bool:
	var keys := names.map(func(name): return _titles.key(_titles.read(name).title))
	keys.sort_custom(func(a, b): return a.length() < b.length())
	return keys.all(func(key): return key.begins_with(keys[0]))


## The best picture of this kind, or an empty text.
func find(game: Game, kind: String) -> String:
	for version in game.versions:
		var given: String = version.get("pictures", {}).get(kind, "")
		if given:
			# For the backglass that is only a part of the playfield's painting.
			var own := _find_own(version, kind, "still") if kind == "glass" else ""
			return own if own else given
		for form: String in ["still", "film"]:
			var path := _find_own(version, kind, form)
			if path:
				return path
	var shared := _find_shared(game, kind)
	if shared or kind == "table":
		return shared
	for version in game.versions:
		var folder: String = version.get("table_folder", "")
		var file: String = version.file
		if not folder or file != file.get_file():
			continue
		if kind == "glass" and version.system in ["VPX", "Visual Pinball"]:
			var stem := file.get_basename() if file.get_extension().to_lower() in ["vpx", "vpt"] else file
			var path := folder.path_join(stem + ".directb2s")
			if FileAccess.file_exists(path):
				return path
		if version.system == "PSP" and file.get_extension().to_lower() == "iso":
			# The list may omit spaces around a dash in the disc's name.
			for name in [file, file.replace("-", " - ")]:
				var path := folder.path_join(name)
				if FileAccess.file_exists(path):
					return path
	return ""


func _find_own(version: Dictionary, kind: String, form: String) -> String:
	var shelf: Dictionary = _own.get("%s/%s/%s" % [version.system.to_lower(), kind, form], {})
	var file: String = version.file.to_lower()
	var names := [version.description, file, file.get_basename(), version.description.replace(":", "")]
	names.append_array(_titles.picture_names.get(version.system + "/" + version.description, []))
	var title: String = version.get("title", "")
	if title and ("%s/%s" % [version.system, title]).to_lower() not in _ambiguous:
		names.append(title)
	for name: String in names:
		if name.to_lower() in shelf:
			return shelf[name.to_lower()]
	# A title can hold characters that no Windows file name can, so try the same
	# names with those removed, after every exact match.
	for name: String in names:
		var sanitised := _twice.sub(_invalid.sub(name, "", true), " ", true).strip_edges()
		if sanitised != name and sanitised.to_lower() in shelf:
			return shelf[sanitised.to_lower()]
	return ""


## Another program's folder may have the same machine under its full name. A video game does not
## look like the pinball table of that name.
func _find_shared(game: Game, kind: String) -> String:
	var found := ""
	var arcade := game.versions.any(func(version): return Library.is_arcade(version.system))
	var names := [game.title]
	if game.id in _titles.shared_pictures:
		names.append(_titles.shared_pictures[game.id])
	for name: String in names:
		var key := "%s/%s-%d" % [kind, _titles.key(name), game.year]
		for item: Dictionary in _shared.get(key, []):
			if item.arcade == arcade and _titles.same_maker(game.maker, item.maker, game.year):
				if not item.film:
					return item.path
				if found.is_empty():
					found = item.path
	return found


static func is_film(path: String) -> bool:
	return path.get_extension().to_lower() in FILMS
