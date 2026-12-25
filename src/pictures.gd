extends RefCounted
## Turns artwork of any size and orientation into the few sizes that Inlane
## draws. Safe to call from worker threads.

const TILE := Vector2i(288, 432)
const FULL := Vector2i(1080, 1920)
const MARK := Vector2i(264, 264)
const LOGO := Vector2i(900, 460)
const GLASS := Vector2i(1920, 1440)
## Cabinet pictures lie on their side with the flippers on the left. Pictures
## from handheld games are nearly square and already upright.
const SIDEWAYS := 1.5
const DARK := 0.045


static func open(path: String) -> Image:
	var bytes := FileAccess.get_file_as_bytes(path)
	var image := Image.new()
	if bytes.size() < 16:
		return null
	var error := ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0x89 and bytes[1] == 0x50:
		error = image.load_png_from_buffer(bytes)
	elif bytes[0] == 0xFF and bytes[1] == 0xD8:
		error = image.load_jpg_from_buffer(bytes)
	elif bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		error = image.load_webp_from_buffer(bytes)
	if error != OK or image.is_empty():
		return null
	image.convert(Image.FORMAT_RGBA8)
	return image


static func upright(image: Image) -> Image:
	if image.get_width() >= image.get_height() * SIDEWAYS:
		image.rotate_90(COUNTERCLOCKWISE)
	return image


## Fills the size and cuts what does not fit. On a playfield the top matters
## more than the apron, so most of the cut is at the bottom.
static func cover(image: Image, size: Vector2i) -> Image:
	var scale := maxf(
		float(size.x) / image.get_width(), float(size.y) / image.get_height()
	)
	var copy: Image = image.duplicate()
	copy.resize(
		maxi(size.x, roundi(image.get_width() * scale)),
		maxi(size.y, roundi(image.get_height() * scale)),
		Image.INTERPOLATE_LANCZOS
	)
	var spare := copy.get_size() - size
	@warning_ignore("integer_division")
	return copy.get_region(Rect2i(Vector2i(spare.x / 2, spare.y / 5), size))


static func contain(image: Image, size: Vector2i, enlarge := 1.0) -> Image:
	var scale := minf(
		minf(float(size.x) / image.get_width(), float(size.y) / image.get_height()), enlarge
	)
	var copy: Image = image.duplicate()
	copy.resize(
		maxi(1, roundi(image.get_width() * scale)),
		maxi(1, roundi(image.get_height() * scale)),
		Image.INTERPOLATE_LANCZOS
	)
	return copy


## The part of a playfield painting that can stand in for a backglass. The
## main figure is a little above the middle, and its name below it.
static func figure(image: Image) -> Image:
	var height := mini(image.get_height(), roundi(image.get_width() * 0.8))
	@warning_ignore("integer_division")
	return image.get_region(Rect2i(0, (image.get_height() - height) / 3, image.get_width(), height))


## Cuts transparent margins, which some logos have on all sides.
static func trimmed(image: Image) -> Image:
	var solid: Image = image.duplicate()
	var used := solid.get_used_rect()
	if used.size.x < 8 or used.size.y < 8:
		return image
	return image.get_region(used)


## Cuts black bars that some backglass pictures carry.
static func without_bars(image: Image) -> Image:
	var small: Image = image.duplicate()
	small.resize(96, 96, Image.INTERPOLATE_BILINEAR)
	var cut := [0, 0, 0, 0]
	for side in 4:
		while cut[side] < 40 and _is_dark_line(small, side, cut[side]):
			cut[side] += 1
	var unit := Vector2(image.get_size()) / 96.0
	var from := Vector2i((Vector2(cut[0], cut[1]) * unit).ceil())
	var to := Vector2i((Vector2(96 - cut[2], 96 - cut[3]) * unit).floor())
	return image.get_region(Rect2i(from, to - from))


static func _is_dark_line(image: Image, side: int, at: int) -> bool:
	for i in 96:
		var point := Vector2i(at, i)
		match side:
			1:
				point = Vector2i(i, at)
			2:
				point = Vector2i(95 - at, i)
			3:
				point = Vector2i(i, 95 - at)
		if image.get_pixelv(point).get_luminance() > DARK:
			return false
	return true


## Black pictures, and the few dots of some arcade screens, say nothing.
static func is_blank(image: Image) -> bool:
	var small: Image = image.duplicate()
	small.resize(48, 48, Image.INTERPOLATE_BILINEAR)
	var sum := 0.0
	var squares := 0.0
	for y in 48:
		for x in 48:
			var light := small.get_pixel(x, y).get_luminance()
			sum += light
			squares += light * light
	var mean := sum / 2304.0
	return mean < 0.03 and squares / 2304.0 - mean * mean < 0.0012


## How bright a logo is, counting only the parts one can see.
static func brightness(image: Image) -> float:
	var small: Image = image.duplicate()
	small.resize(48, 48, Image.INTERPOLATE_BILINEAR)
	var sum := 0.0
	var weight := 0.0
	for y in 48:
		for x in 48:
			var color := small.get_pixel(x, y)
			sum += color.get_luminance() * color.a
			weight += color.a
	return sum / weight if weight > 0.0 else 1.0


## A dark logo disappears on a dark wall. Give it a thin light edge.
static func edged(image: Image, width: int) -> Image:
	var size := image.get_size() + Vector2i.ONE * width * 2
	var shape := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			shape.set_pixel(x, y, Color(0.93, 0.94, 0.96, image.get_pixel(x, y).a))
	var result := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var whole := Rect2i(Vector2i.ZERO, image.get_size())
	for step in 16:
		var offset := Vector2(width, 0).rotated(TAU * step / 16.0).round()
		result.blend_rect(shape, whole, Vector2i(offset) + Vector2i.ONE * width)
	result.blend_rect(image, whole, Vector2i.ONE * width)
	return result
