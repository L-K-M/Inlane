extends Node
## Native, visually transparent controls for the active painter only. As siblings
## of the rotated canvas their bounds are already in window coordinates.
const App := preload("res://src/app.gd")
const Console := preload("res://src/console.gd")
const Large := preload("res://src/large.gd")
const Leave := preload("res://src/leave.gd")
const Views := preload("res://src/views.gd")
const Plunger := preload("res://src/plunger.gd")
const PAUSE := 0.18

var app: App
var dispatch: Callable
var buttons: Array[Button] = []
var notice: Label
var _surface := ""
var _updating := false
var _dirty := true
var _pending := 0.0


func watch(target: App, deliver: Callable) -> void:
	app = target
	dispatch = deliver
	for part: Control in [app, app.console, app.sheet, app.leaving, app.wall]:
		part.draw.connect(invalidate)
	app.lit.connect(_selection)


func invalidate() -> void:
	_dirty = true


func _selection(_game: RefCounted) -> void:
	_pending = PAUSE
	invalidate()


func _button(at: int) -> Button:
	if at == buttons.size():
		var control := Button.new()
		control.self_modulate = Color.TRANSPARENT
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control.focus_mode = Control.FOCUS_ALL
		control.focus_entered.connect(_focus.bind(at))
		control.pressed.connect(_activate.bind(at))
		add_child(control)
		buttons.append(control)
	return buttons[at]


func _layer() -> String:
	if app.modulate == Color.BLACK or app.ball.flying:
		return ""
	if app.leaving.visible:
		return "waiting" if app.leaving.waiting else app.leaving.title()
	if app.problem:
		return "empty"
	if app.tilted:
		return "tilt"
	if app.is_pulled():
		return "pull"
	if app.sheet.reading:
		return "details"
	if app.sheet.is_open():
		if app.sheet.busy:
			return "busy"
		return "idle" if app.sheet.idle else "sheet"
	return "wall"


func _focus(at: int) -> void:
	if _updating or _surface != _layer() or at >= buttons.size():
		return
	var id: int = buttons[at].get_meta("id")
	if _surface == "sheet":
		var list := app.sheet.choices()
		for i in list.size():
			if list[i].id == id:
				app.sheet._to(i)
	elif app.leaving.visible and id in app.leaving.page:
		app.leaving.choice = id
		app.leaving.queue_redraw()


func _activate(at: int) -> void:
	if _surface != _layer() or at >= buttons.size() or buttons[at].disabled:
		return
	_focus(at)
	var action := "start"
	if _surface in ["pull", "details"] or _surface == "empty" and buttons[at].get_meta("id") == 1:
		action = "exit"
	dispatch.call(action)
	invalidate()


func _process(delta: float) -> void:
	if _pending > 0:
		_pending = maxf(0, _pending - delta)
		if _pending == 0:
			invalidate()
	if _dirty or _surface != _layer():
		sync()


func sync() -> void:
	_dirty = false
	_updating = true
	var last := _surface
	_surface = _layer()
	var sheet := app.sheet
	var menu := app.leaving
	var message := ""
	var urgent := false
	var list: Array[Dictionary] = []
	var focus := 0
	var description := ""
	var offset := Vector2.ZERO
	var single := ""
	var box := Rect2(Vector2.ZERO, App.SIZE)
	match _surface:
		"details":
			single = "Details. " + sheet.details.position()
			description = sheet.details.spoken() + "\nExit to the table."
		"busy":
			message = sheet.busy + " " + sheet.game.title + ". " + sheet.patience
		"waiting":
			message = menu.title()
		"tilt":
			message = "Tilt. Let go of a Tilt button to go on."
		"empty":
			description = "Inlane looked in %s. " % app.library.root + ("Check the PinballX folder, then press Start." if app.library.settings.is_empty() else "Enable tables in PinballX, then press Start.")
			description += " Start tries again."
			message = description
			urgent = true
			if app.large_print:
				list.append({"id": 0, "label": "Start tries again", "box": Rect2(60, 1440, 960, 200), "enabled": true})
				list.append({"id": 1, "label": "Exit", "box": Rect2(60, 1680, 960, 200), "enabled": true})
			else:
				var row: float = App.SIZE.y - App.CONSOLE + Console.TITLE_Y
				var commands := app.empty_commands()
				for at in commands.size():
					list.append({"id": at, "label": ["Start tries again", "Exit"][at], "box": Rect2(commands[at].x - 8, row - 35, commands[at].width + 16, 70), "enabled": true})
		"pull":
			single = "Cancel"
			var names := app.console.shots
			description = app.console.pull_text() + ". Release to cancel."
			if names:
				var zone := Plunger.zone(app.console.pull, names.size())
				description = "%s. %d eligible. %s." % [names[zone], app.console.counts[zone], app.console.pull_text()]
			message = description
			box = Large.CHOICE if app.large_print else Rect2(28, 1680, 1024, 220)
		"idle":
			single = "Open " + sheet.game.title
			description = "Other controls return to the wall."
		"wall":
			var game := app.wall.current()
			if game:
				single = game.title
				box = Large.IMAGE if app.large_print else app.wall.lit_rect()
				description = "%s. %s, %s, %s. Start to open." % [game.origin(), Views.NAMES[app.view], app.console._names[app.wall.section()], app.console.index.count]
				if game.favourite:
					description += " Favourite."
				if app.console.back:
					description += " Exit back to " + app.console.back
				if _pending <= 0:
					message = single + ". " + description
		"sheet":
			list = sheet.choices()
			focus = sheet.choice
			description = sheet.game.title + ". " + sheet.program() + ". "
			message = sheet.problem if sheet.problem else sheet.refusal
			urgent = not message.is_empty()
		_:
			if menu.visible:
				list = menu.choices()
				focus = menu.page.find(menu.choice)
				offset = menu.position
				description = menu.title() + ". " + menu.context()
				urgent = menu.page == Leave.CONFIRM or not menu.problem.is_empty()
				if urgent:
					message = description
	if single:
		list.append({"id": 0, "label": single, "box": box, "enabled": true})
	var active := -1
	var used := 0
	for i in list.size():
		# Large print shows one choice at a time. Only the empty screen keeps both of its commands.
		if app.large_print and i != focus and _surface != "empty":
			continue
		var item := list[i]
		var node := _button(used)
		var bounds: Rect2 = item.box
		bounds.position += offset
		if app.large_print and (_surface == "sheet" or menu.visible):
			bounds = Large.CHOICE
		var rect := app.get_global_transform_with_canvas() * bounds
		node.position = rect.position
		node.size = rect.size
		node.disabled = not item.enabled
		node.set_meta("id", item.id)
		# Keep the same wall node silent until the spinner comes to rest.
		if _surface != "wall" or _pending <= 0 or last != _surface:
			node.accessibility_name = item.label
			node.accessibility_description = description + (item.description if item.has("description") and item.description != item.label else "")
		if i == focus:
			active = used
		used += 1
	# Windows UI Automation can retain hidden controls as enabled and on-screen.
	# Remove obsolete actions and announcements from the tree on layer changes.
	while buttons.size() > used:
		var old: Button = buttons.pop_back()
		remove_child(old)
		old.queue_free()
	if message:
		if not notice:
			notice = Label.new()
			notice.self_modulate = Color.TRANSPARENT
			notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(notice)
		notice.accessibility_live = AccessibilityServer.LIVE_ASSERTIVE if urgent else AccessibilityServer.LIVE_POLITE
		notice.accessibility_name = message
		notice.size = app.get_global_transform_with_canvas().basis_xform(App.SIZE).abs()
	elif notice:
		remove_child(notice)
		notice.queue_free()
		notice = null
	if active >= 0 and not buttons[active].has_focus():
		buttons[active].grab_focus()
	_updating = false
