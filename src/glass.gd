extends Control
## The upright screen: the backglass of the lit table, and what is known
## about it. Draws for 1920 x 1920 and scales to any other size.

const Game := preload("res://src/game.gd")
const Art := preload("res://src/art.gd")
const Look := preload("res://src/look.gd")
const SIDE := 1920.0
const PICTURE := Rect2(0, 0, 1920, 1330)
const MARGIN := 90.0
const MONTHS := [
	"January", "February", "March", "April", "May", "June", "July",
	"August", "September", "October", "November", "December",
]
## Wait this long before loading, so that running along the wall stays smooth.
const PAUSE := 0.14

var art: Art
var _game: Game
var _next: Game
var _wait := 0.0
var _fade := 1.0


func show_table(game: Game) -> void:
	_next = game
	_wait = PAUSE


func refresh() -> void:
	queue_redraw()


func settle() -> void:
	_wait = 0.0
	_game = _next
	_fade = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if _next != _game:
		_wait -= delta
		if _wait <= 0.0:
			_game = _next
			_fade = 0.0
			queue_redraw()
	elif _fade < 1.0 and _is_loaded():
		_fade = minf(1.0, _fade + delta * 6.0)
		queue_redraw()


func _is_loaded() -> bool:
	for kind in ["glass", "logo", "full"]:
		if art.may_have(_game, kind):
			return art.texture(_game, kind) != null
	return true


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Look.BACK)
	if _game == null:
		return
	var scale_ := minf(size.x, size.y) / SIDE
	draw_set_transform((size - Vector2.ONE * SIDE * scale_) / 2, 0.0, Vector2.ONE * scale_)
	var picture := art.texture(_game, "glass")
	if picture:
		var light := art.exposure(_game, "glass")
		draw_texture_rect(picture, Look.placed(picture.get_size(), PICTURE, 2.0), false, Color(light, light, light, _fade))
	elif not art.may_have(_game, "glass"):
		var logo := art.texture(_game, "logo")
		if logo:
			draw_rect(PICTURE, Color(art.panel(_game), _fade))
			draw_texture_rect(logo, Look.placed(logo.get_size(), PICTURE.grow(-150), 2.0), false, Color(1, 1, 1, _fade))
		elif not art.may_have(_game, "logo"):
			var field := art.texture(_game, "full")
			if field:
				draw_texture_rect(field, Look.placed(field.get_size(), PICTURE, 2.0), false, Color(1, 1, 1, _fade))
	_draw_facts()
	draw_set_transform(Vector2.ZERO)


func _draw_facts() -> void:
	# PinballX also writes empty slots with no initials and a zero score.
	var scores := _game.scores.filter(func(entry): return entry.score != 0 or not entry.name.is_empty()).slice(0, 3)
	var room := SIDE - MARGIN * 2
	var left := room if scores.is_empty() else 1080.0
	var y := PICTURE.end.y + 128
	var title_room := room
	if _game.rating > 0:
		title_room -= _draw_rating(y) + 60
	_draw_title(y, title_room)
	var lines := PackedStringArray()
	var origin := "  ·  ".join(Array([_game.origin(), _game.kind]).filter(func(part): return part != ""))
	if origin:
		lines.append(origin.left(1).to_upper() + origin.substr(1))
	lines.append(_history())
	y += 134
	if not scores.is_empty():
		_draw_scores(scores, Vector2(MARGIN + left + 60, y), room - left - 60)
	for i in lines.size():
		var size_ := Look.fitted(Look.MEDIUM, lines[i], left, 66, 40)
		Look.line(self, Look.MEDIUM, lines[i], Vector2(MARGIN, y), size_, Look.TEXT if i == 0 else Look.QUIET, HORIZONTAL_ALIGNMENT_LEFT, left)
		y += 88
	var programs := _programs(_game.engines(), left)
	for row in programs.rows:
		Look.line(self, Look.MEDIUM, row, Vector2(MARGIN, y), programs.size, Look.QUIET, HORIZONTAL_ALIGNMENT_LEFT, left)
		y += 72


## The machine rating belongs with the title, separate from players' scores.
func _draw_rating(y: float) -> float:
	var x := SIDE - MARGIN
	var rating := "%.1f" % _game.rating
	x -= Look.width(Look.MEDIUM, "/10", 58)
	Look.line(self, Look.MEDIUM, "/10", Vector2(x, y + 14), 58, Look.QUIET)
	x -= Look.width(Look.BOLD, rating, 106) + 8
	Look.line(self, Look.BOLD, rating, Vector2(x, y), 106, Look.TEXT)
	x -= Look.width(Look.MEDIUM, _game.rating_source, 58) + 24
	Look.line(self, Look.MEDIUM, _game.rating_source, Vector2(x, y + 14), 58, Look.QUIET)
	return SIDE - MARGIN - x


func _draw_scores(scores: Array, at: Vector2, room: float) -> void:
	Look.line(self, Look.SEMIBOLD, "High scores", at, 66, Look.TEXT)
	for entry in scores:
		at.y += 88
		var value := Look.number(entry.score)
		var points := Look.fitted(Look.SEMIBOLD, value, room - 150, 66, 32)
		var name_room := room - Look.width(Look.SEMIBOLD, value, points) - 28
		var name_size := Look.fitted(Look.MEDIUM, entry.name, name_room, 66, 32)
		Look.line(self, Look.MEDIUM, entry.name, at, name_size, Look.QUIET, HORIZONTAL_ALIGNMENT_LEFT, name_room)
		Look.line(self, Look.SEMIBOLD, value, at, points, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, room)


## Where a table has no artwork at all, its title takes that room.
func _draw_title(y: float, room: float) -> void:
	if art.may_have(_game, "glass") or art.may_have(_game, "logo") or art.may_have(_game, "full"):
		Look.title(self, _game.title, Vector2(MARGIN, y), room, 150)
		return
	var rows := Look.wrapped(Look.BOLD, _game.title, room, 220)
	for i in rows.size():
		var points := Look.fitted(Look.BOLD, rows[i], room, 220, 84)
		Look.line(self, Look.BOLD, rows[i], Vector2(MARGIN, y - 50 - (rows.size() - 1 - i) * 236), points, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, room)


func _history() -> String:
	if _game.last_played == 0:
		return "Never played"
	var date := Time.get_date_dict_from_unix_time(_game.last_played)
	var times := _game.history()
	var day := "%d %s %d" % [date.day, MONTHS[date.month - 1], date.year]
	if _game.starts == 1:
		return "Played once on " + day
	return times.left(1).to_upper() + times.substr(1) + "  ·  Last on " + day


## Beside the scores there is only room for about two programs. More of them
## continue on a second row, and a program's name is never split.
static func _programs(names: PackedStringArray, room: float) -> Dictionary:
	var whole := PackedStringArray()
	for name_ in names:
		whole.append(name_.replace(" ", Look.TIED))
	var text := "On this cabinet in " + _joined(whole)
	var size_ := Look.fitted(Look.MEDIUM, text, room, 66, 56)
	if Look.width(Look.MEDIUM, text, size_) <= room:
		return {"size": size_, "rows": PackedStringArray([text])}
	size_ = 66
	var rows := Look.wrapped(Look.MEDIUM, text, room, size_)
	while rows.size() > 2 and size_ > 40:
		size_ -= 1
		rows = Look.wrapped(Look.MEDIUM, text, room, size_)
	return {"size": size_, "rows": rows}


static func _joined(names: PackedStringArray) -> String:
	if names.size() < 2:
		return "".join(names)
	return ", ".join(names.slice(0, -1)) + " and " + names[-1]
