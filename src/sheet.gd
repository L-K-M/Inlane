extends Control
## An opened table: its playfield fills the whole screen, life size, with the
## choices on the apron where a real table has its cards.

const Game := preload("res://src/game.gd")
const Art := preload("res://src/art.gd")
const Look := preload("res://src/look.gd")
const Views := preload("res://src/views.gd")
const MARGIN := 40.0
const APRON := 1424.0
const PLAY_ROW := Rect2(28, 1604, 1024, 140)
const ROW := Rect2(28, 1760, 1024, 124)
const LOGO := Rect2(90, 260, 900, 900)
enum { PLAY, BACK, FAVOURITE, MAKER, DECADE }

var art: Art
var game: Game
var amount := 0.0
var choice := 0
## Shown instead of the facts, for example when a table did not start.
var problem := ""
## While a table runs: what happens now. The choices are gone until it ends.
var busy := ""
## Why there is no Play button, for tables that cannot be started.
var refusal := ""
## Says for a version why it cannot be started, or "".
var ask := func(_version: Dictionary) -> String: return ""
var _playable: Array[Dictionary] = []
var _from := Rect2()
var _wanted := 0.0
var _shade := Look.shade(Color(Look.BACK, 0.0), Color(Look.BACK, 0.97))


func open(new_game: Game, from: Rect2) -> void:
	game = new_game
	_from = from
	_wanted = 1.0
	problem = ""
	busy = ""
	refusal = ""
	_playable.clear()
	for version in game.versions:
		var reason: String = ask.call(version)
		if reason.is_empty():
			_playable.append(version)
		elif refusal.is_empty():
			refusal = reason
	if not _playable.is_empty():
		refusal = ""
	choice = _latest()
	queue_redraw()


## The version that was played last is the one to play again.
func _latest() -> int:
	var best := 0
	for i in _playable.size():
		if _playable[i].get("last", 0) > _playable[best].get("last", 0):
			best = i
	return best


## The picture shrinks back to where the table is now.
func close(to: Rect2) -> void:
	_from = to
	_wanted = 0.0


func is_open() -> bool:
	return _wanted > 0.0


func settle() -> void:
	amount = _wanted
	queue_redraw()


func choices() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for version in _playable:
		list.append({"id": PLAY, "row": 0, "lines": _play_lines(version), "version": version})
	list.append({"id": BACK, "row": 1, "lines": ["Back to", "the wall"]})
	list.append({"id": FAVOURITE, "row": 1, "lines": ["Remove from" if game.favourite else "Add to", "favourites"]})
	if game.maker:
		list.append({"id": MAKER, "row": 1, "lines": ["More by", game.maker]})
	if game.year:
		list.append({"id": DECADE, "row": 1, "lines": ["More from", "the " + Views.decade_name(game)]})
	return list


## The program is only named where there is a choice.
func _play_lines(version: Dictionary) -> Array:
	if _playable.size() == 1:
		return ["Play"]
	var lines := ["Play", "in " + version.engine]
	var twins := _playable.filter(func(other): return other.engine == version.engine)
	if twins.size() > 1:
		var note: String = version.note
		if note.is_empty():
			note = "Version %d" % (twins.find(version) + 1)
		if _engines() == 1:
			return ["Play", note]
		lines.append(note)
	return lines


func _engines() -> int:
	var names := {}
	for version in _playable:
		names[version.engine] = true
	return names.size()


## Left and right run through all choices in reading order.
func step(by: int) -> bool:
	return _to(clampi(choice + by, 0, choices().size() - 1))


## Up and down change the row and stay close to the same place.
func climb(by: int) -> bool:
	var list := choices()
	var row: int = list[choice].row + by
	var places := range(list.size()).filter(func(i): return list[i].row == row)
	if places.is_empty():
		return false
	var here := _box(choice, list).get_center().x
	var best: int = places[0]
	for i in places:
		if absf(_box(i, list).get_center().x - here) < absf(_box(best, list).get_center().x - here):
			best = i
	return _to(best)


func _to(new_choice: int) -> bool:
	if new_choice == choice:
		return false
	choice = new_choice
	queue_redraw()
	return true


func _box(i: int, list: Array[Dictionary]) -> Rect2:
	var row: int = list[i].row
	var area := PLAY_ROW if row == 0 else ROW
	var places := range(list.size()).filter(func(other): return list[other].row == row)
	var gap := 16.0
	var width := (area.size.x - gap * (places.size() - 1)) / places.size()
	return Rect2(area.position.x + places.find(i) * (width + gap), area.position.y, width, area.size.y)


func _process(delta: float) -> void:
	visible = amount > 0.0 or _wanted > 0.0
	if amount != _wanted:
		amount = move_toward(amount, _wanted, delta * 4.5)
		queue_redraw()


func _draw() -> void:
	if game == null or amount <= 0.0:
		return
	var ease_ := 1.0 - pow(1.0 - amount, 3.0)
	var box := Rect2(
		_from.position.lerp(Vector2.ZERO, ease_), _from.size.lerp(size, ease_)
	)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.BACK, ease_))
	var small := art.texture(game, "tile")
	var large := art.texture(game, "full")
	if small and (large == null or ease_ < 1.0):
		draw_texture_rect(small, box, false)
	if large:
		var place := Look.placed(large.get_size(), Rect2(Vector2.ZERO, size), 4.0)
		place.position.y = 0.0 if place.size.y < size.y else place.position.y
		draw_texture_rect(large, place if ease_ == 1.0 else box, false, Color(1, 1, 1, ease_))
	var fade := clampf(amount * 3.0 - 2.0, 0.0, 1.0)
	if fade > 0.0:
		_draw_apron(fade, large != null)


func _draw_apron(fade: float, has_picture: bool) -> void:
	draw_set_transform(Vector2(0, (1.0 - fade) * 60.0))
	if has_picture:
		draw_texture_rect(_shade, Rect2(0, APRON - 170, size.x, 170), false, Color(1, 1, 1, fade))
	draw_rect(Rect2(0, APRON, size.x, size.y - APRON + 60), Color(Look.BACK, 0.97 * fade))
	var logo := art.texture(game, "logo")
	if logo and not has_picture:
		draw_texture_rect(logo, Look.placed(logo.get_size(), LOGO, 2.0), false, Color(1, 1, 1, fade))
	var room := size.x - MARGIN * 2
	var points := Look.fitted(Look.BOLD, game.title, room, 88, 44)
	Look.line(self, Look.BOLD, game.title, Vector2(MARGIN, 1486), points, Color(Look.TEXT, fade), HORIZONTAL_ALIGNMENT_LEFT, room)
	var parts := PackedStringArray([game.origin(), game.kind, game.history()])
	var facts := ", ".join(Array(parts).filter(func(part): return part != ""))
	facts = facts.left(1).to_upper() + facts.substr(1)
	if problem and busy.is_empty():
		facts = problem
	var small_points := Look.fitted(Look.MEDIUM, facts, room, 42, 30)
	Look.line(self, Look.MEDIUM, facts, Vector2(MARGIN, 1558), small_points, Color(Look.TEXT, fade), HORIZONTAL_ALIGNMENT_LEFT, room)
	_draw_buttons(fade)
	draw_set_transform(Vector2.ZERO)


func _draw_buttons(fade: float) -> void:
	if busy:
		Look.line(self, Look.BOLD, busy, Vector2(MARGIN, 1660), 76, Color(Look.TEXT, fade), HORIZONTAL_ALIGNMENT_LEFT, size.x - MARGIN * 2)
		Look.line(self, Look.MEDIUM, "The exit button brings you back here.", Vector2(MARGIN, 1744), 42, Color(Look.QUIET, fade), HORIZONTAL_ALIGNMENT_LEFT, size.x - MARGIN * 2)
		return
	var list := choices()
	for i in list.size():
		var play: bool = list[i].id == PLAY
		Look.button(self, _box(i, list), list[i].lines, i == choice, fade, 64 if play else 40)
	if _playable.is_empty():
		_paragraph(refusal, Rect2(MARGIN, PLAY_ROW.position.y, size.x - MARGIN * 2, PLAY_ROW.size.y), Color(Look.QUIET, fade))


## One or two lines, as large as they fit.
func _paragraph(text: String, box: Rect2, color: Color) -> void:
	var points := 44
	while points > 30 and Look.MEDIUM.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x, points).y > box.size.y:
		points -= 2
	var height := Look.MEDIUM.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x, points).y
	var top := box.get_center().y - height / 2 + Look.MEDIUM.get_ascent(points)
	draw_multiline_string(Look.MEDIUM, Vector2(box.position.x, top), text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x, points, 2, color)
