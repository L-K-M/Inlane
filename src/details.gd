extends RefCounted
## One reading stop. Lay out the print and the spoken pages together.

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const WIDTH := 960.0
const TOP := 96.0
const BOTTOM := 1624.0
const BODY := 42
const PITCH := 54
var pages: Array[PackedStringArray] = []
var page := 0
var scale := 1
var _print: Array[Array] = []
var _y := TOP


func prepare(game: Game, section: String, program: String, note: String, message: String, large: bool) -> void:
	scale = 2 if large else 1
	page = 0
	pages.clear()
	_print.clear()
	_new_page()
	var size := Look.fitted(Look.BOLD, game.title, WIDTH, 86 * scale, 58 * scale)
	for line in Look.wrapped(Look.BOLD, game.title, WIDTH, size):
		_row(line, Look.BOLD, size, size * 1.24)
	var origin := PackedStringArray()
	for fact in [game.origin(), game.kind.capitalize()]:
		if fact:
			origin.append(fact)
	_text("  ·  ".join(origin))
	_text(section)
	_text(game.rating_text())
	if message:
		_group("Notice", message)
	if program:
		_group("Selected program", program)
	if game.versions.size() > 1:
		_text("On this cabinet in " + ", ".join(game.engines()))
	if note:
		_group("Player note", note)
	_group("Play history", game.play_history())
	if game.seconds > 0:
		_text("Recorded time  " + _time(game.seconds))
	var scores := game.scores.filter(func(entry): return entry.score or entry.name)
	if not scores.is_empty():
		_heading("High scores")
		for score in scores:
			_score(score.name, Look.number(score.score))


static func _time(seconds: int) -> String:
	var minutes := floori(seconds / 60.0)
	if minutes == 0:
		return "%d sec" % seconds
	if minutes < 60:
		return "%d min" % minutes
	return "%d hr %d min" % [floori(minutes / 60.0), minutes % 60]


func _new_page() -> void:
	_y = TOP
	pages.append(PackedStringArray())
	_print.append([])


func _group(label: String, text: String) -> void:
	_heading(label)
	_text(text)


func _heading(label: String) -> void:
	# Keep the heading and at least the first line together.
	if _y + (42 + 2 * PITCH) * scale > BOTTOM:
		_new_page()
	elif _y > TOP:
		_y += 42 * scale
	_row(label, Look.BOLD, BODY * scale, PITCH * scale, true)


func _text(text: String) -> void:
	for line in Look.wrapped(Look.MEDIUM, text, WIDTH, BODY * scale):
		_row(line, Look.MEDIUM, BODY * scale, PITCH * scale)


func _score(initials: String, value: String) -> void:
	var size := BODY * scale
	var room := WIDTH - Look.width(Look.SEMIBOLD, value, size) - 32 * scale
	if Look.width(Look.MEDIUM, initials, size) <= room:
		_row(initials, Look.MEDIUM, size, PITCH * scale, false, value)
	else:
		_text(initials)
		_text(value)


func _row(text: String, face: Font, size: int, height: float, heading := false, score := "") -> void:
	if _y + height > BOTTOM:
		_new_page()
	pages[-1].append((text + " " + score).strip_edges())
	_print[-1].append({"text": text, "face": face, "size": size, "y": _y + height / 2,
		"heading": heading, "score": score})
	_y += height


func step(by: int) -> void:
	page = clampi(page + by, 0, pages.size() - 1)


func position() -> String:
	return "Page %d of %d" % [page + 1, pages.size()]


func draw(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Look.enamel)
	for row in _print[page]:
		var at := Vector2(60, row.y)
		Look.line(on, row.face, row.text, at, row.size, Look.red if row.heading else Look.letters)
		if row.score:
			Look.line(on, Look.SEMIBOLD, row.score, at, row.size, Look.letters, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH)
	on.draw_rect(Rect2(60, 1660, WIDTH, 3), Look.letters)
	if pages.size() > 1:
		Look.line(on, Look.SEMIBOLD, position(), Vector2(60, 1720), 40 * scale, Look.faint)
		Look.line(on, Look.SEMIBOLD, "Flippers turn pages", Vector2(60, 1820), 36 * scale, Look.letters)
	var y := 1820 if pages.size() > 1 else 1770
	var label := "Table" if pages.size() > 1 else "Back to the table"
	var width := Look.width(Look.SEMIBOLD, label, 36 * scale)
	var x := 1020 - width if pages.size() > 1 else 60 + Look.key_width("EXIT", 32 * scale) + 16 * scale
	Look.key(on, "EXIT", Vector2(x - Look.key_width("EXIT", 32 * scale) - 16 * scale, y), 32 * scale)
	Look.line(on, Look.SEMIBOLD, label, Vector2(x, y), 36 * scale, Look.letters)
