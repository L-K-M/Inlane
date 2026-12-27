extends RefCounted
## Knows whether anybody is there. It has no clock and no screens of its own: call tick() with
## the time in seconds, and touch() for everything a player does.

enum { AWAKE, SHOWING, ASLEEP }
## What to do now: show another table, go dark, or give the wall back.
enum { NOTHING, SHOW, SLEEP, WAKE }

## Tables that follow each other faster than this would flash.
const LEAST := 5.0

## Seconds without a touch until the first table, between two tables, and until everything is
## dark. 0 for the first switches all of it off, 0 for the last leaves the light on.
var show := true
var after := 180.0
var each := 45.0
var sleep := 2700.0
var state := AWAKE
var _touched := 0.0
var _shown := 0.0


## "may" is false while a game runs or another program is in front.
func tick(now: float, may: bool, reading := false) -> int:
	if not may or after <= 0.0:
		_touched = now
		if state == AWAKE:
			return NOTHING
		state = AWAKE
		return WAKE
	if state == ASLEEP:
		return NOTHING
	if sleep > 0.0 and now - _touched >= sleep:
		state = ASLEEP
		return SLEEP
	if not show:
		if state == SHOWING:
			state = AWAKE
			return WAKE
		return NOTHING
	var delay := maxf(after, 600.0) if reading else after
	if state == AWAKE and now - _touched >= delay or state == SHOWING and now - _shown >= maxf(each, LEAST):
		state = SHOWING
		_shown = now
		return SHOW
	return NOTHING


## Returns the state it ended. Unless that was AWAKE, the touch only wakes and does nothing else.
func touch(now: float) -> int:
	var before := state
	_touched = now
	state = AWAKE
	return before
