extends RefCounted
## Colours and type. The frame around the tables stays neutral, so that all
## colour comes from the artwork. White means lit: it marks where you are.

const BACK := Color("101113")
const PANEL := Color("1b1c20")
const RAIL := Color("696e79")
const LIT := Color("ffffff")
const INK := Color("101113")
const TEXT := Color("f2f3f5")
const QUIET := Color("b4b7bf")
const STAR := Color("ffc83d")
## Only for something that went wrong.
const ALERT := Color("ff9a7a")
## Condensed letters stay readable on a screen that lies almost flat, like
## the stretched letters painted on a road.
const MEDIUM := preload("res://fonts/BarlowCondensed-Medium.ttf")
const SEMIBOLD := preload("res://fonts/BarlowCondensed-SemiBold.ttf")
const BOLD := preload("res://fonts/BarlowCondensed-Bold.ttf")
## A space at which no row ends.
const TIED := "\u00a0"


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
