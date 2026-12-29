extends SceneTree
## Tests the owner's settings: godot --headless --path . -s tests/settings.gd

const Settings := preload("res://src/settings.gd")
var checks := 0
var failures := 0


func same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])


func _initialize() -> void:
	_settings()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _settings() -> void:
	for hour in 24:
		same(Settings.between(hour, 22, 8), hour >= 22 or hour < 8, "%d is night" % hour)
		same(Settings.between(hour, 1, 5), hour in [1, 2, 3, 4], "%d after midnight" % hour)
		same(Settings.between(hour, 8, 8), false, "never at %d" % hour)
	var path := OS.get_cache_dir().path_join("inlane-settings-%d.cfg" % OS.get_process_id())
	same(Settings.new(path).read("sound", "on"), true, "no file")
	same(Settings.new(path).write("sound", "on", false), OK, "saved")
	same(Settings.new(path).read("sound", "on"), false, "kept")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[night]\nfrom=\"late\"\nto=-3\n[idle]\nafter=60\n[sound]\nquiet_from=25\nquiet_to=24\n")
	file.close()
	var odd := Settings.new(path)
	same([odd.read("night", "from"), odd.read("night", "to"), odd.read("idle", "after")], [20, 8, 60], "nonsense is ignored")
	same([odd.read("sound", "quiet_from"), odd.read("sound", "quiet_to")], [22, 24], "25 is no hour")
	same([odd.read("input", "shift_flippers"), odd.read("idle", "show"), odd.read("display", "large_print")], [true, true, false], "cabinet defaults")
	odd._file.set_value("future", "option", 33)
	for option in [["display", "large_print", true], ["motion", "reduced", true], ["idle", "show", false], ["input", "shift_flippers", false]]:
		same(odd.write(option[0], option[1], option[2]), OK, "write preference")
		same(Settings.new(path).read(option[0], option[1]), option[2], "restart")
	var saved := Settings.new(path)
	same([saved.read("idle", "after"), saved._file.get_value("future", "option")], [60, 33], "schedule and unknown option survive")
	# A power cut between the two names of a save: the old file is aside and the new text not named yet.
	same(Settings.new(path).write("night", "from", 21), OK, "one more save")
	same(Settings.new(path).write("night", "from", 19), OK, "and another, which puts it aside")
	same(FileAccess.file_exists(path + ".old"), true, "the save before lies beside")
	DirAccess.remove_absolute(path)
	var unfinished := FileAccess.open(path + ".new", FileAccess.WRITE)
	unfinished.store_string("[night]\nfrom=18\nto=6\n")
	unfinished.close()
	same(Settings.new(path).read("night", "from"), 18, "the complete new text counts")
	# Soon after a save: the file is there, but it holds zeros. Text that stops and goes on with
	# zeros reads as whole, so its bytes are looked at.
	var zeros := PackedByteArray()
	zeros.resize(64)
	var padded := "[night]\n".to_utf8_buffer()
	padded.append_array(zeros)
	for damaged: PackedByteArray in [zeros, padded]:
		var cut := FileAccess.open(path, FileAccess.WRITE)
		cut.store_buffer(damaged)
		cut.close()
		same(Settings.new(path).read("night", "from"), 21, "a damaged file gives way to the save before")
		same(FileAccess.file_exists(path + ".damaged"), true, "and is kept")
		DirAccess.remove_absolute(path + ".damaged")
		same(Settings.new(path).write("night", "from", 19), OK, "and another save puts the 21 aside again")
	# The file is damaged, and the power went again while the next text was written. That one is cut
	# short and still reads as settings, so the whole old file goes first.
	for old: bool in [true, false]:
		if not old:
			DirAccess.remove_absolute(path + ".old")
		for part in [[path, ""], [path + ".new", "[night]\nfrom=17\n"]]:
			var written := FileAccess.open(part[0], FileAccess.WRITE)
			written.store_string(part[1])
			written.close()
		same(Settings.new(path).read("night", "from"), 21 if old else 17, "a text that may be cut short counts only without a whole old file")
		same(FileAccess.file_exists(path + ".new"), false, "and does not stay beside")
		DirAccess.remove_absolute(path + ".damaged")
		same(Settings.new(path).write("night", "from", 21), OK, "a save")
		same(Settings.new(path).write("night", "from", 19), OK, "and another puts the 21 aside again")
	# A move that fails, here because a folder lies where the damaged file should go. Nothing is
	# saved over the good save beside it.
	var zeroed := FileAccess.open(path, FileAccess.WRITE)
	zeroed.store_buffer(zeros)
	zeroed.close()
	DirAccess.make_dir_absolute(path + ".damaged")
	var aside := FileAccess.get_file_as_bytes(path + ".old")
	var stuck := Settings.new(path)
	same(stuck.write("night", "from", 22), ERR_FILE_CANT_WRITE, "nothing is saved over a save that could not be put back")
	same([FileAccess.get_file_as_bytes(path + ".old"), FileAccess.file_exists(path + ".new")], [aside, false], "and the good file is as it was")
	DirAccess.remove_absolute(path + ".damaged")
	same([Settings.new(path).read("night", "from"), FileAccess.file_exists(path + ".damaged")], [21, true], "the next start puts the old file back and keeps the damaged one")
	# The power went after the new text was written and before the old file was moved.
	var finished := FileAccess.open(path + ".new", FileAccess.WRITE)
	finished.store_string("[night]\nfrom=17\nto=5\n")
	finished.close()
	same([Settings.new(path).read("night", "from"), FileAccess.file_exists(path + ".new")], [21, false], "then the whole file wins, and the text beside it goes")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".damaged")
