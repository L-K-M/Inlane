extends Control
## The strip nearest to the player: where you are, which table is lit, and
## the five lanes that rearrange the wall.

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const Views := preload("res://src/views.gd")
const MARGIN := 28.0
const STRIP_Y := 46.0
const TITLE_Y := 136.0
const FACTS_Y := 200.0
const LANES := Rect2(28, 250, 1024, 96)
const LANE_CAP := 142.0

var view := 0
var note := ""
var _game: Game
var _names := PackedStringArray()
var _section := 0
var _shift := 0.0
var _strip := Control.new()


func _ready() -> void:
	_strip.clip_contents = true
	_strip.draw.connect(_draw_strip)
	add_child(_strip)


func show_sections(names: PackedStringArray) -> void:
	_names = names
	var side := MARGIN + Look.cap_size("Tilt").x + 16
	_strip.position = Vector2(side, 0)
	_strip.size = Vector2(size.x - side * 2, STRIP_Y * 2)
	_section = -1
	queue_redraw()


func show_table(game: Game, section: int) -> void:
	_game = game
	if section != _section:
		var first := _section < 0
		_section = section
		if first:
			_shift = _wanted()
	_strip.queue_redraw()
	queue_redraw()


func _process(delta: float) -> void:
	var wanted := _wanted()
	if absf(wanted - _shift) > 0.5:
		_shift = lerpf(_shift, wanted, 1.0 - exp(-16.0 * delta))
		_strip.queue_redraw()


func _widths() -> PackedFloat32Array:
	var widths := PackedFloat32Array()
	for name in _names:
		widths.append(maxf(30.0, Look.width(Look.SEMIBOLD, name, 38) + 14))
	return widths


func _total(widths: PackedFloat32Array) -> float:
	var total := 0.0
	for width in widths:
		total += width
	return total


## A strip that fits stays still. A longer one follows the lit name.
func _wanted() -> float:
	var widths := _widths()
	var total := _total(widths)
	if total <= _strip.size.x or _section < 0 or _section >= widths.size():
		return 0.0
	var middle := widths[_section] / 2
	for i in _section:
		middle += widths[i]
	return clampf(middle - _strip.size.x / 2, 0.0, total - _strip.size.x)


func _draw_strip() -> void:
	if _names.size() < 2:
		return
	var widths := _widths()
	var spare := maxf(0.0, _strip.size.x - _total(widths)) / maxi(1, widths.size())
	spare = minf(spare, 60.0)
	var x := maxf(0.0, (_strip.size.x - _total(widths) - spare * widths.size()) / 2) - _shift
	for i in _names.size():
		var box := Rect2(x, STRIP_Y - 27, widths[i] + spare, 54)
		if i == _section:
			var pill := box if spare < 12 else box.grow_individual(-spare / 2 + 8, 0, -spare / 2 + 8, 0)
			_strip.draw_style_box(_lane(Look.LIT, 14), pill)
		Look.line(
			_strip, Look.SEMIBOLD, _names[i], Vector2(box.position.x, STRIP_Y), 38,
			Look.INK if i == _section else Look.QUIET, HORIZONTAL_ALIGNMENT_CENTER, box.size.x
		)
		x += box.size.x


func _lane(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Look.BACK)
	if _names.size() > 1:
		var side := MARGIN + Look.cap_size("Tilt").x / 2
		Look.cap(self, "Tilt", Vector2(side, STRIP_Y))
		Look.cap(self, "Tilt", Vector2(size.x - side, STRIP_Y))
	if _game:
		var cap := Look.cap_size("Start").x
		var room := size.x - MARGIN * 2 - cap - 20
		var left := MARGIN
		if _game.favourite:
			Look.star(self, Vector2(MARGIN + 24, TITLE_Y - 2), 24)
			left += 62
		var points := Look.fitted(Look.BOLD, _game.title, room - left + MARGIN, 76, 40)
		Look.line(self, Look.BOLD, _game.title, Vector2(left, TITLE_Y), points, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, room - left + MARGIN)
		Look.cap(self, "Start", Vector2(size.x - MARGIN - cap / 2, TITLE_Y))
		var facts := note
		if facts.is_empty():
			var parts := PackedStringArray([_game.origin(), _game.kind, _game.history()])
			facts = ", ".join(Array(parts).filter(func(part): return part != ""))
			facts = facts.left(1).to_upper() + facts.substr(1)
		Look.line(self, Look.MEDIUM, facts, Vector2(MARGIN, FACTS_Y), 38, Look.QUIET, HORIZONTAL_ALIGNMENT_LEFT, size.x - MARGIN * 2)
	_draw_lanes()


func _draw_lanes() -> void:
	var words := 0.0
	for name in Views.NAMES:
		words += Look.width(Look.SEMIBOLD, name, 38)
	var spare := (LANES.size.x - LANE_CAP - words) / Views.NAMES.size()
	var x := LANES.position.x
	draw_style_box(_lane(Look.RAIL, 3), Rect2(x - 3, LANES.position.y, 6, LANES.size.y))
	for i in Views.NAMES.size():
		var width := Look.width(Look.SEMIBOLD, Views.NAMES[i], 38) + spare
		var lane := Rect2(x, LANES.position.y, width, LANES.size.y)
		x += width
		draw_style_box(_lane(Look.RAIL, 3), Rect2(x - 3, LANES.position.y, 6, LANES.size.y))
		if i == view:
			draw_style_box(_lane(Look.LIT, 20), lane.grow_individual(-12, -8, -12, -8))
		Look.line(
			self, Look.SEMIBOLD, Views.NAMES[i], Vector2(lane.position.x, lane.get_center().y),
			38, Look.INK if i == view else Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, width
		)
	Look.cap(self, "Launch", Vector2(LANES.end.x - LANE_CAP / 2 + 12, LANES.get_center().y))
