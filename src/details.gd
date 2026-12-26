extends RefCounted
## One reading stop: the machine's picture over the apron, its title, and its
## facts as rows of a quiet label and a strong value. The order and all the
## line breaks stay fixed while paging.

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")

const ZONE := Rect2(90, 84, 900, 420)
const APRON := 540.0
const DIP := 34.0
const TITLE_Y := 640.0
const RULE_Y := 700.0
const TOP := 760.0
const BIG_TOP := 416.0
const BOTTOM := 1552.0
const PITCH := 62
const VALUE := 44
const LABEL := 380.0
const LABEL_SIZE := 40
const CAPTION_SIZE := 64
const CAPTION_PITCH := 84
const EDGE := 1020.0
const ROOM := EDGE - LABEL
const WIDTH := 960.0
const KINDS := ["glass", "logo", "detail"]

var pages: Array[Array] = []
var page := 0
var scale := 1
var _game: Game
var _title := {}
var _title_rows := 0


func prepare(game: Game, section: String, program: String, note: String, message: String, large: bool) -> void:
	scale = 2 if large else 1
	page = 0
	_game = game
	var title_room := 984.0 if large else EDGE - 88.0
	var title_size := 92 if large else 46
	_title = Look.title(Look.BOLD, game.title, title_room, title_size, 46)
	var whole := Look.wrapped(Look.BOLD, game.title, WIDTH, 46 * scale)
	_title_rows = whole.size() if Look.wrapped(Look.BOLD, game.title, title_room, title_size).size() > 2 else 0
	var rows: Array[Dictionary] = []
	for line in whole.slice(0, _title_rows):
		rows.append({"kind": "text", "label": "", "text": line, "height": PITCH * scale})
	if message:
		if large:
			rows.append_array(_fact("", message, "red"))
		else:
			rows.append({"kind": "alarm", "label": "", "text": message, "height": Look.alarm_height(message, 1024.0) + 16.0})
	var last := ""
	if game.last_played > 0:
		var date := Time.get_date_dict_from_unix_time(game.last_played)
		last = "%d %s %d" % [date.day, Game.MONTHS[date.month - 1], date.year]
	var rating := ""
	if game.rating > 0:
		rating = "%.1f out of 10 (%s)" % [game.rating, game.rating_source]
	for pair in [
		["Maker", game.maker], ["Year", str(game.year) if game.year else ""],
		["Type", game.kind.left(1).to_upper() + game.kind.substr(1)], ["Section", section], ["Rating", rating],
		["Played", "Once" if game.starts == 1 else "%d times" % game.starts if game.starts else "Never"],
		["Last played", last], ["Time played", _duration(game.seconds)], ["Program", program],
	]:
		if pair[1]:
			rows.append_array(_fact(pair[0], pair[1]))
	if game.versions.size() > 1:
		rows.append_array(_fact("On this cabinet", ", ".join(game.engines())))
	if note:
		rows.append_array(_group("Note", Look.wrapped(Look.SEMIBOLD, note, _room(), VALUE * scale)))
	var scores := game.scores.filter(func(score): return score.name or score.score)
	if not scores.is_empty():
		var heading := "High score" if scores.size() == 1 else "High scores"
		if large:
			rows.append(_caption(heading))
		for i in scores.size():
			rows.append({"kind": "score", "label": heading if i == 0 and not large else "", "name": scores[i].name, "text": Look.number(scores[i].score), "height": PITCH * scale})
	pages = _paginate(rows)


func _caption(text: String) -> Dictionary:
	return {"kind": "caption", "label": "", "text": text, "height": CAPTION_PITCH}


func _room() -> float:
	return WIDTH if scale == 2 else ROOM


func _fact(label: String, text: String, color := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if scale == 2 and label:
		out.append(_caption(label))
	var lines := Look.wrapped(Look.SEMIBOLD, text, _room(), VALUE * scale)
	for i in lines.size():
		var row := {"kind": "text", "label": label if i == 0 and scale == 1 else "", "text": lines[i], "height": PITCH * scale}
		if color:
			row.color = color
		out.append(row)
	return out


func _group(label: String, lines: PackedStringArray) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if scale == 2:
		out.append(_caption(label))
	for i in lines.size():
		out.append({"kind": "text", "label": label if i == 0 and scale == 1 else "", "text": lines[i], "height": PITCH * scale})
	return out


func _paginate(rows: Array) -> Array[Array]:
	var pitch := PITCH * scale
	var room := BOTTOM - _top() + pitch
	var out: Array[Array] = [[]]
	var used := 0.0
	for row in rows:
		if used + row.height > room and not out[-1].is_empty():
			out.append([])
			used = 0.0
		out[-1].append(row)
		used += row.height
	return out


func _top() -> float:
	if scale == 1:
		return TOP
	return 84.0 if _title_rows else BIG_TOP


static func _duration(seconds: int) -> String:
	if seconds <= 0:
		return ""
	if seconds < 60:
		return "Under a minute"
	@warning_ignore("integer_division")
	var minutes := seconds / 60
	if minutes < 60:
		return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]
	@warning_ignore("integer_division")
	var hours := minutes / 60
	@warning_ignore("integer_division")
	var rest := minutes % 60
	if rest == 0:
		return "%d hour%s" % [hours, "" if hours == 1 else "s"]
	return "%d h %d min" % [hours, rest]


func step(by: int) -> void:
	page = clampi(page + by, 0, pages.size() - 1)


func position() -> String:
	return "Page %d of %d" % [page + 1, pages.size()]


func narration() -> String:
	return (_game.title + " " if page == 0 else "") + words(page)


func words(at: int) -> String:
	var out := PackedStringArray()
	for row in pages[at]:
		for part in [row.label, row.get("name", ""), row.text]:
			if part:
				out.append(part)
	return " ".join(out)


func heading() -> String:
	return _game.title if scale == 2 else " ".join(_title.rows)


func draw(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Look.enamel if scale == 2 else Look.BACK)
	if scale == 2:
		if not _title_rows:
			Look.block(on, Look.BOLD, _game.title, Rect2(48, 52, 984, 284), 184, 92, 2, Look.letters)
	else:
		_picture(on)
		Look.apron(on, Rect2(0, APRON, 1080, 1920 - APRON), DIP)
		var left := 28.0
		if _game.favourite:
			Look.star(on, Vector2(56, TITLE_Y - 2), 25, Look.red)
			left += 60
		for i in _title.rows.size():
			Look.line(on, Look.BOLD, _title.rows[i], Vector2(left, TITLE_Y if _title.rows.size() == 1 else 616.0 + 56 * i), _title.size, Look.letters)
		on.draw_rect(Rect2(28, RULE_Y, 1024, 2), Color(Look.letters, 0.35))
	on.draw_rect(Rect2(60, 1660, WIDTH, 2), Look.letters)
	Look.line(on, Look.SEMIBOLD, position(), Vector2(60, 1716), 40 * scale, Look.letters)
	Look.line(on, Look.SEMIBOLD, "Flippers turn pages" if pages.size() > 1 else "Back to the table", Vector2(60, 1820), 36 * scale, Look.letters)
	var key := Look.key_width("EXIT", 32 * scale)
	Look.key(on, "EXIT", Vector2(EDGE - key, 1820), 32 * scale)
	var pitch := PITCH * scale
	var top := _top() - pitch / 2.0
	for row in pages[page]:
		var middle := top + pitch / 2.0
		match row.kind:
			"alarm":
				Look.alarm(on, row.text, Vector2(28, top + 8.0), 1024)
			"caption":
				Look.line(on, Look.MEDIUM, row.text, Vector2(60, top + CAPTION_PITCH / 2.0), CAPTION_SIZE, Look.faint)
			"score":
				_points(on, row, middle)
			_:
				if row.label:
					Look.line(on, Look.MEDIUM, row.label, Vector2(60, middle), LABEL_SIZE * scale, Look.faint)
				var color: Color = Look.red if row.get("color", "") == "red" else Look.letters
				var points := Look.fitted(Look.SEMIBOLD, row.text, _room(), VALUE * scale, 32 * scale)
				Look.line(on, Look.SEMIBOLD, row.text, Vector2(LABEL if scale == 1 else 60.0, middle), points, color)
		top += row.height


func _points(on: Control, row: Dictionary, middle: float) -> void:
	var points := Look.fitted(Look.SEMIBOLD, row.text, _room(), VALUE * scale, 32 * scale)
	var wide := Look.width(Look.SEMIBOLD, row.text, points)
	if row.label:
		Look.line(on, Look.MEDIUM, row.label, Vector2(60, middle), LABEL_SIZE * scale, Look.faint)
	Look.line(on, Look.SEMIBOLD, row.text, Vector2(EDGE - _room(), middle), points, Look.letters, HORIZONTAL_ALIGNMENT_RIGHT, _room())
	var room := _room() - wide - 28.0
	var name_: String = Look.clipped(Look.MEDIUM, row.name, room, LABEL_SIZE * scale) if room > 0.0 and row.name else ""
	if name_:
		Look.line(on, Look.MEDIUM, name_, Vector2(EDGE - wide - 28.0 - Look.width(Look.MEDIUM, name_, LABEL_SIZE * scale), middle), LABEL_SIZE * scale, Look.faint)


func _picture(on: Control) -> void:
	Look.line(on, Look.SEMIBOLD, "Details", Vector2(60, 56), 36, Look.QUIET)
	var art = on.art
	var picture: Texture2D
	if art:
		for kind in KINDS:
			if art.may_have(_game, kind):
				picture = art.texture(_game, kind)
				break
	if picture:
		on.draw_texture_rect(picture, Look.placed(picture.get_size(), ZONE, 3.0), false)
	else:
		Look.block(on, Look.lamp(), _game.title, ZONE, 200, 84, 4, Look.LIT)
