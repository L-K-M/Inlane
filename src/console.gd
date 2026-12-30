extends Control
## The apron: the painted steel nearest to the player. Black plates are real
## buttons, and red plates say where you are.

const Large := preload("res://src/large.gd")
const Art := preload("res://src/art.gd")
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
const STRIP_Y := 212.0
const LANES_Y := 278.0
const HAND_Y := 334.0
const VIEW_SIZE := 36
const NEVER := "NEVER PLAYED"

var large_print := false
var covered := false
var scanning := false
## The machine does not play until somebody lets go of Tilt.
var tilted := false
var art: Art
var preview: Game
var view := 0
## The orders that Launch goes through.
var views: Array[int] = [Views.MINE, Views.LETTERS, Views.DECADES, Views.MAKERS, Views.RATINGS]
## Work that goes on in the background. Displayed beside the origin.
var note := ""
## The title prefix being typed on a keyboard, or "".
var find := ""
## How far the plunger is pulled, 0 to 1, and what a shot can choose from.
var pull := 0.0
var shots := PackedStringArray()
var counts := PackedInt32Array()
## Launch acts when it is let go. Its plate shows that it has been pressed.
var pressed := false
var has_plunger := false
var back := ""
var _game: Game
var _place := Vector2i.ZERO
var _names := PackedStringArray()
var _section := 0
var index := {}
var _title := {}


func show_sections(names: PackedStringArray) -> void:
	_names = names
	index.clear()
	queue_redraw()


func show_table(game: Game, section: int, place: Vector2i) -> void:
	_game = game
	_place = place
	_section = section
	if game:
		_title = Look.title(Look.BOLD, game.title, _open_x() - 24 - (88 if game.favourite else 28), 82, 40)
	if not _names.is_empty():
		index = _index()
	queue_redraw()


## Only these three names need measuring, even for thousands of sections.
func _index() -> Dictionary:
	var name_ := _names[_section]
	var count := "%s of %s" % [Look.number(_place.x), Look.number(_place.y)]
	var jump := _names.size() > 1
	var before := _names[_section - 1] if jump else ""
	var next := _names[(_section + 1) % _names.size()] if jump else ""
	# With two sections both Tilt keys reach the same name; showing it on
	# both sides reads as a mistake. Leave the left side empty.
	if _names.size() == 2:
		before = ""
	var plate := Rect2(332, 182, 416, 60)
	var count_room := 172.0
	var face := Look.SEMIBOLD
	if Look.width(face, before, 32) > 180 or Look.width(face, next, 32) > 180 \
			or Look.width(face, name_, 32) > 208 or Look.width(face, count, 32) > count_room:
		before = ""
		next = ""
		plate = Rect2(140, 182, 800, 60)
		count_room = maxf(count_room, Look.width(face, count, 36))
	var label_room := plate.size.x - count_room - 36
	return {
		"plate": plate, "jump": jump, "before": before, "next": next,
		"label": Look.clipped(face, name_, label_room, 32),
		"label_size": Look.fitted(face, name_, label_room, 40, 32),
		"label_room": label_room, "count": count, "count_room": count_room,
		"count_size": Look.fitted(face, count, count_room, 36, 32),
	}


func _draw() -> void:
	if tilted:
		if large_print:
			draw_rect(Rect2(Vector2.ZERO, size), Look.enamel)
		else:
			Look.apron(self, Rect2(Vector2.ZERO, size), DIP)
		var room := Rect2(MARGIN, 60, size.x - MARGIN * 2, size.y - 90)
		Look.block(self, Look.lamp(900), "TILT", room, 400 if large_print else 260, 200, 1, Look.letters)
		return
	if large_print:
		Large.wall(self)
		return
	Look.apron(self, Rect2(Vector2.ZERO, size), DIP)
	if pull > 0.0:
		_draw_pull()
		return
	if _game:
		_draw_table()
	_draw_sections()
	_draw_views()
	if find:
		_draw_find(size.x - MARGIN * 2)
		return
	var arcade := _game and _game.is_arcade()
	var choose := "FLIPPERS CHOOSE A GAME" if arcade else "FLIPPERS CHOOSE A TABLE"
	var pick := "PULL TO PICK ONE" if has_plunger else "HOLD LAUNCH TO PICK ONE"
	if back:
		var label := "Back to " + back
		var edge := Look.key_width("EXIT")
		var width := Look.width(Look.SEMIBOLD, choose, 34) + 48 + edge + 12 + Look.width(Look.SEMIBOLD, label, 34)
		var x := (size.x - width) / 2
		Look.arrows(self, HAND_Y, width, 34)
		Look.line(self, Look.SEMIBOLD, choose, Vector2(x, HAND_Y), 34, Look.red)
		x += Look.width(Look.SEMIBOLD, choose, 34) + 48
		Look.key(self, "EXIT", Vector2(x, HAND_Y))
		Look.line(self, Look.SEMIBOLD, label, Vector2(x + edge + 12, HAND_Y), 34, Look.letters)
	elif arcade and view != Views.ARCADE:
		# Elsewhere the plunger only picks pinball tables.
		Look.hands(self, HAND_Y, choose, 34)
	else:
		Look.hands(self, HAND_Y, choose + "      " + pick, 34)


func _draw_table() -> void:
	var right := size.x - MARGIN
	var left := MARGIN
	if _game.favourite:
		Look.star(self, Vector2(left + 24, TITLE_Y - 2), 25, Look.red)
		left += 60
	var open := _open_x()
	Look.key(self, "START", Vector2(open, TITLE_Y), 34)
	Look.line(self, Look.SEMIBOLD, "Open", Vector2(open + Look.key_width("START", 34) + 12, TITLE_Y), 38, Look.letters)
	var title := Look.title(Look.SEMIBOLD, _game.title, open - 24 - left, 60, 40) if scanning else _title
	var title_font := Look.SEMIBOLD if scanning else Look.BOLD
	for i in title.rows.size():
		var y: float = TITLE_Y if title.rows.size() == 1 else 74.0 + 48 * i
		Look.line(self, title_font, title.rows[i], Vector2(left, y), title.size, Look.letters)
	if title.rows.size() > 1:
		# The second row sits at y=122 and the note at FACTS_Y=143, only 21px
		# apart. Draw the note only when its left edge clears the second row's
		# right edge with a minimum gap, measured with the actual fonts.
		if note and _note_clears_row(title_font, title.rows[1], title.size, left, note, size.x):
			Look.line(self, Look.MEDIUM, note, Vector2(MARGIN, FACTS_Y), 38, Look.faint, HORIZONTAL_ALIGNMENT_RIGHT, right - MARGIN)
		return
	if note:
		Look.line(self, Look.MEDIUM, note, Vector2(MARGIN, FACTS_Y), 38, Look.faint, HORIZONTAL_ALIGNMENT_RIGHT, right - MARGIN)
		right -= Look.width(Look.MEDIUM, note, 38) + 24
	Look.facts(self, _game, Vector2(MARGIN, FACTS_Y), right - MARGIN, 38)


## Whether a right-aligned note at FACTS_Y clears a title row horizontally.
## The row starts at `left` and the note ends at `screen_width - MARGIN`.
## A 12px minimum gap keeps them visually separate.
static func _note_clears_row(font: Font, row_text: String, row_size: int, left: float, note: String, screen_width: float) -> bool:
	var row_right := left + Look.width(font, row_text, row_size)
	var note_width := Look.width(Look.MEDIUM, note, 38)
	var note_left := screen_width - MARGIN - note_width
	return note_left > row_right + 12.0


## Start and what it does end at the right margin. The title has the room before it.
static func _open_x() -> float:
	return 1052 - Look.key_width("START", 34) - 12 - Look.width(Look.SEMIBOLD, "Open", 38)


func _draw_find(room: float) -> void:
	var label := "FIND  " + find
	var points := Look.fitted(Look.SEMIBOLD, label, room, 38, 32)
	Look.line(self, Look.SEMIBOLD, label, Vector2(MARGIN, HAND_Y), points, Look.red, HORIZONTAL_ALIGNMENT_CENTER, room)


func _draw_sections() -> void:
	if index.is_empty():
		return
	draw_rect(Rect2(MARGIN, RULE_Y, 1024, 2), Color(Look.letters, 0.35))
	if index.jump:
		Look.key(self, "TILT", Vector2(MARGIN, STRIP_Y), 32, -1)
		Look.key(self, "TILT", Vector2(1052 - Look.key_width("TILT", 32, true), STRIP_Y), 32, 1)
		Look.line(self, Look.SEMIBOLD, index.before, Vector2(136, STRIP_Y), 32, Look.letters, HORIZONTAL_ALIGNMENT_CENTER, 180)
		Look.line(self, Look.SEMIBOLD, index.next, Vector2(764, STRIP_Y), 32, Look.letters, HORIZONTAL_ALIGNMENT_CENTER, 180)
	var plate: Rect2 = index.plate
	Look.plate(self, plate, Look.here)
	Look.line(self, Look.SEMIBOLD, index.label, Vector2(plate.position.x + 12, STRIP_Y), index.label_size, Color.WHITE)
	Look.line(self, Look.SEMIBOLD, index.count, Vector2(plate.end.x - 12 - index.count_room, STRIP_Y), index.count_size, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, index.count_room)


func _draw_views() -> void:
	Look.key(self, "LAUNCH", Vector2(MARGIN, LANES_Y + (3 if pressed else 0)), 32, 1)
	var lane := 864.0 / views.size()
	for i in views.size():
		var label: String = Views.NAMES[views[i]]
		var x := 188 + i * lane
		Look.line(self, Look.SEMIBOLD, label, Vector2(x, LANES_Y), VIEW_SIZE, Look.letters, HORIZONTAL_ALIGNMENT_CENTER, lane)
		if views[i] == view:
			var width := Look.width(Look.SEMIBOLD, label, VIEW_SIZE) + 12
			draw_rect(Rect2(x + (lane - width) / 2, 302, width, 4), Look.letters)


## What a pull can do now. In the arcade order it picks a video game.
func pull_text() -> String:
	if shots.is_empty():
		return "No playable arcade games" if view == Views.ARCADE else "No playable pinball tables"
	return "Release to pick a " + _word()


func eligible() -> String:
	var number := counts[Plunger.zone(pull, shots.size())]
	return "%s eligible %s%s" % [Look.number(number), _word(), "" if number == 1 else "s"]


func _word() -> String:
	return "game" if view == Views.ARCADE else "table"


func _draw_pull() -> void:
	var count := shots.size()
	if not count:
		Look.block(self, Look.BOLD, pull_text(), Rect2(28, 64, 1024, 164), 82, 44, 2, Look.letters)
		Look.line(self, Look.SEMIBOLD, "Release to cancel", Vector2(MARGIN, 256), 48, Look.faint, HORIZONTAL_ALIGNMENT_CENTER, 1024)
		return
	Look.line(self, Look.BOLD, pull_text(), Vector2(MARGIN, 92), 82, Look.letters)
	Look.key(self, "EXIT", Vector2(MARGIN, 158))
	Look.line(self, Look.SEMIBOLD, "Cancel", Vector2(MARGIN + Look.key_width("EXIT") + 12, 158), 38, Look.letters)
	Look.line(self, Look.MEDIUM, eligible(), Vector2(MARGIN, 158), 38, Look.faint, HORIZONTAL_ALIGNMENT_RIGHT, 1024)
	var width := (size.x - MARGIN * 2 - 16 * (count - 1)) / count
	for i in count:
		var box := Rect2(MARGIN + i * (width + 16), 204, width, 132)
		var lit := i == Plunger.zone(pull, count)
		Look.choice(self, box, lit)
		Look.line(self, Look.lamp(900), shots[i], Vector2(box.position.x, box.get_center().y), Look.fitted(Look.lamp(900), shots[i], width - 30, 66, 32), Look.on_choice(lit), HORIZONTAL_ALIGNMENT_CENTER, width)
