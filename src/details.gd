extends RefCounted
## One reading stop. The order and all the line breaks stay fixed while paging.

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const WIDTH := 960.0
var pages: Array[PackedStringArray] = []
var page := 0
var scale := 1


func prepare(game: Game, section: String, program: String, note: String, message: String, large: bool) -> void:
	scale = 2 if large else 1
	page = 0
	pages.clear()
	var facts := PackedStringArray([game.title, game.origin(), game.kind.capitalize(), section,
		game.rating_text(), game.play_history(), message, program, note])
	if game.versions.size() > 1:
		facts.append("On this cabinet in " + ", ".join(game.engines()))
	for score in game.scores:
		if score.name or score.score:
			facts.append("%s  %s" % [score.name, Look.number(score.score)])
	var rows := Look.wrapped(Look.MEDIUM, "\n".join(facts), WIDTH, 42 * scale)
	var count := floori((1520.0 - 96 * scale) / (54 * scale))
	for at in range(0, rows.size(), count):
		pages.append(rows.slice(at, at + count))
	if pages.is_empty():
		pages.append(PackedStringArray())


func step(by: int) -> void:
	page = clampi(page + by, 0, pages.size() - 1)


func position() -> String:
	return "Page %d of %d" % [page + 1, pages.size()]


func draw(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Look.enamel)
	Look.line(on, Look.BOLD, "Details", Vector2(60, 120 + 40 * scale), 64 * scale, Look.letters)
	var y := 120 + 123 * scale
	for row in pages[page]:
		Look.line(on, Look.MEDIUM, row, Vector2(60, y), 42 * scale, Look.letters)
		y += 54 * scale
	on.draw_rect(Rect2(60, 1660, WIDTH, 2), Look.letters)
	Look.line(on, Look.SEMIBOLD, position(), Vector2(60, 1716), 40 * scale, Look.letters)
	Look.line(on, Look.SEMIBOLD, "Flippers turn pages" if pages.size() > 1 else "Back to the table", Vector2(60, 1820), 36 * scale, Look.letters)
	var key := Look.key_width("EXIT", 32 * scale)
	Look.key(on, "EXIT", Vector2(1020 - key, 1820), 32 * scale)
