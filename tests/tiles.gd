extends SceneTree
## Tiles without artwork: godot --headless --path . -s tests/tiles.gd

const Art := preload("res://src/art.gd")
const Game := preload("res://src/game.gd")
const Look := preload("res://src/look.gd")
const Prepare := preload("res://src/prepare.gd")
const Wall := preload("res://src/wall.gd")
const KINDS := ["tile", "mark", "detail"]
var checks := 0
var failures := 0


func _same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The folder goes when nobody holds it any more.
	var temporary := DirAccess.create_temp("inlane-tiles")
	var folder := temporary.get_current_dir()
	var game := Game.new()
	game.id = "night-ferry-1979"
	game.title = "Night Ferry"
	game.maker = "Aurora"
	var art := Art.new()
	art.folder = folder
	root.add_child(art)
	_same([art.is_bare(game), art.panel(game)], [false, Look.PANEL], "nobody has looked yet")
	await _look(art, game)
	var color := art.panel(game)
	_same([art.is_bare(game), color != Look.PANEL], [true, true], "no picture of any kind")
	_same(color.get_luminance() < 0.2, true, "darker than artwork")
	art.forget_missing()
	_same([art.may_have(game, "tile"), art.is_bare(game), art.panel(game)], [true, true, color], "looking again does not change the tile")
	await _look(art, game)
	_same(art.panel(game), color, "nor does finding nothing again")
	var picture := Image.create_empty(8, 12, false, Image.FORMAT_RGB8)
	picture.save_jpg(folder.path_join(Prepare.file_id(game) + Art.FILES.tile))
	art.forget_missing()
	await _look(art, game)
	_same([art.is_bare(game), art.panel(game), art.texture(game, "tile") != null], [false, Look.PANEL, true], "artwork takes its place")
	# Only a logo, and then not even that.
	DirAccess.remove_absolute(folder.path_join(Prepare.file_id(game) + Art.FILES.tile))
	var logo := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	logo.fill(Color.YELLOW)
	logo.save_webp(folder.path_join(Prepare.file_id(game) + Art.FILES.mark))
	art._ready_ones.clear()
	art.forget_missing()
	await _look(art, game)
	_same([art.is_bare(game), art.panel(game) == color], [false, false], "a logo brings its own colour")
	DirAccess.remove_absolute(folder.path_join(Prepare.file_id(game) + Art.FILES.mark))
	art._ready_ones.clear()
	art.forget_missing()
	await _look(art, game)
	_same([art.is_bare(game), art.panel(game)], [true, color], "and takes it away again")
	var other := Game.new()
	other.maker = "Aurora"
	_same(Art.ink(other), Art.ink(game), "one maker, one ink")
	var inks := {}
	for maker in ["Aurora", "Bally", "Data East", "Gottlieb", "Midway", "Sega", "Stern", "Williams", "Zaccaria", "Capcom", ""]:
		other.maker = maker
		inks[Art.ink(other)] = true
	_same(inks.size() >= 5, true, "makers side by side differ")
	# A title on a tile without a picture is shaped once, not on every scroll frame.
	# The lookup is tested on its own, without drawing.
	var wall := Wall.new()
	var first := wall._title_paragraph("A Very Long Table Name That Wraps", 228.0, 38)
	_same(wall._title_paragraph("A Very Long Table Name That Wraps", 228.0, 38) == first, true, "a repeated title reuses its paragraph")
	_same(wall._paragraphs.size(), 1, "one cache entry for it")
	wall._title_paragraph("A Very Long Table Name That Wraps", 228.1, 38)
	wall._title_paragraph("A Very Long Table Name That Wraps", 228.9, 38)
	_same(wall._paragraphs.size(), 3, "fractional widths do not alias")
	_same(wall._title_paragraph("A Very Long Table Name That Wraps", 228.1, 38).width, 228.1, "the paragraph keeps the exact width")
	wall._title_paragraph("A Very Long Table Name That Wraps", 228.0, 30)
	_same(wall._paragraphs.size(), 4, "another size shapes it again")
	wall.fill([], false, false)
	_same(wall._paragraphs.size(), 0, "a new wall forgets the old paragraphs")
	wall.free()
	art.queue_free()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _look(art: Art, game: Game) -> void:
	for kind in KINDS:
		art.texture(game, kind)
	var until := Time.get_ticks_msec() + 5000
	while (art._waiting or art._loading or art._loaded) and Time.get_ticks_msec() < until:
		await process_frame
