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
const TITLE_Y := 1486.0
const FACTS_Y := 1558.0
enum { PLAY, BACK, FAVOURITE, MAKER, DECADE }

var art: Art
var game: Game
var amount := 0.0
var choice := 0
## Shown instead of the facts, for example when a table did not start.
var problem := ""
## While a table runs: what happens now. The choices are gone until it ends.
var busy := ""
## What a player should know while a slow program starts, or "".
var patience := ""
## Why there is no Play button, for tables that cannot be started.
var refusal := ""
## Says for a version why it cannot be started, or "".
var ask := func(_version: Dictionary) -> String: return ""
var _playable: Array[Dictionary] = []
var _from := Rect2()
var _wanted := 0.0
var _shade := Look.shade(Color(Look.BACK, 0.0), Look.BACK)


func open(new_game: Game, from: Rect2) -> void:
	game = new_game
	_from = from
	_wanted = 1.0
	problem = ""
	busy = ""
	patience = ""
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


## The program is only named where there is a choice, and then its name is what counts.
func _play_lines(version: Dictionary) -> Array:
	if _playable.size() == 1:
		return ["Play"]
	var lines := ["Play in", version.engine]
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
	# It opens as bright as on the wall and settles on what suits the large picture.
	var light := art.exposure(game)
	if large:
		light = lerpf(light, art.exposure(game, "full"), ease_)
	if not art.may_have(game, "tile"):
		draw_rect(box, art.panel(game))
	if small and (large == null or ease_ < 1.0):
		draw_texture_rect(small, box, false, Color(light, light, light))
	if large:
		var place := Look.placed(large.get_size(), Rect2(Vector2.ZERO, size), 4.0)
		place.position.y = 0.0 if place.size.y < size.y else place.position.y
		draw_texture_rect(large, place if ease_ == 1.0 else box, false, Color(light, light, light, ease_))
	var fade := clampf(amount * 3.0 - 2.0, 0.0, 1.0)
	if fade > 0.0:
		_draw_apron(fade, small != null or large != null)


func _draw_apron(fade: float, has_picture: bool) -> void:
	draw_set_transform(Vector2(0, (1.0 - fade) * 60.0))
	draw_texture_rect(_shade, Rect2(0, APRON - 170, size.x, 170), false, Color(1, 1, 1, fade))
	draw_rect(Rect2(0, APRON, size.x, size.y - APRON + 60), Color(Look.BACK, fade))
	if not has_picture:
		var size_ := "logo" if art.may_have(game, "logo") else "glass"
		var picture := art.texture(game, size_)
		if picture:
			draw_texture_rect(picture, Look.placed(picture.get_size(), LOGO, 2.0), false, Color(1, 1, 1, fade))
		elif not art.may_have(game, "tile") and not art.may_have(game, "full") and not art.may_have(game, size_):
			Look.line(self, Look.MEDIUM, "No picture of this table", Vector2(0, LOGO.get_center().y), 46, Color(Look.QUIET, fade), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var failed := problem != "" and busy.is_empty()
	var room := size.x - MARGIN * 2
	# The title makes way for a second row.
	var up: float = (Look.problem_rows(problem, room, 42, 2).rows.size() - 1) * 50.0 if failed else 0.0
	var y := TITLE_Y - up
	var left := MARGIN
	if game.favourite:
		Look.star(self, Vector2(MARGIN + 28, y - 2), 28, Color(Look.STAR, fade))
		left += 72
	var points := Look.fitted(Look.BOLD, game.title, room + MARGIN - left, 88, 44)
	Look.line(self, Look.BOLD, game.title, Vector2(left, y), points, Color(Look.TEXT, fade), HORIZONTAL_ALIGNMENT_LEFT, room + MARGIN - left)
	if failed:
		Look.problem(self, problem, Vector2(MARGIN, FACTS_Y - up), room, 42, fade, 2)
	else:
		var facts := game.facts()
		Look.line(self, Look.MEDIUM, facts, Vector2(MARGIN, FACTS_Y), Look.fitted(Look.MEDIUM, facts, room, 42, 30), Color(Look.TEXT, fade), HORIZONTAL_ALIGNMENT_LEFT, room)
	_draw_buttons(fade)
	draw_set_transform(Vector2.ZERO)


func _draw_buttons(fade: float) -> void:
	if busy:
		Look.line(self, Look.BOLD, busy, Vector2(MARGIN, 1660), 76, Color(Look.TEXT, fade), HORIZONTAL_ALIGNMENT_LEFT, size.x - MARGIN * 2)
		var y := 1744.0
		for text in [patience, "The exit button brings you back here."]:
			if text:
				Look.line(self, Look.MEDIUM, text, Vector2(MARGIN, y), 42, Color(Look.QUIET, fade), HORIZONTAL_ALIGNMENT_LEFT, size.x - MARGIN * 2)
				y += 58
		return
	var list := choices()
	# The names of the programs share one size, the largest at which all of them fit.
	var name_size := 52
	for i in _playable.size():
		if list[i].lines.size() > 1:
			name_size = mini(name_size, Look.fitted(Look.SEMIBOLD, list[i].lines[1], _box(i, list).size.x - 24, 52, 26))
	for i in list.size():
		var points := [40, 40]
		if list[i].id == PLAY:
			points = [64] if list[i].lines.size() == 1 else [32, name_size, 32]
		Look.button(self, _box(i, list), list[i].lines, points, i == choice, fade)
	if _playable.is_empty():
		Look.problem(self, refusal, Vector2(MARGIN, PLAY_ROW.position.y + 28), size.x - MARGIN * 2, 42, fade, 3)
