extends RefCounted
## Colours and type. Two materials: print, which is ink on enamelled steel and says what
## something is, and lamps, which show what is happening. On print a black plate is a real
## button, a red plate is where you are, and an amber one is what Start will do.

## The dark behind the pictures, and what is lit in it.
const BACK := Color("0d0c0b")
const PANEL := Color("1d1b18")
const LIT := Color("ffd98a")
const TEXT := Color("f3efe4")
const QUIET := Color("b9b3a4")
const STAR := Color("ffc94d")
## The same by day and by night: ink on what is lit, and paper.
const INK := Color("1a1815")
const PAPER := Color("cfcabc")
const BLUE := Color("1f4fa3")
## A lamp behind print. Beside enamel it needs an ink frame, because both are light.
const FILL := Color("ffc94d")
## How much of a choice is left when pressing Start on it does nothing.
const DISABLED := 0.45
const DRUM := Color("f2efe6")
## Condensed letters stay readable on a screen that lies almost flat, like
## the stretched letters painted on a road.
const MEDIUM := preload("res://fonts/BarlowCondensed-Medium.ttf")
const SEMIBOLD := preload("res://fonts/BarlowCondensed-SemiBold.ttf")
const BOLD := preload("res://fonts/BarlowCondensed-Bold.ttf")
## Only for what is lit, and for the reels.
const BIG := preload("res://fonts/BigShoulders.ttf")
## A space at which no row ends.
const TIED := "\u00a0"

## Print, set by set_night(). By day it is dark on light enamel. In a dark room that much light
## would glare. Dimming it would make the letters unreadable, so the night has its own print.
static var enamel: Color
static var card: Color
static var letters: Color
static var faint: Color
static var red: Color
## The plate that says "you are here", always with white letters.
static var here: Color
static var band: Color
static var key_fill: Color
static var key_letters: Color
static var note_paper: Color
static var note_ink: Color
static var _lamp := {}


static func _static_init() -> void:
	set_night(false)


static func set_night(on: bool) -> void:
	enamel = Color("24211c" if on else "b0ab9b")
	card = Color("302c26" if on else "bfbaab")
	letters = Color("ebe5d6" if on else "1a1815")
	faint = Color("b5ae9d" if on else "3f3b32")
	red = Color("f2705f" if on else "80110d")
	here = Color("c93a30" if on else "a01b17")
	band = Color("4f86e0" if on else "1c4690")
	key_fill = Color("dcd8cb" if on else "1a1815")
	key_letters = Color("1a1815" if on else "eae7dc")
	note_paper = Color("2e3a4f" if on else "cfcabc")
	note_ink = Color("b0ccff" if on else "1f4fa3")


## Lit lettering and reels.
static func lamp(weight := 800) -> Font:
	if weight not in _lamp:
		var made := FontVariation.new()
		made.base_font = BIG
		var tags := TextServerManager.get_primary_interface()
		made.variation_opentype = {tags.name_to_tag("wght"): weight, tags.name_to_tag("opsz"): 72}
		_lamp[weight] = made
	return _lamp[weight]


## Preserve origin first and omit whole facts when space runs out.
static func facts(on: CanvasItem, game: RefCounted, at: Vector2, room: float, size: int, fade := 1.0) -> void:
	for part in [game.origin(), game.rating_text().trim_suffix("/10"), game.kind, game.history()]:
		if not part:
			continue
		var primary: bool = part == game.origin()
		var face := SEMIBOLD if primary else MEDIUM
		var points := fitted(face, part, room, size, 32) if primary else size
		var wide := width(face, part, points)
		if wide > room and not primary:
			break
		line(on, face, clipped(face, part, room, points), at, points, Color(letters if primary else faint, fade))
		at.x += wide + 24
		room -= wide + 24
		if room <= 0:
			break


## The painted steel under the playfield. Its edge dips in the middle, where the ball drains.
static func apron(on: CanvasItem, box: Rect2, dip: float, fade := 1.0) -> void:
	var a := box.position
	var b := Vector2(box.end.x, a.y)
	var m := Vector2(a.x + box.size.x / 2, a.y + dip)
	on.draw_colored_polygon(PackedVector2Array([a, m, b, box.end, Vector2(a.x, box.end.y)]), Color(enamel, fade))
	on.draw_polyline(PackedVector2Array([a + Vector2(-20, 3), m + Vector2(0, 5), b + Vector2(20, 3)]), Color(band, fade), 10.0, true)


## The name of a real button is always on a plate, and nothing else has one like it.
static func key(on: CanvasItem, text: String, at: Vector2, size := 32, arrow := 0, fade := 1.0, on_lit := false) -> void:
	var fill := INK if on_lit else key_fill
	var ink := PAPER if on_lit else key_letters
	var room := key_width(text, size, arrow != 0)
	plate(on, Rect2(at.x, at.y - size * 0.72, room, size * 1.44), Color(fill, fade), 8)
	line(on, SEMIBOLD, text, Vector2(at.x + size * (1.1 if arrow < 0 else 0.45), at.y), size, Color(ink, fade))
	if arrow:
		var tip := Vector2(at.x + (size * 0.4 if arrow < 0 else room - size * 0.4), at.y)
		var arm := size * 0.3
		on.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-arrow * arm * 1.3, -arm), tip + Vector2(-arrow * arm * 1.3, arm)]), Color(ink, fade))


static func key_width(text: String, size := 32, arrow := false) -> float:
	return width(SEMIBOLD, text, size) + size * (1.55 if arrow else 0.9)


## What went wrong. Red already means "you are here", so this is light on ink, with a sign.
static func alarm(on: CanvasItem, text: String, at: Vector2, room: float, fade := 1.0, most := 2) -> void:
	var set_ := problem_rows(text, room - 24, 40, most)
	plate(on, Rect2(at.x, at.y, room, alarm_height(text, room, most)), Color(INK, fade))
	warning(on, Vector2(at.x + 34, at.y + 29), 17, Color(FILL, fade))
	for i in set_.rows.size():
		line(on, SEMIBOLD, set_.rows[i], Vector2(at.x + 12 + set_.indent, at.y + 29 + i * 48), set_.size, Color(FILL, fade))


static func alarm_height(text: String, room: float, most := 2) -> float:
	return 10.0 + 48.0 * problem_rows(text, room - 24, 40, most).rows.size()


## Something Start can do. The one it will do now is lit and has a heavy frame.
static func choice(on: CanvasItem, box: Rect2, lit: bool, fade := 1.0) -> void:
	plate(on, box, Color(FILL if lit else card, fade), 10, 7 if lit else 2, Color(INK if lit else letters, fade))


static func on_choice(lit: bool) -> Color:
	return INK if lit else letters


## The line every apron of the time carried: where the flipper buttons are.
static func hands(on: Control, y: float, text: String, size: int, fade := 1.0) -> void:
	line(on, SEMIBOLD, text, Vector2(0, y), size, Color(red, fade), HORIZONTAL_ALIGNMENT_CENTER, on.size.x)
	arrows(on, y, width(SEMIBOLD, text, size), size, fade)


static func arrows(on: Control, y: float, span: float, size: int, fade := 1.0) -> void:
	var reach := (on.size.x - span) / 2 - 60
	for side: int in [-1, 1]:
		var tip := Vector2(6.0 if side < 0 else on.size.x - 6.0, y)
		var points := PackedVector2Array()
		for corner in [Vector2.ZERO, Vector2(1.0, -0.56), Vector2(1.0, -0.2), Vector2(reach / size, -0.2), Vector2(reach / size, 0.2), Vector2(1.0, 0.2), Vector2(1.0, 0.56)]:
			points.append(tip + Vector2(-side * corner.x, corner.y) * size)
		on.draw_colored_polygon(points, Color(red, fade))


static func plate(on: CanvasItem, box: Rect2, color: Color, radius := 6, edge := 0, edge_color := INK) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.anti_aliasing_size = 1.0
	if edge:
		style.set_border_width_all(edge)
		style.border_color = edge_color
	on.draw_style_box(style, box)


## Cache of measured string widths, keyed by font, text and size. Fonts never
## change at runtime, so entries stay valid for the lifetime of the program.
## Capped so that one-off intermediate strings from wrapped() and clipped()
## cannot grow it without bound. At capacity a bounded number of the oldest
## entries are evicted per insert. Insertion order is tracked in a separate
## array because Dictionary.keys() allocates the whole key array per call.
const WIDTH_CACHE_MAX := 65536
## Maximum entries evicted per insert at capacity. Bounds the work of any
## single width() call independently of the cache size.
const WIDTH_CACHE_EVICT := 64
static var _widths := {}
## Keys in insertion order; _width_head is the oldest entry not yet considered
## for eviction. A key evicted and later re-added appears again at the end.
## Its stale earlier entry sits before _width_head and is dropped by the next
## compaction, so it is never read as a live entry.
static var _width_order: Array[String] = []
static var _width_head := 0


static func width(font: Font, text: String, size: int) -> float:
	var key := "%d:%d:%s" % [font.get_instance_id(), size, text]
	if key in _widths:
		return _widths[key]
	var result := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if _widths.size() >= WIDTH_CACHE_MAX:
		var evicted := 0
		while evicted < WIDTH_CACHE_EVICT and _width_head < _width_order.size():
			var oldest := _width_order[_width_head]
			_width_head += 1
			if _widths.has(oldest):
				_widths.erase(oldest)
				evicted += 1
		# Compact when the consumed prefix reaches the live suffix, so the
		# order array stays proportional to the cache size.
		if _width_head * 2 >= _width_order.size():
			_width_order = _width_order.slice(_width_head)
			_width_head = 0
	_widths[key] = result
	_width_order.append(key)
	return result


## The largest size at which the text fits, down to a limit.
static func fitted(font: Font, text: String, room: float, size: int, least: int) -> int:
	var natural := width(font, text, size)
	if natural <= room:
		return size
	# Glyph widths round separately. Search the whole interval of smaller sizes.
	var low := least
	var high := maxi(least, size - 1)
	while low < high:
		var mid := ceili((low + high) * 0.5)
		if width(font, text, mid) <= room:
			low = mid
		else:
			high = mid - 1
	return low


## Keep accents, emoji sequences and other grapheme clusters together.
static var _cluster := RegEx.create_from_string("\\X")


static func clipped(font: Font, text: String, room: float, size: int, more := false) -> String:
	if not more and width(font, text, size) <= room:
		return text
	if width(font, "…", size) > room:
		return ""
	var out := ""
	for group in _cluster.search_all(text):
		var next := out + group.get_string()
		if width(font, next + "…", size) > room:
			break
		out = next
	return out.strip_edges(false) + "…"


static func wrapped(font: Font, text: String, room: float, size: int) -> PackedStringArray:
	var rows := PackedStringArray()
	for paragraph in text.split("\n", false):
		var row := ""
		for word in paragraph.split(" ", false):
			var longer := word if row.is_empty() else row + " " + word
			if width(font, longer, size) <= room:
				row = longer
				continue
			if row:
				rows.append(row)
			row = word
			if width(font, word, size) > room:
				row = ""
				for group in _cluster.search_all(word):
					var part := group.get_string()
					if row and width(font, row + part, size) > room:
						rows.append(row)
						row = ""
					row += part
		if row:
			rows.append(row)
	return rows


static func limited(font: Font, text: String, room: float, points: int, count: int) -> PackedStringArray:
	var rows := wrapped(font, text, room, points)
	if rows.size() > count:
		rows.resize(count)
		rows[-1] = clipped(font, rows[-1], room, points, true)
	return rows


## Fit in both dimensions. Leave explicit overflow for the reading page.
static func layout(font: Font, text: String, room: Vector2, maximum: int, minimum: int, count: int) -> Dictionary:
	var low := minimum
	var high := maximum
	while low < high:
		var mid := ceili((low + high) * 0.5)
		var lines := wrapped(font, text, room.x, mid).size()
		if lines <= count and lines * mid * 1.2 <= room.y:
			low = mid
		else:
			high = mid - 1
	var pitch := low * 1.2
	var rows := limited(font, text, room.x, low, maxi(1, mini(count, floori(room.y / pitch))))
	return {"rows": rows, "size": low, "pitch": pitch}


static func block(on: CanvasItem, font: Font, text: String, box: Rect2, maximum: int, minimum: int, count: int, color: Color) -> void:
	var fit := layout(font, text, box.size, maximum, minimum, count)
	var y: float = box.get_center().y - (fit.rows.size() - 1) * fit.pitch * 0.5
	for row in fit.rows:
		line(on, font, row, Vector2(box.position.x, y), fit.size, color, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
		y += fit.pitch


## A second title line takes the space above or below the usual baseline.
static func title(font: Font, text: String, room: float, maximum: int, second: int) -> Dictionary:
	var points := fitted(font, text, room, maximum, 44)
	if width(font, text, points) <= room:
		return {"size": points, "rows": PackedStringArray([text])}
	return {"size": second, "rows": limited(font, text, room, second, 2)}


## Draws one line whose capitals are centred on y.
static func line(
	on: CanvasItem, font: Font, text: String, at: Vector2, size: int, color: Color,
	align := HORIZONTAL_ALIGNMENT_LEFT, room := -1.0
) -> void:
	on.draw_string(font, Vector2(at.x, at.y + size * 0.35), text, align, room, size, color)


static func star(on: CanvasItem, center: Vector2, radius: float, color := STAR) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var reach := radius if i % 2 == 0 else radius * 0.45
		points.append(center + Vector2(0, -reach).rotated(TAU * i / 10.0))
	on.draw_colored_polygon(points, color)


## An exclamation mark in a disc, so that a problem is not told by its colour alone.
static func warning(on: CanvasItem, center: Vector2, radius: float, color := FILL) -> void:
	on.draw_circle(center, radius, color, true, -1.0, true)
	on.draw_rect(Rect2(center + Vector2(-0.12, -0.58) * radius, Vector2(0.24, 0.68) * radius), Color(INK, color.a))
	on.draw_rect(Rect2(center + Vector2(-0.12, 0.3) * radius, Vector2(0.24, 0.24) * radius), Color(INK, color.a))


## The rows and the size at which they fit. A little smaller is better than a single word in
## another row.
static func problem_rows(text: String, room: float, size: int, most: int) -> Dictionary:
	var indent := size * 1.35
	room -= indent
	var whole := fitted(SEMIBOLD, text, room, size, 1)
	if whole >= size * 0.85:
		return {"indent": indent, "size": whole, "rows": PackedStringArray([text])}
	var rows := wrapped(SEMIBOLD, text, room, size)
	while size > 32 and (rows.size() > most or Array(rows).any(func(row): return width(SEMIBOLD, row, size) > room)):
		size -= 1
		rows = wrapped(SEMIBOLD, text, room, size)
	return {"indent": indent, "size": size, "rows": rows}


## Shrinks or enlarges a picture to a box and returns where it goes.
static func placed(size: Vector2, box: Rect2, enlarge := 1.0) -> Rect2:
	var scale := minf(minf(box.size.x / size.x, box.size.y / size.y), enlarge)
	var fit := size * scale
	return Rect2(box.position + (box.size - fit) / 2, fit)


static func number(value: int) -> String:
	var digits := str(absi(value))
	var text := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			text += ","
		text += digits[i]
	return ("-" if value < 0 else "") + text


## From one colour at the top to another at the bottom. It is reached early with "full" below 1.
static func shade(from: Color, to: Color, full := 1.0) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_offset(1, full)
	gradient.set_color(0, from)
	gradient.set_color(1, to)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4
	texture.height = 256
	texture.fill_to = Vector2(0, 1)
	return texture
