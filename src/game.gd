extends RefCounted
## One table on the wall. The same table in several programs is one game with
## several versions.

var id := ""
var title := ""
var sort_key := ""
var letter := ""
var maker := ""
var year := 0
var kind := ""
var favourite := false
var starts := 0
var seconds := 0
var last_played := 0
var scores: Array[Dictionary] = []
var versions: Array[Dictionary] = []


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


## "Gottlieb 1975, electromechanical, never played"
func facts() -> String:
	var parts := PackedStringArray()
	for part in [origin(), kind, history()]:
		if part:
			parts.append(part)
	var text := ", ".join(parts)
	return text.left(1).to_upper() + text.substr(1)


func history() -> String:
	if last_played == 0:
		return "never played"
	return "played once" if starts == 1 else "played %d times" % starts
