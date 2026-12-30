extends Node
## Hands out prepared pictures. Reading happens on worker threads, so moving
## through the wall never waits for the disk.

signal arrived(id: String, size: String)
## A generated cache file was present but could not be decoded.
signal spoiled(file: String)

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const Pictures := preload("res://src/pictures.gd")
const Prepare := preload("res://src/prepare.gd")
const FILES := {
	"tile": ".tile.jpg", "full": ".full.jpg", "mark": ".mark.webp",
	"logo": ".logo.webp", "glass": ".glass.jpg",
	"detail": ".detail.jpg",
}
## Separate working sets so a wall of thumbnails cannot evict the open table.
const LARGE := ["full", "logo", "glass"]
const KEEP := 12
## Several screens in either direction, even with a mark on every tile.
const KEEP_SMALL := 256
const AT_ONCE := 8
const UPLOADS := 6
## How far a logo's shadow reaches beyond the logo.
const SHADOW := 24
## Inks for tables without artwork. A maker always has the same one.
const INKS := [0.0, 0.05, 0.1, 0.36, 0.47, 0.57, 0.67, 0.86]

var folder := ""
var _ready_ones := {}
## What a picture says about itself: its exposure, or the panel colour of a logo.
var _traits := {}
var _shadows := {}
var _missing := {}
## What was missing at the last look. Unlike _missing it stays while pictures are being prepared,
## so that tiles do not change to and fro.
var _absent := {}
var _revision := 0
var _waiting: Array[String] = []
var _loading := {}
var _loaded := {}
var _spoiled: Array[String] = []
var _spoiled_ones := {}
var _recent := {}
var _small := {}
var keep_small := KEEP_SMALL
var _discard := {}
var _lock := Mutex.new()


func texture(game: Game, size: String) -> Texture2D:
	var name: String = Prepare.file_id(game) + FILES[size]
	_discard.erase(name)
	var found: Texture2D = _ready_ones.get(name)
	if found:
		_touch(name, size)
		return found
	if name not in _missing and name not in _loading:
		_waiting.erase(name)
		_waiting.push_back(name)
	return null


## False once it is certain that the table has no such picture.
func may_have(game: Game, size: String) -> bool:
	return Prepare.file_id(game) + FILES[size] not in _missing


## How much brighter the table's playfield or its backglass is drawn.
func exposure(game: Game, size := "tile") -> float:
	return _traits.get(Prepare.file_id(game) + FILES[size], 1.0)


## True once it is known that the wall has no picture for this table.
func is_bare(game: Game) -> bool:
	var id := Prepare.file_id(game)
	return id + FILES.tile in _absent and id + FILES.mark in _absent and id + FILES.detail in _absent


## What lies behind a logo when there is no playfield picture, or behind the name alone.
func panel(game: Game) -> Color:
	var none := Color.from_hsv(ink(game), 0.5, 0.2) if is_bare(game) else Look.PANEL
	return _traits.get(Prepare.file_id(game) + FILES.mark, none)


static func ink(game: Game) -> float:
	return INKS[game.maker.md5_text().left(6).hex_to_int() % INKS.size()]


## Lies under the logo, so that it stands out from any playfield.
func shadow(game: Game) -> Texture2D:
	return _shadows.get(Prepare.file_id(game) + FILES.mark)


## New pictures may have been written for tables that had none.
func forget_missing() -> void:
	_missing.clear()
	_revision += 1


func keep_only(game: Game) -> void:
	_waiting.clear()
	var kept := Prepare.file_id(game) + "."
	for name: String in _loading:
		if not name.begins_with(kept):
			_discard[name] = true
	for name: String in _ready_ones.keys():
		if not name.begins_with(kept):
			_ready_ones.erase(name)
			_shadows.erase(name)
			_traits.erase(name)
			_small.erase(name)
			_recent.erase(name)


func _process(_delta: float) -> void:
	while true:
		_lock.lock()
		if _spoiled.is_empty():
			_lock.unlock()
			break
		var file := _spoiled.pop_front() as String
		_lock.unlock()
		spoiled.emit(file)
	# A completed worker still owns its slot until the image is delivered.
	# This bounds decoded images waiting for upload and prevents duplicate reads.
	var left := UPLOADS
	for name: String in _loading.keys():
		if WorkerThreadPool.is_task_completed(_loading[name]):
			WorkerThreadPool.wait_for_task_completion(_loading[name])
			_loading.erase(name)
			_lock.lock()
			var item: Dictionary = _loaded[name]
			_loaded.erase(name)
			_lock.unlock()
			if not _discard.erase(name):
				_take(item)
			left -= 1
			if left == 0:
				break
	# The newest requests are for what is on the screen now.
	while _loading.size() < AT_ONCE and not _waiting.is_empty():
		var name: String = _waiting.pop_back()
		_loading[name] = WorkerThreadPool.add_task(_read.bind(name, _revision), true, "Read picture")


## Godot dictionaries keep insertion order. Move hits to the newest end.
func _touch(name: String, size: String) -> void:
	var large := size in LARGE
	var recent := _recent if large else _small
	recent.erase(name)
	recent[name] = true
	if recent.size() > (KEEP if large else keep_small):
		var oldest: String = recent.keys()[0]
		recent.erase(oldest)
		_ready_ones.erase(oldest)
		_shadows.erase(oldest)
		_traits.erase(oldest)


func _take(item: Dictionary) -> void:
	var name: String = item.name
	var size: String = FILES.find_key("." + name.get_slice(".", 1) + "." + name.get_extension())
	if item.image == null:
		# A worker may have checked just before preparation finished.
		if item.revision == _revision:
			_missing[name] = true
			_absent[name] = true
			# The colour of a logo goes with the logo.
			_traits.erase(name)
	else:
		_absent.erase(name)
		_ready_ones[name] = ImageTexture.create_from_image(item.image)
		if item.shadow:
			_shadows[name] = ImageTexture.create_from_image(item.shadow)
		if item.trait != null:
			_traits[name] = item.trait
		_touch(name, size)
	arrived.emit(name.get_slice(".", 0), size)


func _read(name: String, revision: int) -> void:
	var path := folder.path_join(name)
	# Crop a backglass for the wall only when there is no playfield. Keep
	# just the small crop, so a wall of these cannot evict the large pictures.
	var detail := name.ends_with(FILES.detail)
	if detail:
		path = path.trim_suffix(FILES.detail) + FILES.glass
	var image: Image = null
	var existed := FileAccess.file_exists(path)
	var modified := 0
	var bytes := -1
	if existed:
		modified = FileAccess.get_modified_time(path)
		bytes = FileAccess.get_size(path)
		image = Image.load_from_file(path)
		if image and image.is_empty():
			image = null
	if existed and image == null and Prepare.output_name(path.get_file()):
		# Never remove cache files here: a replacement may arrive at the same time.
		# Remember this version so retrying the same damaged file cannot report forever.
		var stamp := "%d|%d" % [modified, bytes]
		_lock.lock()
		if _spoiled_ones.get(path.get_file()) != stamp:
			_spoiled_ones[path.get_file()] = stamp
			if path.get_file() not in _spoiled:
				_spoiled.append(path.get_file())
		_lock.unlock()
	elif image:
		_lock.lock()
		_spoiled_ones.erase(path.get_file())
		_lock.unlock()
	var trait_: Variant = null
	if image and detail:
		image = Pictures.cover(image, Pictures.TILE)
	if image and (detail or name.ends_with(FILES.tile)):
		trait_ = Pictures.exposure(image)
	elif image and (name.ends_with(FILES.full) or name.ends_with(FILES.glass)):
		trait_ = Pictures.exposure(image, 0.95)
	elif image and name.ends_with(FILES.mark) and not FileAccess.file_exists(path.trim_suffix(FILES.mark) + FILES.tile):
		trait_ = Pictures.panel(image)
	var dark: Image = _shadow(image) if image and name.ends_with(FILES.mark) else null
	_lock.lock()
	_loaded[name] = {"name": name, "image": image, "trait": trait_, "revision": revision, "shadow": dark}
	_lock.unlock()


func _exit_tree() -> void:
	_waiting.clear()
	for name: String in _loading:
		WorkerThreadPool.wait_for_task_completion(_loading[name])
	_loading.clear()


## A soft dark copy of the logo's own shape. A quarter of the size is enough for a blur.
static func _shadow(logo: Image) -> Image:
	var dark := logo.duplicate() as Image
	dark.convert(Image.FORMAT_RGBA8)
	dark.adjust_bcs(0.0, 1.0, 1.0)
	var room := Image.create_empty(dark.get_width() + SHADOW * 2, dark.get_height() + SHADOW * 2, false, Image.FORMAT_RGBA8)
	room.blit_rect(dark, Rect2i(Vector2i.ZERO, dark.get_size()), Vector2i(SHADOW, SHADOW))
	var full := (room.get_size() / 4).max(Vector2i(2, 2))
	room.resize(maxi(2, room.get_width() / 10), maxi(2, room.get_height() / 10), Image.INTERPOLATE_BILINEAR)
	room.resize(full.x, full.y, Image.INTERPOLATE_CUBIC)
	var out := Image.create_empty(full.x, full.y, false, Image.FORMAT_RGBA8)
	for i in 3:
		out.blend_rect(room, Rect2i(Vector2i.ZERO, full), Vector2i.ZERO)
	return out
