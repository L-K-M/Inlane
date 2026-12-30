extends RefCounted
## What the owner can change, in %APPDATA%\Inlane\settings.cfg. A value that is missing, has the
## wrong type, is negative or is no hour of the day counts as the one here.

const History := preload("res://src/history.gd")
const HOURS := ["from", "to", "quiet_from", "quiet_to"]
const DEFAULTS := {
	"sound": {"on": true, "quiet_from": 22, "quiet_to": 8},
	"night": {"from": 20, "to": 8},
	"idle": {"after": 180, "each": 45, "sleep": 2700, "show": true},
	"display": {"large_print": false},
	"input": {"shift_flippers": true},
	"motion": {"reduced": false},
}

var _path := ""
var _file := ConfigFile.new()
var system_large := false
var system_still := false


func _init(path := "user://settings.cfg") -> void:
	_path = path
	History.recover(path, History.complete_settings)
	_file.load(_path)


## Read once on startup. Explicit settings in the profile take precedence.
func system_defaults() -> void:
	system_still = DisplayServer.accessibility_should_reduce_animation() == 1
	if OS.get_name() == "Windows" and not _file.has_section_key("display", "large_print"):
		var output := []
		var key := "HKCU\\Software\\Microsoft\\Accessibility"
		var reg := OS.get_environment("SystemRoot").path_join("System32/reg.exe")
		if OS.execute(reg, ["query", key, "/v", "TextScaleFactor"], output) == 0:
			var match_ := RegEx.create_from_string("(?i)REG_DWORD\\s+(0x[0-9a-f]+)").search("".join(output))
			system_large = match_ != null and match_.get_string(1).hex_to_int() > 100


func read(section: String, key: String) -> Variant:
	var usual: Variant = DEFAULTS[section][key]
	if section == "motion":
		usual = system_still
	elif section == "display":
		usual = system_large
	var value: Variant = _file.get_value(section, key, usual)
	if typeof(value) != typeof(usual) or value is int and (value < 0 or key in HOURS and value > 24):
		return usual
	return value


func write(section: String, key: String, value: Variant) -> Error:
	_file.set_value(section, key, value)
	return History.write_safely(_path, _file.encode_to_text())


## Whole hours. From 22 to 8 goes past midnight, and the same hour twice means never.
static func between(hour: int, from: int, to: int) -> bool:
	return hour >= from and hour < to if from <= to else hour >= from or hour < to
