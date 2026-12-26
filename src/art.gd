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
## Small pictures stay in memory. Large ones are kept for a few tables.
const LARGE := ["full", "logo", "glass"]
const KEEP := 12
const AT_ONCE := 8
const UPLOADS := 6

var folder := ""
var _ready_ones := {}
## What a picture says about itself: its exposure, or the panel colour of a logo.
var _traits := {}
var _missing := {}
var _revision := 0
var _waiting: Array[String] = []
var _loading := {}
var _loaded: Array[Dictionary] = []
var _recent: Array[String] = []
var _lock := Mutex.new()


func texture(game: Game, size: String) -> Texture2D:
	var name: String = Prepare.file_id(game) + FILES[size]
	var found: Texture2D = _ready_ones.get(name)
	if found:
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


## New pictures may have been written for tables that had none.
func forget_missing() -> void:
	_missing.clear()
	_revision += 1


func _process(_delta: float) -> void:
	for name: String in _loading.keys():
		if WorkerThreadPool.is_task_completed(_loading[name]):
			WorkerThreadPool.wait_for_task_completion(_loading[name])
			_loading.erase(name)
	# The newest requests are for what is on the screen now.
	while _loading.size() < AT_ONCE and not _waiting.is_empty():
		var name: String = _waiting.pop_back()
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
	var size: String = FILES.find_key("." + name.get_slice(".", 1) + "." + name.get_extension())
	if item.image == null:
		# A worker may have checked just before preparation finished.
		if item.revision == _revision:
			_missing[name] = true
	else:
		_ready_ones[name] = ImageTexture.create_from_image(item.image)
		if item.trait != null:
			_traits[name] = item.trait
		if size in LARGE:
			_recent.append(name)
			if _recent.size() > KEEP:
				_ready_ones.erase(_recent.pop_front())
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
	_lock.lock()
	_loaded.append({"name": name, "image": image, "trait": trait_, "revision": revision})
	_lock.unlock()


func _exit_tree() -> void:
	_waiting.clear()
	for name: String in _loading:
		WorkerThreadPool.wait_for_task_completion(_loading[name])
	_loading.clear()
