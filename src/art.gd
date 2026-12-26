extends Node
## Hands out prepared pictures. Reading happens on worker threads, so moving
## through the wall never waits for the disk.

signal arrived(id: String, size: String)

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const Pictures := preload("res://src/pictures.gd")
const Prepare := preload("res://src/prepare.gd")
const FILES := {
	"tile": ".tile.jpg", "full": ".full.jpg", "mark": ".mark.webp",
	"logo": ".logo.webp", "glass": ".glass.jpg",
	"detail": ".detail.jpg",
}
## Large pictures are kept for a few tables. Small ones are kept for about 300, which is more than
## ten screens of the wall and about 250 MB. Reading one again takes a few milliseconds.
const LARGE := ["full", "logo", "glass"]
const KEEP := 12
var keep_small := 600
const AT_ONCE := 8
const UPLOADS := 6
## How far a logo's shadow reaches beyond the logo.
const SHADOW := 24

var folder := ""
var _ready_ones := {}
## What a picture says about itself: its exposure, or the panel colour of a logo.
var _traits := {}
var _shadows := {}
var _missing := {}
var _revision := 0
var _waiting: Array[String] = []
## The tasks that read pictures. A name stays until its picture is taken, or it would be read twice.
var _loading := {}
const READ := -1
var _loaded: Array[Dictionary] = []
var _recent: Array[String] = []
## When each small picture was drawn last, counted in frames.
var _used := {}
var _lock := Mutex.new()


func texture(game: Game, size: String) -> Texture2D:
	var name: String = Prepare.file_id(game) + FILES[size]
	var found: Texture2D = _ready_ones.get(name)
	if found:
		if size not in LARGE:
			_used[name] = Engine.get_process_frames()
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


## What lies behind a logo when there is no playfield picture.
func panel(game: Game) -> Color:
	return _traits.get(Prepare.file_id(game) + FILES.mark, Look.PANEL)


## Lies under the logo, so that it stands out from any playfield.
func shadow(game: Game) -> Texture2D:
	return _shadows.get(Prepare.file_id(game) + FILES.mark)


## New pictures may have been written for tables that had none.
func forget_missing() -> void:
	_missing.clear()
	_revision += 1


## Gives back the memory of all pictures but those of one table.
func keep_only(game: Game) -> void:
	_waiting.clear()
	var kept := Prepare.file_id(game) + "."
	for name: String in _ready_ones.keys():
		if not name.begins_with(kept):
			_forget(name)


func _forget(name: String) -> void:
	_ready_ones.erase(name)
	_shadows.erase(name)
	_used.erase(name)
	_recent.erase(name)


## A quarter at once, so that this does not happen with every new picture.
func _forget_oldest() -> void:
	var names := _used.keys()
	names.sort_custom(func(a, b): return _used[a] < _used[b])
	@warning_ignore("integer_division")
	for name: String in names.slice(0, names.size() - keep_small * 3 / 4):
		_forget(name)


func _process(_delta: float) -> void:
	var busy := 0
	for name: String in _loading:
		if _loading[name] == READ:
			continue
		if WorkerThreadPool.is_task_completed(_loading[name]):
			WorkerThreadPool.wait_for_task_completion(_loading[name])
			_loading[name] = READ
		else:
			busy += 1
	# The newest requests are for what is on the screen now.
	while busy < AT_ONCE and not _waiting.is_empty():
		var name: String = _waiting.pop_back()
		busy += 1
		_loading[name] = WorkerThreadPool.add_task(_read.bind(name, _revision), true, "Read picture")
	for i in UPLOADS:
		_lock.lock()
		var item: Dictionary = _loaded.pop_front() if not _loaded.is_empty() else {}
		_lock.unlock()
		if item.is_empty():
			return
		_take(item)


func _take(item: Dictionary) -> void:
	var name: String = item.name
	if _loading.get(name, READ) != READ:
		WorkerThreadPool.wait_for_task_completion(_loading[name])
	_loading.erase(name)
	var size: String = FILES.find_key("." + name.get_slice(".", 1) + "." + name.get_extension())
	if item.image == null:
		# A worker may have checked just before preparation finished.
		if item.revision == _revision:
			_missing[name] = true
	else:
		_ready_ones[name] = ImageTexture.create_from_image(item.image)
		if item.shadow:
			_shadows[name] = ImageTexture.create_from_image(item.shadow)
		if item.trait != null:
			_traits[name] = item.trait
		if size in LARGE:
			_recent.append(name)
			if _recent.size() > KEEP:
				_forget(_recent[0])
		else:
			_used[name] = Engine.get_process_frames()
			if _used.size() > keep_small:
				_forget_oldest()
	arrived.emit(name.get_slice(".", 0), size)


func _read(name: String, revision: int) -> void:
	var path := folder.path_join(name)
	# Crop a backglass for the wall only when there is no playfield. Keep
	# just the small crop, so a wall of these cannot evict the large pictures.
	var detail := name.ends_with(FILES.detail)
	if detail:
		path = path.trim_suffix(FILES.detail) + FILES.glass
	var image: Image = null
	if FileAccess.file_exists(path):
		image = Image.load_from_file(path)
		if image and image.is_empty():
			image = null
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
	_loaded.append({"name": name, "image": image, "trait": trait_, "revision": revision, "shadow": dark})
	_lock.unlock()


func _exit_tree() -> void:
	_waiting.clear()
	for name: String in _loading:
		if _loading[name] != READ:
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
