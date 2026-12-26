extends SceneTree
## godot --headless --path . -s tests/plunger.gd

const Plunger := preload("res://src/plunger.gd")
## The device reports every 6 ms and swallows changes under 5 %.
const REPORT := 6
var checks := 0
var failures := 0


func _initialize() -> void:
	for frame in [7, 16, 33]:
		for depth in [0.2, 0.5, 0.9, 1.0]:
			for late in 5:
				var shot := _play(func(t): return depth * minf(1.0, t / 300.0) if t < 900 + late else _spring(depth, t - 900 - late), frame)
				_check(shot.said == [Plunger.SHOT] and absf(shot.held - depth) < 0.06, "one shot from %.1f, frames of %d ms: %s" % [depth, frame, shot])
			for over in [300, 600, 1500]:
				var eased := _play(func(t): return depth * minf(1.0, t / 300.0) if t < 900 else depth * maxf(0.0, 1.0 - (t - 900) / float(over)), frame)
				_check(eased.said == [Plunger.EASED], "eased back from %.1f in %d ms, frames of %d ms: %s" % [depth, over, frame, eased])
		var later := _play(func(t): return 0.9 if t < 600 else 0.9 - 0.5 * minf(1.0, (t - 600) / 250.0) if t < 1300 else _spring(0.4, t - 1300), frame)
		_check(later.said == [Plunger.SHOT] and absf(later.held - 0.4) < 0.06, "shoots from where it was held last: %s" % later)
		var quick := _play(func(t): return 0.8 * t / 180.0 if t < 180 else _spring(0.8, t - 180), frame)
		_check(quick.said == [Plunger.SHOT] and quick.held > 0.7, "pulled and let go at once: %s" % quick)
		var shaken := _play(func(t): return 0.1 if int(t / 50) % 2 else 0.0, frame)
		_check(shaken.said.is_empty(), "small movements are nothing: %s" % shaken)
	for count in [1, 2, 3]:
		var zones := [0.12, 0.39, 0.4, 0.54, 0.55, 0.74, 0.75, 1.0].map(func(at): return Plunger.zone(at, count))
		_check(zones == [[], [0, 0, 0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 1, 1, 1, 1], [0, 0, 1, 1, 1, 1, 2, 2]][count], "%d zones: %s" % [count, zones])
	var held := Plunger.new()
	held.ignore()
	_check(held.move(0.9, 1000) == Plunger.NOTHING and held.move(0.0, 1040) == Plunger.NOTHING, "a plunger that was held during a game does nothing")
	_check(held.move(0.7, 1070) == Plunger.NOTHING, "nor does its bounce")
	_check(held.move(0.0, 1100) == Plunger.NOTHING and held.move(0.5, 2000) == Plunger.PULL, "until it has been at rest")
	for frame in [7, 16, 33]:
		for depth in [0.2, 0.5, 1.0]:
			var fresh := _play(func(t): return depth * minf(1.0, t / 300.0) if t < 900 else _spring(depth, t - 900), frame, true)
			_check(fresh.said == [Plunger.SHOT] and absf(fresh.held - depth) < 0.06, "the first pull after a game counts, %.1f, frames of %d ms: %s" % [depth, frame, fresh])
	var after := Plunger.new()
	after.forget()
	_check(after.move(0.9, 1000) == Plunger.NOTHING and after.move(0.95, 1200) == Plunger.NOTHING, "held since the game")
	_check([0.6, 0.2, 0.0, 0.5, 0.76, 0.3, 0.0].map(func(at): return after.move(at, 1300)).all(func(said): return said == Plunger.NOTHING), "letting go then is no shot")
	_check(after.move(0.5, 2100) == Plunger.PULL, "the next pull is one")
	after.forget()
	_check([0.25, 0.1, 0.0, 0.6, 0.2].map(func(at): return after.move(at, 3000)).all(func(said): return said == Plunger.NOTHING), "nor is the end of letting go")
	print("%d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))


## Home after 30 ms, then bouncing back to 84 % and fading.
func _spring(from: float, t: float) -> float:
	return from * absf(cos(t / 30.0 * PI / 2)) * pow(0.84, floorf((t / 30.0 + 1.0) / 2.0)) if t < 600 else 0.0


## All reports of a frame arrive together, with the time of the frame.
func _play(curve: Callable, frame: int, unsure := false) -> Dictionary:
	var plunger := Plunger.new()
	if unsure:
		plunger.forget()
	var said := []
	var last := 0.0
	var held := 0.0
	for t in range(0, 3000, REPORT):
		var at := snappedf(curve.call(t), 0.05)
		if at == last:
			continue
		last = at
		var what := plunger.move(at, 1000 + ceili(float(t) / frame) * frame)
		if what in [Plunger.SHOT, Plunger.EASED]:
			said.append(what)
			held = plunger.held
	return {"said": said, "held": held}


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", what)
