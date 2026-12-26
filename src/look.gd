extends RefCounted
## Colours and type. The frame around the tables stays neutral, so that all
## colour comes from the artwork. White means lit: it marks where you are.

const BACK := Color("101113")
const PANEL := Color("1b1c20")
## The arrangement in use. It is quieter than white, which follows the flippers.
const CHOSEN := Color("33363f")
const RAIL := Color("565962")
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
	return size if natural <= room else maxi(least, floori(size * room / natural))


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


## The name of a cabinet button, drawn as a button cap.
static func cap(on: CanvasItem, text: String, center: Vector2, size := 30) -> void:
	var box := cap_size(text, size)
	var style := StyleBoxFlat.new()
	style.bg_color = Color.TRANSPARENT
	style.set_border_width_all(2)
	style.border_color = QUIET
	style.set_corner_radius_all(int(box.y / 2))
	on.draw_style_box(style, Rect2(center - box / 2, box))
	line(on, SEMIBOLD, text, Vector2(center.x - box.x / 2, center.y), size, TEXT, HORIZONTAL_ALIGNMENT_CENTER, box.x)


static func cap_size(text: String, size := 30) -> Vector2:
	return Vector2(width(SEMIBOLD, text, size) + size * 1.1, size * 1.55)


## A button with one to three lines, each with the size it has if there is room.
static func button(on: CanvasItem, box: Rect2, lines: Array, points: Array, lit: bool, fade := 1.0) -> void:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(20)
	style.bg_color = Color(LIT if lit else PANEL, fade)
	if not lit:
		style.set_border_width_all(2)
		style.border_color = Color(RAIL, fade)
	on.draw_style_box(style, box)
	var sizes: Array[int] = []
	var height := 0.0
	for i in lines.size():
		sizes.append(fitted(SEMIBOLD, lines[i], box.size.x - 24, points[i], 26))
		height += sizes[i] * 1.1
	var tight := minf(1.0, (box.size.y - 16.0) / height)
	height *= tight
	var y := box.get_center().y - height / 2
	for i in lines.size():
		sizes[i] = floori(sizes[i] * tight)
		line(on, SEMIBOLD, lines[i], Vector2(box.position.x + 12, y + sizes[i] * 0.55), sizes[i], Color(INK if lit else TEXT, fade), HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 24)
		y += sizes[i] * 1.1


## How far a longer row is faded out at its ends, instead of cutting a word in half.
const FADE := 56.0


## Covers one end of a row that goes on beyond it.
static func fade_end(on: CanvasItem, box: Rect2, to_left: bool) -> void:
	var clear := Color(BACK, 0.0)
	var outer := box.position.x if to_left else box.end.x
	var inner := box.end.x if to_left else box.position.x
	on.draw_polygon(
		PackedVector2Array([Vector2(outer, box.position.y), Vector2(inner, box.position.y), Vector2(inner, box.end.y), Vector2(outer, box.end.y)]),
		PackedColorArray([BACK, clear, clear, BACK])
	)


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
