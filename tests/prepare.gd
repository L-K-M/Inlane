extends SceneTree
## godot --headless -s tests/prepare.gd -- PINBALLX_FOLDER CACHE_FOLDER

const Library := preload("res://src/library.gd")
const Media := preload("res://src/media.gd")
const Prepare := preload("res://src/prepare.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var library := Library.new()
	library.open(args[0])
	var prepare := Prepare.new(args[1], Media.new(args[0], library.titles))
	var start := Time.get_ticks_msec()
	print("%d to do, planned in %d ms" % [prepare.plan(library.games), Time.get_ticks_msec() - start])
	prepare.start()
	while not prepare.poll():
		OS.delay_msec(50)
	print("finished in %d ms, %d problems" % [Time.get_ticks_msec() - start, prepare.problems.size()])
	print("\n".join(prepare.problems))
	for kind in Media.KINDS:
		var missing := PackedStringArray()
		for game in library.games:
			if not prepare.has(game, kind):
				missing.append(game.title)
		print("%s missing for %d: %s" % [kind, missing.size(), ", ".join(missing).left(1500)])
	quit()
