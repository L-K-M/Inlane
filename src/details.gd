extends RefCounted
## The score card: everything Inlane knows about a table. It is printed on an apron that comes up
## as far as the text needs, so the playfield stays in sight above a short one. Lines are broken
## and shared out to pages once, and both stay fixed while paging.

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const SCREEN := 1920.0
## Where the values stand beside their labels. Large print has them below.
const COLUMN := 300.0
## From the edge of the apron to the text, and what the last line keeps free for the buttons.
const HEAD := 84.0
const FOOT := 132.0
const FOOT_LARGE := 420.0
## An apron that needs pages leaves this much of the screen.
const HIGHEST := 60.0
enum { LETTERS, FAINT, RED }

## Pages of lines, and each line is a dictionary: its height, the gap before it and its parts.
var pages: Array[Array] = []
var page := 0
var large := false
var margin := 28.0
var width := 1024.0
var _lines: Array[Dictionary] = []


func prepare(game: Game, section: String, program: String, engine: String, note: String, message: String, large_print: bool) -> void:
	large = large_print
	margin = 48.0 if large else 28.0
	width = 1080 - margin * 2
	page = 0
	_lines.clear()
	_add_title(game)
	var start := _lines.size()
	_add_fact("Problem", message, RED)
	for i in range(start, _lines.size()):
		_lines[i].fault = true
		_lines[i].parts[0].ink = RED
	_add_scores(game.scores.filter(func(score): return score.score or score.name))
	_add_fact("Owner's note", note)
	_add_fact("Played", game.play_time())
	_add_fact("Last played", game.last_day())
	_add_fact("Rating", game.rating_text() if game.rating > 0 else "Not rated")
	_add_fact("Plays in", program)
	_add_fact("Also in" if program else "Made for", ", ".join(Array(game.engines()).filter(func(name): return name != engine)))
	_add_fact("On the wall", section)
	_share_out()


func _add_title(game: Game) -> void:
	var left := 0.0 if not game.favourite else 104.0 if large else 68.0
	var most := 164 if large else 112
	var least := 116 if large else 84
	var size := Look.fitted(Look.BOLD, game.title, width - left, most, least)
	for row in Look.wrapped(Look.BOLD, game.title, width - left, size):
		_lines.append({"height": size * 1.08, "gap": 0.0, "parts": [_part(row, Look.BOLD, size, left)]})
	if game.favourite and _lines:
		_lines[0].star = 40.0 if large else 28.0
	var points := 80 if large else 50
	var origin := game.origin()
	var beside := Look.width(Look.SEMIBOLD, origin, points) + points * 0.5 if origin else 0.0
	var parts := [_part(origin, Look.SEMIBOLD, points)] if origin else []
	if game.kind and beside + Look.width(Look.MEDIUM, game.kind, points) <= width:
		parts.append(_part(game.kind, Look.MEDIUM, points, beside, FAINT))
		_lines.append({"height": points * 1.2, "gap": 8.0, "parts": parts})
		return
	for text in [origin, game.kind]:
		_add_rows(text, Look.SEMIBOLD if text == origin else Look.MEDIUM, points, 0.0, LETTERS if text == origin else FAINT, 8.0)


## Places, names and scores in columns. The dots lead from one to the other, as on a printed card.
func _add_scores(scores: Array) -> void:
	if scores.is_empty():
		return
	_add_label("High score" if scores.size() == 1 else "High scores")
	var points := 88 if large else 68
	var left := points * 0.8 if scores.size() > 1 else 0.0
	for i in scores.size():
		var value := Look.number(scores[i].score)
		var size := Look.fitted(Look.SEMIBOLD, value, width, points, 32)
		var room := width - left - Look.width(Look.SEMIBOLD, value, size) - 60
		var place := [_part(str(i + 1), Look.MEDIUM, points, 0.0, FAINT)] if scores.size() > 1 else []
		var score := _part(value, Look.SEMIBOLD, size, 0.0, LETTERS, true)
		if Look.width(Look.SEMIBOLD, scores[i].name, points) <= room:
			var name_ := [_part(scores[i].name, Look.SEMIBOLD, points, left)] if scores[i].name else []
			_lines.append({"height": points * 1.2, "gap": 0.0, "parts": place + name_ + [score], "dots": true})
			continue
		var at := _lines.size()
		_add_rows(scores[i].name, Look.SEMIBOLD, points, left, LETTERS, 0.0)
		_lines[at].parts = place + _lines[at].parts
		_lines[-1].keep = true
		_lines.append({"height": points * 1.2, "gap": 0.0, "parts": [score]})


func _add_label(text: String) -> void:
	var points := 64 if large else 42
	_lines.append({"height": points * 1.25, "gap": 40.0, "parts": [_part(text, Look.MEDIUM, points, 0.0, FAINT)], "keep": true})


func _add_fact(label: String, text: String, ink := LETTERS) -> void:
	if text.strip_edges().is_empty():
		return
	var at := _lines.size()
	if large:
		_add_label(label)
		_add_rows(text, Look.MEDIUM, 80, 0.0, ink, 0.0)
		_lines[at].group_end = _lines.size()
		return
	var follows: bool = at > 0 and _lines[at - 1].get("column", false)
	_add_rows(text, Look.MEDIUM, 46, COLUMN, ink, 14.0 if follows else 40.0)
	_lines[at].group_end = _lines.size()
	_lines[at].parts.push_front(_part(label, Look.MEDIUM, 42, 0.0, FAINT))
	for i in range(at, _lines.size()):
		_lines[i].column = true


func _add_rows(text: String, face: Font, size: int, left: float, ink: int, gap: float) -> void:
	for row in Look.wrapped(face, text, width - left, size):
		_lines.append({"height": size * 1.2, "gap": gap, "parts": [_part(row, face, size, left, ink)]})
		gap = 0.0


static func _part(text: String, face: Font, size: int, x := 0.0, ink := LETTERS, right := false) -> Dictionary:
	return {"text": text, "face": face, "size": size, "x": x, "ink": ink, "right": right}


func _share_out() -> void:
	pages.clear()
	var room := SCREEN - (HEAD + FOOT_LARGE if large else HIGHEST + HEAD + FOOT)
	var y := 0.0
	var lines: Array[Dictionary] = []
	for i in _lines.size():
		var line := _lines[i]
		var needed: float = line.height
		if line.get("keep", false) and i + 1 < _lines.size():
			needed += _lines[i + 1].height
		# Move a short fact as a unit. A long note can use the rest of this page.
		if "group_end" in line:
			var whole: float = line.height
			for j in range(i + 1, line.group_end):
				whole += _lines[j].height + _lines[j].gap
				if whole > room:
					break
			if whole <= room:
				needed = whole
		if lines and y + line.gap + needed > room:
			pages.append(lines)
			lines = []
			y = 0.0
		# Lines have their place from here on. Nothing is left above the first one.
		line.y = y + (line.gap if lines else 0.0) + line.height / 2
		y = line.y + line.height / 2
		lines.append(line)
	pages.append(lines)


func step(by: int) -> void:
	page = clampi(page + by, 0, pages.size() - 1)


## Where the edge of the apron is. It does not move from page to page.
func top() -> float:
	if large:
		return 0.0
	if pages.size() > 1:
		return HIGHEST
	var last: Dictionary = pages[0][-1]
	return SCREEN - FOOT - HEAD - last.y - last.height / 2


func position() -> String:
	return "Page %d of %d" % [page + 1, pages.size()] if pages.size() > 1 else ""


## The page as one text, for screen readers.
func spoken() -> String:
	var rows := PackedStringArray()
	for line in pages[page]:
		rows.append(" ".join(line.parts.map(func(part): return part.text)))
	return "\n".join(rows)


func draw(on: Control) -> void:
	var y := top()
	if large:
		on.draw_rect(Rect2(0, 0, on.size.x, SCREEN), Look.enamel)
	else:
		Look.apron(on, Rect2(0, y, on.size.x, SCREEN - y + 60), 44)
	for line in pages[page]:
		_draw_line(on, line, y + HEAD + line.y)
	if large:
		_draw_large_footer(on)
		return
	var key := Look.key_width("EXIT")
	var word := Look.width(Look.SEMIBOLD, "Table", 34)
	Look.line(on, Look.SEMIBOLD, "Table", Vector2(margin + width - word, 1882), 34, Look.letters)
	Look.key(on, "EXIT", Vector2(margin + width - word - 12 - key, 1882))
	if pages.size() > 1:
		Look.line(on, Look.SEMIBOLD, "Flippers turn pages", Vector2(margin, 1882), 34, Look.letters)
		Look.line(on, Look.SEMIBOLD, position(), Vector2(margin, 1882), 34, Look.letters, HORIZONTAL_ALIGNMENT_CENTER, width)


func _draw_large_footer(on: Control) -> void:
	var rows := ["Exit to the table"]
	if pages.size() > 1:
		rows = [position(), "Flippers turn pages", "Exit to the table"]
	for i in rows.size():
		var y := 1796 - 130 * (rows.size() - 1 - i)
		Look.line(on, Look.SEMIBOLD, rows[i], Vector2(margin, y), 68, Look.letters, HORIZONTAL_ALIGNMENT_CENTER, width)


func _draw_line(on: Control, line: Dictionary, y: float) -> void:
	var inks := [Look.letters, Look.faint, Look.red]
	var from := margin
	var to := margin + width
	if line.get("fault", false):
		on.draw_rect(Rect2(margin - 18, y - line.height / 2, 8, line.height), Look.red)
	if "star" in line:
		Look.star(on, Vector2(margin + line.star, y - 2), line.star, Look.red)
	for part in line.parts:
		var wide := Look.width(part.face, part.text, part.size)
		var x: float = margin + (width - wide if part.right else part.x)
		Look.line(on, part.face, part.text, Vector2(x, y), part.size, inks[part.ink])
		if part.right:
			to = x
		else:
			from = x + wide
	if line.get("dots", false):
		var base: float = y + line.height * 0.27
		var x := ceilf((from + 16) / 20) * 20
		while x <= to - 16:
			on.draw_circle(Vector2(x, base), 2.5, Look.faint, true, -1.0, true)
			x += 20
