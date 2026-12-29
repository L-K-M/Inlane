extends Control
## Everything on the playfield screen, 1080 x 1920 with the player at the
## bottom. Knows actions such as "right" and "start", not keys.

signal lit(game: Game)
signal changed
## A version of a table was chosen. "said" on the runner tells how it goes.
signal play(game: Game, version: Dictionary)
signal leave
signal shutdown
## Two lit rows on the backglass, or none.
signal says(rows: PackedStringArray)
## The bulbs behind the backglass go out, or come on again.
signal lamps(on: bool)
## Somebody shook the machine too hard, or has let go of it.
signal tilt(on: bool)
## Something happened that an old machine would let you hear, see EVENTS in sound.gd.
signal heard(event: String)
## Somebody wants the sounds on or off.
signal sound_wanted(on: bool)
signal setting_wanted(section: String, key: String, value: bool)

const Game := preload("res://src/game.gd")
const Library := preload("res://src/library.gd")
const Art := preload("res://src/art.gd")
const Resume := preload("res://src/resume.gd")
const Store := preload("res://src/store.gd")
const Look := preload("res://src/look.gd")
const Launch := preload("res://src/launch.gd")
const Views := preload("res://src/views.gd")
const Wall := preload("res://src/wall.gd")
const Console := preload("res://src/console.gd")
const Sheet := preload("res://src/sheet.gd")
const History := preload("res://src/history.gd")
const Leave := preload("res://src/leave.gd")
const Ball := preload("res://src/ball.gd")
const Plunger := preload("res://src/plunger.gd")
const SIZE := Vector2(1080, 1920)
const CONSOLE := 368.0
## Holding a flipper: seconds held, then steps per second and tables per step.
const HOLD := [[0.32, 7.0, 1], [1.3, 20.0, 1], [2.8, 14.0, 4]]
## Holding Tilt: seconds until it repeats, then sections per second.
const HOLD_TILT := [0.4, 5.0]
## A wall that changes more than three times a second flashes. Steps closer together than this
## tone it down, whichever control they come from.
const PAUSE := 0.35
## A jump to another section changes everything at once.
const PAUSE_JUMP := 0.5
## At up to six tables a second, the spinner can show one fully lit
## selection per step without moving every picture through a series of frames.
const SPIN_GAP := 1.0 / 6.0
## A fast run must slow to this gap before giving the light back.
const QUICK := 0.19
## Then the frame flashes too, until the steps slow down to QUICK again.
const FAST := 0.125
## And then even the calmest wall must not slide.
const WILD := 0.04
## So many shots go by before the same table can come again.
const SHOTS := 10
## The light of the wall while the plunger is pulled and while the ball flies.
## Both Tilt buttons for this long are too much for the machine.
const TOO_HARD := 1.0
const TILTED := 0.12
const AIMING := 0.45
## After a pull the light waits before it comes back. Otherwise moving the plunger to and fro
## would make the whole wall flash.
const AIMED := 0.35
## Seconds a typed title search stays open, and its longest prefix.
const TYPE_WAIT := 1.2
const TYPE_LONGEST := 24
## The wall must be still for this long before its place is written down.
const REMEMBER_AFTER := 1.5

var library: Library
var art: Art
var store: Store
## Where the wall was when Inlane closed, or null in tests.
var resume: Resume
var history: History
## Without the runner, Inlane only browses, and the exit button closes it.
var can_play := false
var large_print := false
var view := 0
var _return := {}
var _revision := -1
var _catalogue: Library
## Games by ID, rebuilt when the library changes, so that _by_id() does not
## scan the whole catalogue on every related jump or resume.
var _games_by_id := {}
var wall := Wall.new()
var console := Console.new()
var sheet := Sheet.new()
var leaving := Leave.new()
var ball := Ball.new()
var problem := ""
## What the plunger can shoot for right now, as lists of tables in the order of the plates.
var _pools: Array[Array] = []
var _shots: Array[Game] = []
## For each table, whether each of its versions can start, as far as it was looked at.
var _refused := {}
var _refused_by: Callable
## Tables the cabinet can dress up as, in the order in which they come.
var _parade: Array[Game] = []
## The next one while its pictures are being read, and since when.
var _next: Game
var _asked_at := 0
## Controls that are held, as direction and whether it is Tilt. The one pressed last counts.
var _down: Array[Vector2i] = []
var _held := 0
var _shaken := 0.0
var tilted := false
var _held_for := 0.0
var _by_section := false
var _since_step := 1.0
var _gap := PAUSE
var _previous_step := ""
var _typed := ""
var _typed_at := 0.0
var _row := 0
var _due := 0.0
## The light of the wall on its way from one value to another.
var _dusk_from := 1.0
var _dusk_to := 1.0
var _dusk_for := 0.0
var _dusk_time := 0.0
## Where the wall is, what is already written, and the countdown to writing it.
var _position := {}
var _position_written := {}
var _position_wait := -1.0
## The library revision that was last read into the wall, so a reload is not applied twice.
var _loaded := -1


func _ready() -> void:
	size = SIZE
	clip_contents = true
	wall.clip_contents = true
	wall.art = art
	console.art = art
	sheet.art = art
	wall.size = Vector2(SIZE.x, SIZE.y - CONSOLE + Console.DIP)
	console.position = Vector2(0, SIZE.y - CONSOLE)
	console.size = Vector2(SIZE.x, CONSOLE)
	sheet.size = SIZE
	sheet.idle_started.connect(lit.emit)
	ball.size = SIZE
	ball.landed.connect(_land)
	add_child(wall)
	add_child(ball)
	add_child(console)
	add_child(sheet)
	leaving.position = console.position
	leaving.size = console.size
	add_child(leaving)
	set_large(large_print)
	# The question has the light now, not the wall.
	leaving.visibility_changed.connect(func():
		wall.covered = leaving.visible
		console.covered = leaving.visible
		console.queue_redraw()
		wall.modulate = Color(0.4, 0.4, 0.4) if leaving.visible else Color.WHITE
		wall.queue_redraw())
	art.arrived.connect(_on_arrived)
	load_library()


## Reads the lists and their facts into the wall again, for example after Start on the
## empty screen. Call it after library.open(); a revision that was already loaded is skipped,
## so the play history is never counted twice.
func load_library() -> void:
	if _loaded == library.revision:
		return
	_loaded = library.revision
	if library.games.is_empty():
		problem = library.problem
		wall.visible = false
		console.visible = false
		queue_redraw()
		lit.emit(null)
		return
	problem = ""
	store.apply(library.games)
	if history:
		history.apply(library.games)
	var home := resume.read() if resume else {}
	var start := Views.NAMES.find(home.get("view", ""))
	if start not in Views.offered(library.games):
		show_view(0)
	else:
		_position_written = home
		show_view(start, _by_id(home.get("game", "")), home.get("section", ""))
	wall.settle()


func set_large(on: bool) -> void:
	large_print = on
	console.large_print = on
	sheet.large_print = on
	leaving.large_print = on
	console.position = Vector2.ZERO if on else Vector2(0, SIZE.y - CONSOLE)
	console.size = SIZE if on else Vector2(SIZE.x, CONSOLE)
	leaving.position = console.position
	leaving.size = console.size
	wall.visible = not on and not problem
	console.preview = wall.current()
	for item: Control in [self, console, sheet, leaving]:
		item.queue_redraw()


func _on_arrived(_id: String, size_: String) -> void:
	if size_ in ["tile", "mark", "detail"]:
		if large_print:
			console.queue_redraw()
		else:
			wall.queue_redraw()
	if sheet.visible:
		sheet.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Look.BACK)
	if not problem:
		return
	var missing: bool = library.settings.is_empty()
	var title := "PinballX could not be found" if missing else "No tables enabled"
	var remedy := "Check the PinballX folder, then press Start." if missing else "Enable tables in PinballX, then press Start."
	var where := "Inlane looked in %s." % library.root
	if large_print:
		Look.block(self, Look.BOLD, title, Rect2(60, 160, 960, 560), 168, 88, 3, Look.TEXT)
		Look.block(self, Look.MEDIUM, where, Rect2(60, 760, 960, 300), 96, 64, 3, Look.QUIET)
		Look.block(self, Look.MEDIUM, remedy, Rect2(60, 1100, 960, 300), 96, 64, 3, Look.QUIET)
		Look.block(self, Look.SEMIBOLD, "Start tries again", Rect2(60, 1440, 960, 200), 96, 64, 2, Look.TEXT)
		Look.block(self, Look.SEMIBOLD, "Exit opens Cabinet" if can_play else "Exit leaves Inlane", Rect2(60, 1680, 960, 200), 96, 64, 2, Look.TEXT)
		return
	Look.block(self, Look.BOLD, title, Rect2(60, 460, 960, 260), 84, 44, 2, Look.TEXT)
	Look.block(self, Look.MEDIUM, where, Rect2(60, 740, 960, 200), 56, 36, 3, Look.QUIET)
	Look.block(self, Look.MEDIUM, remedy, Rect2(60, 960, 960, 200), 56, 36, 3, Look.QUIET)
	Look.apron(self, Rect2(0, SIZE.y - CONSOLE, SIZE.x, CONSOLE), Console.DIP)
	var y := SIZE.y - CONSOLE + Console.TITLE_Y
	for command in empty_commands():
		Look.key(self, command.key, Vector2(command.x, y))
		Look.line(self, Look.SEMIBOLD, command.does, Vector2(command.x + Look.key_width(command.key) + 12, y), 38, Look.letters)


## What the apron of the empty screen offers, and where each command begins and how wide it is.
## Screen readers get the same places.
func empty_commands() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var x := Console.MARGIN
	for command in [["START", "tries again"], ["EXIT", "opens Cabinet" if can_play else "leaves Inlane"]]:
		var span := Look.key_width(command[0]) + 12 + Look.width(Look.SEMIBOLD, command[1], 38)
		list.append({"key": command[0], "does": command[1], "x": x, "width": span})
		x += span + 48
	return list


## The print follows the hour: the apron of the wall, of a table, of the menu, and of the screen
## that says that no table can be shown, which this control paints itself.
func reprint() -> void:
	for part: Control in [self, console, leaving, sheet]:
		part.queue_redraw()


## Shows another arrangement and keeps the same table lit where it exists.
func show_view(new_view: int, stay_on: Game = null, section_name := "") -> void:
	_clear_find()
	if _catalogue != library or _revision != library.revision:
		sheet.peers = Views.peers(library.games)
		console.views = Views.offered(library.games)
		_games_by_id.clear()
		for game in library.games:
			_games_by_id[game.id] = game
		_catalogue = library
		forget_refusals()
		_parade.clear()
		_revision = library.revision
	view = new_view
	console.view = view
	var sections := Views.arrange(view, library.games)
	wall.index = 0
	wall.fill(sections, view == Views.RATINGS, view == Views.ARCADE)
	var names := PackedStringArray()
	for section in sections:
		names.append(section.name)
	if stay_on:
		var at := wall.find(stay_on, names.find(section_name)) if section_name in names else -1
		if at < 0:
			at = wall.find(stay_on)
		if at >= 0:
			wall.index = at
	console.show_sections(names)
	wall.visible = not large_print and not sections.is_empty()
	console.visible = not sections.is_empty()
	if sections.is_empty():
		problem = library.problem if library.problem else "No tables enabled"
		lit.emit(null)
		queue_redraw()
		return
	problem = ""
	wall.settle()
	_moved()


func _moved() -> void:
	console.show_table(wall.current(), wall.section(), wall.place())
	if large_print and (_since_step > PAUSE_JUMP or not console.preview):
		console.preview = wall.current()
	lit.emit(wall.current())
	changed.emit()
	_remember()


## Writes down where the wall is, once it settles. Dressing up for nobody does
## not count: the place belongs to the last player who chose it.
func _remember() -> void:
	if not resume or is_resting() or not wall.current() or wall.sections.is_empty():
		return
	_position = {
		"view": Views.NAMES[view],
		"section": wall.sections[wall.section()].name,
		"game": wall.current().id,
	}
	if _position != _position_written:
		_position_wait = 0.0


## The write is best-effort: a lost place is no reason to bother a player.
func _write_position() -> void:
	_position_wait = -1.0
	if not resume or _position.is_empty() or _position == _position_written:
		return
	_position_written = _position
	resume.write(_position["view"], _position["section"], _position["game"])


func _clear_find() -> void:
	if _typed or console.find:
		_typed = ""
		console.find = ""
		console.queue_redraw()


func _find_title(plain: String, key: String, by_title: bool) -> int:
	for at in wall.cells.size():
		var game: Game = wall.cells[at].game
		var name_: String = library.titles.plain(game.title) if by_title else (game.sort_key if game.sort_key else library.titles.sort_key(game.title))
		if name_.begins_with(plain):
			return at
		if not key.is_empty() and library.titles.key(game.title).begins_with(key):
			return at
	return -1


func type_letter(letter: String) -> bool:
	if problem or sheet.is_open() or leaving.visible or is_pulled() or ball.flying:
		return false
	cancel_show()
	if tilted:
		let_go()
		_shake(0.0)
	var now := Time.get_ticks_msec() / 1000.0
	if now - _typed_at > TYPE_WAIT:
		_typed = ""
	if _typed.length() < TYPE_LONGEST:
		_typed += letter.to_upper()
	_typed_at = now
	console.find = _typed
	console.queue_redraw()
	var plain := library.titles.plain(_typed)
	var key := library.titles.key(_typed)
	var at := _find_title(plain, key, false)
	if at < 0:
		at = _find_title(plain, key, true)
	if at < 0 and _typed.length() > 1:
		var last := letter.to_upper()
		at = _find_title(library.titles.plain(last), library.titles.key(last), false)
		if at < 0:
			at = _find_title(library.titles.plain(last), library.titles.key(last), true)
		if at >= 0:
			_typed = last
			console.find = last
	if at >= 0 and at != wall.index:
		wall.select(at)
		_moved()
		_pace("find")
	return at >= 0


## Returns false if the press only ended a shot.
func act(action: String) -> bool:
	cancel_show()
	_clear_find()
	if tilted:
		let_go()
		_shake(0.0)
	if ball.flying:
		ball.stop()
		_land()
		return false
	if sheet.reading:
		let_go()
		match action:
			"exit", "launch":
				sheet.reading = false
			"up", "left", "spin_left", "slide_left":
				sheet.details.step(-1)
			"down", "right", "spin_right", "slide_right":
				sheet.details.step(1)
		sheet.queue_redraw()
		return false
	if action == "exit":
		_exit()
		return true
	if leaving.visible:
		_act_on_leaving(action)
		return true
	if problem or sheet.busy:
		return true
	if large_print:
		if action in ["up", "down"]:
			return false
		if action in ["slide_left", "slide_right"]:
			action = action.replace("slide", "spin")
	if sheet.is_open():
		_act_on_sheet(action)
		return true
	var moved := false
	match action:
		"left":
			moved = wall.step(-1, true)
		"right":
			moved = wall.step(1, true)
		"spin_left", "reverse":
			moved = wall.step(-1, false)
		"spin_right", "tab":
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
			moved = wall.jump(1 if action == "next" else -1)
			if moved:
				heard.emit(action)
		"launch":
			heard.emit("press")
			let_go()
			_clear_return()
			var next: int = console.views[(console.views.find(view) + 1) % console.views.size()]
			show_view(next, null if next == Views.RATINGS else wall.current())
			_pace(action)
		"start":
			heard.emit("press")
			let_go()
			sheet.open(wall.current(), wall.lit_rect())
	if moved:
		_moved()
		_pace(action)
	return true


## The plunger or a held Launch, from 0 at rest to 1 all the way back.
func pull(at: float) -> void:
	if at > 0.0:
		cancel_show()
		_clear_find()
	if at > 0.0 and (problem or sheet.is_open() or leaving.visible or ball.flying):
		return
	if at > 0.0 and not is_pulled():
		_line_up_shots()
		let_go()
		# Ends a tilt, before the light goes where the pull needs it.
		_shake(0.0)
		dim(AIMING, 0.12)
	elif at <= 0.0 and is_pulled():
		dim(1.0, 0.24, AIMED)
	elif at <= 0.0:
		return
	var count := _pools.size()
	var before := console.pull
	console.pull = at
	if before == 0.0 or at <= 0.0 or count > 0 and Plunger.zone(before, count) != Plunger.zone(at, count):
		console.queue_redraw()


func is_pulled() -> bool:
	return console.pull > 0.0


## Lets the ball go. It lands on a table of the plate that was lit, and does not open it.
## Without a lit plate nobody was shown a choice, and nothing happens.
func shoot(at: float) -> void:
	cancel_show()
	_clear_find()
	if problem or sheet.is_open() or leaving.visible or ball.flying or not is_pulled():
		return
	if _pools.is_empty():
		pull(0.0)
		return
	var pool := _pools[Plunger.zone(at, _pools.size())]
	var game: Game = pool.pick_random()
	while not _can_start(game, true):
		pool.erase(game)
		if pool.is_empty():
			pull(0.0)
			return
		game = pool.pick_random()
	console.pull = 0.0
	console.queue_redraw()
	_shots.append(game)
	if _shots.size() > SHOTS:
		_shots.pop_front()
	dim(AIMING, 0.12)
	wall.aim(wall.find(game))
	if wall.still or large_print:
		_land()
	else:
		ball.shoot(wall.lit_rect().get_center())


## However a shot ends, both screens are on the new table afterwards.
func _land() -> void:
	_clear_return()
	var game := wall.current()
	heard.emit("favourite" if game.favourite else "known" if game.last_played > 0 else "new")
	wall.light_up()
	dim(1.0, 0.24)
	_moved()


func _line_up_shots() -> void:
	_pools.clear()
	var names := PackedStringArray()
	var lists := pools()
	for i in lists.size():
		if not lists[i].is_empty():
			_pools.append(lists[i])
			names.append(["A FAVOURITE", "PLAYED BEFORE", Console.NEVER][i])
	console.shots = names
	console.counts = PackedInt32Array(_pools.map(func(pool): return pool.size()))


## Favourites, others that somebody has played, and others that nobody has.
func pools() -> Array[Array]:
	var lists: Array[Array] = [[], [], []]
	for game in library.games:
		if game.is_arcade() == (view == Views.ARCADE) and _can_start(game):
			lists[0 if game.favourite else 1 if game.last_played > 0 else 2].append(game)
	for i in lists.size():
		# A small list repeats a table rather than having none.
		for without: Array in [_shots + [wall.current()], [wall.current()]]:
			var rest := lists[i].filter(func(game): return game not in without)
			if not rest.is_empty():
				lists[i] = rest
				break
	return lists


## Tables that nobody asked for have to be real ones that can be played. Why a version cannot start is
## remembered, because the answer looks for files, and it is looked for on every pull.
func _can_be_suggested(game: Game) -> bool:
	return not game.is_arcade() and _can_start(game, true)


func _can_start(game: Game, fresh := false) -> bool:
	if fresh:
		_refused.erase(game)
	if _refused_by != sheet.ask:
		forget_refusals()
		_refused_by = sheet.ask
	var known: Array = _refused.get_or_add(game, [])
	while known.size() < game.versions.size():
		known.append(null)
	for i in game.versions.size():
		if known[i] == null:
			known[i] = sheet.ask.call(game.versions[i]) != ""
		if not known[i]:
			return true
	return false


## After a game, or when the runner is lost, files may have changed.
func forget_refusals() -> void:
	_refused.clear()


## One step back: out of a question, out of a table, out of Inlane.
func _exit() -> void:
	let_go()
	if is_pulled():
		pull(0.0)
		return
	if sheet.busy or leaving.waiting:
		return
	heard.emit("press")
	if leaving.visible:
		if leaving.page == Leave.OPTIONS:
			leaving.open(Leave.CABINET, Leave.DISPLAY)
		else:
			leaving.visible = false
	elif sheet.is_open():
		_forget_game()
		sheet.close(wall.lit_rect())
	elif _return:
		var home := _return
		_clear_return()
		show_view(home.view, _by_id(home.game_id), home.section_name)
	elif can_play:
		leaving.open()
	else:
		leave.emit()


func _act_on_leaving(action: String) -> void:
	if leaving.waiting:
		return
	match action:
		"tab", "reverse":
			leaving.step(1 if action == "tab" else -1, true)
		"left", "spin_left", "slide_left":
			leaving.step(-1)
		"right", "spin_right", "slide_right":
			leaving.step(1)
		"start":
			let_go()
			var item := leaving.choices()[leaving.page.find(leaving.choice)]
			if not item.enabled:
				return
			match leaving.choice:
				Leave.STAY, Leave.CANCEL:
					leaving.visible = false
				Leave.SOUND:
					sound_wanted.emit(not leaving.sound)
				Leave.DISPLAY:
					leaving.open(Leave.OPTIONS)
				Leave.DONE:
					leaving.open(Leave.CABINET, Leave.DISPLAY)
				Leave.TEXT:
					setting_wanted.emit("display", "large_print", not large_print)
				Leave.MOTION:
					setting_wanted.emit("motion", "reduced", not wall.still)
				Leave.SHOW:
					setting_wanted.emit("idle", "show", not leaving.parade)
				Leave.POWER:
					leaving.open(Leave.CONFIRM)
				Leave.GO, Leave.SHUT_DOWN:
					leaving.waiting = true
					leaving.queue_redraw()
					if leaving.choice == Leave.SHUT_DOWN:
						dim(0.0, 0.4)
						lamps.emit(false)
						shutdown.emit()
					else:
						leave.emit()


## Keep the menu usable if Windows refuses a request.
func stay(reason: String) -> void:
	leaving.open()
	leaving.problem = reason
	dim(1.0, 0.6)
	lamps.emit(true)


## Turns the light of the wall up or down, 1 is normal. The apron keeps its own.
func dim(to: float, seconds: float, wait := 0.0) -> void:
	_dusk_from = wall.dusk
	_dusk_to = to
	_dusk_for = -wait
	_dusk_time = 0.0 if wall.still else seconds


func _dim(delta: float) -> void:
	if wall.dusk == _dusk_to:
		return
	# The first frames of the program take long, and the light should still be seen to come on.
	_dusk_for += minf(delta, 0.05)
	if _dusk_for < 0.0:
		return
	var left := 1.0 - _dusk_for / _dusk_time if _dusk_for < _dusk_time else 0.0
	wall.dusk = lerpf(_dusk_to, _dusk_from, pow(left, 3.0)) if left > 0.0 else _dusk_to
	wall.queue_redraw()


func _act_on_sheet(action: String) -> void:
	match action:
		"tab", "reverse":
			sheet._to(posmod(sheet.choice + (1 if action == "tab" else -1), sheet.choices().size()))
		"launch":
			let_go()
			sheet.read_details(Views.NAMES[view] + "  ·  " + wall.sections[wall.section()].name)
		"left", "spin_left":
			sheet.step(-1)
		"right", "spin_right":
			sheet.step(1)
		"slide_left", "slide_right":
			sheet.slide(1 if action == "slide_right" else -1)
		"up":
			sheet.climb(-1)
		"down":
			sheet.climb(1)
		"previous":
			sheet.turn(-1)
		"next":
			sheet.turn(1)
		"start":
			let_go()
			var chosen: Dictionary = sheet.choices()[sheet.choice]
			if not chosen.enabled:
				return
			sheet.problem = ""
			if chosen.id == Sheet.PLAY:
				_forget_game()
				sheet.busy = "Starting"
				sheet.patience = "Pinball Arcade needs about a minute." if chosen.version.section == Launch.MENU_WALK else ""
				sheet.queue_redraw()
				heard.emit("play")
				play.emit(sheet.game, chosen.version)
			else:
				_choose(chosen.id)


func _choose(id: int) -> void:
	var game := sheet.game
	match id:
		Sheet.BACK:
			_forget_game()
			sheet.close(wall.lit_rect())
		Sheet.FAVOURITE:
			if store.set_favourite(game, not game.favourite) != OK:
				sheet.problem = "Favourite unchanged. Try again."
			sheet.rebuild(Sheet.FAVOURITE)
			_refill()
		Sheet.MAKER, Sheet.DECADE:
			var target := Views.MAKERS if id == Sheet.MAKER else Views.DECADES
			var peer := _by_id(sheet.peers[game.id][target])
			if not peer:
				return
			if _return.is_empty():
				_return = {"view": view, "section_name": wall.sections[wall.section()].name, "game_id": game.id}
				console.back = Views.NAMES[view]
			_forget_game()
			show_view(target, peer)
			sheet.close(wall.lit_rect())


func _clear_return() -> void:
	_return = {}
	console.back = ""


func _by_id(id: String) -> Game:
	if _games_by_id.is_empty() and not library.games.is_empty():
		for game in library.games:
			_games_by_id[game.id] = game
	return _games_by_id.get(id, null)


## The table is over, or did not start and there is a reason to show.
func played(version: Dictionary, seconds: int, reason := "") -> void:
	forget_refusals()
	var game := sheet.game
	sheet.busy = ""
	sheet.problem = reason
	sheet.choice = 0
	if reason.is_empty():
		heard.emit("over")
	if reason.is_empty() and seconds >= History.SHORTEST:
		sheet.after = maxi(1, roundi(seconds / 60.0))
		says.emit(PackedStringArray(["GAME", "OVER"]))
	if history and seconds >= History.SHORTEST:
		if not history.add(game, version, seconds):
			sheet.problem = "This visit could not be saved in the play history."
		_refill()
	sheet.rebuild()


## A running table covers the wall and needs the memory of the graphics card itself. The pictures of
## this table stay, because the backglass may show one all the time.
func step_aside(on: bool) -> void:
	if on and sheet.game:
		art.keep_only(sheet.game)
	wall.visible = not on and not large_print and problem.is_empty()


func _forget_game() -> void:
	if sheet.after:
		sheet.after = 0
		says.emit(PackedStringArray())


## Shows a table that nobody asked for.
func is_resting() -> bool:
	return sheet.is_open() and sheet.idle


## A menu or a page of Details that somebody left open does not keep the cabinet awake.
func may_rest() -> bool:
	return sheet.busy.is_empty() and not leaving.waiting and _held == 0 and not is_pulled() and not ball.flying


## Nobody is there, and the cabinet becomes another table as soon as both pictures are read.
func show_off() -> void:
	_put_away()
	let_go()
	_next = null
	# A program or a file can go missing after the line was made.
	if _parade.is_empty():
		_parade = _line_up()
	while not _parade.is_empty() and not _can_be_suggested(_parade[0]):
		_parade.pop_front()
	if not _parade.is_empty():
		_next = _parade.pop_front()
		_asked_at = Time.get_ticks_msec()


## Two tables that nobody has played yet for each one that somebody has.
func _line_up() -> Array[Game]:
	var fresh: Array[Game] = []
	var known: Array[Game] = []
	for game in library.games:
		if not art.may_have(game, "full") or not art.may_have(game, "glass") or game.is_arcade() or not _can_start(game):
			continue
		(fresh if game.last_played == 0 else known).append(game)
	fresh.shuffle()
	known.shuffle()
	var line: Array[Game] = []
	while not fresh.is_empty() or not known.is_empty():
		for pool in [fresh, fresh, known]:
			if not pool.is_empty():
				line.append(pool.pop_back())
	return line


func _dress_up() -> void:
	# Ask for both every time. Otherwise the second one waits for the first.
	var full := art.texture(_next, "full")
	var glass := art.texture(_next, "glass")
	if full and glass:
		sheet.swap(_next, wall.lit_rect())
		_next = null
	elif not art.may_have(_next, "full") or not art.may_have(_next, "glass") or Time.get_ticks_msec() - _asked_at > 5000:
		show_off()


## Closes what lies over the wall or the table without choosing anything in it.
func _put_away() -> void:
	leaving.visible = false
	if sheet.reading:
		sheet.reading = false
		sheet.queue_redraw()


## A player can return while the next pair is loading or while the
## current sheet is fading out. The visible table still owns Start.
func cancel_show() -> void:
	_next = null
	sheet.cancel_swap()


func sleep() -> void:
	_put_away()
	cancel_show()
	modulate = Color.BLACK


## Start keeps the table that is shown. Another Start plays it.
func take() -> void:
	_clear_return()
	_clear_find()
	heard.emit("press")
	_next = null
	_forget_game()
	sheet.keep()
	show_view(Views.MINE if view == Views.ARCADE and not sheet.game.is_arcade() else view, sheet.game)


## Any other button gives the wall back, at the same place.
func wake() -> void:
	_next = null
	_clear_find()
	modulate = Color.WHITE
	_forget_game()
	if sheet.is_open():
		sheet.close(wall.lit_rect())
	lit.emit(wall.current())


## Favourites and what was played last have their own sections, so the wall behind the sheet changes.
func _refill() -> void:
	if view not in [Views.MINE, Views.ARCADE]:
		_moved()
		return
	var game := wall.current()
	var section: String = wall.sections[wall.section()].name
	show_view(view, game, section)


## Darkens the wall when steps follow each other too fast. _process brings the light back.
func _pace(action: String) -> void:
	var jump := action in ["previous", "next", "launch"]
	var row := action in ["up", "down"]
	var spin := action in ["spin_left", "spin_right"]
	var turning_back := spin and action != _previous_step
	_previous_step = action
	if _since_step > (PAUSE_JUMP if jump else PAUSE):
		_row = 0
		_gap = PAUSE
		wall.pace = Wall.Pace.REST
	else:
		_gap = lerpf(_gap, _since_step, 0.4)
	_since_step = 0.0
	_row += 1
	wall.slides = _row < 2 or not row and _gap > WILD
	if spin and _gap >= (SPIN_GAP if wall.pace == Wall.Pace.REST else QUICK):
		wall.pace = Wall.Pace.REST
	elif jump and _row > 1 or _row > 2 and _gap < (QUICK if wall.pace == Wall.Pace.RUSH else FAST):
		# Two alternating section signs can flash even over dimmed artwork.
		wall.pace = Wall.Pace.RUN if turning_back else Wall.Pace.RUSH
	elif _row > 2:
		wall.pace = Wall.Pace.RUN if _gap < QUICK else Wall.Pace.SCAN
	if spin and wall.pace != Wall.Pace.RUSH:
		# Even the first sweep can flash when reversing over the same row edge.
		wall.slides = false
		wall.settle()


## Flippers and Tilt repeat while they are held. Flippers start slowly.
func hold(direction: int, by_section := false) -> void:
	_down.erase(Vector2i(direction, int(by_section)))
	_down.append(Vector2i(direction, int(by_section)))
	_repeat()


func _repeat() -> void:
	_held = _down[-1].x if not _down.is_empty() else 0
	_by_section = not _down.is_empty() and _down[-1].y == 1
	_held_for = 0.0
	_due = HOLD_TILT[0] if _by_section else HOLD[0][0]


func let_go() -> void:
	_down.clear()
	_held = 0


func release(direction: int, by_section := false) -> void:
	var control := Vector2i(direction, int(by_section))
	var leads := not _down.is_empty() and _down[-1] == control
	_down.erase(control)
	if leads:
		_repeat()


func _process(delta: float) -> void:
	_dim(delta)
	if _typed and Time.get_ticks_msec() / 1000.0 - _typed_at > TYPE_WAIT:
		_clear_find()
	if _position_wait >= 0.0:
		_position_wait += delta
		if _position_wait >= REMEMBER_AFTER:
			_write_position()
	if _next:
		_dress_up()
	_since_step += delta
	if _held == 0 and _since_step > PAUSE_JUMP:
		wall.pace = Wall.Pace.REST
		if large_print and console.preview != wall.current():
			console.preview = wall.current()
			console.queue_redraw()
	if console.scanning != (wall.pace != Wall.Pace.REST):
		console.scanning = wall.pace != Wall.Pace.REST
		console.queue_redraw()
	if _shake(delta):
		return
	if _held == 0 or problem or sheet.is_open() or leaving.visible:
		return
	_held_for += delta
	if _held_for < _due:
		return
	if _by_section:
		_due = _held_for + 1.0 / HOLD_TILT[1]
		if wall.sections.size() > 1 and wall.jump(_held):
			heard.emit("hurry")
			_moved()
			_pace("previous" if _held < 0 else "next")
		return
	var pace: Array = HOLD[0]
	for stage in HOLD:
		if _held_for >= stage[0]:
			pace = stage
	_due = _held_for + 1.0 / pace[1]
	wall.pace = Wall.Pace.RUSH if _held_for >= HOLD[1][0] else Wall.Pace.RUN
	wall.slides = true
	if wall.step(_held * pace[2], false):
		_moved()


## Both Tilt buttons at once hold the wall still. Held for longer, the lamps go out until one of
## them is let go, as on every machine that somebody shook. Each way takes too long to flash.
func _shake(delta: float) -> bool:
	var both := Vector2i(-1, 1) in _down and Vector2i(1, 1) in _down
	_shaken = _shaken + delta if both and not (problem or sheet.is_open() or leaving.visible or is_pulled()) else 0.0
	if tilted != (_shaken >= TOO_HARD):
		tilted = not tilted
		console.tilted = tilted
		console.queue_redraw()
		dim(TILTED if tilted else 1.0, 0.2)
		tilt.emit(tilted)
		if tilted:
			heard.emit("tilt")
	return both


func settle() -> void:
	if ball.flying:
		ball.stop()
		_land()
	if _held == 0:
		wall.pace = Wall.Pace.REST
	if large_print:
		console.preview = wall.current()
		console.queue_redraw()
	wall.gloom = Wall.GLOOM[wall.pace]
	wall.rush = float(wall.pace == Wall.Pace.RUSH)
	wall.dusk = _dusk_to
	wall.settle()
	sheet.settle()
