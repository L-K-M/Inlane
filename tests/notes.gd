extends SceneTree
## godot --headless --path . -s tests/notes.gd

const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const Notes := preload("res://src/notes.gd")
const Sheet := preload("res://src/sheet.gd")
const Titles := preload("res://src/titles.gd")
var checks := 0
var failures := 0
var _path := OS.get_cache_dir().path_join("inlane-notes-%d.cfg" % OS.get_process_id())
var _titles := Titles.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_same(_notes("").about(_game("Jurassic Park"), {}), "", "an empty file")
	DirAccess.remove_absolute(_path)
	_same(Notes.new(_titles, _path).about(_game("Jurassic Park"), {}), "", "no file")
	var notes := _notes("""\ufeff[Addams Family]
text="Say hello to Thing."

[jurassic PARK!]
text="Takes 40 seconds to load.
Then press Start."
program="pinball arcade"

[Numbers]
text=40
""")
	_same(notes.about(_game("The Addams Family"), {"engine": "Pinball FX3"}), "Say hello to Thing.", "a title with The, for every program")
	_same(notes.about(_game("Jurassic Park"), {"engine": "Pinball Arcade"}), "Takes 40 seconds to load. Then press Start.", "for one program, on one line")
	_same(notes.about(_game("Jurassic Park"), {"engine": "Visual Pinball X"}), "", "not for another one")
	_same([notes.about(_game("Numbers"), {}), notes.about(_game("Taxi"), {})], ["", ""], "no text, no note")
	var several := _notes("; mine\r\n[Taxi]\r\ntext=\"Slow.\"\r\nprogram=\"Pinball Arcade\"\r\n\r\n[Numbers]\r\ntext=no quotes\r\n[Taxi]\r\ntext=\"Mind the ramp.\"\r\n[Taxi]\r\ntext=\"Loud.\"\r\nprogram=\"Pinball FX3\"\r\n")
	var said := ["Pinball Arcade", "Pinball FX3", "Visual Pinball X"].map(func(engine): return several.about(_game("Taxi"), {"engine": engine}))
	_same(said, ["Slow.", "Loud.", "Mind the ramp."], "a note for each program, and one for the others")
	_same(several.wrong, PackedStringArray(["[Numbers]"]), "a mistake only costs its own note")
	var bracket := _notes("[Taxi]\ntext=\"First \\\"Thing\\\" line.\n[Not a table]\nLast line.\"\n[Next]\ntext=\"After.\"\n")
	_same(bracket.about(_game("Taxi"), {}), "First \"Thing\" line. [Not a table] Last line.", "a bracket inside a quoted note stays text")
	_same(bracket.about(_game("Next"), {}), "After.", "and the following note survives")
	_same(bracket.wrong, PackedStringArray(), "and is not reported as another table")
	var comment := _notes("; text=\"not a value\n[Taxi]\ntext=\"Good.\"\n[Next]\ntext=\"After.\"\n")
	_same(comment.about(_game("Taxi"), {}), "Good.", "a quote in a comment starts no multiline text")
	_same(comment.about(_game("Next"), {}), "After.", "and the note after that comment survives")
	var unterminated := _notes("[Taxi]\ntext=\"First.\n[Next]\ntext=\"After.\"\n[Third]\ntext=\"Here.\"\n")
	_same(unterminated.about(_game("Taxi"), {}), "", "an unterminated note cannot be used")
	_same(unterminated.about(_game("Next"), {}), "After.", "the next note survives an unterminated one")
	_same(unterminated.about(_game("Third"), {}), "Here.", "and so does the one after it")
	_same(unterminated.wrong, PackedStringArray(["[Taxi]"]), "only the unterminated note is wrong")
	_on_the_sheet(notes)
	_rows()
	DirAccess.remove_absolute(_path)
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


## The note follows the program, and a note of another table never stays.
func _on_the_sheet(notes: Notes) -> void:
	var sheet := Sheet.new()
	sheet.advise = notes.about
	var park := _game("Jurassic Park", ["Pinball Arcade", "Visual Pinball X"])
	sheet.open(park, Rect2())
	_same(sheet.advice != "", true, "on the opened table")
	sheet.turn(1)
	_same(sheet.advice, "", "gone with another program")
	sheet.turn(1)
	sheet.busy = "Starting"
	_same(sheet.advice != "", true, "back again, also while the table starts")
	sheet.open(_game("Taxi", ["Pinball Arcade"]), Rect2())
	_same(sheet.advice, "", "not on another table")
	sheet.ask = func(_version): return "Not here."
	sheet.open(park, Rect2())
	_same(sheet.advice != "", true, "on a table that cannot be started")
	sheet.free()


func _rows() -> void:
	var fits := func(rows: PackedStringArray, points: int) -> bool:
		return rows.size() <= Sheet.NOTE_ROWS and Array(rows).all(func(row): return Look.width(Look.SEMIBOLD, row, points) <= Sheet.NOTE_ROOM)
	_same(Array(Sheet.note_rows("Say hello to Thing.", 40)), ["Say hello to Thing."], "a short note stays as it is")
	for text in ["The left ramp needs a full shot. ".repeat(9), "x".repeat(200), "Mind this: " + "x".repeat(200) + " and this."]:
		var rows := Sheet.note_rows(text, 32)
		_same([fits.call(rows, 32), "".join(rows).ends_with("…") or "…" in rows[1]], [true, true], "cut: %s" % [rows])


func _notes(text: String) -> Notes:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return Notes.new(_titles, _path)


func _game(title: String, engines := ["Pinball FX3"]) -> Game:
	var game := Game.new()
	game.title = title
	for engine in engines:
		game.versions.append({"engine": engine, "note": "", "section": ""})
	return game


func _same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])
