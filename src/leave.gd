extends Control
## The exit button also ends games. Both questions start on the safe choice.

const Look := preload("res://src/look.gd")
const MARGIN := 40.0
const BUTTONS := Rect2(28, 204, 1024, 132)
enum { STAY, GO, POWER, CANCEL, SHUT_DOWN }
const LABELS := ["Stay here", "Go to PinballX", "Shut down PC", "Cancel", "Shut down PC"]

var choice := STAY
var waiting := false
var problem := ""


func _init() -> void:
	visible = false


func open(confirm_shutdown := false) -> void:
	choice = CANCEL if confirm_shutdown else STAY
	waiting = false
	problem = ""
	visible = true
	queue_redraw()


func step(by: int) -> void:
	choice = clampi(choice + by, CANCEL, SHUT_DOWN) if choice >= CANCEL else clampi(choice + by, STAY, POWER)
	problem = ""
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Look.BACK)
	draw_rect(Rect2(0, 0, size.x, 3), Look.RAIL)
	var room := size.x - MARGIN * 2
	var confirming := choice >= CANCEL
	var title := "Leave Inlane?"
	var text := "Use the flippers to choose, then press Start."
	if waiting:
		title = "Shutting down PC" if confirming else "Opening PinballX"
		text = "Wait for the PC to turn off." if confirming else "This takes a moment."
	elif confirming:
		title = "Shut down the cabinet PC?"
		text = "Windows will close all apps and turn off the PC."
	elif choice == GO:
		text = "To come back, choose Inlane in PinballX."
	elif choice == POWER:
		text = "Inlane will ask you to confirm before the PC turns off."
	Look.line(self, Look.BOLD, title, Vector2(MARGIN, 72), 76, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, room)
	if problem and not waiting:
		Look.problem(self, problem, Vector2(MARGIN, 146), room, 40)
	else:
		Look.line(self, Look.MEDIUM, text, Vector2(MARGIN, 146), 40, Look.QUIET, HORIZONTAL_ALIGNMENT_LEFT, room)
	if waiting:
		return
	var first := CANCEL if confirming else STAY
	var count := 2 if confirming else 3
	var width := (BUTTONS.size.x - 16.0 * (count - 1)) / count
	for i in count:
		var box := Rect2(BUTTONS.position + Vector2(i * (width + 16.0), 0), Vector2(width, BUTTONS.size.y))
		Look.button(self, box, [LABELS[first + i]], [48], first + i == choice)
