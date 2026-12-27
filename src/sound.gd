extends Node
## The relays, chimes and the knocker of an old machine. Every file has a player of its own: a
## new sound never waits for another one, and the same one begins again.

const Settings := preload("res://src/settings.gd")
const CLIPS := {
	"chime_low": preload("res://sounds/chime_low.wav"),
	"chime_mid": preload("res://sounds/chime_mid.wav"),
	"chime_high": preload("res://sounds/chime_high.wav"),
	"relay": preload("res://sounds/relay.wav"),
	"reel": preload("res://sounds/reel.wav"),
	"knocker": preload("res://sounds/knocker.wav"),
	"start": preload("res://sounds/start.wav"),
}
## The next and the previous section go up and down on these.
const CHIMES := ["chime_low", "chime_mid", "chime_high"]
## What can happen, and how it sounds.
const EVENTS := {
	"hurry": "reel",
	"press": "relay",
	"play": "start",
	"over": "chime_mid",
	"tilt": "relay",
	"favourite": "chime_low",
	"known": "chime_mid",
	"new": "knocker",
}

var on := true
## Whole hours in which nothing sounds, see Settings.between().
var quiet := [22, 8]
var _players := {}
var _chime := -1


func _init() -> void:
	for clip: String in CLIPS:
		var player := AudioStreamPlayer.new()
		player.stream = CLIPS[clip]
		_players[clip] = player
		add_child(player)


## Returns what sounds, or "" if it has to be quiet.
func tell(event: String, hour: int = Time.get_time_dict_from_system().hour) -> String:
	if not on or Settings.between(hour, quiet[0], quiet[1]):
		return ""
	var clip: String = EVENTS.get(event, "")
	if event in ["next", "previous"]:
		_chime = posmod(_chime + 1, 3) if event == "next" else posmod(maxi(_chime, 0) - 1, 3)
		clip = CHIMES[_chime]
	ring(clip)
	return clip


## Rings at any hour.
func ring(clip: String) -> void:
	_players[clip].play()
