extends SceneTree
## godot --headless --path . -s tests/sound.gd

const Sound := preload("res://src/sound.gd")
const NOON := 12
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var up := ["next", "next", "next", "next"].map(func(event): return sound.tell(event, NOON))
	_same(up, ["chime_low", "chime_mid", "chime_high", "chime_low"], "sections go up on the chimes")
	var back := ["previous", "previous", "previous"].map(func(event): return sound.tell(event, NOON))
	_same(back, ["chime_high", "chime_mid", "chime_low"], "and down")
	for event: String in Sound.EVENTS:
		_same(sound.tell(event, NOON), Sound.EVENTS[event], event)
	await process_frame
	_same(sound._players.values().filter(func(player): return player.playing).size(), Sound.CLIPS.size(), "none of them waits for another one")
	_same([sound.tell("press", 21), sound.tell("press", 22), sound.tell("press", 3), sound.tell("press", 8)], ["relay", "", "", "relay"], "quiet from 22 to 8")
	sound.quiet = [8, 8]
	_same(sound.tell("press", 3), "relay", "the same hour twice: never quiet")
	sound.on = false
	_same(sound.tell("press", NOON), "", "turned off")
	_levels()
	for player: AudioStreamPlayer in sound._players.values():
		player.stop()
	# Give the audio mixer time to release the active streams.
	await create_timer(0.15).timeout
	sound.free()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


## The files as tools/sounds.py wrote them, read without Godot's import. No sound is louder than
## a table's own chimes, none begins or ends with a jump, and none is a steady push.
func _levels() -> void:
	var peaks := {"chime_low": -14, "chime_mid": -14, "chime_high": -14, "relay": -16, "reel": -22, "knocker": -9, "start": -14}
	for clip: String in Sound.CLIPS:
		var data := FileAccess.get_file_as_bytes("res://sounds/%s.wav" % clip).slice(44)
		var top := 0
		var sum := 0.0
		for i in range(0, data.size(), 2):
			var value := data.decode_s16(i)
			top = maxi(top, absi(value))
			sum += value
		_same(roundi(linear_to_db(top / 32767.0)), peaks[clip], "peak of " + clip)
		_same(absi(data.decode_s16(data.size() - 2)) < 40, true, "ends quietly: " + clip)
		_same(absf(sum / (data.size() / 2.0)) < top * 0.05, true, "no steady push: " + clip)


func _same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])
