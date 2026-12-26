extends Control
## The exit button also ends games. Both questions start on the safe choice.

const Look := preload("res://src/look.gd")
const MARGIN := 28.0
const DIP := 34.0
const BUTTONS := Rect2(28, 204, 1024, 132)
enum { STAY, GO, SOUND, POWER, CANCEL, SHUT_DOWN }
const LABELS := ["Stay here", "Go to PinballX", "Turn sound off", "Shut down PC", "Cancel", "Shut down PC"]

var choice := STAY
var waiting := false
var problem := ""
## Whether the menu makes sounds, and the hours in which it keeps quiet anyway, or "".
var sound := true
var quiet := ""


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
	var up := Look.alarm_height(problem, BUTTONS.size.x) - 58 if problem and not waiting else 0.0
	Look.apron(self, Rect2(0, -up, size.x, size.y + up), DIP)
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
	elif choice == SOUND:
		text = "The clicks and chimes of this menu, not the tables."
		if sound and quiet:
			text = "Clicks and chimes of this menu. Quiet from %s." % quiet
	elif choice == POWER:
		text = "Inlane will ask you to confirm before the PC turns off."
	Look.line(self, Look.BOLD, title, Vector2(MARGIN, 92 - up), Look.fitted(Look.BOLD, title, room, 82, 48), Look.letters, HORIZONTAL_ALIGNMENT_LEFT, room)
	if problem and not waiting:
		Look.alarm(self, problem, Vector2(MARGIN, 130 - up), room)
	else:
		Look.line(self, Look.MEDIUM, text, Vector2(MARGIN, 156), Look.fitted(Look.MEDIUM, text, room, 40, 32), Look.faint, HORIZONTAL_ALIGNMENT_LEFT, room)
	if waiting:
		return
	var first := CANCEL if confirming else STAY
	var count := 2 if confirming else 4
	var width := (BUTTONS.size.x - 16.0 * (count - 1)) / count
	for i in count:
		var box := Rect2(BUTTONS.position + Vector2(i * (width + 16.0), 0), Vector2(width, BUTTONS.size.y))
		Look.choice(self, box, first + i == choice)
		Look.line(self, Look.SEMIBOLD, label(first + i), Vector2(box.position.x, box.get_center().y), 48 if confirming else 40, Look.on_choice(first + i == choice), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)


func label(of: int) -> String:
	return "Turn sound on" if of == SOUND and not sound else LABELS[of]
