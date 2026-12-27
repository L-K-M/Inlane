extends RefCounted
## Reads PinballX's settings, lists and play history. It never writes there.

const Game := preload("res://src/game.gd")
const Ratings := preload("res://src/ratings.gd")
const Tiltburst := preload("res://src/tiltburst.gd")
const Titles := preload("res://src/titles.gd")
const BUILT_IN := {
	"VisualPinball": "Visual Pinball",
	"FuturePinball": "Future Pinball",
	"PinballArcade": "Pinball Arcade",
	"PinballFX3": "Pinball FX3",
	"PinballFX2": "Pinball FX2",
}
const ENGINES := {
	"VPX": "Visual Pinball X",
	"Visual Pinball": "Visual Pinball 9",
	"AdvanceMAME": "MAME",
	"Arcade": "MAME",
	"Zaccaria": "Zaccaria Pinball",
	"Pinball Arcade FreeCamMod": "Pinball Arcade",
	"Pro Pinball Ultra": "Pro Pinball",
	"RetroArch NDS": "Nintendo DS",
	"Retroarch Gameboy": "Game Boy",
	"Demons Tilt": "Demon's Tilt",
}
## PinballX starts Inlane from an entry of its own.
const MYSELF := "Inlane"
const ARCADE := ["mame", "arcade", "advancemame"]
## The first of these supplies the title and picture when a table has several.
## Of the same arcade game in several MAMEs, "Arcade" also starts first until another was played.
const ORDER := [
	"VPX", "Visual Pinball", "Future Pinball", "Pinball Arcade", "Pinball FX3", "MAME", "Arcade", "AdvanceMAME",
]
## A start shorter than this did not turn into a game.
const SHORTEST_PLAY := 120

var games: Array[Game] = []
var revision := 0
var entries := 0
var problem := ""
var titles := Titles.new()
var root := ""
## PinballX's settings, one dictionary for each section.
var settings := {}
var _tag := RegEx.create_from_string("<(\\w+)>([^<]*)</\\1>")
var _game := RegEx.create_from_string("(?s)<game name=\"([^\"]*)\"[^>]*>(.*?)</game>")
var _comment := RegEx.create_from_string("(?s)<!--.*?-->")
var _unsafe := RegEx.create_from_string("[^A-Za-z0-9_]")
var _by_key := {}
static var _date := RegEx.create_from_string("(?i)^\\s*(\\d{1,4})[./-]\\s*(\\d{1,2})[./-]\\s*(\\d{1,4})[\\s\\x{202f}T]+(\\d{1,2}):(\\d{1,2})(?::[0-5]?\\d)?[\\s\\x{202f}]*(?:([ap])\\.?m\\.?)?\\s*$")


func open(folder: String, extra_ratings := Ratings.EXTRA) -> bool:
	revision += 1
	root = folder
	games.clear()
	_by_key.clear()
	entries = 0
	problem = ""
	settings = ini(read_text(root.path_join("Config/PinballX.ini")))
	if settings.is_empty():
		problem = "PinballX was not found in %s." % root
		return false
	var played := {}
	var statistics := ini(read_text(root.path_join("Databases/Statistics.ini")))
	for section in statistics:
		played[section.to_lower()] = statistics[section]
	var systems := _systems()
	systems.sort_custom(func(a, b): return _rank(a.name) < _rank(b.name))
	var versions: Array[Dictionary] = []
	for system in systems:
		_read_list(system, played, versions)
	_assemble(versions)
	var ratings := Ratings.new(titles)
	ratings.read(read_text(root.path_join("Databases/IPDB List.txt")))
	if extra_ratings and FileAccess.file_exists(extra_ratings):
		ratings.read(read_text(extra_ratings))
	for game in games:
		_finish(game)
		ratings.apply(game)
	games.sort_custom(before)
	if games.is_empty():
		problem = "PinballX has no tables switched on in %s." % root
	return not games.is_empty()


static func before(a: Game, b: Game) -> bool:
	if a.sort_key != b.sort_key:
		return a.sort_key.naturalnocasecmp_to(b.sort_key) < 0
	if a.year != b.year:
		return a.year < b.year
	return a.id < b.id


func _rank(system: String) -> int:
	var at := ORDER.find(system)
	return at if at >= 0 else ORDER.size()


func _systems() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for section in settings:
		var name := ""
		if section in BUILT_IN:
			name = BUILT_IN[section]
		elif section.begins_with("System_"):
			name = settings[section].get("name", "")
		if name and name != MYSELF and settings[section].get("enabled", "").to_lower() == "true":
			found.append({"name": name, "section": section})
	return found


func _read_list(system: Dictionary, played: Dictionary, versions: Array[Dictionary]) -> void:
	var name: String = system.name
	var text := read_text(root.path_join("Databases/%s/%s.xml" % [name, name]))
	var inside: Array[Dictionary] = []
	if Tiltburst.runs(settings[system.section]):
		inside = Tiltburst.tables(settings[system.section])
	for found in _game.search_all(_comment.sub(text, "", true)):
		var fields := {}
		for tag in _tag.search_all(found.get_string(2)):
			fields[tag.get_string(1).to_lower()] = tag.get_string(2).xml_unescape().strip_edges()
		if fields.get("enabled", "True").to_lower() != "true":
			continue
		var file := found.get_string(1).xml_unescape()
		var description: String = fields.get("description", "")
		if description.is_empty():
			description = file
		entries += 1
		var record: Dictionary = played.get(
			(system.section + "_" + safe(file)).to_lower(), {}
		)
		var version := {
			"system": name,
			"section": system.section,
			"engine": ENGINES.get(name, name),
			"file": file,
			"description": description,
			"grid": fields.get("gridposition", ""),
			"program": fields.get("alternateexe", ""),
			"type": fields.get("type", ""),
			"rating": fields.get("rating", ""),
			"table_folder": settings[system.section].get("tablepath", "").replace("\\", "/"),
			"record": record,
			"broken": titles.broken.get(name, ""),
		}
		version.merge(
			titles.read(description, fields.get("manufacturer", ""), fields.get("year", ""))
		)
		if not inside.is_empty():
			for table in inside:
				versions.append(version.merged(table, true))
			return
		versions.append(version)


## PinballX writes names into its play history without spaces and symbols.
func safe(file: String) -> String:
	return _unsafe.sub(file.replace(" ", "_"), "", true)


## An unnamed version can belong to a known maker only when there is one
## candidate in its system family. Resolve this before input order can decide it.
func _assemble(versions: Array[Dictionary]) -> void:
	var groups := {}
	for version in versions:
		var key := "%s-%d" % [titles.key(version.title), version.year]
		var bucket: Array = groups.get_or_add([key, is_arcade(version.system)], [])
		bucket.append(version)
	for id: Array in groups:
		var makers := {}
		for version: Dictionary in groups[id]:
			var family := titles._family(version.maker, version.year)
			if family:
				makers[family] = version.maker
		var only: String = makers.values()[0] if makers.size() == 1 else ""
		for version: Dictionary in groups[id]:
			var maker: String = version.maker if titles._family(version.maker, version.year) else only
			_add(version, id[0], maker)


func _add(version: Dictionary, key: String, maker: String) -> void:
	var arcade := is_arcade(version.system)
	var twins: Array = _by_key.get_or_add(key, [])
	for game: Game in twins:
		# One film could become a pinball table and a video game in the same year, and Midway
		# made both. They only share the name.
		if is_arcade(game.versions[0].system) == arcade and titles._family(game.maker, version.year) == titles._family(maker, version.year):
			game.versions.append(version)
			return
	var game := Game.new()
	# The arcade namespace never depends on which list was read first.
	var legacy := "%s-%d" % [titles.legacy_key(version.title), version.year]
	game.legacy_ids = PackedStringArray([legacy, legacy + "-" + titles.legacy_key(version.maker)])
	game.favourite_id = _machine_id(key, maker, version.year, arcade)
	game.id = game.favourite_id if arcade else key
	for twin: Game in twins:
		if not arcade and not is_arcade(twin.versions[0].system):
			twin.id = _machine_id(key, twin.maker, twin.year, false)
			game.id = _machine_id(key, maker, version.year, false)
	game.title = version.title
	game.maker = maker if maker else version.maker
	game.year = version.year
	game.versions.append(version)
	twins.append(game)
	games.append(game)


func _machine_id(key: String, maker: String, year: int, arcade: bool) -> String:
	var family := titles._family(maker, year)
	return ("arcade-" if arcade else "pinball-") + key + "-" + family.uri_encode()


func _finish(game: Game) -> void:
	game.sort_key = titles.sort_key(game.title)
	game.letter = titles.letter(game.title)
	for version in game.versions:
		var maker: String = version.maker
		if game.maker.is_empty() or (_licensee(game.maker) and maker and not _licensee(maker)):
			game.maker = maker
	var kinds := {"EM": "electromechanical", "SS": "solid state"}
	var first: Dictionary = game.versions[0]
	if is_arcade(first.system):
		game.kind = "arcade game"
	elif game.maker != "Zen Studios":
		game.kind = kinds.get(first.type, "")
	for version in game.versions:
		var record: Dictionary = version.record
		if record.get("favorite", "").to_lower() == "true":
			game.favourite = true
		var last := parse_date(record.get("lastplayed", ""))
		var length: String = record.get("secondsplayed", "")
		if last > 0 and (length.is_empty() or length.to_int() >= SHORTEST_PLAY):
			game.starts += maxi(1, record.get("timesplayed", "1").to_int())
			game.seconds += length.to_int()
			game.last_played = maxi(game.last_played, last)
			version.last = last
		if game.scores.is_empty():
			game.scores = scores(record)


## The owner types the names of the systems, in capitals or not.
static func is_arcade(system: String) -> bool:
	return system.to_lower() in ARCADE


## These names appear on lists for machines that other brands designed.
func _licensee(maker: String) -> bool:
	return maker in ["Zen Studios", "Midway", ""]


static func scores(record: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for place in range(1, 6):
		var parts: PackedStringArray = record.get("highscore_%d" % place, "").split("|")
		if parts.size() == 2 and parts[1].is_valid_int():
			list.append({"name": parts[0].strip_edges(), "score": parts[1].to_int()})
	return list


## PinballX writes dates the way Windows was set up at the time, and one history can have several
## ways: 12/25/2025 2:30 PM, 25/12/2025 14:30, 25.12.2025 14:30 or 2025-12-25 14:30. With AM or PM
## the month comes first, otherwise the day, unless only the other order makes a date.
static func parse_date(text: String) -> int:
	var found := _date.search(text)
	if not found:
		return 0
	var number := func(at: int) -> int: return found.get_string(at).to_int()
	var half := found.get_string(6).to_lower()
	var year: int = number.call(3)
	var month: int = number.call(1 if half else 2)
	var day: int = number.call(2 if half else 1)
	if number.call(1) > 31:
		year = number.call(1)
		month = number.call(2)
		day = number.call(3)
	elif month > 12 and day <= 12:
		var swap := month
		month = day
		day = swap
	if year < 100:
		year += 2000
	var hour: int = number.call(4)
	if half:
		if hour < 1 or hour > 12:
			return 0
		hour = hour % 12 + (12 if half == "p" else 0)
	if month < 1 or month > 12 or day < 1 or day > _days(month, year) or hour > 23 or number.call(5) > 59:
		return 0
	return Time.get_unix_time_from_datetime_dict({
		"year": year, "month": month, "day": day,
		"hour": hour, "minute": number.call(5), "second": 0,
	})


static func _days(month: int, year: int) -> int:
	if month == 2:
		return 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28
	return 30 if month in [4, 6, 9, 11] else 31


## Section names keep their case, keys become lower case.
static func ini(text: String) -> Dictionary:
	var sections := {}
	var current := {}
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("[") and line.ends_with("]"):
			current = sections.get_or_add(line.substr(1, line.length() - 2), {})
		elif "=" in line:
			var at := line.find("=")
			current[line.left(at).strip_edges().to_lower()] = line.substr(at + 1).strip_edges()
	return sections


static func read_text(path: String) -> String:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() >= 2 and bytes[0] == 0xFF and bytes[1] == 0xFE:
		return bytes.slice(2).get_string_from_utf16()
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF:
		bytes = bytes.slice(3)
	# A power cut can leave zero bytes behind, and text would end at the first.
	if 0 in bytes:
		var kept := PackedByteArray()
		for byte in bytes:
			if byte != 0:
				kept.append(byte)
		bytes = kept
	return bytes.get_string_from_utf8() if _is_utf8(bytes) else bytes.get_string_from_ascii()


static func _is_utf8(bytes: PackedByteArray) -> bool:
	var follow := 0
	for byte in bytes:
		if follow > 0:
			if byte & 0xC0 != 0x80:
				return false
			follow -= 1
		elif byte >= 0x80:
			if byte & 0xE0 == 0xC0:
				follow = 1
			elif byte & 0xF0 == 0xE0:
				follow = 2
			elif byte & 0xF8 == 0xF0:
				follow = 3
			else:
				return false
	return follow == 0
