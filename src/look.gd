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
const PAPER := Color("eae7dc")
const BLUE := Color("1f4fa3")
## A lamp behind print. Beside enamel it needs an ink frame, because both are light.
const FILL := Color("ffc94d")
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
## Until the last screen that uses them is replaced.
const RAIL := Color("5a564c")
const ALERT := Color("ff9a7a")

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
static var _lamp := {}


static func _static_init() -> void:
	set_night(false)


static func set_night(on: bool) -> void:
	enamel = Color("24211c" if on else "dcd8cb")
	card = Color("302c26" if on else "eae7dc")
	letters = Color("ebe5d6" if on else "1a1815")
	faint = Color("b5ae9d" if on else "5a564c")
	red = Color("f2705f" if on else "b3201b")
	here = Color("c93a30" if on else "b3201b")
	band = Color("4f86e0" if on else "1f4fa3")
	key_fill = Color("dcd8cb" if on else "1a1815")
	key_letters = Color("1a1815" if on else "eae7dc")


## Lit lettering and reels.
static func lamp(weight := 800) -> Font:
	if weight not in _lamp:
		var made := FontVariation.new()
		made.base_font = BIG
		var tags := TextServerManager.get_primary_interface()
		made.variation_opentype = {tags.name_to_tag("wght"): weight, tags.name_to_tag("opsz"): 72}
		_lamp[weight] = made
	return _lamp[weight]


## What is known about a table, in one row. If the row is too long, the kind goes first and
## then the play history.
static func facts(on: CanvasItem, game: RefCounted, at: Vector2, room: float, size: int, fade := 1.0) -> void:
	const GAP := 30.0
	var parts := [game.origin(), game.rating_text().trim_suffix("/10"), game.history(), game.kind]
	var total := func() -> float:
		return parts.reduce(func(sum, part): return sum + (width(MEDIUM, part, size) + GAP if part else 0.0), 0.0)
	while parts.size() > 1 and total.call() > room:
		parts.pop_back()
	# The kind belongs beside the year it explains.
	if parts.size() == 4:
		parts.insert(1, parts.pop_back())
	for i in parts.size():
		if parts[i]:
			line(on, SEMIBOLD if i == 0 else MEDIUM, parts[i], at, size, Color(letters if i == 0 else faint, fade))
			at.x += width(SEMIBOLD if i == 0 else MEDIUM, parts[i], size) + GAP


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
	var reach := (on.size.x - width(SEMIBOLD, text, size)) / 2 - 60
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


static func width(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## The largest size at which the text fits, down to a limit.
static func fitted(font: Font, text: String, room: float, size: int, least: int) -> int:
	var natural := width(font, text, size)
	if natural <= room:
		return size
	# Glyph widths round separately, so check the actual run after scaling.
	var points := maxi(least, floori(size * room / natural))
	while points > least and width(font, text, points) > room:
		points -= 1
	return points


## The text in rows that fit, broken at spaces.
static func wrapped(font: Font, text: String, room: float, size: int) -> PackedStringArray:
	var rows := PackedStringArray()
	for word in text.split(" ", false):
		var longer := word if rows.is_empty() else rows[-1] + " " + word
		if rows.is_empty() or width(font, longer, size) > room:
			rows.append(word)
		else:
			rows[-1] = longer
	return rows


## Draws one line whose capitals are centred on y.
static func line(
	on: CanvasItem, font: Font, text: String, at: Vector2, size: int, color: Color,
	align := HORIZONTAL_ALIGNMENT_LEFT, room := -1.0
) -> void:
	on.draw_string(font, Vector2(at.x, at.y + size * 0.35), text, align, room, size, color)


## Cabinet button caps stay outlined. Only the selected item is filled.
static func cap(on: CanvasItem, text: String, center: Vector2, size := 32, direction := 0, fade := 1.0) -> void:
	var box := cap_size(text, size, direction)
	var style := StyleBoxFlat.new()
	style.bg_color = Color.TRANSPARENT
	style.set_border_width_all(2)
	style.border_color = Color(QUIET, fade)
	style.set_corner_radius_all(int(box.y / 2))
	on.draw_style_box(style, Rect2(center - box / 2, box))
	var at := Vector2(center.x - box.x / 2 - direction * size * 0.32, center.y)
	line(on, SEMIBOLD, text, at, size, Color(TEXT, fade), HORIZONTAL_ALIGNMENT_CENTER, box.x)
	if direction:
		var tip := center + Vector2(direction * (box.x / 2 - size * 0.45), 0)
		var arm := size * 0.23
		var offset := Vector2(-direction * arm, arm)
		var points := PackedVector2Array([tip + offset, tip, tip + Vector2(offset.x, -arm)])
		on.draw_polyline(points, Color(TEXT, fade), 3.5, true)


static func cap_size(text: String, size := 32, direction := 0) -> Vector2:
	return Vector2(width(SEMIBOLD, text, size) + size * (1.75 if direction else 1.1), size * 1.6)


## Right-aligned, returning the space left for the table title.
static func start_hint(on: CanvasItem, action: String, end: Vector2, fade := 1.0) -> float:
	var label := width(SEMIBOLD, action, 36)
	var box := cap_size("Start")
	var x := end.x - label - 14 - box.x
	cap(on, "Start", Vector2(x + box.x / 2, end.y), 32, 0, fade)
	line(on, SEMIBOLD, action, Vector2(end.x - label, end.y), 36, Color(TEXT, fade))
	return x


static func title(on: CanvasItem, text: String, at: Vector2, room: float, size: int, fade := 1.0) -> void:
	var points := fitted(BOLD, text, room, size, 36)
	line(on, BOLD, text, at, points, Color(TEXT, fade), HORIZONTAL_ALIGNMENT_LEFT, room)


static func insert(on: CanvasItem, box: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(mini(10, int(box.size.y * 0.5)))
	on.draw_style_box(style, box)


## Keep long maker and program names intact beneath the action.
static func button_rows(lines: Array, room: float) -> Array:
	if lines.size() == 2 and width(SEMIBOLD, lines[1], 26) > room:
		var rows := wrapped(SEMIBOLD, lines[1], room, 26)
		if rows.size() == 2:
			return [lines[0], rows[0], rows[1]]
	return lines


## A button with one to three lines, each with the size it has if there is room.
static func button(on: CanvasItem, box: Rect2, lines: Array, points: Array, lit: bool, fade := 1.0, secondary := false) -> void:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(12)
	style.bg_color = Color(LIT if lit else PANEL, fade)
	if not lit and not secondary:
		style.set_border_width_all(2)
		style.border_color = Color(RAIL, fade)
	on.draw_style_box(style, box)
	var room := box.size.x - 24
	var rows := button_rows(lines, room)
	var sizes: Array[int] = []
	for i in rows.size():
		sizes.append(fitted(SEMIBOLD, rows[i], room, points[mini(i, lines.size() - 1)], 26))
	if rows.size() > lines.size():
		sizes[1] = mini(sizes[1], sizes[2])
		sizes[2] = sizes[1]
	var height := 0.0
	for points_ in sizes:
		height += points_ * 1.1
	var tight := minf(1.0, (box.size.y - 16.0) / height)
	height *= tight
	var y := box.get_center().y - height / 2
	for i in rows.size():
		sizes[i] = floori(sizes[i] * tight)
		var color := QUIET if i == 0 and rows.size() > 1 else TEXT
		line(on, SEMIBOLD, rows[i], Vector2(box.position.x + 12, y + sizes[i] * 0.55), sizes[i], Color(INK if lit else color, fade), HORIZONTAL_ALIGNMENT_CENTER, room)
		y += sizes[i] * 1.1


static func star(on: CanvasItem, center: Vector2, radius: float, color := STAR) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var reach := radius if i % 2 == 0 else radius * 0.45
		points.append(center + Vector2(0, -reach).rotated(TAU * i / 10.0))
	on.draw_colored_polygon(points, color)


## An exclamation mark in a disc, so that a problem is not told by its colour alone.
static func warning(on: CanvasItem, center: Vector2, radius: float, color := ALERT) -> void:
	on.draw_circle(center, radius, color, true, -1.0, true)
	on.draw_rect(Rect2(center + Vector2(-0.12, -0.58) * radius, Vector2(0.24, 0.68) * radius), Color(INK, color.a))
	on.draw_rect(Rect2(center + Vector2(-0.12, 0.3) * radius, Vector2(0.24, 0.24) * radius), Color(INK, color.a))


## What went wrong, in one or two rows. The first is centred on y.
static func problem(on: CanvasItem, text: String, at: Vector2, room: float, size: int, fade := 1.0, most := 1) -> void:
	var set_ := problem_rows(text, room, size, most)
	var indent: float = set_.indent
	warning(on, Vector2(at.x + indent * 0.37, at.y), indent * 0.37, Color(ALERT, fade))
	for i in set_.rows.size():
		line(on, SEMIBOLD, set_.rows[i], Vector2(at.x + indent, at.y + i * set_.size * 1.16), set_.size, Color(ALERT, fade))


## The rows and the size at which they fit. A little smaller is better than a single word in
## another row.
static func problem_rows(text: String, room: float, size: int, most: int) -> Dictionary:
	var indent := size * 1.35
	room -= indent
	var whole := fitted(SEMIBOLD, text, room, size, 1)
	if whole >= size * 0.85:
		return {"indent": indent, "size": whole, "rows": PackedStringArray([text])}
	var rows := wrapped(SEMIBOLD, text, room, size)
	while size > 24 and (rows.size() > most or Array(rows).any(func(row): return width(SEMIBOLD, row, size) > room)):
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
