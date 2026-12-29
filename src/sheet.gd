extends Control
## An opened table: its playfield fills the whole screen, life size, with the
## choices on the apron where a real table has its cards.

const Details := preload("res://src/details.gd")
const Large := preload("res://src/large.gd")
const Game := preload("res://src/game.gd")
const Art := preload("res://src/art.gd")
const Look := preload("res://src/look.gd")
const Views := preload("res://src/views.gd")

signal idle_started(game: Game)

const MARGIN := 28.0
const APRON := 1440.0
const DIP := 44.0
const PLAY_ROW := Rect2(28, 1626, 1024, 132)
const ROW := Rect2(28, 1774, 1024, 76)
const LOGO := Rect2(90, 260, 900, 900)
const TITLE_Y := 1526.0
const FACTS_Y := 1592.0
const EXIT_Y := 1882.0
## The owner's note: how wide a row is, and how many rows there are at most.
const NOTE_ROOM := 700.0
const NOTE_ROWS := 3
enum { PLAY, BACK, FAVOURITE, MAKER, DECADE }

var reading := false
## How far the score card has come up, 0 to 1.
var _rise := 0.0
var details := Details.new()
var large_print := false
var _choices: Array[Dictionary] = []
var art: Art
var game: Game
var peers := {}
var amount := 0.0
var choice := 0
var version_at := 0
## Nobody has touched the controls for a while, and the cabinet shows this table.
var idle := false
## Minutes of the game that has just ended, or 0.
var after := 0
## What the owner wants players to know about this table.
var advice := ""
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
## Says for a version what the owner has noted, or "".
var advise := func(_game: Game, _version: Dictionary) -> String: return ""
var _playable: Array[Dictionary] = []
var _from := Rect2()
var _wanted := 0.0
## While nobody is there: the table that comes next, and the dark in between.
var _coming: Game
## An opened table is drawn as it was until the dark covers it, although it is idle already.
var _undisturbed := false
var _veil := 0.0
## Reduced motion: the table fades in at its full size instead of growing.
var still := false


func open(new_game: Game, from: Rect2) -> void:
	reading = false
	_rise = 0.0
	game = new_game
	_from = from
	_wanted = 1.0
	problem = ""
	busy = ""
	patience = ""
	refusal = ""
	after = 0
	_undisturbed = false
	idle = false
	_coming = null
	revalidate(false)


func revalidate(keep_focus := true) -> void:
	var selected := _playable[version_at] if keep_focus and _playable else {}
	var focus := int(_choices[choice].id) if keep_focus and _choices else -1
	_playable.clear()
	refusal = ""
	for version in game.versions:
		var reason: String = ask.call(version)
		if reason.is_empty():
			_playable.append(version)
		elif refusal.is_empty():
			refusal = reason
	if not _playable.is_empty():
		refusal = ""
	version_at = _playable.find(selected) if selected in _playable else _latest()
	_find_advice()
	rebuild(focus)


func program() -> String:
	if _playable.is_empty():
		return ""
	var version := _playable[version_at]
	var name_: String = version.engine
	if version.get("note", ""):
		name_ += ", " + version.note
	if _playable.size() > 1:
		name_ += "  ·  Version %d of %d" % [version_at + 1, _playable.size()]
	return name_


func read_details(section: String) -> void:
	reading = not reading
	if reading:
		var engine: String = "" if _playable.is_empty() else _playable[version_at].engine
		details.prepare(game, section, program(), engine, advice, problem if problem else refusal, large_print)
	queue_redraw()


## A note can be about one program only.
func _find_advice() -> void:
	advice = advise.call(game, game.versions[0] if _playable.is_empty() else _playable[version_at])


## The version that was played last is the one to play again.
func _latest() -> int:
	var best := 0
	for i in _playable.size():
		if _playable[i].get("last", 0) > _playable[best].get("last", 0):
			best = i
	return best


## Shows a table without anybody asking for it.
func swap(new_game: Game, from: Rect2) -> void:
	if is_open():
		_coming = new_game
		if not idle:
			_undisturbed = true
		# From here on the buttons belong to the resting cabinet. Start must not play a table
		# that is about to be exchanged.
		idle = true
	else:
		_show_idle(new_game, from)


func _show_idle(new_game: Game, from: Rect2) -> void:
	open(new_game, from)
	idle = true
	idle_started.emit(game)


func cancel_swap() -> void:
	_coming = null


## Somebody wants the table that is shown.
func keep() -> void:
	_coming = null
	idle = false
	_undisturbed = false
	rebuild()


func looks_idle() -> bool:
	return idle and not _undisturbed


## The picture shrinks back to where the table is now.
func close(to: Rect2) -> void:
	reading = false
	_coming = null
	_from = to
	_wanted = 0.0


func is_open() -> bool:
	return _wanted > 0.0


func settle() -> void:
	amount = _wanted
	_veil = 0.0
	queue_redraw()


func choices() -> Array[Dictionary]:
	return _choices


func rebuild(focus := -1) -> void:
	var list: Array[Dictionary] = []
	if _playable.is_empty():
		# So that Start twice, which plays any other table, does no harm here.
		list.append({"id": BACK, "row": 1, "lines": ["Back to the wall"]})
	else:
		list.append({"id": PLAY, "row": 0, "lines": ["SHOOT AGAIN" if after else "PLAY"], "version": _playable[version_at]})
	list.append({"id": FAVOURITE, "row": 1, "lines": ["Remove favourite" if game.favourite else "Add to favourites"]})
	var related: Dictionary = peers.get(game.id, {})
	if Views.MAKERS in related:
		list.append({"id": MAKER, "row": 1, "lines": ["Next by " + game.maker]})
	if Views.DECADES in related:
		list.append({"id": DECADE, "row": 1, "lines": ["Next from the " + Views.decade_name(game)]})
	choice = 0
	for i in list.size():
		var item := list[i]
		item.box = _box(i, list)
		item.enabled = true
		item.label = item.lines[0]
		item.description = program() if item.id == PLAY else item.label
		if Look.width(Look.SEMIBOLD, item.label, 32) > item.box.size.x - 24:
			if item.id == MAKER:
				item.label = "Same maker"
			elif item.id == DECADE:
				item.label = "Same decade"
			else:
				item.label = Look.clipped(Look.SEMIBOLD, item.label, item.box.size.x - 24, 32)
		if item.id == focus:
			choice = i
	_choices = list
	queue_redraw()


## Another program or author of the same table.
func turn(by: int) -> bool:
	if _playable.size() < 2 or busy:
		return false
	version_at = posmod(version_at + by, _playable.size())
	choice = 0
	_find_advice()
	problem = ""
	rebuild()
	return true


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
	var here: float = list[choice].box.get_center().x
	var best: int = places[0]
	for i in places:
		if absf(list[i].box.get_center().x - here) < absf(list[best].box.get_center().x - here):
			best = i
	return _to(best)


func slide(by: int) -> bool:
	var at := choice + by
	if at < 0 or at >= _choices.size() or _choices[at].row != _choices[choice].row:
		return false
	return _to(at)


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
		amount = move_toward(amount, _wanted, delta / 0.12 if still else delta * 4.5)
		queue_redraw()
	var rise := 1.0 if reading else 0.0
	if _rise != rise:
		_rise = rise if still or large_print else move_toward(_rise, rise, delta / 0.2)
		queue_redraw()
	if _coming:
		_veil = move_toward(_veil, 1.0, delta / (0.3 if still else 0.25))
		if _veil == 1.0:
			_show_idle(_coming, _from)
			amount = 1.0
		queue_redraw()
	elif _veil > 0.0:
		_veil = move_toward(_veil, 0.0, delta / (0.3 if still else 0.35))
		queue_redraw()


func _draw() -> void:
	if reading and large_print and _rise == 1.0:
		modulate.a = 1.0
		details.draw(self)
		return
	if game == null or amount <= 0.0:
		return
	modulate.a = amount if still else 1.0
	if large_print and not looks_idle():
		Large.sheet(self)
		draw_rect(Rect2(Vector2.ZERO, size), Color(Look.BACK, _veil))
		return
	var grown := 1.0 if still else amount
	var ease_ := 1.0 - pow(1.0 - grown, 3.0)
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
	var fade := clampf(grown * 3.0 - 2.0, 0.0, 1.0)
	if _rise == 1.0 and not large and not small and details.top() > 240:
		var area := Rect2(48, 48, size.x - 96, details.top() - 96)
		var picture: Texture2D
		for kind in ["glass", "logo", "mark"]:
			if art.may_have(game, kind):
				picture = art.texture(game, kind)
				break
		if picture:
			draw_texture_rect(picture, Look.placed(picture.get_size(), area, 3.0), false)
		else:
			Look.block(self, Look.lamp(), game.title, area, 160, 64, 4, Look.TEXT)
	elif fade > 0.0 and _rise < 1.0:
		_draw_apron(fade, small != null or large != null)
	if _rise > 0.0:
		draw_set_transform(Vector2(0, pow(1.0 - _rise, 3.0) * (size.y - details.top())))
		details.draw(self)
		draw_set_transform(Vector2.ZERO)
	if _veil > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Look.BACK, _veil))


func _draw_apron(fade: float, has_picture: bool) -> void:
	draw_set_transform(Vector2(0, (1.0 - fade) * 60.0))
	var failed := problem != "" and busy.is_empty()
	var room := size.x - MARGIN * 2
	# The apron grows for a second row.
	var lift := Look.alarm_height(problem, room) - 58.0 if failed else 0.0
	var left := MARGIN + (68 if game.favourite else 0)
	var title := Look.title(Look.BOLD, game.title, size.x - MARGIN - left, 92, 46)
	var up := lift + (68 if title.rows.size() > 1 else 0)
	Look.apron(self, Rect2(0, APRON - up, size.x, size.y - APRON + up + 60), DIP, fade)
	if advice and not looks_idle():
		_draw_advice(fade, up)
	if not has_picture:
		var size_ := "logo" if art.may_have(game, "logo") else "glass"
		var picture := art.texture(game, size_)
		if picture:
			draw_texture_rect(picture, Look.placed(picture.get_size(), LOGO, 2.0), false, Color(1, 1, 1, fade))
		elif not art.may_have(game, "tile") and not art.may_have(game, "full") and not art.may_have(game, size_):
			var field := Rect2(60, 300, 960, minf(800, APRON - up - 540))
			Look.block(self, Look.lamp(), game.title, field, 144, 64, 5, Color(Look.TEXT, fade))
	if game.favourite:
		Look.star(self, Vector2(MARGIN + 28, TITLE_Y - up - 2), 28, Color(Look.red, fade))
	for i in title.rows.size():
		Look.line(self, Look.BOLD, title.rows[i], Vector2(left, TITLE_Y - up + i * 56), title.size, Color(Look.letters, fade))
	if failed:
		Look.alarm(self, problem, Vector2(MARGIN, FACTS_Y - 29 - lift), room, fade)
	elif after:
		Look.line(self, Look.SEMIBOLD, "You played %d minute%s." % [after, "" if after == 1 else "s"], Vector2(MARGIN, FACTS_Y), 42, Color(Look.letters, fade))
	else:
		Look.facts(self, game, Vector2(MARGIN, FACTS_Y), room, 42, fade)
	_draw_buttons(fade)
	draw_set_transform(Vector2.ZERO)


## A card on the glass, where owners tape theirs.
func _draw_advice(fade: float, up: float) -> void:
	var points := 40
	while points > 32 and not _fits(advice, points):
		points -= 1
	var rows := note_rows(advice, points)
	var width := 0.0
	for row in rows:
		width = maxf(width, Look.width(Look.SEMIBOLD, row, points))
	var box := Rect2(MARGIN, APRON - up - 34 - rows.size() * 50 - 36, width + 64, rows.size() * 50 + 36)
	Look.plate(self, box, Color(Look.note_paper, fade), 4)
	Look.plate(self, box.grow(-8), Color.TRANSPARENT, 4, 3, Color(Look.note_ink, fade))
	for i in rows.size():
		Look.line(self, Look.SEMIBOLD, rows[i], Vector2(box.position.x + 32, box.position.y + 43 + i * 50), points, Color(Look.note_ink, fade))


static func _fits(text: String, points: int) -> bool:
	var rows := Look.wrapped(Look.SEMIBOLD, text, NOTE_ROOM, points)
	return rows.size() <= NOTE_ROWS and Array(rows).all(func(row): return Look.width(Look.SEMIBOLD, row, points) <= NOTE_ROOM)


## The rows of a note. What does not fit is cut, and the last row says so.
static func note_rows(text: String, points: int) -> PackedStringArray:
	return Look.limited(Look.SEMIBOLD, text, NOTE_ROOM, points, NOTE_ROWS)


## The two lines that tell somebody who walks by how to go on. With 200 % text they are as large
## as the other commands, so that they can be read from as far away as the picture.
func _draw_idle(fade: float) -> void:
	var sizes := idle_sizes()
	Look.key(self, "START", Vector2(MARGIN, 1706), sizes.x, 0, fade)
	Look.line(self, Look.SEMIBOLD, "opens this table", Vector2(MARGIN + Look.key_width("START", sizes.x) + 20, 1706), sizes.y, Color(Look.letters, fade))
	Look.hands(self, 1840, "FLIPPER BUTTONS SHOW ALL TABLES", sizes.z, fade)


## Point sizes of the START plate, of "opens this table" and of the line about the flippers.
func idle_sizes() -> Vector3i:
	return Vector3i(68, 76, 64) if large_print else Vector3i(44, 54, 42)


func _draw_buttons(fade: float) -> void:
	if looks_idle():
		_draw_idle(fade)
		return
	if busy:
		Look.key(self, "EXIT", Vector2(MARGIN, EXIT_Y), 32, 0, fade)
		Look.line(self, Look.SEMIBOLD, "ends the game and brings you back here", Vector2(MARGIN + Look.key_width("EXIT") + 12, EXIT_Y), 34, Color(Look.letters, fade))
		Look.line(self, Look.lamp(900), busy.to_upper(), Vector2(MARGIN, 1690), 104, Color(Look.letters, fade))
		if patience:
			Look.line(self, Look.MEDIUM, patience, Vector2(MARGIN, 1786), 42, Color(Look.faint, fade))
		return
	_footer(fade)
	for i in _choices.size():
		var item := _choices[i]
		var box: Rect2 = item.box
		if item.id == PLAY or i == choice:
			Look.choice(self, box, i == choice, fade)
		if item.id == PLAY:
			_draw_play(box, item.version, i == choice, fade)
		else:
			if i > 0 and _choices[i-1].row == item.row:
				draw_rect(Rect2(box.position.x - 9, box.get_center().y - 18, 2, 36), Color(Look.faint, fade))
			var points := Look.fitted(Look.SEMIBOLD, item.label, box.size.x - 24, 40, 32)
			Look.line(self, Look.SEMIBOLD, item.label, Vector2(box.position.x, box.get_center().y), points, Color(Look.on_choice(i == choice), fade), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	if _playable.is_empty():
		Look.alarm(self, refusal, PLAY_ROW.position, PLAY_ROW.size.x, fade)


func _footer(fade: float) -> void:
	var pairs := [["", "Flippers choose"], ["START", "Select"], ["LAUNCH", "Details"], ["EXIT", "Wall"]]
	var room := ROW.size.x
	for pair in pairs:
		room -= Look.width(Look.SEMIBOLD, pair[1], 34)
		if pair[0]:
			room -= Look.key_width(pair[0]) + 12
	var x := MARGIN
	for pair in pairs:
		if pair[0]:
			Look.key(self, pair[0], Vector2(x, EXIT_Y), 32, 0, fade)
			x += Look.key_width(pair[0]) + 12
		Look.line(self, Look.SEMIBOLD, pair[1], Vector2(x, EXIT_Y), 34, Color(Look.letters, fade))
		x += Look.width(Look.SEMIBOLD, pair[1], 34) + room / 3


func _draw_play(box: Rect2, version: Dictionary, lit: bool, fade: float) -> void:
	var ink := Color(Look.on_choice(lit), fade)
	var verb: String = _choices[0].label
	var middle := box.get_center().y
	Look.line(self, Look.lamp(900), verb, Vector2(box.position.x + 36, middle), 104, ink)
	var x := box.position.x + 68 + Look.width(Look.lamp(900), verb, 104)
	var room := box.end.x - 24 - x
	var several := _playable.size() > 1
	var where: String = "in " + version.engine
	# Two authors of one table differ only in the note.
	if version.note and _playable.filter(func(other): return other.engine == version.engine).size() > 1:
		where += ", " + version.note
	where = Look.clipped(Look.SEMIBOLD, where, room, 32)
	Look.line(self, Look.SEMIBOLD, where, Vector2(x, middle - (26 if several else 0)), Look.fitted(Look.SEMIBOLD, where, room, 44, 32), ink)
	if several:
		Look.key(self, "TILT", Vector2(x, middle + 30), 32, -1, fade, lit)
		x += Look.key_width("TILT", 32, true) + 8
		Look.key(self, "TILT", Vector2(x, middle + 30), 32, 1, fade, lit)
		x += Look.key_width("TILT", 32, true) + 14
		Look.line(self, Look.MEDIUM, "version %d of %d" % [version_at + 1, _playable.size()], Vector2(x, middle + 30), 36, ink)
