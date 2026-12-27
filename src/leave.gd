extends Control
## Only one page owns focus. A confirmation always starts on Cancel.

const Look := preload("res://src/look.gd")
const Large := preload("res://src/large.gd")
const MARGIN := 28.0
const DIP := 34.0
const BUTTONS := Rect2(28, 204, 1024, 132)
enum { STAY, GO, SOUND, DISPLAY, POWER, CANCEL, SHUT_DOWN, TEXT, MOTION, SHOW, DONE }
const CABINET := [STAY, GO, SOUND, DISPLAY, POWER]
const CONFIRM := [CANCEL, SHUT_DOWN]
const OPTIONS := [TEXT, MOTION, SHOW, DONE]
const LABELS := ["Stay here", "Go to PinballX", "Turn sound off", "Display", "Shut down PC",
	"Cancel", "Shut down PC", "Text 100%", "Motion full", "Idle show on", "Done"]

var page := CABINET
var choice := STAY
var book_summary := ""
var waiting := false
var problem := ""
var sound := true
var quiet := ""
var large_print := false
var still := false
var parade := true
var timer_off := false


func _init() -> void:
	visible = false


func open(items := CABINET, focus := -1) -> void:
	page = items
	choice = focus if focus in items else items[0]
	waiting = false
	problem = ""
	visible = true
	queue_redraw()


func step(by: int, cycle := false) -> void:
	var at := page.find(choice) + by
	if cycle and page == OPTIONS:
		at = posmod(at, page.size())
	if at < 0 or at >= page.size():
		return
	choice = page[at]
	problem = ""
	queue_redraw()


## Only the idle show can be off limits: it cannot run without the idle timer.
func is_enabled(of: int) -> bool:
	return of != SHOW or not timer_off


func label(of: int) -> String:
	match of:
		SOUND: return "Turn sound off" if sound else "Turn sound on"
		TEXT: return "Text 100%" if large_print else "Text 200%"
		MOTION: return "Motion full" if still else "Motion reduced"
		SHOW: return "Timer off" if timer_off else ("Idle show off" if parade else "Idle show on")
	return LABELS[of]


func title() -> String:
	if waiting:
		return "Shutting down PC" if page == CONFIRM else "Opening PinballX"
	if page == CONFIRM:
		return "Shut down the cabinet PC?"
	return "Display" if page == OPTIONS else "Cabinet"


func context() -> String:
	if waiting:
		return "Wait for the PC to turn off." if page == CONFIRM else "This takes a moment."
	if page == CONFIRM:
		return "Windows will close all apps and turn off the PC."
	if problem:
		return problem
	match choice:
		STAY:
			if book_summary:
				return book_summary
		GO: return "To come back, choose Inlane in PinballX."
		SOUND:
			if sound and quiet:
				return "Menu sounds are quiet from %s." % quiet
			return "Changes the clicks and chimes in Inlane."
		DISPLAY: return "Change text size, motion or the idle show."
		POWER: return "Inlane will ask you to confirm."
		TEXT: return "Press Start to change the text size."
		MOTION: return "Press Start to change how tables move."
		SHOW:
			if timer_off:
				return "Idle timer disabled (after=0)."
			return "Changes the idle show. Sleep time stays the same."
		DONE: return "Go back to Cabinet."
	return "Use the flippers to choose, then press Start."


func choices() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if waiting:
		return list
	var width := (BUTTONS.size.x - 16.0 * (page.size() - 1)) / page.size()
	for i in page.size():
		var id: int = page[i]
		var box := Rect2(BUTTONS.position + Vector2(i * (width + 16.0), 0), Vector2(width, BUTTONS.size.y))
		list.append({"id": id, "label": label(id), "box": box, "enabled": is_enabled(id)})
	return list


func _draw() -> void:
	if large_print:
		Large.menu(self)
		return
	var up := Look.alarm_height(problem, BUTTONS.size.x) - 58 if problem and not waiting else 0.0
	Look.apron(self, Rect2(0, -up, size.x, size.y + up), DIP)
	var room := BUTTONS.size.x
	Look.line(self, Look.BOLD, title(), Vector2(MARGIN, 92 - up), Look.fitted(Look.BOLD, title(), room, 82, 48), Look.letters)
	if problem and not waiting:
		Look.alarm(self, problem, Vector2(MARGIN, 130 - up), room)
	else:
		Look.line(self, Look.MEDIUM, context(), Vector2(MARGIN, 156), Look.fitted(Look.MEDIUM, context(), room, 40, 32), Look.faint)
	for item in choices():
		var box: Rect2 = item.box
		var lit: bool = item.id == choice
		var fade := 1.0 if item.enabled else Look.DISABLED
		Look.choice(self, box, lit, fade)
		var points := Look.fitted(Look.SEMIBOLD, item.label, box.size.x - 24, 32 if page == CABINET else 40, 32)
		Look.line(self, Look.SEMIBOLD, item.label, Vector2(box.position.x, box.get_center().y), points, Color(Look.on_choice(lit), fade), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
