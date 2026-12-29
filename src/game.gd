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
## Single-entry caches for the moderate-cost methods. Each stores the last
## result alongside the input values it was computed from; a changed input
## invalidates automatically. Bounded to one entry per method per game.
var _ld_cache := ""
var _ld_input := -1
var _ph_cache := ""
var _ph_last := -1
var _ph_starts := -1
var _pt_cache := ""
var _pt_last := -1
var _pt_starts := -1
var _pt_seconds := -1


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
	return " ".join([maker, str(year) if year else ""]).strip_edges()


func rating_text() -> String:
	return "%s %.1f/10" % [rating_source, rating] if rating > 0 else ""


func history() -> String:
	if last_played == 0:
		return "never played"
	return "played once" if starts == 1 else "played %d times" % starts


func play_history() -> String:
	if _ph_last != last_played or _ph_starts != starts:
		_ph_last = last_played
		_ph_starts = starts
		if last_played == 0:
			_ph_cache = "Never played"
		else:
			var times := history()
			if starts == 1:
				_ph_cache = "Played once on " + last_day()
			else:
				_ph_cache = times.left(1).to_upper() + times.substr(1) + ", last on " + last_day()
	return _ph_cache


## "1 October 2024", or "" for a table that nobody has played.
func last_day() -> String:
	if _ld_input != last_played:
		_ld_input = last_played
		if last_played == 0:
			_ld_cache = ""
		else:
			var date := Time.get_date_dict_from_unix_time(last_played)
			_ld_cache = "%d %s %d" % [date.day, MONTHS[date.month - 1], date.year]
	return _ld_cache


## "12 times, 3 h 20 min in all". Old lists count the starts without the time.
func play_time() -> String:
	if _pt_last != last_played or _pt_starts != starts or _pt_seconds != seconds:
		_pt_last = last_played
		_pt_starts = starts
		_pt_seconds = seconds
		if last_played == 0:
			_pt_cache = "Never"
		else:
			var times := "Once" if starts == 1 else "%d times" % starts
			if seconds == 0:
				_pt_cache = times
			else:
				_pt_cache = "%s, %s%s" % [times, duration(seconds), "" if starts == 1 else " in all"]
	return _pt_cache


static func duration(length: int) -> String:
	var minutes := maxi(1, roundi(length / 60.0))
	if minutes < 60:
		return "%d min" % minutes
	@warning_ignore("integer_division")
	var hours := "%d h" % (minutes / 60)
	return hours + (" %d min" % (minutes % 60) if minutes % 60 else "")
