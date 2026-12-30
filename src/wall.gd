extends Control
## The wall of tables: four across, in sections, with one of them lit.

const Game := preload("res://src/game.gd")
const Art := preload("res://src/art.gd")
const Look := preload("res://src/look.gd")
const Views := preload("res://src/views.gd")
const COLUMNS := 4
const MARGIN := 28.0
const GAP := 16.0
const TILE := Vector2(244, 366)
const TOP := 14.0
const HEADING := 118.0
## More room above a heading than below it, so that it belongs to what follows.
const BETWEEN := 64.0
const GROW := 0.12
## The lit table lights its neighbours. Far tables are darker, but every one can still be recognised.
const NEAR := 0.94
const FAR := 0.62
## While tables rush past, their pictures would flash. The faster they go, the more their bright
## parts are toned down. In a RUSH the frame would flash as well. It dims, and a large sign that
## the pictures shine through says where you are.
enum Pace { REST, SCAN, RUN, RUSH }
## Between full light and the calmest wall.
const GLOOM := [0.0, 0.85, 1.0, 1.0]
## How bright a picture can get at both ends, see calm.gdshader. A change of less than a tenth of
## full luminance does not count as a flash.
const BRIGHTEST := [2.5, 0.1]
## What a RUSH leaves of the frame's light, and how much of the sign covers the pictures.
const FRAME := 0.4
const SIGN := 0.6
## A brighter sign would add its light to the pictures, and those would flash behind it.
const SIGN_LIGHT := 0.75
const HALO := 16.0
## Headings, scores, stars and the frame stay lit down to this much light.
const LAST_LIGHT := 0.45
## The apron covers this much of the wall at the sides.
const COVERED := 34.0

var art: Art
var sections: Array[Dictionary] = []
var cells: Array[Dictionary] = []
var index := 0
var pace := Pace.REST
var gloom := 0.0
var rush := 0.0
## Dimmed for a question or the plunger, 1 is normal.
var dusk := 1.0
## Reduced motion: everything is at its goal at once. The dark of a fast run stays, it protects.
var still := false
## Rows that slide past flash more than rows that are exchanged. When whole rows follow each
## other quickly, the wall goes to the next one at once.
var slides := true
## The ball is on its way to the table, and nothing is lit until it lands.
var unlit := false
var covered := false
var scroll := 0.0
var _starts := PackedInt32Array()
var _headings: Array[Dictionary] = []
## Sorted top edges for seeking directly to the visible slice, including
## every column of the first row when the overscan lands exactly on it.
var _cell_y := PackedFloat64Array()
var _heading_y := PackedFloat64Array()
var _length := 0.0
var _glow := {}
## Cell indices by game, so that find() does not scan every cell. A game can
## appear in several sections (Favourites, Recently played, A to Z), so each
## entry is a list of indices.
var _cells_by_game := {}
var _show_ratings := false
var _arcade := false
## Wrapped titles of tiles without a picture, by title, size and width. Bounded like
## the width cache: while the wall scrolls, every tile asked for its title again.
var _paragraphs := {}
const PARAGRAPHS_MAX := 1024
var _calm := ShaderMaterial.new()
## The headings, the frame and the sign are lamps and lie over the pictures, so they keep their light.
## A frame that fades lies under the picture that is lit now.
var _lights := Control.new()
var _top := -1
## Only behind a name that stands in for a missing logo.
var _shade := Look.shade(Color(0.03, 0.03, 0.04, 0.0), Color(0.03, 0.03, 0.04, 0.78))


func _init() -> void:
	_calm.shader = preload("res://src/calm.gdshader")
	material = _calm
	_lights.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lights.draw.connect(_draw_lights)
	add_child(_lights)


func fill(new_sections: Array[Dictionary], show_ratings := false, arcade := false) -> void:
	_arcade = arcade
	sections = new_sections
	_show_ratings = show_ratings
	cells.clear()
	_starts.clear()
	_headings.clear()
	_cell_y.clear()
	_heading_y.clear()
	_glow.clear()
	_paragraphs.clear()
	_cells_by_game.clear()
	var y := TOP
	var row := 0
	for at in sections.size():
		_starts.append(cells.size())
		var word := "game" if sections[at].games.all(func(game): return game.is_arcade()) else "table"
		_heading_y.append(y + 48)
		_headings.append({"name": sections[at].name, "count": sections[at].games.size(), "word": word})
		y += HEADING
		var column := 0
		for game: Game in sections[at].games:
			if column == COLUMNS:
				column = 0
				row += 1
				y += TILE.y + GAP
			_cell_y.append(y)
			cells.append({
				"game": game, "section": at, "row": row, "column": column,
				"rect": Rect2(MARGIN + column * (TILE.x + GAP), y, TILE.x, TILE.y),
			})
			_cells_by_game.get_or_add(game, []).append(cells.size() - 1)
			column += 1
		row += 1
		y += TILE.y + BETWEEN
	_length = y - BETWEEN + GAP
	index = clampi(index, 0, maxi(0, cells.size() - 1))
	queue_redraw()


func current() -> Game:
	return cells[index].game if index < cells.size() else null


func section() -> int:
	return cells[index].section if index < cells.size() else 0


## Where the lit table is in its section, counted from 1, and how many there are.
func place() -> Vector2i:
	if cells.is_empty():
		return Vector2i.ZERO
	return Vector2i(index - _starts[section()] + 1, sections[section()].games.size())


func find(game: Game, in_section := -1) -> int:
	for at in _cells_by_game.get(game, []):
		if in_section < 0 or cells[at].section == in_section:
			return at
	return -1


func select(at: int) -> bool:
	if at < 0 or at >= cells.size() or at == index:
		return false
	index = at
	# Tilt and wrapping can skip hundreds of rows. Show the destination
	# immediately instead of requesting art for every row on the way.
	if absf(_wanted() - scroll) > size.y:
		settle()
		return true
	# Lit at once, so that the light keeps up with a held flipper.
	_glow[at] = maxf(_glow.get(at, 0.0), 0.7)
	queue_redraw()
	return true


## One table on, from the end of a row to the start of the next. After the last table a single
## press goes round. Holding a flipper and turning the spinner stop there.
func step(by: int, around: bool) -> bool:
	if cells.is_empty():
		return false
	var to := index + by
	return select(posmod(to, cells.size()) if around else clampi(to, 0, cells.size() - 1))


## Up or down to the nearest table in the next row.
func climb(by: int) -> bool:
	if cells.is_empty():
		return false
	var from := cells[index]
	var best := -1
	var at := index
	while at >= 0 and at < cells.size():
		var cell := cells[at]
		if cell.row == from.row + by:
			if best < 0 or absi(cell.column - from.column) < absi(cells[best].column - from.column):
				best = at
		elif absi(cell.row - from.row) > 1:
			break
		at += by
	return select(best)


## Sideways with the trackball, which has its own way to the next row.
func slide(by: int) -> bool:
	var to := index + by
	if to < 0 or to >= cells.size() or cells[to].row != cells[index].row:
		return false
	return select(to)


func jump(by: int) -> bool:
	if _starts.size() < 2:
		return false
	return select(_starts[posmod(section() + by, _starts.size())])


## Jumps to a table without lighting it.
func aim(at: int) -> void:
	index = at
	unlit = true
	settle()


## The light goes on as with every other step.
func light_up() -> void:
	unlit = false
	_glow[index] = maxf(_glow.get(index, 0.0), 0.7)
	queue_redraw()


## Where the lit tile is drawn, in this control's coordinates.
func lit_rect() -> Rect2:
	return _rect(index, 1.0)


func settle() -> void:
	scroll = _wanted()
	for at in _glow.keys():
		_glow[at] = 0.0
	_glow[index] = 0.0 if unlit else 1.0
	queue_redraw()


func _wanted() -> float:
	if cells.is_empty() or index < 0 or index >= cells.size():
		return 0.0
	var tile: Rect2 = cells[index].rect
	return clampf(tile.get_center().y - size.y * 0.5, 0.0, maxf(0.0, _length + COVERED - size.y + GAP))


func _process(delta: float) -> void:
	var moving := false
	if gloom != GLOOM[pace] or rush != float(pace == Pace.RUSH):
		var fade := delta / (0.24 if pace == Pace.REST else 0.12)
		gloom = move_toward(gloom, GLOOM[pace], fade)
		rush = move_toward(rush, float(pace == Pace.RUSH), fade)
		moving = true
	var wanted := _wanted()
	if absf(wanted - scroll) > 0.5 and slides and not still:
		scroll = lerpf(scroll, wanted, 1.0 - exp(-16.0 * delta))
		moving = true
	elif scroll != wanted:
		scroll = wanted
		moving = true
	if index < cells.size() and index not in _glow:
		_glow[index] = 0.0
	for at: int in _glow.keys():
		var goal := 1.0 if at == index and not unlit else 0.0
		if _glow[at] != goal:
			_glow[at] = goal if still else move_toward(_glow[at], goal, delta * 9.0)
			moving = true
		elif goal == 0.0:
			_glow.erase(at)
	if moving:
		queue_redraw()


func _rect(at: int, glow: float) -> Rect2:
	var tile: Rect2 = cells[at].rect
	tile.position.y -= scroll
	var growth := TILE * GROW * glow
	tile = Rect2(tile.position - growth / 2, tile.size + growth)
	# A tile at the edge grows inwards.
	tile.position.x = clampf(tile.position.x, 16.0, size.x - 16.0 - tile.size.x)
	return tile


func _lamps() -> float:
	return minf(1.0, dusk / LAST_LIGHT)


func _draw() -> void:
	var lit: Array[int] = []
	var first := _cell_y.bsearch(scroll - TILE.y * 2)
	var end := _cell_y.bsearch(scroll + size.y + TILE.y, false)
	for at in range(first, end):
		if _glow.get(at, 0.0) > 0.0:
			lit.append(at)
		else:
			_draw_tile(at, 0.0)
	lit.sort_custom(func(a, b): return _glow[a] < _glow[b])
	_top = -1 if lit.is_empty() else lit[-1]
	for at in lit:
		_draw_tile(at, _glow[at])
		if at != _top:
			_draw_frame(self, at)
	# Equal steps for the eye.
	_calm.set_shader_parameter("cap", BRIGHTEST[0] * pow(BRIGHTEST[1] / BRIGHTEST[0], gloom))
	_lights.queue_redraw()


func _draw_lights() -> void:
	var first := _heading_y.bsearch(scroll - HEADING)
	var end := _heading_y.bsearch(scroll + size.y + HEADING, false)
	for number in range(first, end):
		var heading: Dictionary = _headings[number]
		var y := _heading_y[number] - scroll
		var room := size.x - MARGIN * 2
		var count := "%d %s%s" % [heading.count, heading.word, "" if heading.count == 1 else "s"]
		var beside := room - Look.width(Look.MEDIUM, count, 40) - 32
		Look.line(_lights, Look.lamp(), heading.name, Vector2(MARGIN, y), Look.fitted(Look.lamp(), heading.name, beside, 68, 30), Color(Look.LIT if number == section() else Look.TEXT, _lamps()), HORIZONTAL_ALIGNMENT_LEFT, beside)
		Look.line(_lights, Look.MEDIUM, count, Vector2(MARGIN, y), 40, Color(Look.QUIET, _lamps()), HORIZONTAL_ALIGNMENT_RIGHT, room)
	if _top >= 0:
		_draw_frame(_lights, _top)
	if rush > 0.0 and not sections.is_empty():
		var name_: String = sections[section()].name
		var points := Look.fitted(Look.lamp(850), name_, size.x - 120, 560, 120)
		Look.line(_lights, Look.lamp(850), name_, Vector2(0, size.y * 0.46), points, Color(Look.LIT.darkened(1.0 - SIGN_LIGHT), rush * SIGN), HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _draw_frame(on: Control, at: int) -> void:
	if covered:
		return
	var glow: float = _glow[at] * _lamps()
	var box := _rect(at, _glow[at])
	on.draw_rect(box.grow(4), Color(0, 0, 0, glow), false, 6.0)
	on.draw_rect(box.grow(10), Color(Look.LIT.darkened((1.0 - FRAME) * rush), glow), false, 10.0)


func _draw_tile(at: int, glow: float) -> void:
	var game: Game = cells[at].game
	var box := _rect(at, glow)
	var scale := box.size.x / TILE.x
	var lamps := _lamps()
	if glow > 0.0:
		draw_rect(box.grow(HALO * glow), Color(0, 0, 0, 0.6 * glow * lamps))
	var picture := art.texture(game, "tile")
	var mark := art.texture(game, "mark")
	var detail := not art.may_have(game, "tile") and not art.may_have(game, "mark")
	if detail:
		picture = art.texture(game, "detail")
	var under := Look.PANEL if picture else art.panel(game)
	# Without light a tile is as dark as the wall around it, and not a black hole.
	draw_rect(box, Color(under.r * dusk, under.g * dusk, under.b * dusk, lamps))
	var way: Vector2 = cells[at].rect.get_center() - cells[index].rect.get_center()
	var away := smoothstep(0.8, 3.4, (way / (TILE + Vector2.ONE * GAP)).length())
	var light := art.exposure(game, "detail" if detail else "tile") * lerpf(lerpf(NEAR, FAR, away), 1.0, glow) * dusk
	if picture:
		draw_texture_rect(picture, box, false, Color(light, light, light, lamps))
	var words := Rect2(box.position + Vector2(8, 0) * scale, box.size - Vector2(16, 0) * scale)
	if not picture and not mark and art.is_bare(game):
		_draw_print(game, box, scale, light)
		words = Rect2(box.position + Vector2(20, 128) * scale, Vector2(204, 184) * scale)
	if picture:
		words = Rect2(words.position.x, box.end.y - 162 * scale, words.size.x, 152 * scale)
	if mark:
		var place := Look.placed(mark.get_size(), words, scale)
		if picture:
			place.position.y = words.end.y - place.size.y
			var shadow := art.shadow(game)
			if shadow:
				var margin := place.size / mark.get_size() * Art.SHADOW
				draw_texture_rect(shadow, Rect2(place.position - margin, place.size + margin * 2), false, Color(1, 1, 1, lamps))
		var on := lerpf(lerpf(1.0, 0.75, away), 1.0, glow) * dusk
		draw_texture_rect(mark, place, false, Color(on, on, on, lamps))
	else:
		# A name also stands in for the artwork while it loads.
		_draw_title(game.title, words, scale, picture != null)
	if _show_ratings and game.rating > 0:
		_draw_rating(game, box, scale)
	# Among the favourites every table would have one.
	if game.favourite and sections[cells[at].section].name != Views.FAVOURITES:
		Look.star(self, box.position + Vector2(34, 34) * scale, 24 * scale, Color(0, 0, 0, 0.65 * lamps))
		Look.star(self, box.position + Vector2(34, 34) * scale, 18 * scale, Color(Look.STAR, lamps))
	# A small paper card marks a table with an owner's note, like the card on the glass.
	if game.has_note:
		var note_at := box.position + Vector2(68 if game.favourite else 20, 20) * scale
		var note_box := Rect2(note_at, Vector2(28, 36) * scale)
		Look.plate(self, note_box, Color(0, 0, 0, 0.5 * lamps), 3 * scale)
		Look.plate(self, note_box.grow(-2 * scale), Color(Look.note_paper, lamps), 2 * scale)
		Look.plate(self, note_box.grow(-2 * scale), Color.TRANSPARENT, 2 * scale, maxf(1.0, 2 * scale), Color(Look.note_ink, lamps))
		for line in 3:
			draw_rect(Rect2(note_at + Vector2(6, 10 + line * 8) * scale, Vector2(16, 2) * scale), Color(Look.note_ink, 0.7 * lamps))
	if game.is_arcade() and not _arcade and sections[cells[at].section].name != Views.ARCADE_SHORTCUT and not (_show_ratings and game.rating > 0):
		_draw_tag(box, scale)


## A videogame wears a plate where a rating would be, so that it can be told from a table at a glance.
func _draw_tag(box: Rect2, scale: float) -> void:
	var points := roundi(38 * scale)
	var room := Look.width(Look.lamp(), "ARCADE", points) + 24 * scale
	var plate := Rect2(box.end.x - room - 12 * scale, box.position.y + 14 * scale, room, 54 * scale)
	draw_rect(plate, Color(Look.INK, 0.94 * _lamps()))
	Look.line(self, Look.lamp(), "ARCADE", plate.position + Vector2(12 * scale, plate.size.y / 2), points, Color(Look.LIT, _lamps()))


## Without any artwork a tile is set in type, like the glass of an early machine. The name follows
## in the middle, as on a tile that is still loading.
func _draw_print(game: Game, box: Rect2, scale: float, light: float) -> void:
	var tint := Color.from_hsv(Art.ink(game), 0.35, 0.62 * light, _lamps())
	draw_rect(box.grow(-10 * scale), Color(tint, tint.a * 0.5), false, 2 * scale)
	var room := box.size.x - 40 * scale
	var left := box.position.x + 20 * scale
	if game.year:
		Look.line(self, Look.lamp(), str(game.year), Vector2(left, box.position.y + 98 * scale), roundi(68 * scale), tint, HORIZONTAL_ALIGNMENT_CENTER, room)
	if game.maker:
		var points := Look.fitted(Look.MEDIUM, game.maker, room, roundi(30 * scale), roundi(24 * scale))
		Look.line(self, Look.MEDIUM, Look.clipped(Look.MEDIUM, game.maker, room, points), Vector2(left, box.end.y - 40 * scale), points, Color(Look.QUIET, _lamps()), HORIZONTAL_ALIGNMENT_CENTER, room)


## In Ratings the score is what you compare. The heading says where it comes from.
func _draw_rating(game: Game, box: Rect2, scale: float) -> void:
	var points := roundi(44 * scale)
	var score := "%.1f" % game.rating
	var width := Look.width(Look.BOLD, score, points) + 24 * scale
	# Stay below the frame of a selected table in the preceding row.
	var plate := Rect2(box.end.x - width, box.position.y + 16 * scale, width, 58 * scale)
	draw_rect(plate, Color(Look.INK, 0.94 * _lamps()))
	Look.line(self, Look.BOLD, score, plate.position + Vector2(12 * scale, plate.size.y / 2), points, Color(Look.LIT, _lamps()))


func _draw_title(title: String, box: Rect2, scale: float, at_foot: bool) -> void:
	var size_ := int(38 * scale)
	var found := _title_paragraph(title, box.size.x, size_)
	var height: float = found.height
	var y := box.end.y - height if at_foot else box.get_center().y - height / 2
	if at_foot:
		# Keep the first line of a long caption as legible as the last, even on white.
		var left := box.position.x - 8 * scale
		var width := box.size.x + 16 * scale
		var ramp := 104 * scale
		draw_texture_rect(_shade, Rect2(left, y - ramp, width, ramp), false, Color(1, 1, 1, _lamps()))
		draw_rect(Rect2(left, y, width, height + 10 * scale), Color(0.03, 0.03, 0.04, 0.78 * _lamps()))
	found.paragraph.draw(get_canvas_item(), Vector2(box.position.x, y), Color(Look.TEXT, _lamps()))


## The wrapped title of a tile, shaped once per title, width and size. The key keeps the
## exact width, so 228.1 and 228.9 do not share one paragraph.
func _title_paragraph(title: String, width: float, size_: int) -> Dictionary:
	var key := "%s|%d|%s" % [title, size_, width]
	if key not in _paragraphs:
		if _paragraphs.size() >= PARAGRAPHS_MAX:
			_paragraphs.clear()
		var paragraph := TextParagraph.new()
		paragraph.width = width
		paragraph.alignment = HORIZONTAL_ALIGNMENT_CENTER
		paragraph.max_lines_visible = 4
		paragraph.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		paragraph.add_string(title, Look.BOLD, size_)
		_paragraphs[key] = {"paragraph": paragraph, "height": paragraph.get_size().y, "width": width}
	return _paragraphs[key]
