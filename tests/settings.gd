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
	DirAccess.remove_absolute(path)
