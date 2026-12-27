extends SceneTree
## Tests when the cabinet dresses up and goes dark: godot --headless --path . -s tests/idle.gd

const Idle := preload("res://src/idle.gd")
var checks := 0
var failures := 0


func same(got: Variant, wanted: Variant, what: String) -> void:
	checks += 1
	if got != wanted:
		failures += 1
		printerr("FAIL %s: got %s, wanted %s" % [what, got, wanted])


func _initialize() -> void:
	_idle()
	var reader := Idle.new()
	same(reader.tick(599, true, true), Idle.NOTHING, "allow time to read")
	same(reader.tick(600, true, true), Idle.SHOW, "unattended Details gives way")
	reader.touch(600)
	reader.sleep = 200
	same(reader.tick(800, true, true), Idle.SLEEP, "sleep setting still applies")
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


## Ticks once a second and returns what happened, as pairs of a second and an action.
func _run(idle: Idle, from: int, to: int, may := true) -> Array:
	var seen := []
	for now in range(from, to):
		var what := idle.tick(now, may)
		if what != Idle.NOTHING:
			seen.append([now, what])
	return seen


func _idle() -> void:
	var idle := Idle.new()
	same(_run(idle, 0, 180), [], "nothing for three minutes")
	same(_run(idle, 180, 300), [[180, Idle.SHOW], [225, Idle.SHOW], [270, Idle.SHOW]], "then a table every 45 seconds")
	same(idle.touch(300), Idle.SHOWING, "the first touch only wakes")
	same(idle.touch(301), Idle.AWAKE, "the second one counts")
	same(_run(idle, 302, 481), [], "and three minutes start again")
	same(_run(idle, 481, 482), [[481, Idle.SHOW]], "from the last touch")
	var shown := _run(idle, 482, 4000)
	same(shown[-1], [3001, Idle.SLEEP], "dark 45 minutes after the last touch, and nothing after that")
	same(idle.touch(4000), Idle.ASLEEP, "a touch wakes it")
	same(_run(idle, 4001, 4100), [], "to the wall")
	same(_run(idle, 4100, 4400, false), [], "a game is no idle time")
	same(_run(idle, 4400, 4579), [], "three minutes start after it")
	same(_run(idle, 4579, 4580), [[4579, Idle.SHOW]], "exactly")
	same(_run(idle, 4580, 4600, false), [[4580, Idle.WAKE]], "another program in front ends the show once")
	idle.touch(4600)
	idle.after = 10.0
	idle.each = 0.0
	idle.sleep = 0.0
	same(_run(idle, 4600, 4622), [[4610, Idle.SHOW], [4615, Idle.SHOW], [4620, Idle.SHOW]], "never faster than every five seconds")
	same(_run(idle, 4622, 9000).any(func(seen): return seen[1] == Idle.SLEEP), false, "and with 0 it never goes dark")
	idle.touch(9000)
	idle.after = 0.0
	same(_run(idle, 9000, 14000), [], "0 switches it off")

	idle.after = 10
	idle.sleep = 20
	idle.show = false
	idle.touch(0)
	same(_run(idle, 0, 25), [[20, Idle.SLEEP]], "no parade, same sleep")
	idle.after = 0
	idle.touch(0)
	same(_run(idle, 0, 25), [], "master disable also prevents sleep")
