extends RefCounted
## One table on the wall. The same table in several programs is one game with
## several versions.

const MONTHS := [
	"January", "February", "March", "April", "May", "June", "July",
	"August", "September", "October", "November", "December",
]

## What the lists call an entry that is no pinball table.
const ARCADE := "arcade game"

var id := ""
## Previous, unqualified PinballX title keys, for reading old favourites.
var legacy_ids := PackedStringArray()
var favourite_id := ""
var title := ""
var sort_key := ""
var letter := ""
var maker := ""
var year := 0
var kind := ""
## Out of ten. Zero means unrated.
var rating := 0.0
var rating_source := ""
var favourite := false
var starts := 0
var seconds := 0
var last_played := 0
var scores: Array[Dictionary] = []
var versions: Array[Dictionary] = []
## Whether the owner has left a note for this table in notes.cfg.
var has_note := false
## Cached strings. Entries for fields that never change after loading
## (maker, year, rating) are keyed by name alone. Entries for fields that
## change after a game (starts, seconds, last_played) include those values
## in the key, so a changed field produces a fresh entry without an
## explicit invalidation call.
var _cache := {}


func is_arcade() -> bool:
	return kind == ARCADE


func decade() -> int:
	@warning_ignore("integer_division")
	return year / 10 * 10


func engines() -> PackedStringArray:
	var names := PackedStringArray()
	for version in versions:
		if version.engine not in names:
			names.append(version.engine)
	return names


## "Gottlieb 1975", or as much of it as the lists know.
func origin() -> String:
	if "origin" not in _cache:
		_cache["origin"] = " ".join([maker, str(year) if year else ""]).strip_edges()
	return _cache["origin"]


func rating_text() -> String:
	if "rating_text" not in _cache:
		_cache["rating_text"] = "%s %.1f/10" % [rating_source, rating] if rating > 0 else ""
	return _cache["rating_text"]


func history() -> String:
	var key := "history:%d:%d" % [last_played, starts]
	if key not in _cache:
		if last_played == 0:
			_cache[key] = "never played"
		else:
			_cache[key] = "played once" if starts == 1 else "played %d times" % starts
	return _cache[key]


func play_history() -> String:
	var key := "play_history:%d:%d" % [last_played, starts]
	if key not in _cache:
		if last_played == 0:
			_cache[key] = "Never played"
		else:
			var times := history()
			if starts == 1:
				_cache[key] = "Played once on " + last_day()
			else:
				_cache[key] = times.left(1).to_upper() + times.substr(1) + ", last on " + last_day()
	return _cache[key]


## "1 October 2024", or "" for a table that nobody has played.
func last_day() -> String:
	var key := "last_day:%d" % last_played
	if key not in _cache:
		if last_played == 0:
			_cache[key] = ""
		else:
			var date := Time.get_date_dict_from_unix_time(last_played)
			_cache[key] = "%d %s %d" % [date.day, MONTHS[date.month - 1], date.year]
	return _cache[key]


## "12 times, 3 h 20 min in all". Old lists count the starts without the time.
func play_time() -> String:
	var key := "play_time:%d:%d:%d" % [last_played, starts, seconds]
	if key not in _cache:
		if last_played == 0:
			_cache[key] = "Never"
		else:
			var times := "Once" if starts == 1 else "%d times" % starts
			if seconds == 0:
				_cache[key] = times
			else:
				_cache[key] = "%s, %s%s" % [times, duration(seconds), "" if starts == 1 else " in all"]
	return _cache[key]


static func duration(length: int) -> String:
	var minutes := maxi(1, roundi(length / 60.0))
	if minutes < 60:
		return "%d min" % minutes
	@warning_ignore("integer_division")
	var hours := "%d h" % (minutes / 60)
	return hours + (" %d min" % (minutes % 60) if minutes % 60 else "")
