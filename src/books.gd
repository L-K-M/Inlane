extends "res://src/game.gd"
## The bookkeeping of the cabinet, which operators read behind the coin door of a real machine.
## It takes the place of a table on the backglass: the reels count the games instead of the year.

const Look := preload("res://src/look.gd")
const LONGEST := 5
## The reels have four digits.
const REELS := 9999

## Pinball tables that somebody has played, and all there are.
var tried := 0
var tables := 0
## The ones with the most time, at most five.
var longest: Array = []


func _init(games: Array) -> void:
	for game in games:
		starts += game.starts
		seconds += game.seconds
		if game.kind != "arcade game":
			tables += 1
			tried += int(game.last_played > 0)
	longest = games.filter(func(game): return game.seconds > 0)
	longest.sort_custom(func(a, b): return a.seconds > b.seconds or a.seconds == b.seconds and a.sort_key < b.sort_key)
	longest = longest.slice(0, LONGEST)
	title = "Bookkeeping"
	kind = "on this cabinet"
	maker = "game played" if starts == 1 else "games played"
	if starts <= REELS:
		year = starts
	else:
		maker = Look.number(starts) + " " + maker


## Seldom of interest to the minute, so long times are in hours.
static func time(length: int) -> String:
	var minutes := maxi(1, roundi(length / 60.0))
	if minutes < 60:
		return "%d min" % minutes
	if minutes >= 6000:
		return Look.number(roundi(minutes / 60.0)) + " h"
	@warning_ignore("integer_division")
	var hours := "%d h" % (minutes / 60)
	return hours + (" %d min" % (minutes % 60) if minutes % 60 else "")
