extends RefCounted
## What the owner can change, in %APPDATA%\Inlane\settings.cfg. A value that is missing, has the
## wrong type, is negative or is no hour of the day counts as the one here.

const History := preload("res://src/history.gd")
const HOURS := ["from", "to", "quiet_from", "quiet_to"]
const DEFAULTS := {
	"sound": {"on": true, "quiet_from": 22, "quiet_to": 8},
	"night": {"from": 22, "to": 8},
	"idle": {"after": 180, "each": 45, "sleep": 2700},
	"motion": {"reduced": false},
}

var _path := ""
var _file := ConfigFile.new()


func _init(path := "user://settings.cfg") -> void:
	_path = path
	_file.load(_path)


func read(section: String, key: String) -> Variant:
	var usual: Variant = DEFAULTS[section][key]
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
