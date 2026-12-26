extends Control
## The apron: the painted steel nearest to the player. Black plates are real
## buttons, and red plates say where you are.

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const Plunger := preload("res://src/plunger.gd")
const Views := preload("res://src/views.gd")
const MARGIN := 28.0
## How far the upper edge dips in the middle.
const DIP := 34.0
const TITLE_Y := 82.0
const FACTS_Y := 143.0
const RULE_Y := 173.0
const STRIP_Y := 211.0
const LANES_Y := 278.0
const HAND_Y := 338.0
const SECTION_SIZE := 40
const COMPACT_SIZE := 34
const VIEW_SIZE := 36
const TILT_GAP := 14.0
const NEVER := "NEVER PLAYED"

var view := 0
## Work that goes on in the background. It takes the place of the count.
var note := ""
## How far the plunger is pulled, 0 to 1, and what a shot can choose from.
var pull := 0.0
var shots := PackedStringArray()
## Launch acts when it is let go. Its plate shows that it has been pressed.
var pressed := false
var has_plunger := false
var _game: Game
var _place := Vector2i.ZERO
var _names := PackedStringArray()
var _section := 0
var _widths := PackedFloat32Array()
var _section_size := SECTION_SIZE


func show_sections(names: PackedStringArray) -> void:
	_names = names
	_section_size = SECTION_SIZE
	_widths = _measure(SECTION_SIZE)
	# A slight reduction lets a whole alphabet fit. Longer lists like
	# makers still need a window, so keep those at full size.
	var room := size.x - _strip_margin() * 2
	if _total(_widths) > room:
		var compact := _measure(COMPACT_SIZE)
		if _total(compact) <= room:
			_widths = compact
			_section_size = COMPACT_SIZE
	queue_redraw()


func _strip_margin() -> float:
	return MARGIN + Look.key_width("TILT", 32, true) + TILT_GAP


func _measure(points: int) -> PackedFloat32Array:
	var widths := PackedFloat32Array()
	for label in _names:
		widths.append(Look.width(Look.SEMIBOLD, label, points) + (10 if label.length() < 4 else 28))
	return widths


func _total(widths: PackedFloat32Array) -> float:
	var total := 0.0
	for width in widths:
		total += width
	return total


func show_table(game: Game, section: int, place: Vector2i) -> void:
	_game = game
	_place = place
	_section = section
	queue_redraw()


func _draw() -> void:
	Look.apron(self, Rect2(Vector2.ZERO, size), DIP)
	if pull > 0.0:
		_draw_pull()
		return
	if _game:
		_draw_table()
	_draw_sections()
	_draw_views()
	Look.hands(self, HAND_Y, "FLIPPER BUTTONS CHOOSE A TABLE, THE PLUNGER PICKS ONE" if has_plunger else "FLIPPER BUTTONS CHOOSE A TABLE", 34)


func _draw_table() -> void:
	var right := size.x - MARGIN
	var left := MARGIN
	if _game.favourite:
		Look.star(self, Vector2(left + 24, TITLE_Y - 2), 25, Look.red)
		left += 60
	Look.key(self, "START", Vector2(836, TITLE_Y), 34)
	Look.line(self, Look.SEMIBOLD, "Open", Vector2(848 + Look.key_width("START", 34), TITLE_Y), 38, Look.letters)
	var title := Look.title(Look.BOLD, _game.title, 812 - left, 82, 40)
	for i in title.rows.size():
		var y: float = TITLE_Y if title.rows.size() == 1 else 74.0 + 48 * i
		Look.line(self, Look.BOLD, title.rows[i], Vector2(left, y), title.size, Look.letters)
	if title.rows.size() > 1:
		return
	var aside := note if note else "%s of %s" % [Look.number(_place.x), Look.number(_place.y)]
	Look.line(self, Look.MEDIUM, aside, Vector2(MARGIN, FACTS_Y), 38, Look.faint, HORIZONTAL_ALIGNMENT_RIGHT, right - MARGIN)
	Look.facts(self, _game, Vector2(MARGIN, FACTS_Y), right - MARGIN - Look.width(Look.MEDIUM, aside, 38) - 24, 38)


## Keep as many whole sections as fit, expanding from the one in use.
## The strip stays still whenever it can show every section.
func _visible_sections(room: float) -> Vector2i:
	var first := _section
	var last := _section
	var left := 0.0
	var right := 0.0
	room -= _widths[_section]
	while room > 0:
		var before := first > 0 and _widths[first - 1] <= room
		var after := last + 1 < _names.size() and _widths[last + 1] <= room
		if before and (not after or left <= right):
			first -= 1
			left += _widths[first]
			room -= _widths[first]
		elif after:
			last += 1
			right += _widths[last]
			room -= _widths[last]
		else:
			break
	return Vector2i(first, last)


func _draw_sections() -> void:
	if _names.is_empty():
		return
	draw_rect(Rect2(MARGIN, RULE_Y, size.x - MARGIN * 2, 2), Color(Look.letters, 0.35))
	var side := MARGIN
	if _names.size() > 1:
		Look.key(self, "TILT", Vector2(MARGIN, STRIP_Y), 32, -1)
		Look.key(self, "TILT", Vector2(size.x - MARGIN - Look.key_width("TILT", 32, true), STRIP_Y), 32, 1)
		side = _strip_margin()
	var room := size.x - side * 2
	if _names.size() == 1:
		Look.line(self, Look.SEMIBOLD, _names[0], Vector2(side, STRIP_Y), Look.fitted(Look.SEMIBOLD, _names[0], room, 40, 28), Look.letters, HORIZONTAL_ALIGNMENT_CENTER, room)
		return
	var span := _visible_sections(room)
	var total := minf(room, _total(_widths.slice(span.x, span.y + 1)))
	var count := span.y - span.x + 1
	var gap := minf(26.0, (room - total) / count)
	var x := (size.x - total - gap * (count - 1)) / 2
	for i in range(span.x, span.y + 1):
		var width := minf(room, _widths[i])
		if i == _section:
			Look.plate(self, Rect2(x - 3, STRIP_Y - 28, width + 6, 56), Look.here)
		Look.line(self, Look.SEMIBOLD, _names[i], Vector2(x, STRIP_Y), Look.fitted(Look.SEMIBOLD, _names[i], width - 8, _section_size, 26),
			Color.WHITE if i == _section else Look.letters, HORIZONTAL_ALIGNMENT_CENTER, width)
		x += width + gap


func _draw_views() -> void:
	Look.key(self, "LAUNCH", Vector2(MARGIN, LANES_Y + (3 if pressed else 0)), 32, 1)
	var x := MARGIN + Look.key_width("LAUNCH", 32, true) + 20
	var spare := size.x - MARGIN - x
	for label in Views.NAMES:
		spare -= Look.width(Look.SEMIBOLD, label, VIEW_SIZE) + 28
	var gap := minf(52.0, spare / (Views.NAMES.size() - 1))
	for i in Views.NAMES.size():
		var label: String = Views.NAMES[i]
		var width := Look.width(Look.SEMIBOLD, label, VIEW_SIZE) + 28
		if i == view:
			Look.plate(self, Rect2(x, LANES_Y - 26, width, 52), Look.here)
		Look.line(self, Look.SEMIBOLD, label, Vector2(x, LANES_Y), VIEW_SIZE, Color.WHITE if i == view else Look.letters, HORIZONTAL_ALIGNMENT_CENTER, width)
		x += width + gap


func _draw_pull() -> void:
	Look.line(self, Look.BOLD, "Let go to shoot for a table", Vector2(MARGIN, 92), 82, Look.letters)
	var count := shots.size()
	if count > 1:
		var how := "A little for one you know, all the way for one you have never played." if shots[-1] == NEVER else "How far you pull decides which."
		Look.line(self, Look.MEDIUM, how, Vector2(MARGIN, 158), 38, Look.faint)
	var width := (size.x - MARGIN * 2 - 16 * (count - 1)) / count
	for i in count:
		var box := Rect2(MARGIN + i * (width + 16), 204, width, 132)
		var lit := i == Plunger.zone(pull, count)
		Look.choice(self, box, lit)
		Look.line(self, Look.lamp(900), shots[i], Vector2(box.position.x, box.get_center().y), Look.fitted(Look.lamp(900), shots[i], width - 30, 66, 30), Look.on_choice(lit), HORIZONTAL_ALIGNMENT_CENTER, width)
