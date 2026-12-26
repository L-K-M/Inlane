extends Control
## The strip nearest to the player. Start opens the lit table, Tilt changes
## section and Launch changes the way the whole wall is arranged.

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const Views := preload("res://src/views.gd")
const MARGIN := 28.0
const TITLE_Y := 58.0
const FACTS_Y := 123.0
const STRIP_Y := 211.0
const LANES_Y := 308.0
const SECTION_SIZE := 38
const COMPACT_SIZE := 34
const TILT_GAP := 14.0

var view := 0
## Work that goes on in the background. It takes the place of the count.
var note := ""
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
	return MARGIN + Look.cap_size("Tilt", 32, 1).x + TILT_GAP


func _measure(points: int) -> PackedFloat32Array:
	var widths := PackedFloat32Array()
	for label in _names:
		var padding := 12 if label.length() < 4 else 32
		widths.append(Look.width(Look.SEMIBOLD, label, points) + padding)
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
	draw_rect(Rect2(Vector2.ZERO, size), Look.BACK)
	if _game:
		_draw_table()
	_draw_sections()
	_draw_lanes()


func _draw_table() -> void:
	var right := size.x - MARGIN
	var room := right - MARGIN
	var left := MARGIN
	if _game.favourite:
		Look.star(self, Vector2(left + 24, TITLE_Y - 2), 24)
		left += 62
	var edge := Look.start_hint(self, "Open", Vector2(right, TITLE_Y))
	Look.title(self, _game.title, Vector2(left, TITLE_Y), edge - left - 24, 76)
	var aside := note if note else "%s of %s" % [Look.number(_place.x), Look.number(_place.y)]
	var aside_size := 30 if note else 38
	Look.line(self, Look.MEDIUM, aside, Vector2(MARGIN, FACTS_Y), aside_size, Look.QUIET, HORIZONTAL_ALIGNMENT_RIGHT, room)
	room -= Look.width(Look.MEDIUM, aside, aside_size) + 32
	var facts := _game.facts()
	var points := Look.fitted(Look.MEDIUM, facts, room, 38, 28)
	Look.line(self, Look.MEDIUM, facts, Vector2(MARGIN, FACTS_Y), points, Look.QUIET, HORIZONTAL_ALIGNMENT_LEFT, room)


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
	draw_rect(Rect2(0, STRIP_Y - 46, size.x, 92), Look.PANEL)
	var side := MARGIN
	var shuffle := view == Views.SURPRISE
	if _names.size() > 1 or shuffle:
		var cap := Look.cap_size("Tilt", 32, 1).x
		Look.cap(self, "Tilt", Vector2(side + cap / 2, STRIP_Y), 32, -1)
		Look.cap(self, "Tilt", Vector2(size.x - side - cap / 2, STRIP_Y), 32, 1)
		side = _strip_margin()
	var room := size.x - side * 2
	if _names.size() == 1:
		var text := "Shuffle again" if shuffle else _names[0]
		Look.line(self, Look.SEMIBOLD, text, Vector2(side, STRIP_Y), Look.fitted(Look.SEMIBOLD, text, room, 40, 28), Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, room)
		return
	var span := _visible_sections(room)
	var total := minf(room, _total(_widths.slice(span.x, span.y + 1)))
	var count := span.y - span.x + 1
	var gap := minf(40.0, (room - total) / count)
	var x := (size.x - total - gap * (count - 1)) / 2
	for i in range(span.x, span.y + 1):
		var width := minf(room, _widths[i])
		if i == _section:
			Look.insert(self, Rect2(x, STRIP_Y - 29, width, 58), Look.LIT)
		var points := Look.fitted(Look.SEMIBOLD, _names[i], width - 12, _section_size, 26)
		Look.line(self, Look.SEMIBOLD, _names[i], Vector2(x, STRIP_Y), points,
			Look.INK if i == _section else Look.QUIET, HORIZONTAL_ALIGNMENT_CENTER, width)
		x += width + gap


func _draw_lanes() -> void:
	const POINTS := 36
	var cap := Look.cap_size("Launch", 32, 1).x
	Look.cap(self, "Launch", Vector2(MARGIN + cap / 2, LANES_Y), 32, 1)
	var x := MARGIN + cap + 34
	var spare := size.x - MARGIN - x
	for label in Views.NAMES:
		spare -= Look.width(Look.SEMIBOLD, label, POINTS)
	var gap := spare / (Views.NAMES.size() - 1)
	for i in Views.NAMES.size():
		var label: String = Views.NAMES[i]
		var width := Look.width(Look.SEMIBOLD, label, POINTS)
		Look.line(self, Look.SEMIBOLD, label, Vector2(x, LANES_Y), POINTS, Look.LIT if i == view else Look.QUIET)
		if i == view:
			Look.insert(self, Rect2(x, LANES_Y + 33, width, 7), Look.LIT)
		x += width + gap
