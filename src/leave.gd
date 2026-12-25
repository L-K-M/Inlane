extends Control
## Asks before the menu changes to PinballX, because the exit button is also
## the one that ends a game.

const Look := preload("res://src/look.gd")
const MARGIN := 40.0
const BUTTONS := Rect2(28, 204, 1024, 132)
const CHOICES := ["Stay here", "Go to PinballX"]
enum { STAY, GO }

var choice := STAY
## Set while PinballX opens, and when it did not.
var waiting := false
var problem := ""


func _init() -> void:
	visible = false


func open() -> void:
	choice = STAY
	waiting = false
	problem = ""
	visible = true
	queue_redraw()


func step(by: int) -> void:
	choice = clampi(choice + by, 0, CHOICES.size() - 1)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Look.BACK)
	draw_rect(Rect2(0, 0, size.x, 3), Look.RAIL)
	var room := size.x - MARGIN * 2
	var title := "Opening PinballX" if waiting else "Leave Inlane?"
	var text := "This takes a moment." if waiting else "PinballX opens instead. You find Inlane in its list again."
	Look.line(self, Look.BOLD, title, Vector2(MARGIN, 72), 76, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, room)
	Look.line(self, Look.MEDIUM, problem if problem else text, Vector2(MARGIN, 146), 40, Look.TEXT if problem else Look.QUIET, HORIZONTAL_ALIGNMENT_LEFT, room)
	if waiting:
		return
	var width := (BUTTONS.size.x - 16.0) / 2
	for i in CHOICES.size():
		var box := Rect2(BUTTONS.position + Vector2(i * (width + 16.0), 0), Vector2(width, BUTTONS.size.y))
		Look.button(self, box, [CHOICES[i]], i == choice, 1.0, 48)
