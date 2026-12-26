extends Control
## Everything on the playfield screen, 1080 x 1920 with the player at the
## bottom. Knows actions such as "right" and "start", not keys.

signal lit(game: Game)
signal changed
## A version of a table was chosen. "said" on the runner tells how it goes.
signal play(game: Game, version: Dictionary)
signal leave
signal shutdown

const Game := preload("res://src/game.gd")
const Library := preload("res://src/library.gd")
const Art := preload("res://src/art.gd")
const Store := preload("res://src/store.gd")
const Look := preload("res://src/look.gd")
const Launch := preload("res://src/launch.gd")
const Views := preload("res://src/views.gd")
const Wall := preload("res://src/wall.gd")
const Console := preload("res://src/console.gd")
const Sheet := preload("res://src/sheet.gd")
const History := preload("res://src/history.gd")
const Leave := preload("res://src/leave.gd")
const SIZE := Vector2(1080, 1920)
const CONSOLE := 368.0
## Holding a flipper: seconds held, then steps per second and tables per step.
const HOLD := [[0.32, 10.0, 1], [1.3, 20.0, 1], [2.8, 14.0, 4]]

var library: Library
var art: Art
var store: Store
var history: History
## Without the runner, Inlane only browses, and the exit button closes it.
var can_play := false
var view := 0
var wall := Wall.new()
var console := Console.new()
var sheet := Sheet.new()
var leaving := Leave.new()
var problem := ""
var _held := 0
var _held_for := 0.0
var _due := 0.0


func _ready() -> void:
	size = SIZE
	clip_contents = true
	wall.clip_contents = true
	wall.art = art
	sheet.art = art
	wall.size = Vector2(SIZE.x, SIZE.y - CONSOLE)
	console.position = Vector2(0, SIZE.y - CONSOLE)
	console.size = Vector2(SIZE.x, CONSOLE)
	sheet.size = SIZE
	add_child(wall)
	add_child(console)
	add_child(sheet)
	leaving.position = console.position
	leaving.size = console.size
	add_child(leaving)
	# The question has the light now, not the wall.
	leaving.visibility_changed.connect(func(): wall.modulate = Color(0.4, 0.4, 0.4) if leaving.visible else Color.WHITE)
	art.arrived.connect(_on_arrived)
	if library.games.is_empty():
		problem = library.problem
		wall.visible = false
		console.visible = false
		queue_redraw()
		return
	store.apply(library.games)
	if history:
		history.apply(library.games)
	show_view(0)
	wall.settle()


func _on_arrived(_id: String, size_: String) -> void:
	if size_ in ["tile", "mark", "detail"]:
		wall.queue_redraw()
	if sheet.visible:
		sheet.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Look.BACK)
	if problem:
		var room := SIZE.x - 120
		var rows := Look.wrapped(Look.SEMIBOLD, problem, room, 60)
		var y := 940.0 - rows.size() * 72
		for row in rows:
			Look.line(self, Look.SEMIBOLD, row, Vector2(60, y), Look.fitted(Look.SEMIBOLD, row, room, 60, 28), Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, room)
			y += 72
		Look.line(self, Look.MEDIUM, "Press the exit button to leave.", Vector2(60, y + 48), 44, Look.QUIET, HORIZONTAL_ALIGNMENT_CENTER, room)


## Shows another arrangement and keeps the same table lit where it exists.
func show_view(new_view: int, stay_on: Game = null, section_name := "") -> void:
	view = new_view
	console.view = view
	var sections := Views.arrange(view, library.games)
	wall.index = 0
	wall.fill(sections, view == Views.RATINGS)
	var names := PackedStringArray()
	for section in sections:
		names.append(section.name)
	if stay_on and view != Views.SURPRISE:
		var at := wall.find(stay_on, names.find(section_name)) if section_name in names else -1
		if at < 0:
			at = wall.find(stay_on)
		if at >= 0:
			wall.index = at
	console.show_sections(names)
	wall.settle()
	_moved()


func _moved() -> void:
	console.show_table(wall.current(), wall.section(), wall.place())
	lit.emit(wall.current())
	changed.emit()


func act(action: String) -> void:
	if action == "exit":
		_exit()
		return
	if leaving.visible:
		_act_on_leaving(action)
		return
	if problem or sheet.busy:
		return
	if sheet.is_open():
		_act_on_sheet(action)
		return
	var moved := false
	match action:
		"left":
			moved = wall.step(-1, true)
		"right":
			moved = wall.step(1, true)
		"spin_left":
			moved = wall.step(-1, false)
		"spin_right":
			moved = wall.step(1, false)
		"slide_left":
			moved = wall.slide(-1)
		"slide_right":
			moved = wall.slide(1)
		"up":
			moved = wall.climb(-1)
		"down":
			moved = wall.climb(1)
		"previous", "next":
			if view == Views.SURPRISE:
				show_view(view)
			else:
				moved = wall.jump(1 if action == "next" else -1)
		"launch":
			_held = 0
			var next := (view + 1) % Views.NAMES.size()
			show_view(next, null if next == Views.RATINGS else wall.current())
		"start":
			_held = 0
			sheet.open(wall.current(), wall.lit_rect())
	if moved:
		_moved()


## One step back: out of a question, out of a table, out of Inlane.
func _exit() -> void:
	_held = 0
	if sheet.busy or leaving.waiting:
		return
	if leaving.visible:
		leaving.visible = false
	elif sheet.is_open():
		sheet.close(wall.lit_rect())
	elif can_play:
		leaving.open()
	else:
		leave.emit()


func _act_on_leaving(action: String) -> void:
	if leaving.waiting:
		return
	match action:
		"left", "spin_left", "slide_left":
			leaving.step(-1)
		"right", "spin_right", "slide_right":
			leaving.step(1)
		"start":
			match leaving.choice:
				Leave.STAY, Leave.CANCEL:
					leaving.visible = false
				Leave.POWER:
					leaving.open(true)
				Leave.GO, Leave.SHUT_DOWN:
					leaving.waiting = true
					leaving.queue_redraw()
					if leaving.choice == Leave.SHUT_DOWN:
						shutdown.emit()
					else:
						leave.emit()


## Keep the menu usable if Windows refuses a request.
func stay(reason: String) -> void:
	leaving.open()
	leaving.problem = reason


func _act_on_sheet(action: String) -> void:
	match action:
		"left", "spin_left", "slide_left":
			sheet.step(-1)
		"right", "spin_right", "slide_right":
			sheet.step(1)
		"up", "previous":
			sheet.climb(-1)
		"down", "next":
			sheet.climb(1)
		"start":
			var chosen: Dictionary = sheet.choices()[sheet.choice]
			sheet.problem = ""
			if chosen.id == Sheet.PLAY:
				sheet.busy = "Starting"
				sheet.patience = "Pinball Arcade needs about a minute." if chosen.version.section == Launch.MENU_WALK else ""
				sheet.queue_redraw()
				play.emit(sheet.game, chosen.version)
			else:
				_choose(chosen.id)


func _choose(id: int) -> void:
	var game := sheet.game
	match id:
		Sheet.BACK:
			sheet.close(wall.lit_rect())
		Sheet.FAVOURITE:
			if store.set_favourite(game, not game.favourite) != OK:
				game.favourite = not game.favourite
				sheet.problem = "The favourite could not be saved."
			sheet.queue_redraw()
			_refill()
		Sheet.MAKER:
			show_view(Views.MAKERS, game)
			sheet.close(wall.lit_rect())
		Sheet.DECADE:
			show_view(Views.DECADES, game)
			sheet.close(wall.lit_rect())


## The table is over, or did not start and there is a reason to show.
func played(version: Dictionary, seconds: int, reason := "") -> void:
	var game := sheet.game
	sheet.busy = ""
	sheet.problem = reason
	if history and reason.is_empty():
		if not history.add(game, version, seconds):
			sheet.problem = "This visit could not be saved in the play history."
		_refill()
	sheet.queue_redraw()


## Favourites have their own section, so the wall behind the sheet changes.
func _refill() -> void:
	if view != Views.MINE:
		_moved()
		return
	var game := wall.current()
	var section: String = wall.sections[wall.section()].name
	show_view(view, game, section)


## Flippers repeat while they are held, slowly at first.
func hold(direction: int) -> void:
	_held = direction
	_held_for = 0.0
	_due = HOLD[0][0]


func let_go() -> void:
	_held = 0


func release(direction: int) -> void:
	if _held == direction:
		_held = 0


func _process(delta: float) -> void:
	if _held == 0 or problem or sheet.is_open() or leaving.visible:
		return
	_held_for += delta
	if _held_for < _due:
		return
	var pace: Array = HOLD[0]
	for stage in HOLD:
		if _held_for >= stage[0]:
			pace = stage
	_due = _held_for + 1.0 / pace[1]
	if wall.step(_held * pace[2], false):
		_moved()


func settle() -> void:
	wall.settle()
	sheet.settle()
