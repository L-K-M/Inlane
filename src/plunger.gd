extends RefCounted
## Turns the position of a real spring plunger into a pull and a shot. Knows nothing about
## devices: feed it every reported position, from 0 at rest to 1 all the way back.

enum { NOTHING, PULL, SHOT, EASED }
## Closer to rest than this is no pull.
const SLACK := 0.12
const HOME := 0.06
## A released plunger is home in about 30 ms. A hand that eases it back needs ten times as long.
const SNAP := 60
## Afterwards the spring bounces, almost as far as it was pulled.
const BOUNCE := 700
## A short, a longer and a full pull choose from different tables. Where one zone ends and the
## next begins, for one, two and three of them.
const ZONES := [[], [0.55], [0.4, 0.75]]
## A pull that starts here comes from rest.
const START := 0.3

## Where it is now, and where it was held when it was let go.
var pull := 0.0
var held := 0.0
var _pulling := false
var _ignoring := false
## Nobody knows where it is, and the first report since then.
var _unsure := false
var _first := -1.0
var _deaf_until := 0
## Times and positions of the last moments.
var _track: Array[Vector2] = []


func move(at: float, now: int) -> int:
	at = clampf(at, 0.0, 1.0)
	if _unsure:
		if _first < 0.0 and at > 0.0 and at <= START:
			_first = at
			return NOTHING
		_unsure = false
		_ignoring = _first < 0.0 or at <= _first
	if _ignoring and at < SLACK:
		_ignoring = false
		_deaf_until = now + BOUNCE
	if _ignoring or now < _deaf_until:
		return NOTHING
	if not _pulling and at < SLACK:
		_track.clear()
		return NOTHING
	_track.append(Vector2(now, at))
	while _track.size() > 2 and _track[1].x <= now - SNAP * 2:
		_track.pop_front()
	_pulling = true
	pull = at
	var before := _at(now - SNAP)
	# It stood still or was still on its way back, and suddenly half of the way is gone.
	if before >= SLACK and at <= before * 0.5 and before >= _at(now - SNAP * 2) * 0.85:
		held = before
		for mark in _track:
			held = maxf(held, mark.y)
		_deaf_until = now + BOUNCE
		_rest()
		return SHOT
	if at <= HOME:
		_rest()
		return EASED
	return PULL


static func zone(at: float, count := 3) -> int:
	return ZONES[count - 1].filter(func(limit): return at >= limit).size()


## Nothing counts until the plunger has been at rest once.
func ignore() -> void:
	_ignoring = true
	_unsure = false
	_rest()


## After a game or another program nobody knows where it is, because a device only reports
## changes. If it begins near rest and goes on from there, somebody starts to pull. Otherwise it
## was held all the time, and that is no pull.
func forget() -> void:
	_ignoring = false
	_unsure = true
	_first = -1.0
	_rest()


func is_pulled() -> bool:
	return _pulling


func _rest() -> void:
	_pulling = false
	pull = 0.0
	_track.clear()


## A device only reports changes, so a report counts until the next one.
func _at(time: int) -> float:
	var value := 0.0
	for mark in _track:
		if mark.x <= time:
			value = mark.y
	return value
