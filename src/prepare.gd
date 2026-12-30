extends RefCounted
## Fills the picture folder: for each table a tile, a full playfield, two
## sizes of its logo and its backglass. Only new or changed artwork is read.

signal progressed(done: int, total: int)
signal finished

const Game := preload("res://src/game.gd")
const Embedded := preload("res://src/embedded.gd")
const Media := preload("res://src/media.gd")
const Pictures := preload("res://src/pictures.gd")
const Tiltburst := preload("res://src/tiltburst.gd")
const INDEX := "index.json"
const FILES := {
	"table": [".tile.jpg", ".full.jpg"],
	"glass": [".glass.jpg"],
	"logo": [".mark.webp", ".logo.webp"],
}
## Raise this when the sizes or the treatment of pictures change.
const RECIPE := 5
const WORKERS := 4
## Progress is saved this often, because PinballX can end the program any time.
const SAVE_EVERY := 4000

var folder := ""
var film_tool := ""
var problems := PackedStringArray()
var _media: Media
var _index := {}
var _suspects := {}
var _jobs: Array[Dictionary] = []
var _lock := Mutex.new()
var _next := 0
var _done := 0
var _tasks: Array[int] = []
var _stop := false
var _saved_at := 0
var _saved_done := 0


func _init(cache: String, media: Media) -> void:
	folder = cache
	_media = media
	film_tool = _find_film_tool()
	DirAccess.make_dir_recursive_absolute(folder)
	var text := _text(folder.path_join(INDEX))
	var saved: Variant = JSON.parse_string(text) if text else null
	if saved is Dictionary and saved.get("recipe") == float(RECIPE) and saved.get("pictures") is Dictionary:
		_index = saved.pictures


static func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


static func file_id(game: Game) -> String:
	return game.id.md5_text().left(16)


## Exact cache output names only. The folder may be shared with other uses.
static func output_name(file: String) -> bool:
	for endings: Array in FILES.values():
		for ending: String in endings:
			if file.length() != 16 + ending.length() or not file.ends_with(ending):
				continue
			for i in 16:
				var digit := file.unicode_at(i)
				if not (digit >= 48 and digit <= 57 or digit >= 97 and digit <= 102):
					return false
			return true
	return false


## A cache file that Art could not decode. It is only a hint: planning checks what is there now.
func suspect(file: String) -> void:
	if not output_name(file):
		return
	_lock.lock()
	_suspects[file] = true
	_lock.unlock()


func has(game: Game, kind: String) -> bool:
	return _index.get(file_id(game) + "/" + kind, "none") not in ["none", "failed", "blank"]


## Compares the artwork with what is there already. Returns the work left.
func plan(games: Array[Game]) -> int:
	var online := _media.scan(games)
	_jobs.clear()
	_next = 0
	_done = 0
	if online:
		_clear_strangers(games)
	for game in games:
		for kind: String in Media.KINDS:
			var source := _media.find(game, kind)
			var key := file_id(game) + "/" + kind
			# Embedded artwork remains usable even if the Media drive is absent.
			# Never prune or replace a working cached picture on an incomplete scan.
			if not online and (source.is_empty() or not FileAccess.file_exists(source) or has(game, kind)):
				continue
			if source.is_empty():
				if _index.get(key, "") != "none":
					_remove(key)
				_index[key] = "none"
				_index.erase(key + ".from")
				continue
			var stamp := "%s|%d|%d" % [
				source, FileAccess.get_modified_time(source), FileAccess.get_size(source)
			]
			if _index.get(key + ".from", "") != stamp or _missing_output(key, kind):
				_jobs.append({"key": key, "kind": kind, "source": source, "stamp": stamp})
	return _jobs.size()


## A partial cache can still have an up-to-date index.
func _missing_output(key: String, kind: String) -> bool:
	if _index.get(key, "") != "ready":
		return false
	var base := folder.path_join(key.get_slice("/", 0))
	for ending: String in FILES[kind]:
		var path := base + ending
		if not FileAccess.file_exists(path) or FileAccess.get_size(path) <= 0:
			return true
		if not _suspected(path.get_file()):
			continue
		if _decodable(path):
			_clear_suspect(path.get_file())
		else:
			return true
	return false


func _suspected(file: String) -> bool:
	_lock.lock()
	var found := _suspects.has(file)
	_lock.unlock()
	return found


func _clear_suspect(file: String) -> void:
	_lock.lock()
	_suspects.erase(file)
	_lock.unlock()


static func _decodable(path: String) -> bool:
	var image := Image.load_from_file(path)
	return image != null and not image.is_empty()


func start() -> void:
	_stop = false
	for i in mini(WORKERS, _jobs.size()):
		_tasks.append(WorkerThreadPool.add_task(_work, false, "Pictures"))


func is_running() -> bool:
	return not _tasks.is_empty()


## Lets every worker finish the picture it is at, without waiting for that. A film can take
## seconds. Keep calling poll() until it returns true, and plan again to go on.
func pause() -> void:
	# A worker takes its next picture under the same lock, so none begins after this.
	_lock.lock()
	_stop = true
	_lock.unlock()


## Waits for the workers. Only for the end of the program.
func stop() -> void:
	pause()
	for task in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()
	save()


## Call from the main thread until it returns true.
func poll() -> bool:
	for task: int in _tasks.duplicate():
		if WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
			_tasks.erase(task)
	progressed.emit(_done, _jobs.size())
	if _done > _saved_done and Time.get_ticks_msec() - _saved_at > SAVE_EVERY:
		_saved_done = _done
		_saved_at = Time.get_ticks_msec()
		save()
	if _tasks.is_empty():
		save()
		finished.emit()
		return true
	return false


func save() -> void:
	_lock.lock()
	var text := JSON.stringify({"recipe": RECIPE, "pictures": _index})
	_lock.unlock()
	var path := folder.path_join(INDEX)
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file:
		file.store_string(text)
		file.close()
		DirAccess.rename_absolute(path + ".new", path)


func _work() -> void:
	while true:
		_lock.lock()
		var at := _next
		var over := _stop or at >= _jobs.size()
		if not over:
			_next += 1
		_lock.unlock()
		if over:
			return
		var job := _jobs[at]
		var result := _make(job)
		_lock.lock()
		if result == "write_error":
			# A full drive or a locked file can recover without a new source.
			result = "failed"
			job.stamp = ""
		_index[job.key] = result
		_index[job.key + ".from"] = job.stamp
		if result == "failed":
			problems.append(job.source)
		_done += 1
		_lock.unlock()


func _make(job: Dictionary) -> String:
	var image: Image
	if Media.is_film(job.source):
		image = _frame(job.source)
	elif job.source.get_extension().to_lower() == "iso":
		image = Embedded.psp(job.source, job.kind)
	elif job.source.get_extension().to_lower() == "directb2s":
		image = Embedded.backglass(job.source)
	else:
		image = Pictures.open(job.source)
	if image == null:
		return "failed"
	var base := folder.path_join(String(job.key).get_slice("/", 0))
	if job.kind != "logo" and Pictures.is_blank(_flat(image)):
		# The source can be read and shows nothing, so the picture made from the one before goes.
		_remove(job.key)
		return "blank"
	match job.kind:
		"table":
			image = Pictures.upright(image)
			if not _write(_flat(Pictures.cover(image, Pictures.TILE)), base + ".tile.jpg", 0.9):
				return "write_error"
			if not _write(_flat(Pictures.contain(image, Pictures.FULL, 4.0)), base + ".full.jpg", 0.88):
				return "write_error"
		"glass":
			if Tiltburst.is_painting(job.source):
				image = Pictures.figure(image)
			image = Pictures.without_bars(_flat(image))
			if not _write(_flat(Pictures.contain(image, Pictures.GLASS, 2.0)), base + ".glass.jpg", 0.88):
				return "write_error"
		"logo":
			image = Pictures.trimmed(image)
			var dark := Pictures.brightness(image) < 0.2
			for size in {"mark": Pictures.MARK, "logo": Pictures.LOGO}:
				var box: Vector2i = Pictures.MARK if size == "mark" else Pictures.LOGO
				var logo := Pictures.contain(image, box - Vector2i.ONE * 8, 2.0)
				if dark:
					logo = Pictures.edged(logo, 2 if size == "mark" else 4)
				if not _write(logo, "%s.%s.webp" % [base, size], 0.92):
					return "write_error"
	return "ready"


## The wall can ask for the picture while the encoder is still writing it.
static func _write(image: Image, path: String, quality: float) -> bool:
	var temp := path + ".new"
	var error := image.save_webp(temp, true, quality) if path.ends_with(".webp") else image.save_jpg(temp, quality)
	if error == OK and DirAccess.rename_absolute(temp, path) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false


## A table that left the lists takes its pictures along.
func _clear_strangers(games: Array[Game]) -> void:
	var known := {}
	for game in games:
		known[file_id(game)] = true
	for key: String in _index.keys():
		if key.get_slice("/", 0) not in known:
			_index.erase(key)
	# --pictures may point at a shared folder. Only prune the exact names
	# produced by file_id and _make, even if the index has been lost.
	for file in DirAccess.get_files_at(folder):
		if output_name(file) and file.left(16) not in known:
			DirAccess.remove_absolute(folder.path_join(file))


## Pictures of a table that no longer has any must not stay behind.
func _remove(key: String) -> void:
	for ending: String in FILES[key.get_slice("/", 1)]:
		var path := folder.path_join(key.get_slice("/", 0)) + ending
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


static func _flat(image: Image) -> Image:
	if image.get_format() == Image.FORMAT_RGB8:
		return image
	var back := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	back.fill(Color.BLACK)
	back.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
	back.convert(Image.FORMAT_RGB8)
	return back


## Takes the most typical picture of a video, which skips titles and close-ups.
func _frame(source: String) -> Image:
	if film_tool.is_empty():
		return null
	var scratch := DirAccess.create_temp("inlane-frame")
	if scratch == null:
		return null
	var scratch_path := scratch.get_current_dir()
	var image: Image = null
	if "MAME/" in source:
		image = _busiest_frame(source, scratch_path)
	if image == null:
		var target := scratch_path.path_join("frame.png")
		for filter in ["thumbnail=40", "null"]:
			DirAccess.remove_absolute(target)
			var arguments := ["-v", "error", "-nostdin", "-y", "-threads", "2"]
			if filter != "null":
				arguments.append_array(["-skip_frame", "nokey"])
			arguments.append_array(["-i", _native(source), "-an", "-vf", filter, "-frames:v", "1", _native(target)])
			OS.execute(film_tool, arguments)
			if FileAccess.file_exists(target):
				image = Pictures.open(target)
				if image:
					break
	_remove_scratch(scratch_path)
	return image


## Arcade games show lists of scores half of the time. The picture with the
## most detail is one of the game itself.
func _busiest_frame(source: String, scratch: String) -> Image:
	var pattern := scratch.path_join("look-")
	OS.execute(film_tool, [
		"-v", "error", "-nostdin", "-y", "-threads", "2", "-i", _native(source), "-an",
		"-vf", "fps=1/3", "-frames:v", "14", "-q:v", "4", _native(pattern) + "%02d.jpg",
	])
	var best := ""
	var most := 0
	for i in range(1, 15):
		var path := pattern + "%02d.jpg" % i
		if FileAccess.file_exists(path) and FileAccess.get_size(path) > most:
			most = FileAccess.get_size(path)
			best = path
	return Pictures.open(best) if best else null


## Every film gets a new private directory, so no live instance or user's file can collide with it.
static func _remove_scratch(path: String) -> void:
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


static func _native(path: String) -> String:
	return path.replace("/", "\\") if OS.get_name() == "Windows" else path


static func _find_film_tool() -> String:
	var beside := OS.get_executable_path().get_base_dir().path_join("ffmpeg/ffmpeg.exe")
	if FileAccess.file_exists(beside):
		return beside
	for path in ["/opt/homebrew/bin/ffmpeg", "/usr/bin/ffmpeg"]:
		if FileAccess.file_exists(path):
			return path
	return ""
