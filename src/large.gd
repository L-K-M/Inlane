extends RefCounted
## The same selection and commands as the wall, one choice at a time.
const Look := preload("res://src/look.gd")
const Views := preload("res://src/views.gd")
const Plunger := preload("res://src/plunger.gd")
const SIDE := 48.0
const ROOM := 984.0
const CHOICE := Rect2(112, 738, 856, 414)
const IMAGE := Rect2(28, 20, 364, 364)
const TITLE := Rect2(420, 20, 632, 364)


static func _text(on: Control, text: String, y: float, height: float, points: int, least: int, rows: int, color: Color) -> void:
	Look.block(on, Look.SEMIBOLD, text, Rect2(SIDE, y, ROOM, height), points, least, rows, color)


static func _base(on: Control) -> void:
	on.draw_rect(Rect2(0, 0, 1080, 1920), Look.enamel)


static func wall(on) -> void:
	_base(on)
	if on.pull > 0:
		pull(on)
		return
	if not on._game:
		return
	on.draw_rect(Rect2(0, 0, 1080, 420), Look.BACK)
	var preview = on.preview
	if preview:
		var image: Texture2D = on.art.texture(preview, "tile")
		if not image and not on.art.may_have(preview, "tile"):
			image = on.art.texture(preview, "mark")
			if not image and not on.art.may_have(preview, "mark"):
				image = on.art.texture(preview, "detail")
		if image:
			var shape := image.get_size()
			var box := Look.placed(shape, IMAGE, 3.0)
			on.draw_texture_rect(image, box, false)
		else:
			Look.block(on, Look.SEMIBOLD, "No picture", IMAGE.grow(-24), 72, 48, 2, Look.QUIET)
	if not on.covered:
		on.draw_rect(IMAGE, Look.LIT, false, 16)
	var game = on._game
	# Reduce the changing ink area without taking the title or position away.
	var face := Look.MEDIUM if on.scanning else Look.BOLD
	Look.block(on, face, game.title, TITLE, 88 if on.scanning else 132, 64, 4, Look.TEXT)
	var x := 144 if game.favourite else 48
	if game.favourite:
		Look.star(on, Vector2(88, 520), 40, Look.red)
	Look.block(on, Look.SEMIBOLD, game.origin(), Rect2(x, 480, 1032 - x, 192), 76, 64, 2, Look.faint)
	Look.plate(on, Rect2(48, 760, ROOM, 240), Look.here)
	Look.block(on, Look.SEMIBOLD, on._names[on._section], Rect2(68, 770, 944, 114), 80, 64, 1, Color.WHITE)
	_text(on, on.index.count, 882, 102, 72, 64, 1, Color.WHITE)
	var order: String = Views.NAMES[on.view]
	if on.index.jump:
		order += "   ·   Tilt changes section"
	_text(on, order, 1060, 106, 72, 64, 1, Look.letters)
	_text(on, "Flippers choose   ·   Start opens", 1180, 108, 68, 64, 1, Look.letters)
	if on.find:
		_text(on, "Find   " + on.find, 1300, 108, 68, 64, 1, Look.red)
	else:
		_text(on, "Launch changes order", 1300, 108, 68, 64, 1, Look.letters)
	var last := "Pull to pick one" if on.has_plunger else "Hold Launch to pick one"
	if on.back:
		last = "Exit   Back to " + on.back
	elif game.is_arcade() and on.view != Views.ARCADE:
		return
	_text(on, last, 1440, 140, 68, 64, 1, Look.red)


static func _selected(on: Control, label: String, at: int, count: int, points := 80, fade := 1.0) -> void:
	Look.choice(on, CHOICE, true, fade)
	Look.block(on, Look.lamp(900) if points > 100 else Look.SEMIBOLD, label, CHOICE.grow(-32), points, 64, 3, Color(Look.INK, fade))
	for direction in [-1, 1]:
		if at + direction >= 0 and at + direction < count:
			var tip := Vector2(540 + 492 * direction, CHOICE.get_center().y)
			on.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-direction * 42, -50), tip + Vector2(-direction * 42, 50)]), Look.letters)
	_text(on, "%d of %d" % [at + 1, count], 1170, 146, 72, 64, 1, Look.faint)


static func menu(on) -> void:
	_base(on)
	_text(on, on.title(), 40, 280, 136, 84, 2, Look.letters)
	_text(on, on.context(), 320, 374, 80, 64, 4, Look.red if on.problem else Look.letters)
	if on.waiting:
		return
	var item: Dictionary = on.choices()[on.page.find(on.choice)]
	_selected(on, item.label, on.page.find(on.choice), on.page.size(), 80, 1.0 if item.enabled else Look.DISABLED)
	_text(on, "Flippers choose", 1410, 130, 68, 64, 1, Look.letters)
	_text(on, "Start selects", 1570, 130, 68, 64, 1, Look.letters)
	_text(on, "Exit to Cabinet" if on.page == on.OPTIONS else "Exit to wall", 1730, 130, 68, 64, 1, Look.letters)


static func sheet(on) -> void:
	_base(on)
	var message: String = on.problem if on.problem else on.refusal
	Look.block(on, Look.BOLD, on.game.title, Rect2(48, 52, ROOM, 284), 184, 92, 2, Look.letters)
	if message:
		_text(on, message, 340, 352, 80, 64, 4, Look.red)
	else:
		var fact: String = on.game.origin()
		if on.after:
			fact = "You played %d minute%s." % [on.after, "" if on.after == 1 else "s"]
		_text(on, fact, 340, 146, 84, 64, 1, Look.faint)
		_text(on, on.program(), 492, 194, 80, 64, 2, Look.letters)
	if on.busy:
		_text(on, on.busy.to_upper(), 720, 326, 180, 120, 1, Look.letters)
		_text(on, on.patience, 1050, 320, 84, 64, 3, Look.faint)
		_text(on, "Exit ends the game and brings you back here", 1440, 400, 72, 64, 3, Look.letters)
		return
	var item: Dictionary = on.choices()[on.choice]
	_selected(on, item.label, on.choice, on.choices().size(), 208 if item.id == on.PLAY else 80)
	if on._playable.size() > 1:
		_text(on, "Tilt changes version", 1350, 112, 68, 64, 1, Look.letters)
	_text(on, "Flippers choose   ·   Start selects", 1480, 112, 68, 64, 1, Look.letters)
	_text(on, "Launch opens Details", 1610, 112, 68, 64, 1, Look.letters)
	_text(on, "Exit to wall", 1740, 112, 68, 64, 1, Look.letters)


static func pull(on) -> void:
	var count: int = on.shots.size()
	if not count:
		_text(on, on.pull_text(), 220, 620, 164, 90, 3, Look.letters)
		_text(on, "Release to cancel", 1280, 160, 80, 64, 1, Look.faint)
		return
	var zone := Plunger.zone(on.pull, count)
	_text(on, on.pull_text(), 80, 360, 164, 96, 2, Look.letters)
	_text(on, on.eligible(), 486, 140, 76, 64, 1, Look.letters)
	_selected(on, on.shots[zone], zone, count, 132)
	_text(on, "Exit cancels", 1560, 200, 72, 64, 1, Look.letters)
