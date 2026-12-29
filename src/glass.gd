extends Control
## The upright screen: the backglass of the lit table, lit by six bulbs, and
## under it a strip with the year on score reels. Draws for 1920 x 1920 and
## scales to any other size.

const Game := preload("res://src/game.gd")
const Art := preload("res://src/art.gd")
const Books := preload("res://src/books.gd")
const Look := preload("res://src/look.gd")
const SIDE := 1920.0
const MARGIN := 90.0
## The strip with the reels always stays in the same place.
const STRIP := 1660.0
## Pictures at least this wide leave room for the title and the scores below them.
const WIDE := 1.45
const WIDE_HEIGHT := 1080.0
## Wait this long before loading, so that running along the wall stays smooth.
const PAUSE := 0.14
const DEADLINE := 0.5
## The bookkeeping waits a little, because Exit opens the Cabinet menu and closes it again. Whoever
## hammers it must not make the backglass flash.
const DOOR := 0.6
## Bulbs do not light together. Seconds until each one starts.
const DELAY := [0.0, 0.05, 0.02, 0.08, 0.06, 0.1]
const WARM := 0.055
const COOL := 0.06
## Digits a reel turns in a second.
const REEL := 20.0

var art: Art
## Shown on the reels instead of the year, for example "2147" for the time.
var clock := ""
## A lit word of two rows in place of the rating, for example GAME and OVER.
var word := PackedStringArray()
## The only lamp that is lit while all others are out.
var tilted := false
## Only the reels, at a quarter of the light.
var asleep := false
## Reduced motion: bulbs and reels are at their goals at once.
var still := false
## Counts the games when somebody wants to read about them. Returns Books.
var count := func() -> Books: return Books.new([])
## Seconds until the bookkeeping appears, or -1.
var _door := -1.0
## What the wall shows, also while the bookkeeping covers it.
var _table: Game
var _on := true
var _game: Game
var _next: Game
var _wait := 0.0
var _lit_for := 0.0
var _warm := PackedFloat32Array([1, 1, 1, 1, 1, 1])
var _reels := PackedFloat32Array([0, 0, 0, 0])
var _pane := TextureRect.new()
var _above := _turned(0.0, 0.7, 0.4, 0.0)
var _below := _turned(0.35, 1.0, 0.0, 0.4)


func _init() -> void:
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://src/lamps.gdshader")
	_pane.material = glass
	_pane.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_pane)


func show_table(game: Game) -> void:
	_table = game
	if not _next is Books:
		_show(game)


func _show(game: Game) -> void:
	if game == _next:
		return
	_next = game
	_wait = PAUSE


## The Cabinet menu is like the coin door. While it is open the backglass has the bookkeeping.
func door(open: bool) -> void:
	_door = DOOR if open else -1.0
	if not open:
		_show(_table)


func refresh() -> void:
	queue_redraw()


## Without light only the reels and the dark glass are left. The bulbs come on again one by one.
func light(on: bool) -> void:
	if on == _on:
		return
	_on = on
	_lit_for = 0.0
	queue_redraw()


## The word lights up when the bulbs behind the picture are out.
func _is_tilted() -> bool:
	return tilted and _warm[0] == 0.0 and _warm[5] == 0.0


func tilt(on: bool) -> void:
	tilted = on
	light(not on)
	queue_redraw()


func settle() -> void:
	_wait = 0.0
	_game = _next
	_warm.fill(1.0 if _on else 0.0)
	var digits := _digits()
	for i in 4:
		_reels[i] = maxf(0.0, digits[i])
	queue_redraw()


func _process(delta: float) -> void:
	if _door >= 0.0:
		_door -= delta
		if _door < 0.0:
			var books: Books = count.call()
			if books.starts:
				_show(books)
	if not _on:
		_cool(delta)
		return
	if _next != _game:
		_wait -= delta
		if _wait <= 0:
			var ready := _is_loaded()
			if ready or _wait <= PAUSE - DEADLINE:
				_cool(delta)
				# The deadline includes debounce. Late artwork may fill in only
				# for the machine whose year and maker are already committed.
				if _warm[0] < 0.1 or _wait <= PAUSE - DEADLINE:
					_game = _next
					_lit_for = 0.0
					_warm.fill(0.0)
					queue_redraw()
	_roll(delta)
	if _game and _next == _game and _warm[5] < 1.0:
		_lit_for += INF if still else delta
		for i in 6:
			_warm[i] = 1.0 - exp(-maxf(0.0, _lit_for - DELAY[i]) / WARM)
			if _warm[i] > 0.985:
				_warm[i] = 1.0
		queue_redraw()


func _cool(delta: float) -> void:
	if _warm[0] == 0.0 and _warm[5] == 0.0:
		return
	for i in 6:
		_warm[i] = 0.0 if still or _warm[i] < 0.01 else _warm[i] * exp(-delta / COOL)
	queue_redraw()


## Like the real ones the reels only turn forwards.
func _roll(delta: float) -> void:
	var digits := _digits()
	for i in 4:
		if digits[i] < 0 or _reels[i] == digits[i]:
			continue
		var left := fposmod(digits[i] - _reels[i], 10.0)
		# A long run of intermediate digits flashes most of a drum.
		# Keep the short mechanical step, snap over longer distances.
		var by := INF if still or left > 1.0 else delta * REEL
		_reels[i] = float(digits[i]) if by >= left else fposmod(_reels[i] + by, 10.0)
		queue_redraw()


## Four digits, -1 for an empty reel.
func _digits() -> PackedInt32Array:
	var text := clock
	if text.is_empty() and _game and _game.year:
		text = "%04d" % _game.year
	var digits := PackedInt32Array([-1, -1, -1, -1])
	for i in mini(4, text.length()):
		digits[i] = text[i].to_int()
	return digits


func _kind(game: Game) -> String:
	if game is Books:
		return ""
	for kind in ["glass", "logo", "full"]:
		if art.may_have(game, kind):
			return kind
	return ""


func _is_loaded() -> bool:
	if not _next or _wait > 0.0:
		return false
	var kind := _kind(_next)
	return kind.is_empty() or art.texture(_next, kind) != null


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Look.BACK)
	_pane.visible = false
	if _game == null:
		return
	var scale_ := minf(size.x, size.y) / SIDE
	var origin := (size - Vector2.ONE * SIDE * scale_) / 2
	draw_set_transform(origin, 0.0, Vector2.ONE * scale_)
	modulate = Color(0.25, 0.25, 0.25) if asleep else Color.WHITE
	if asleep:
		_draw_reels()
		draw_set_transform(Vector2.ZERO)
		return
	var kind := _kind(_game)
	var picture := art.texture(_game, kind) if kind else null
	var wide := picture == null
	if picture:
		var shape := picture.get_size()
		wide = shape.x / shape.y >= WIDE
		var zone := Rect2(0, 0, SIDE, WIDE_HEIGHT if wide else STRIP - 24)
		var box := Look.placed(shape, zone if kind == "glass" else zone.grow(-120), 3.0)
		_pane.visible = not _is_tilted()
		_pane.texture = picture
		_pane.position = origin + box.position * scale_
		_pane.size = box.size * scale_
		_pane.material.set_shader_parameter("warm", _warm)
		_pane.material.set_shader_parameter("shape", shape.x / shape.y)
		_pane.material.set_shader_parameter("exposure", art.exposure(_game, kind))
	if not _on:
		_draw_reels()
		if _is_tilted():
			Look.line(self, Look.lamp(900), "TILT", Vector2(0, STRIP / 2), 640, Look.LIT, HORIZONTAL_ALIGNMENT_CENTER, SIDE)
	else:
		if _game is Books:
			_draw_books(_game)
		elif wide:
			_draw_panel(picture == null)
		_draw_strip(wide)
	draw_set_transform(Vector2.ZERO)


## Below a wide picture there is room for the title and the scores.
func _draw_panel(alone: bool) -> void:
	var room := SIDE - MARGIN * 2
	if alone:
		Look.block(self, Look.lamp(), _game.title, Rect2(MARGIN, 120, room, 1080), 260, 90, 5, Look.LIT)
	else:
		Look.block(self, Look.lamp(), _game.title, Rect2(MARGIN, 1108, room, 216), 170, 80, 2, Look.LIT)
	# PinballX also writes empty slots with no initials and a zero score.
	var scores := _game.scores.filter(func(entry): return entry.score != 0 or not entry.name.is_empty()).slice(0, 3)
	var left := room if scores.is_empty() else 1000.0
	var y := 1372.0
	if not scores.is_empty():
		_draw_scores(scores, Vector2(MARGIN + left + 80, y), room - left - 80)
	Look.line(self, Look.MEDIUM, Look.clipped(Look.MEDIUM, _game.play_history(), left, 48), Vector2(MARGIN, y), Look.fitted(Look.MEDIUM, _game.play_history(), left, 62, 48), Look.TEXT)
	var programs := _programs(_game.engines(), left)
	for row in programs.rows:
		y += 80
		Look.line(self, Look.MEDIUM, row, Vector2(MARGIN, y), programs.size, Look.QUIET)


func _draw_books(books: Books) -> void:
	var room := SIDE - MARGIN * 2
	Look.line(self, Look.lamp(), books.title, Vector2(MARGIN, 190), 190, Look.LIT, HORIZONTAL_ALIGNMENT_CENTER, room)
	var facts := [["%s of %s" % [Look.number(books.tried), Look.number(books.tables)], "tables tried"]]
	if books.seconds:
		facts.push_front([Books.time(books.seconds), "played in all"])
	var wide := room / facts.size()
	for i in facts.size():
		var x := MARGIN + i * wide
		Look.line(self, Look.lamp(), facts[i][0], Vector2(x, 450), Look.fitted(Look.lamp(), facts[i][0], wide - 60, 150, 80), Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, wide)
		Look.line(self, Look.MEDIUM, facts[i][1], Vector2(x, 570), 62, Look.QUIET, HORIZONTAL_ALIGNMENT_CENTER, wide)
	if books.longest.is_empty():
		return
	var y := 780.0
	Look.line(self, Look.MEDIUM, "Played longest", Vector2(MARGIN, y), 62, Look.QUIET)
	y += 130
	for game in books.longest:
		var time := Books.time(game.seconds)
		var beside := room - Look.width(Look.SEMIBOLD, time, 88) - 60
		var points := Look.fitted(Look.SEMIBOLD, game.title, beside, 88, 64)
		Look.line(self, Look.SEMIBOLD, Look.clipped(Look.SEMIBOLD, game.title, beside, points), Vector2(MARGIN, y), points, Look.TEXT)
		Look.line(self, Look.SEMIBOLD, time, Vector2(MARGIN, y), 88, Look.LIT, HORIZONTAL_ALIGNMENT_RIGHT, room)
		y += 140


func _draw_scores(scores: Array, at: Vector2, room: float) -> void:
	for entry in scores:
		var value := Look.number(entry.score)
		var points := Look.fitted(Look.SEMIBOLD, value, room - 110, 66, 48)
		if Look.width(Look.SEMIBOLD, value, points) > room:
			continue
		var name_room := room - Look.width(Look.SEMIBOLD, value, points) - 28
		if name_room > 0:
			var initials := Look.clipped(Look.MEDIUM, entry.name, name_room, 48)
			Look.line(self, Look.MEDIUM, initials, at, Look.fitted(Look.MEDIUM, initials, name_room, 66, 48), Look.QUIET)
		Look.line(self, Look.SEMIBOLD, value, at, points, Look.LIT, HORIZONTAL_ALIGNMENT_RIGHT, room)
		at.y += 80


func _draw_reels() -> void:
	var y := STRIP + 128
	Look.plate(self, Rect2(60, STRIP + 14, 628, 228), Look.enamel, 14)
	Look.plate(self, Rect2(70, STRIP + 24, 608, 208), Color.TRANSPARENT, 8, 4, Look.red)
	var digits := _digits()
	# The time needs room for a colon.
	var apart := 8.0 if clock else 0.0
	for i in 4:
		var x := MARGIN - 4 + i * 144 + (apart if i > 1 else -apart)
		_draw_reel(Rect2(x, STRIP + 40, 136, 176), _reels[i] if digits[i] >= 0 else -1.0)
	if clock:
		for dot in [-26, 26]:
			draw_circle(Vector2(MARGIN + 280, y + dot), 8, Look.red, true, -1.0, true)


func _draw_strip(wide: bool) -> void:
	_draw_reels()
	var y := STRIP + 128
	var x := MARGIN + 660
	var name_ := _game.maker if _game.maker else _game.title
	name_ = Look.clipped(Look.lamp(), name_, 620, 50)
	Look.line(self, Look.lamp(), name_, Vector2(x, y - 48), Look.fitted(Look.lamp(), name_, 620, 116, 50), Look.LIT)
	var under := _game.kind if wide else ", ".join(Array([_game.kind, _game.history()]).filter(func(part): return part != ""))
	under = Look.clipped(Look.MEDIUM, under, 640, 48)
	Look.line(self, Look.MEDIUM, under, Vector2(x, y + 54), Look.fitted(Look.MEDIUM, under, 640, 60, 48), Look.QUIET)
	var right := SIDE - MARGIN
	if not word.is_empty():
		_draw_word(word, Vector2(right, y))
	elif _game.rating > 0:
		Look.line(self, Look.lamp(), "%.1f" % _game.rating, Vector2(right - 300, y - 30), 150, Look.LIT, HORIZONTAL_ALIGNMENT_RIGHT, 300)
		Look.line(self, Look.MEDIUM, _game.rating_source, Vector2(right - 300, y + 72), 52, Look.QUIET, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	elif not wide and _game.last_played == 0:
		_draw_word(["NEVER", "PLAYED"], Vector2(right, y))


func _draw_word(rows: Array, at: Vector2) -> void:
	for i in 2:
		Look.line(self, Look.lamp(900), rows[i], Vector2(at.x - 400, at.y - 40 + i * 88), 92, Look.LIT, HORIZONTAL_ALIGNMENT_RIGHT, 400)


## Which of the two digit candidates are visible on a drum at position `at`.
## Returns the steps (0 = current digit, 1 = next digit) that should be drawn.
## At exactly half a step the current digit wins, so the drum never shows
## two digits overlapping.
static func _visible_steps(at: float, height: float) -> Array[int]:
	var part := fposmod(at, 1.0)
	var visible: Array[int] = []
	for step in [0, 1]:
		var shift: float = (step - part) * height
		if absf(shift) < height * 0.5 or step == 0 and absf(shift) == height * 0.5:
			visible.append(step)
	return visible


## A drum seen from the front: light in the middle, dark where it turns away.
func _draw_reel(box: Rect2, at: float) -> void:
	draw_rect(box, Look.DRUM)
	if at < 0.0:
		# No year is on the list: a quiet dash, not a bright drum that looks broken.
		Look.line(self, Look.lamp(), "–", Vector2(box.position.x, box.get_center().y + 8), 178, Color(Look.INK, 0.3), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	else:
		var part := fposmod(at, 1.0)
		for step in _visible_steps(at, box.size.y):
			var shift: float = (step - part) * box.size.y
			var digit := str(posmod(floori(at) + step, 10))
			Look.line(self, Look.lamp(), digit, Vector2(box.position.x, box.get_center().y + 8 + shift * 0.42), 178, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	var half := Vector2(box.size.x, box.size.y / 2)
	draw_texture_rect(_above, Rect2(box.position, half), false)
	draw_texture_rect(_below, Rect2(box.position + Vector2(0, half.y), half), false)
	draw_rect(box, Look.INK, false, 4.0)


static func _turned(from: float, to: float, dark: float, light: float) -> GradientTexture2D:
	var texture := Look.shade(Color(0, 0, 0, dark), Color(0, 0, 0, light))
	texture.gradient.set_offset(0, from)
	texture.gradient.set_offset(1, to)
	return texture


## Beside the scores there is only room for about two programs. More of them
## continue on a second row, and a program's name is never split.
static func _programs(names: PackedStringArray, room: float) -> Dictionary:
	var whole := PackedStringArray()
	for name_ in names:
		whole.append(name_.replace(" ", Look.TIED))
	var text := "On this cabinet in " + _joined(whole)
	var size_ := Look.fitted(Look.MEDIUM, text, room, 62, 56)
	if Look.width(Look.MEDIUM, text, size_) <= room:
		return {"size": size_, "rows": PackedStringArray([text])}
	size_ = 62
	var rows := Look.wrapped(Look.MEDIUM, text, room, size_)
	while rows.size() > 2 and size_ > 48:
		size_ -= 1
		rows = Look.wrapped(Look.MEDIUM, text, room, size_)
	return {"size": size_, "rows": Look.limited(Look.MEDIUM, text, room, size_, 2)}


static func _joined(names: PackedStringArray) -> String:
	if names.size() < 2:
		return "".join(names)
	return ", ".join(names.slice(0, -1)) + " and " + names[-1]
