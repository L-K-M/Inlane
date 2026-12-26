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


## Short, independently scannable facts for the playfield.
func facts() -> String:
	var parts := PackedStringArray()
	for part in [origin(), kind, rating_text(), history()]:
		if part:
			parts.append(part)
	var text := "  ·  ".join(parts)
	return text.left(1).to_upper() + text.substr(1)


func history() -> String:
	if last_played == 0:
		return "never played"
	return "played once" if starts == 1 else "played %d times" % starts


func play_history() -> String:
	if last_played == 0:
		return "Never played"
	var date := Time.get_date_dict_from_unix_time(last_played)
	var times := history()
	var day := "%d %s %d" % [date.day, MONTHS[date.month - 1], date.year]
	if starts == 1:
		return "Played once on " + day
	return times.left(1).to_upper() + times.substr(1) + ", last on " + day
