extends RefCounted
## One reading stop. The order and all the line breaks stay fixed while paging.

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const WIDTH := 960.0
const TOP := 120.0
const BOTTOM := 1640.0
var pages: Array[Array] = []
var page := 0
var scale := 1


func prepare(game: Game, section: String, program: String, note: String, message: String, large: bool) -> void:
	scale = 2 if large else 1
	page = 0
	pages.clear()
	var groups: Array[Dictionary] = []
	_group(groups, "Identity", [game.title, game.origin(), game.kind.capitalize(), section])
	_group(groups, "Rating", [game.rating_text() if game.rating > 0 else "Not rated"])
	_group(groups, "Play history", [game.play_history()])
	_group(groups, "Availability", [message])
	_group(groups, "Program", [program])
	if game.versions.size() > 1:
		_group(groups, "Programs", ["On this cabinet in " + ", ".join(game.engines())])
	_group(groups, "Owner's note", [note])
	var scores: Array[String] = []
	for score in game.scores:
		if score.name or score.score:
			scores.append("%s  %s" % [score.name, Look.number(score.score)])
	_group(groups, "Scores", scores)
	_paginate(groups)
	if pages.is_empty():
		pages.append([])


static func _group(groups: Array[Dictionary], heading: String, lines: Array) -> void:
	var kept: Array[String] = []
	for line: String in lines:
		if not line.strip_edges().is_empty():
			kept.append(line)
	if not kept.is_empty():
		groups.append({"heading": heading, "lines": kept})


func _rows(group: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [{"text": group.heading, "heading": true}]
	for line: String in group.lines:
		for row in Look.wrapped(Look.MEDIUM, line, WIDTH, 42 * scale):
			rows.append({"text": row, "heading": false})
	return rows


func _height(row: Dictionary) -> float:
	return (64 if row.heading else 54) * scale


func _paginate(groups: Array[Dictionary]) -> void:
	var start := TOP + 123 * scale
	var y := start
	var current: Array = []
	for group: Dictionary in groups:
		var rows := _rows(group)
		var total := 20.0 * scale
		for row: Dictionary in rows:
			total += _height(row)
		if not current.is_empty() and y + total > BOTTOM:
			pages.append(current)
			current = []
			y = start
		for at in rows.size():
			var row: Dictionary = rows[at]
			var need := _height(row)
			if row.heading and at + 1 < rows.size():
				need += _height(rows[at + 1])
			if not current.is_empty() and y + need > BOTTOM:
				pages.append(current)
				current = []
				y = start
			current.append(row)
			y += _height(row)
		y += 20 * scale
	if not current.is_empty():
		pages.append(current)


func step(by: int) -> void:
	page = clampi(page + by, 0, pages.size() - 1)


func position() -> String:
	return "Page %d of %d" % [page + 1, pages.size()]


func draw(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Look.enamel)
	Look.line(on, Look.BOLD, "Details", Vector2(60, 120 + 40 * scale), 64 * scale, Look.letters)
	var y := 120 + 123 * scale
	for row: Dictionary in pages[page]:
		if row.heading:
			Look.line(on, Look.BOLD, row.text, Vector2(60, y), 48 * scale, Look.letters)
			y += 64 * scale
		else:
			Look.line(on, Look.MEDIUM, row.text, Vector2(60, y), 42 * scale, Look.letters)
			y += 54 * scale
	on.draw_rect(Rect2(60, 1660, WIDTH, 2), Look.letters)
	Look.line(on, Look.SEMIBOLD, position(), Vector2(60, 1716), 40 * scale, Look.letters)
	Look.line(on, Look.SEMIBOLD, "Flippers turn pages" if pages.size() > 1 else "Back to the table", Vector2(60, 1820), 36 * scale, Look.letters)
	var key := Look.key_width("EXIT", 32 * scale)
	Look.key(on, "EXIT", Vector2(1020 - key, 1820), 32 * scale)
