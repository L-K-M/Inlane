extends SceneTree
## godot --headless -s tests/run.gd

const App := preload("res://src/app.gd")
const Art := preload("res://src/art.gd")
const Console := preload("res://src/console.gd")
const Embedded := preload("res://src/embedded.gd")
const Game := preload("res://src/game.gd")
const Ball := preload("res://src/ball.gd")
const Glass := preload("res://src/glass.gd")
const History := preload("res://src/history.gd")
const Launch := preload("res://src/launch.gd")
const Large := preload("res://src/large.gd")
const Leave := preload("res://src/leave.gd")
const Library := preload("res://src/library.gd")
const Look := preload("res://src/look.gd")
const Main := preload("res://src/main.gd")
const Media := preload("res://src/media.gd")
const Pictures := preload("res://src/pictures.gd")
const Prepare := preload("res://src/prepare.gd")
const Details := preload("res://src/details.gd")
const Resume := preload("res://src/resume.gd")
const Settings := preload("res://src/settings.gd")
const Sheet := preload("res://src/sheet.gd")
const Store := preload("res://src/store.gd")
const Tiltburst := preload("res://src/tiltburst.gd")
const Titles := preload("res://src/titles.gd")
const Views := preload("res://src/views.gd")
const Wall := preload("res://src/wall.gd")

var checks := 0
var failures := 0
var folder := ""


func check(good: bool, what: String) -> void:
	checks += 1
	if not good:
		failures += 1
		printerr("FAIL ", what)


func same(got: Variant, wanted: Variant, what: String) -> void:
	check(got == wanted, "%s: got %s, wanted %s" % [what, got, wanted])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	folder = OS.get_cache_dir().path_join("inlane-test-%d" % OS.get_process_id())
	_titles()
	_dates()
	_reading()
	_library()
	_arcade()
	_ratings()
	_views()
	_moving()
	_section_strip()
	_turning()
	_pictures()
	_preparing()
	_film_scratch()
	_blank_pipeline()
	_many_stand_ins()
	await _other_pictures()
	_sanitised()
	_launching()
	_arguments()
	_history()
	_tiltburst()
	_controller()
	_sparse()
	_related()
	_display_choices()
	_reading_and_saves()
	_neighbours()
	await _app()
	await _playing()
	await _dressing_up()
	await _idle_print()
	_late_glass()
	await _lamps()
	await _shooting()
	await _sounding()
	await _resume()
	await _retry()
	_broken()
	await _night()
	_remove(folder)
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _titles() -> void:
	var titles := Titles.new()
	var read := titles.read("Gold Strike (Gottlieb 1975) - Margoni")
	same([read.title, read.maker, read.year, read.note], ["Gold Strike", "Gottlieb", 1975, "Margoni"], "title with author")
	same(titles.read("Original Flipper (Van der Meer) - Pinbotic").title, "Original Flipper", "author without a year")
	same(titles.read("Star Wars - Droids", "Zen Studios", "2014").title, "Star Wars - Droids", "dash in a title")
	same(titles.read("El Dorado - City Of Gold (Gottlieb 1984)").title, "El Dorado - City Of Gold", "dash before the maker")
	same(titles.read("Universal - Jaws", "Zen Studios", "2017").title, "Jaws", "publisher in front")
	same(titles.read("Spider-Man Classic_1.2.1", "Stern", "2007").title, "Spider-Man Classic", "version number")
	same(titles.read("Black Knight 2000 (Williams 1989)").title, "Black Knight 2000", "number in a title")
	same(titles.read("Indianapolis 500", "Midway", "1995").title, "Indianapolis 500", "number without brackets")
	same(titles.read("Terminator 2: Judgment Day (Williams 1991)").title, "Terminator 2: Judgment Day", "colon")
	# A year-only parenthetical is year metadata: the year is read even
	# without a maker, so same-title machines with different years stay
	# distinct. The parenthetical is stripped from the title by clean().
	var br := titles.read("Blade Runner (2049)")
	same([br.title, br.maker, br.year], ["Blade Runner", "", 2049], "year-only parenthetical reads the year")
	var bd := titles.read("Blind Date (1985)")
	same([bd.title, bd.maker, bd.year], ["Blind Date", "", 1985], "year-only parenthetical reads the year")
	same(titles.read("Blind Date (1985)", "", "1985").year, 1985, "listed year is still read")
	# Distinct identities: same title key, different years.
	var br82 := titles.read("Blade Runner (1982)")
	same(br.title, br82.title, "same title after stripping the parenthetical")
	check(br.year != br82.year, "year keeps same-title machines distinct")
	same(titles.read("hpgf-052-DOF").title, "Harry Potter and the Goblet of Fire", "correction")
	same(titles.read("x", "BALLY", "1997").maker, "Bally", "maker correction")
	same(titles.read("x", "Bally", "1997").maker, "Bally", "maker correction ignores case")
	same(titles.read("x", "bally", "1997").maker, "Bally", "maker correction ignores case")
	same(titles.key("The Machine - Bride of Pin-Bot"), titles.key("The Machine Bride of Pinbot"), "spelling")
	same(titles.key("Motörhead"), "motorhead", "accents")
	same(titles.sort_key("The Addams Family"), "addams family", "article")
	same(titles.letter("The Addams Family"), "A", "letter after the article")
	same(titles.letter("24"), "0–9", "digit")
	check(titles.same_maker("Bally", "Midway", 1992), "one company")
	check(titles.same_maker("Zen Studios", "Bally", 1996), "remake of an old machine")
	check(not titles.same_maker("Zen Studios", "Stern", 2014), "two different games of the same year")
	check(not titles.same_maker("Gottlieb", "Bally", 1971), "two makers")


func _dates() -> void:
	var american := Library.parse_date("12/1/2024 2:26:17 PM")
	var european := Library.parse_date("01/12/2024 14:26:17")
	same(american, european, "both ways to write a date")
	same(Library.parse_date("12/24/2026 12:05:00 AM"), Library.parse_date("24/12/2026 00:05:00"), "midnight")
	same(Library.parse_date("16/01/2021 21:02:40") > 0, true, "day above twelve")
	for text in ["25.12.2025 14:30:12", "25. 12. 2025 14:30", "25-12-2025 14:30:12", "2025-12-25 14:30:12", "2025/12/25 14:30",
			"12/25/2025 14:30:12", "25/12/2025 2:30:12 PM", "12/25/2025 2:30:12\u202fPM", "25/12/2025 2:30 p.m.", "25.12.25 14:30"]:
		same(Library.parse_date(text), Library.parse_date("12/25/2025 2:30:00 PM"), "the same moment as " + text)
	check(Library.parse_date("29.02.2024 14:00") > 0 and Library.parse_date("29.02.2000 14:00") > 0, "leap days are real")
	same(Library.parse_date("1/2/2025 12:00 AM"), Library.parse_date("02.01.2025 00:00"), "midnight")
	same(Library.parse_date("1/2/2025 12:00 PM"), Library.parse_date("02.01.2025 12:00"), "noon")
	same(Library.parse_date("3/4/2020 9:51:21 AM"), Library.parse_date("04.03.2020 09:51"), "AM and PM put the month first")
	for bad in ["", "x", "1/2 3", "99/99/2020 1:00", "1/2/2020", "25.13.2025 14:30", "never",
			"1/2/2020 25:00", "1/2/2020 12:60", "1/2/2020 13:00 PM", "1/2/2020 00:15 AM", "1/2/2020 11:00 PX",
			"31/02/2025 14:00", "29.02.2025 14:00", "31.4.2025 10:00", "2/30/2025 1:00 PM", "12/13/2025 25:61", "1/2/2025 24:00"]:
		same(Library.parse_date(bad), 0, "no date in '%s'" % bad)


func _write(path: String, text: String) -> void:
	_write_bytes(path, text.to_utf8_buffer())


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	var full := folder.path_join(path)
	DirAccess.make_dir_recursive_absolute(full.get_base_dir())
	var file := FileAccess.open(full, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _entry(file: String, description: String, maker := "", year := "", more := "") -> String:
	return (
		"<game name=\"%s\"><description>%s</description><manufacturer>%s</manufacturer><year>%s</year>%s</game>\n"
		% [file, description, maker, year, more]
	)


func _reading() -> void:
	_write_bytes("a.ini", PackedByteArray([0xEF, 0xBB, 0xBF]) + "[A]\r\nx=1\r\n".to_utf8_buffer() + PackedByteArray([0, 0, 0]) + "[B]\r\ny=2=3\r\n".to_utf8_buffer())
	var read := Library.ini(Library.read_text(folder.path_join("a.ini")))
	same(read, {"A": {"x": "1"}, "B": {"y": "2=3"}}, "zero bytes in the middle")
	_write_bytes("b.txt", PackedByteArray([0x4D, 0x6F, 0x74, 0xF6]))
	same(Library.read_text(folder.path_join("b.txt")), "Motö", "old Windows text")
	same(Library.read_text(folder.path_join("none.txt")), "", "missing file")


func _library() -> void:
	_write("Config/PinballX.ini", "[FuturePinball]\nEnabled=True\n[VisualPinball]\nEnabled=True\n[PinballFX3]\nEnabled=true\n[PinballArcade]\nEnabled=False\n[System_1]\nName=MAME\nEnabled=True\n[System_2]\nName=Old\nEnabled=False\n[System_3]\nName=Inlane\nEnabled=True\n")
	var many := ""
	for i in 9:
		many += _entry("t%d" % i, "Table %d (Gottlieb %d)" % [i, 1961 + i * 5], "Gottlieb", str(1961 + i * 5), "<type>EM</type>")
	_write("Databases/Future Pinball/Future Pinball.xml", "<menu><!-- " + _entry("no", "Hidden") + " -->" + many
		+ _entry("Gold Strike", "Gold Strike (Gottlieb 1975)", "Gottlieb", "1975")
		+ _entry("Gold Strike M", "Gold Strike (Gottlieb 1975) - Margoni", "Gottlieb", "1975")
		+ _entry("off", "Switched Off (Bally 1970)", "Bally", "1970", "<enabled>False</enabled>")
		+ _entry("cat", "Cat &amp; Mouse&apos;s House", "", "") + "</menu>")
	_write("Databases/Visual Pinball/Visual Pinball.xml", "<menu>" + _entry("TAF VP91X FS 2.0.1", "The Addams Family (Midway 1992)", "Midway", "1992", "<type>SS</type><alternateexe>VPinballX64.exe</alternateexe>")
		+ _entry("twd", "The Walking Dead (Stern 2014)", "Stern", "2014") + "</menu>")
	_write("Databases/Pinball FX3/Pinball FX3.xml", "<menu>" + _entry("TWD", "The Walking Dead", "Zen Studios", "2014")
		+ _entry("BALLY_Addams", "Addams Family", "Bally", "1992") + "</menu>")
	_write("Databases/MAME/MAME.xml", "<menu>" + _entry("1942", "1942 (Capcom 1984)", "Capcom", "1984") + "</menu>")
	_write("Databases/Inlane/Inlane.xml", "<menu>" + _entry("Inlane", "Inlane") + "</menu>")
	_write("Databases/Old/Old.xml", "<menu>" + _entry("old", "Old") + "</menu>")
	_write("Databases/Statistics.ini", "[VisualPinball_TAF_VP91X_FS_201]\nlastplayed=2/21/2020 1:34:00 PM\ntimesplayed=16\nsecondsplayed=25489\nfavorite=True\nhighscore_1=LOU|8000000\n[PinballFX3_BALLY_Addams]\nlastplayed=3/1/2020 9:51:21 AM\ntimesplayed=2\nsecondsplayed=600\n[System_1_1942]\nlastplayed=3/1/2020 9:51:21 AM\ntimesplayed=1\nsecondsplayed=15\n")
	var library := _open()
	same(library.entries, 17, "entries that are switched on")
	same(library.games.size(), 15, "tables after joining")
	var addams := _game(library, "The Addams Family")
	same(addams.versions.size(), 2, "joined with the remake")
	same([addams.maker, addams.favourite, addams.starts, addams.kind], ["Bally", true, 18, "solid state"], "facts of a joined table")
	same(addams.scores, [{"name": "LOU", "score": 8000000}] as Array[Dictionary], "scores")
	same(addams.engines(), PackedStringArray(["Visual Pinball 9", "Pinball FX3"]), "programs")
	same([addams.versions[0].program, addams.versions[1].program], ["VPinballX64.exe", ""], "a table's own program file")
	same(_game(library, "Gold Strike").versions.size(), 2, "two authors of one table")
	same(library.games.filter(func(g): return g.title == "The Walking Dead").size(), 2, "same name, different games")
	same(_game(library, "1942").last_played, 0, "fifteen seconds are not a game")
	same(_game(library, "1942").kind, "arcade game", "arcade")
	check(_game(library, "Cat & Mouse's House") != null, "special characters")
	_twins()
	var ids := {}
	for game in library.games:
		ids[Prepare.file_id(game)] = true
	same(ids.size(), library.games.size(), "every table has its own pictures")


## A video game is not another version of the pinball table that has its name, and titles without
## Latin letters are not all the same one.
func _twins() -> void:
	var library := Library.new()
	var all := [
		["VPX", "Terminator 2: Judgment Day", "Williams", 1991], ["MAME", "Terminator 2: Judgment Day", "Midway", 1991],
		["AdvanceMAME", "Terminator 2 - Judgment Day", "Midway", 1991], ["Pinball FX3", "Terminator 2: Judgment Day", "Zen Studios", 1991],
		["VPX", "Judge Dredd", "Midway", 1993], ["MAME", "Judge Dredd", "Midway", 1993],
		["MAME", "パロディウス", "Konami", 1990], ["MAME", "グラディウス", "Konami", 1990],
		["MAME", "Парад 2", "", 1988], ["MAME", "Танк 2", "", 1988], ["MAME", "!", "", 1988], ["MAME", "?", "", 1988],
	]
	var versions: Array[Dictionary] = []
	for entry in all:
		versions.append({"system": entry[0], "title": entry[1], "maker": entry[2], "year": entry[3], "engine": entry[0]})
	library._assemble(versions)
	var made := library.games.map(func(game): return [game.id, game.versions.size()])
	same(made.slice(0, 4), [
		["terminator2judgmentday-1991", 2], ["arcade-terminator2judgmentday-1991-williams", 2],
		["judgedredd-1993", 1], ["arcade-judgedredd-1993-williams", 1]], "tables keep their ids, and video games get their own")
	same(made.slice(4).map(func(game): return game[1]), [1, 1, 1, 1, 1, 1], "every other title is one entry")
	var ids := {}
	for game in library.games:
		ids[game.id] = true
	same(ids.size(), 10, "no id twice")
	library._assemble([{"system": "MAME", "title": "Xevious", "maker": "Namco", "year": 1982, "engine": "MAME"}])
	library._assemble([{"system": "VPX", "title": "Xevious", "maker": "Namco", "year": 1982, "engine": "VPX"}])
	library._assemble([{"system": "MAME", "title": "Solo", "maker": "Sega", "year": 1981, "engine": "MAME"}])
	library._assemble([{"system": "MAME", "title": "Solo", "maker": "Atari", "year": 1981, "engine": "MAME"}])
	library._assemble([{"system": "VPX", "title": "Solo", "maker": "Atari", "year": 1981, "engine": "VPX"}])
	same(library.games.slice(-5).map(func(game): return game.id), ["arcade-xevious-1982-namco", "xevious-1982", "arcade-solo-1981-stern", "arcade-solo-1981-atari", "solo-1981"], "three of one name")
	library._assemble([{"system": "Mame", "title": "Pole Position", "maker": "Williams", "year": 1982, "engine": "MAME"}])
	library._assemble([{"system": "VPX", "title": "Pole Position", "maker": "Williams", "year": 1982, "engine": "VPX"}])
	library._assemble([{"system": "Arcade", "title": "Tapper", "maker": "Bally", "year": 1983, "engine": "MAME"}])
	library._assemble([{"system": "VPX", "title": "Tapper", "maker": "Bally", "year": 1983, "engine": "VPX"}])
	same(library.games.slice(-4).map(func(game): return game.versions.size()), [1, 1, 1, 1], "the name of the system may be written in any case")
	var titles := Titles.new()
	same([titles.key("Fish Tales"), titles.key("Pokémon & The Ball"), titles.key("Žižkov")], ["fishtales", "pokemonball", "ikov"], "Latin titles keep their keys, and with them favourites and pictures")
	var pair := Library.new()
	var old := {"system": "MAME", "title": "Xevious", "maker": "Namco", "year": 1982}
	var table := old.merged({"system": "VPX"}, true)
	for makers in [["", "Namco", "Sega"], ["Sega", "Namco", ""]]:
		var mixed := Library.new()
		mixed._assemble([old.merged({"maker": makers[0]}, true), old.merged({"maker": makers[1]}, true), old.merged({"maker": makers[2]}, true)])
		same(mixed.games.size(), 3, "an unknown maker never joins two different makers")
		var unique_ids := mixed.games.map(func(game): return game.favourite_id)
		unique_ids.sort()
		same(unique_ids, ["arcade-xevious-1982-", "arcade-xevious-1982-namco", "arcade-xevious-1982-stern"], "names and order are independent")
	var first := Library.new()
	first._assemble([old.merged({"maker": ""}, true), old])
	same([first.games.size(), first.games[0].favourite_id], [1, "arcade-xevious-1982-namco"], "one possible maker keeps the known identity")
	pair._assemble([old])
	var path := folder.path_join("legacy.cfg")
	_write("legacy.cfg", "[favourites]\nxevious-1982=true\n")
	Store.new(path).apply(pair.games)
	check(pair.games[0].favourite, "migrate unambiguous arcade favourite")
	var reversed := Library.new()
	reversed._assemble([table])
	reversed._assemble([old])
	Store.new(path).apply(reversed.games)
	same([reversed.games[0].favourite, reversed.games[1].favourite], [false, true], "adding pinball cannot transfer arcade favourite")
	pair._assemble([table])
	same([pair.games[0].id, pair.games[1].id], [reversed.games[1].id, reversed.games[0].id], "order independent identities")
	_write("ambiguous.cfg", "[favourites]\nxevious-1982=true\n")
	pair.games[0].favourite = false
	Store.new(folder.path_join("ambiguous.cfg")).apply(pair.games)
	check(not pair.games.any(func(g): return g.favourite), "ambiguous override stays unassigned")
	# The picture of one must not stand in for the other.
	_write_bytes("Media/VPX/Table Images/Terminator 2 (Williams 1991).png", Image.create_empty(40, 60, false, Image.FORMAT_RGB8).save_png_to_buffer())
	var media := Media.new(folder, titles)
	media.scan()
	for want in [["Pinball FX3", true], ["MAME", false]]:
		var game := Game.new()
		game.title = "Terminator 2"
		game.year = 1991
		game.maker = "Midway"
		game.versions.append({"system": want[0], "file": "none", "description": "none"})
		same(media.find(game, "table") != "", want[1], "a table's picture for " + want[0])
	DirAccess.remove_absolute(folder.path_join("Media/VPX/Table Images/Terminator 2 (Williams 1991).png"))


func _arcade() -> void:
	_write("arcade/Config/PinballX.ini", "[System_3]\nName=AdvanceMAME\nEnabled=True\n[System_18]\nName=Arcade\nEnabled=True\n")
	for system in ["AdvanceMAME", "Arcade"]:
		_write("arcade/Databases/%s/%s.xml" % [system, system], _entry("arkanoid", "Arkanoid (Taito 1986)", "Taito", "1986"))
	var library := Library.new()
	library.open(folder.path_join("arcade"), "")
	same(library.games.size(), 1, "one game in two MAMEs")
	same(library.games[0].versions.map(func(version): return version.system), ["Arcade", "AdvanceMAME"], "the newer list leads")
	same([library.games[0].kind, library.games[0].versions[0].engine], ["arcade game", "MAME"], "an arcade game")


func _open() -> Library:
	var library := Library.new()
	library.open(folder, "")
	return library


func _game(library: Library, title: String) -> Game:
	for game in library.games:
		if game.title == title:
			return game
	return null


func _ratings() -> void:
	_write("rated/Config/PinballX.ini", "[VisualPinball]\nEnabled=True\n")
	_write("rated/Databases/Visual Pinball/Visual Pinball.xml",
		_entry("A", "The Ace (Bally 1993)", "", "", "<rating>2</rating>")
		+ _entry("B", "Bee (Williams 1990)", "", "", "<rating>4</rating>")
		+ _entry("C", "Cat (Gottlieb 1975)", "", "", "<rating>3</rating>")
		+ _entry("C2", "Cat (Gottlieb 1975)", "", "", "<rating>5</rating>")
		+ _entry("D", "Dog (Stern 2014)", "", "", "<rating>-2</rating>")
		+ _entry("E", "Eel (Stern 2014)", "", "", "<rating>6</rating>")
		+ _entry("F", "Fox (Stern 2014)", "", "", "<rating>0</rating>")
		+ _entry("G", "Goat (Williams 1992)", "", "", "<rating>5</rating>"))
	_write("rated/Databases/IPDB List.txt",
		"Ace|||Midway|||1993|||SS|||123|||7\r\nBee|||Bally|||1990|||SS|||456|||8.1\n"
		+ "Dog|||Stern|||2013|||SS|||789|||9\nDog|||Zen Studios|||2014|||SS|||790|||9\n"
		+ "Eel|||Stern|||2014|||SS|||791|||11\nFox|||Stern|||2014|||SS|||792|||7\n"
		+ "Fox|||Stern|||2014|||SS|||793|||8\nbad row\n")
	_write("extra.txt", "Ace|||Bally|||1993|||SS|||123|||8.4\n")
	var library := Library.new()
	library.open(folder.path_join("rated"), folder.path_join("extra.txt"))
	same(_game(library, "The Ace").rating_text(), "IPDB 8.4/10", "more precise IPDB score for the same machine")
	same(_game(library, "Bee").rating_text(), "IPDB 8.1/10", "IPDB precedes local stars")
	same(_game(library, "Cat").rating_text(), "PinballX 8.0/10", "mean of rated versions on a ten-point scale")
	for title in ["Dog", "Eel", "Fox"]:
		same(_game(library, title).rating_text(), "", "no mismatched, out-of-range or ambiguous rating for " + title)
	var original := library.games.duplicate()
	var sections := Views.arrange(Views.RATINGS, library.games)
	same(sections.map(func(s): return s.name), ["8–8.9", "PinballX stars", "Unrated"], "ratings skip empty bands")
	same(sections[0].games.map(func(g): return g.title), ["The Ace", "Bee"], "highest decimal rating first")
	same(sections[1].games.map(func(g): return g.title), ["Goat", "Cat"], "one person's stars come after all IPDB scores")
	same(sections[-1].games.map(func(g): return g.title), ["Dog", "Eel", "Fox"], "unrated remain alphabetical")
	same(library.games, original, "ranking leaves the library in order")
	library.open(folder.path_join("rated"), "")
	same(_game(library, "The Ace").rating_text(), "IPDB 7.0/10", "PinballX list alone")


func _views() -> void:
	var library := _open()
	for view in Views.ARCADE:
		var seen := {}
		var twice := 0
		for section in Views.arrange(view, library.games):
			check(not section.games.is_empty(), "no empty sections in %s" % Views.NAMES[view])
			for game in section.games:
				twice += int(game in seen)
				seen[game] = true
		same(seen.size(), library.games.size(), "all tables in %s" % Views.NAMES[view])
		same(twice, 2 if view == Views.MINE else 0, "favourite and arcade shortcuts in %s" % Views.NAMES[view])
	var names := Views.arrange(Views.MINE, library.games).map(func(s): return s.name)
	same(names, ["Favourites", "Recently played", "Never played", "Arcade games"], "sections of My tables")
	var arcade := _game(library, "1942")
	var second := Game.new()
	second.title = "Zigzag"
	second.kind = "arcade game"
	var sample := library.games.duplicate()
	sample.append(second)
	var mixed := Views.arrange(Views.MINE, sample)
	same(mixed[-1].games, [arcade, second], "same arcade machines in library order")
	check(arcade in mixed[-2].games, "arcade games keep their history section")
	for only in [library.games.filter(func(g): return g == arcade), library.games.filter(func(g): return g != arcade)]:
		check(Views.arrange(Views.MINE, only).all(func(s): return s.name != Views.ARCADE_SHORTCUT), "no redundant arcade shortcut")
	same(Views.arrange(Views.DECADES, library.games)[0].name, "1960s", "oldest first")
	same(Views.arrange(Views.DECADES, library.games)[-1].name, "Unknown", "no year last")
	same(Views.arrange(Views.MAKERS, library.games).map(func(s): return s.name), ["Gottlieb", "Others"], "small makers together")


func _moving() -> void:
	var wall := Wall.new()
	wall.size = Vector2(1080, 1552)
	var games: Array[Game] = []
	for i in 10:
		games.append(Game.new())
	wall.fill([{"name": "a", "games": games.slice(0, 6)}, {"name": "b", "games": games.slice(6)}])
	# Rows: 0-3, 4-5, 6-9.
	check(not wall.step(-1, false) and wall.index == 0, "holding stops at the start")
	check(wall.step(-1, true) and wall.index == 9, "a press goes round")
	check(wall.step(1, true) and wall.index == 0, "and back")
	wall.select(3)
	check(not wall.slide(1), "the trackball stays in the row")
	check(wall.step(1, false) and wall.index == 4, "the spinner goes on in the next row")
	check(wall.step(-1, false) and wall.index == 3, "and back to the end of the row before")
	wall.select(5)
	check(wall.step(1, false) and wall.index == 6, "from a short row into the next section")
	check(wall.step(-1, false) and wall.index == 5, "and back into the section before")
	wall.select(9)
	check(not wall.step(1, false) and wall.index == 9, "it stops at the last table")
	wall.select(3)
	check(wall.climb(1) and wall.index == 5, "down to the nearest of a short row")
	check(wall.climb(1) and wall.index == 7, "down into the next section")
	check(not wall.climb(1), "nothing below")
	check(wall.climb(-1) and wall.index == 5, "up")
	check(wall.jump(1) and wall.index == 6, "next section")
	check(wall.jump(1) and wall.index == 0, "sections go round")
	check(wall.jump(-1) and wall.index == 6, "previous section")
	wall.step(40, false)
	same(wall.index, 9, "long steps stop at the end")
	same(wall.place(), Vector2i(4, 4), "place in its section")
	wall.select(1)
	same(wall.place(), Vector2i(2, 6), "place in the first section")
	for at in 10:
		wall.select(at)
		wall.settle()
		var box := wall.lit_rect()
		check(box.position.y >= 0 and box.end.y <= wall.size.y - Wall.COVERED and box.position.x >= 0 and box.end.x <= 1080, "lit table %d is fully visible" % at)
	wall.fill([{"name": "many", "games": games + games + games}, {"name": "last", "games": games}])
	wall.select(0)
	wall.settle()
	wall.jump(1)
	var screen := Rect2(Vector2.ZERO, wall.size)
	check(screen.encloses(wall.lit_rect()), "a distant section is visible at once")
	wall.select(wall.cells.size() - 1)
	wall.settle()
	check(screen.grow_side(SIDE_BOTTOM, -Wall.COVERED).encloses(wall.lit_rect().grow(5)), "the last table's frame clears the apron")
	wall.step(1, true)
	check(screen.encloses(wall.lit_rect()), "wrapping back to the start skips the intervening rows")
	var collection: Array[Game] = []
	for i in 5000:
		var game := Game.new()
		game.id = str(i)
		game.letter = "A"
		collection.append(game)
	wall.fill(Views.arrange(Views.LETTERS, collection))
	wall.select(4999)
	check(not wall.jump(1) and not wall.jump(-1), "one section never moves on Tilt")
	same([wall.current().id, wall.place()], ["4999", Vector2i(5000, 5000)], "five thousand entries keep their exact place")
	for at in [0, 4, 2368, 4996]:
		var edge: float = wall.cells[at].rect.position.y
		same(wall._cell_y.bsearch(edge), at, "seek includes the entire first row")
		same(wall._cell_y.bsearch(edge, false), at + 4, "seek includes the entire last row")
	wall.fill([{"name": "a", "games": games.slice(0, 5)}, {"name": "b", "games": games.slice(5)}])
	same(wall._cell_y.size(), 10, "refill discards old tile positions")
	same(wall._heading_y.size(), 2, "one entry per new heading")
	same(wall._cell_y.bsearch(wall._heading_y[1]), 5, "seek past a partial row")
	wall.fill([])
	check(wall._cell_y.is_empty() and wall._heading_y.is_empty(), "empty wall clears both indexes")
	same(wall.place(), Vector2i.ZERO, "no place on an empty wall")
	check(wall.current() == null and not wall.step(1, true) and not wall.climb(1) and not wall.jump(1), "empty wall")
	# find() uses the game-to-cells dictionary built by fill().
	wall.fill([{"name": "a", "games": games.slice(0, 6)}, {"name": "b", "games": games.slice(6)}])
	same(wall.find(games[0]), 0, "find finds the first cell of a game")
	same(wall.find(games[9]), 9, "find finds the last cell of a game")
	same(wall.find(games[3], 0), 3, "find within a section")
	same(wall.find(games[3], 1), -1, "find in the wrong section misses")
	same(wall.find(Game.new()), -1, "find misses a game not on the wall")
	# A game in two sections is found in both.
	var shared := Game.new()
	wall.fill([{"name": "a", "games": [shared]}, {"name": "b", "games": [shared]}])
	same(wall.find(shared), 0, "find returns the first occurrence")
	same(wall.find(shared, 1), 1, "find returns the occurrence in the named section")
	wall.free()


func _section_strip() -> void:
	var strip := Console.new()
	strip.size = Vector2(App.SIZE.x, App.CONSOLE)
	var alphabet := PackedStringArray(["0–9"])
	for letter in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
		alphabet.append(letter)
	for names in [PackedStringArray(), alphabet.slice(0, 1), alphabet.slice(0, 2), alphabet,
			PackedStringArray(["Favourites", "Recently played", "Played earlier", "Never played"])]:
		strip.show_sections(names)
		strip.show_table(null, 0, Vector2i(1, 1))
		same(strip.index.is_empty(), names.is_empty(), "zero sections clear the index")
		for i in names.size():
			strip.show_table(null, i, Vector2i(1000, 5000))
			var panel := strip.index
			same(panel.jump, names.size() > 1, "Tilt availability")
			if panel.jump and panel.plate.size.x == 416:
				var want_before: String = "" if names.size() == 2 else names[i - 1]
				same([panel.before, panel.next], [want_before, names[(i + 1) % names.size()]], "Tilt destinations wrap")
			same([panel.label, panel.count], [names[i], "1,000 of 5,000"], "position is local to the section")
			check(Look.width(Look.SEMIBOLD, panel.label, panel.label_size) <= panel.label_room and Look.width(Look.SEMIBOLD, panel.count, panel.count_size) <= panel.count_room, "label and count clear one another")
	strip.show_sections(PackedStringArray(["É".repeat(100), "Next"]))
	strip.show_table(null, 0, Vector2i(5000, 5000))
	check(strip.index.plate.size.x == 800 and strip.index.label.ends_with("…") and not strip.index.next and not strip.index.before, "long section expands first")
	strip.show_table(null, 1, Vector2i(1, 2))
	check(not strip.index.before and not strip.index.next and strip.index.jump, "long neighbour hides both previews only")
	strip.free()
	_note_overlap()


## The preparation note beside a wrapped title must clear the second row
## horizontally, measured with the shipped fonts at both favourite positions
## and in scanning mode.
func _note_overlap() -> void:
	const SCREEN := 1080.0
	const MARGIN := 28.0
	const NOTE := "Pictures 100%"
	# Short second row: note clears at both favourite positions, both fonts.
	for favourite in [false, true]:
		var left := MARGIN + (60.0 if favourite else 0.0)
		for font in [Look.BOLD, Look.SEMIBOLD]:
			check(Console._note_clears_row(font, "Fi", 40, left, NOTE, SCREEN), "short row clears: favourite=%s bold=%s" % [favourite, font == Look.BOLD])
	# Very long second row (wide enough to reach the note): suppressed.
	var long_row := "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"
	for favourite in [false, true]:
		var left := MARGIN + (60.0 if favourite else 0.0)
		for font in [Look.BOLD, Look.SEMIBOLD]:
			check(not Console._note_clears_row(font, long_row, 40, left, NOTE, SCREEN), "long row suppresses note: favourite=%s bold=%s" % [favourite, font == Look.BOLD])
	# Boundary: find strings just above and below the clearance threshold.
	var note_width := Look.width(Look.MEDIUM, NOTE, 38)
	var note_left := SCREEN - MARGIN - note_width
	var threshold_width := note_left - MARGIN - 12.0
	var above := ""
	var below := ""
	for n in range(1, 200):
		var candidate := "A".repeat(n)
		var w := Look.width(Look.BOLD, candidate, 40)
		if w > threshold_width and above.is_empty():
			above = candidate
		if w <= threshold_width:
			below = candidate
	check(not above.is_empty() and not below.is_empty(), "found boundary strings")
	check(not Console._note_clears_row(Look.BOLD, above, 40, MARGIN, NOTE, SCREEN), "row above threshold suppresses note")
	check(Console._note_clears_row(Look.BOLD, below, 40, MARGIN, NOTE, SCREEN), "row below threshold clears note")
	# Favourite position shifts the row right by 60px, reducing clearance.
	# A row that clears at the standard position may not clear at favourite.
	var fav_left := MARGIN + 60.0
	var fav_threshold := note_left - fav_left - 12.0
	var fav_above := ""
	var fav_below := ""
	for n in range(1, 200):
		var candidate := "A".repeat(n)
		var w := Look.width(Look.BOLD, candidate, 40)
		if w > fav_threshold and fav_above.is_empty():
			fav_above = candidate
		if w <= fav_threshold:
			fav_below = candidate
	if not fav_above.is_empty() and not fav_below.is_empty():
		check(not Console._note_clears_row(Look.BOLD, fav_above, 40, fav_left, NOTE, SCREEN), "favourite: row above threshold suppresses")
		check(Console._note_clears_row(Look.BOLD, fav_below, 40, fav_left, NOTE, SCREEN), "favourite: row below threshold clears")


func _turning() -> void:
	var item := Control.new()
	var points := func() -> Array:
		var turn := item.get_transform()
		return [Vector2(540, 0), Vector2(540, 1920), Vector2(1080, 960)].map(func(p): return (turn * p).round())
	Main.place(item, Vector2(1920, 1080))
	same(points.call(), [Vector2(0, 540), Vector2(1920, 540), Vector2(960, 0)], "top at the left edge, player at the right")
	Main.place(item, Vector2(1080, 1920))
	same(points.call(), [Vector2(540, 0), Vector2(540, 1920), Vector2(1080, 960)], "upright screen")
	Main.place(item, Vector2(3840, 2160))
	same(points.call(), [Vector2(0, 1080), Vector2(3840, 1080), Vector2(1920, 0)], "larger screen")
	item.free()


func _pictures() -> void:
	_art_cache()
	_spoiled_rebuild()
	var wide := Image.create_empty(192, 108, false, Image.FORMAT_RGBA8)
	wide.fill(Color.RED)
	wide.fill_rect(Rect2i(182, 0, 10, 108), Color.BLUE)
	var up := Pictures.upright(wide)
	same(up.get_size(), Vector2i(108, 192), "turned upright")
	check(up.get_pixel(50, 2).b > 0.9, "the right edge becomes the top")
	var square := Image.create_empty(80, 72, false, Image.FORMAT_RGBA8)
	same(Pictures.upright(square).get_size(), Vector2i(80, 72), "handheld pictures stay")
	same(Pictures.cover(up, Pictures.TILE).get_size(), Pictures.TILE, "tile size")
	same(Pictures.contain(up, Vector2i(54, 400)).get_size(), Vector2i(54, 96), "fits inside")
	same(Pictures.contain(up, Vector2i(500, 500)).get_size(), Vector2i(108, 192), "no enlarging")
	var logo := Image.create_empty(100, 100, false, Image.FORMAT_RGBA8)
	logo.fill_rect(Rect2i(20, 40, 50, 10), Color(0.05, 0.05, 0.05))
	same(Pictures.trimmed(logo).get_size(), Vector2i(50, 10), "transparent margin")
	check(Pictures.brightness(logo) < 0.2, "dark logo")
	same(Pictures.edged(Pictures.trimmed(logo), 2).get_size(), Vector2i(54, 14), "light edge")
	var barred := Image.create_empty(192, 192, false, Image.FORMAT_RGBA8)
	barred.fill(Color.BLACK)
	barred.fill_rect(Rect2i(0, 48, 192, 96), Color.WHITE)
	var cut := Pictures.without_bars(barred)
	check(cut.get_width() == 192 and absi(cut.get_height() - 96) <= 4, "black bars: %s" % cut.get_size())
	same(Look.number(8000000), "8,000,000", "large number")
	same(Look.number(12), "12", "small number")
	same(Glass._joined(PackedStringArray(["A", "B", "C"])), "A, B and C", "list of names")
	_brightness()
	_programs_fit()
	_problems_fit()
	_contrast()


func _art_cache() -> void:
	var art := Art.new()
	var pixel := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	var first := Game.new()
	first.id = "first"
	var put := func(id: String, kind: String):
		art._take({"name": id + Art.FILES[kind], "image": pixel, "trait": 1.2, "shadow": pixel})
	put.call(Prepare.file_id(first), "tile")
	put.call("old", "mark")
	for i in Art.KEEP_SMALL - 2:
		put.call(str(i), "tile")
	check(art.texture(first, "tile") != null, "touch a tile before eviction")
	put.call("extra", "detail")
	check(art.texture(first, "tile") != null and art._small.size() == Art.KEEP_SMALL, "visible tile stays in the bounded cache")
	for cache in [art._ready_ones, art._traits, art._shadows]:
		check("old.mark.webp" not in cache, "evicted logo leaves no texture or metadata")
	for i in Art.KEEP + 1:
		put.call(str(i), "glass")
	same(art._ready_ones.size(), Art.KEEP_SMALL + Art.KEEP, "separate cache for large artwork")
	check("0.glass.jpg" not in art._ready_ones, "oldest large image drops out")
	for i in Art.KEEP_SMALL:
		put.call("new%d" % i, "tile")
	check(art.texture(first, "tile") == null and art._waiting.size() == 1, "evicted tile can be requested again")
	art.folder = folder.path_join("empty-cache")
	for i in Art.AT_ONCE - 1:
		var game := Game.new()
		game.id = str(i)
		art.texture(game, "tile")
	art._process(0.0)
	for task in art._loading.values():
		while not WorkerThreadPool.is_task_completed(task):
			OS.delay_msec(1)
	art._process(0.0)
	check(art.texture(first, "tile") == null and art._waiting.is_empty(), "a finished read awaiting delivery is never requeued")
	art._process(0.0)
	check(art._loading.is_empty() and art._loaded.is_empty(), "all decoded work drains")
	art.free()

	var spoil := Art.new()
	spoil.folder = folder.path_join("empty-cache")
	var damaged := Game.new()
	damaged.id = "damaged"
	var file := Prepare.file_id(damaged) + ".tile.jpg"
	_write_bytes("empty-cache/" + file, "not a picture".to_utf8_buffer())
	var heard: Array[String] = []
	spoil.spoiled.connect(func(name: String): heard.append(name))
	spoil.texture(damaged, "tile")
	spoil._process(0.0)
	for task in spoil._loading.values():
		while not WorkerThreadPool.is_task_completed(task):
			OS.delay_msec(1)
	spoil._process(0.0)
	spoil._process(0.0)
	check(FileAccess.file_exists(folder.path_join("empty-cache").path_join(file)), "an undecodable generated picture is preserved")
	spoil.forget_missing()
	spoil.texture(damaged, "tile")
	_drain_art(spoil)
	same(heard, [file], "the same damaged picture is not reported forever")
	var glass_file := Prepare.file_id(damaged) + ".glass.jpg"
	_write_bytes("empty-cache/" + glass_file, "not a picture".to_utf8_buffer())
	spoil.texture(damaged, "detail")
	spoil._process(0.0)
	for task in spoil._loading.values():
		while not WorkerThreadPool.is_task_completed(task):
			OS.delay_msec(1)
	spoil._process(0.0)
	spoil._process(0.0)
	check(FileAccess.file_exists(folder.path_join("empty-cache").path_join(glass_file)), "a spoiled backglass behind a detail is preserved")
	same(heard, [file, glass_file], "the exact spoiled pictures are reported")
	check(Prepare.output_name(file), "generated picture name")
	check(not Prepare.output_name("family.full.jpg") and not Prepare.output_name("0123456789abcdef.copy.tile.jpg"), "nearby personal names stay out")
	spoil.free()


func _drain_art(art: Art) -> void:
	art._process(0.0)
	for task in art._loading.values():
		while not WorkerThreadPool.is_task_completed(task):
			OS.delay_msec(1)
	art._process(0.0)
	art._process(0.0)


## A spoiled cache file survives offline scans and is replaced only when its source can be read.
func _spoiled_rebuild() -> void:
	var library := _open()
	var game := _game(library, "Gold Strike")
	var id := Prepare.file_id(game)
	var key := id + "/table"
	var tile := id + ".tile.jpg"
	var source_path := "regenerate/Media/Future Pinball/Table Images/Gold Strike (Gottlieb 1975).png"
	var picture := Image.create_empty(320, 180, false, Image.FORMAT_RGB8)
	picture.fill(Color.GREEN)
	_write_bytes(source_path, picture.save_png_to_buffer())
	var source := folder.path_join(source_path)
	_write_bytes("regenerate-cache/" + id + ".full.jpg", picture.save_jpg_to_buffer())
	_write("regenerate-cache/" + tile, "not a picture")
	var stamp := "%s|%d|%d" % [source, FileAccess.get_modified_time(source), FileAccess.get_size(source)]
	var pictures := {}
	pictures[key] = "ready"
	pictures[key + ".from"] = stamp
	_write("regenerate-cache/index.json", JSON.stringify({"recipe": Prepare.RECIPE, "pictures": pictures}))
	var root := folder.path_join("regenerate")
	var media_folder := root.path_join("Media")
	var away := root.path_join("Media-away")
	DirAccess.rename_absolute(media_folder, away)
	var cache := folder.path_join("regenerate-cache")
	var prepare := Prepare.new(cache, Media.new(root, library.titles))
	var art := Art.new()
	art.folder = cache
	var heard: Array[String] = []
	art.spoiled.connect(func(file: String): heard.append(file); prepare.suspect(file))
	art.texture(game, "tile")
	_drain_art(art)
	same(heard, [tile], "the spoiled cache file is reported")
	same(prepare.plan([game]), 0, "offline media does not rebuild it")
	same(FileAccess.get_file_as_string(cache.path_join(tile)), "not a picture", "offline media preserves the cache file")
	DirAccess.rename_absolute(away, media_folder)
	same(prepare.plan([game]), 1, "an available source rebuilds it")
	prepare.start()
	while not prepare.poll():
		OS.delay_msec(5)
	var rebuilt := Image.load_from_file(cache.path_join(tile))
	check(rebuilt != null and rebuilt.get_size() == Pictures.TILE, "the spoiled tile is regenerated")
	prepare.suspect(tile)
	same(prepare.plan([game]), 0, "a late report from before the rebuild does not replan")
	check(not prepare._suspected(tile), "the late report is cleared by the valid replacement")
	_write(source_path, "the source is broken now")
	same(prepare.plan([game]), 1, "a changed damaged source is tried once")
	prepare.start()
	while not prepare.poll():
		OS.delay_msec(5)
	check(Image.load_from_file(cache.path_join(tile)) != null, "the failed replacement keeps the last good tile")
	same(prepare._index.get(key), "failed", "the failed replacement is still reported in the index")
	same(prepare.plan([game]), 0, "and does not rebuild forever")
	# A source that is whole but black is no damage: the table has no picture any more.
	picture.fill(Color.BLACK)
	_write_bytes(source_path, picture.save_png_to_buffer())
	same(prepare.plan([game]), 1, "a source that turned black is read")
	prepare.start()
	while not prepare.poll():
		OS.delay_msec(5)
	same([prepare._index.get(key), prepare.has(game, "table")], ["blank", false], "and is no picture")
	check(not FileAccess.file_exists(cache.path_join(tile)) and not FileAccess.file_exists(cache.path_join(id + ".full.jpg")), "so the picture from before goes")
	art.free()


func _brightness() -> void:
	# Blank check on already-flattened RGB images. The full production path
	# (RGBA source through Prepare._make) is covered by _blank_pipeline().
	var black := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	black.fill(Color.BLACK)
	check(Pictures.is_blank(black), "opaque black is blank")
	var white := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	white.fill(Color.WHITE)
	check(not Pictures.is_blank(white), "opaque white is not blank")
	var photo := Image.create_empty(120, 180, false, Image.FORMAT_RGB8)
	photo.fill(Color(0.18, 0.18, 0.18))
	check(is_equal_approx(Pictures.exposure(photo), Pictures.BRIGHTEST), "a dark photograph is brightened, up to a limit")
	photo.fill(Color(0.6, 0.6, 0.6))
	same(Pictures.exposure(photo), 1.0, "a bright one stays")
	photo.fill(Color(0.1, 0.1, 0.1))
	photo.fill_rect(Rect2i(0, 0, 120, 30), Color(0.9, 0.9, 0.9))
	check(Pictures.exposure(photo, 0.95) < 1.1, "bright artwork on black is not overexposed")
	photo.fill(Color.BLACK)
	check(Pictures.exposure(photo) <= Pictures.BRIGHTEST, "a black picture")
	var logo := Image.create_empty(100, 60, false, Image.FORMAT_RGBA8)
	logo.fill_rect(Rect2i(10, 10, 80, 40), Color.WHITE)
	logo.fill_rect(Rect2i(10, 10, 80, 20), Color(0.1, 0.3, 0.9))
	var panel := Pictures.panel(logo)
	check(panel.b > panel.r and panel.get_luminance() < 0.2, "a dark panel in the colour of the logo: %s" % panel)
	check(Pictures.panel(Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)).a == 0.0, "an empty logo has no colour")


## WCAG 2.2: 4.5 for text, 3 for the edges of controls.
func _contrast() -> void:
	var light := func(color: Color) -> float: return color.srgb_to_linear().get_luminance()
	var ratio := func(a: Color, b: Color) -> float:
		var pair := [light.call(a) + 0.05, light.call(b) + 0.05]
		return pair.max() / pair.min()
	for night in [false, true]:
		Look.set_night(night)
		for pair in [
			["letters on enamel", Look.letters, Look.enamel, 7.0], ["letters on a card", Look.letters, Look.card, 7.0],
			["facts on enamel", Look.faint, Look.enamel, 4.5], ["arrows on enamel", Look.red, Look.enamel, 4.5],
			["a button's name", Look.key_letters, Look.key_fill, 7.0], ["a button on enamel", Look.key_fill, Look.enamel, 3.0],
			["you are here", Color.WHITE, Look.here, 4.5], ["its plate on enamel", Look.here, Look.enamel, 3.0],
			["what Start will do", Look.INK, Look.FILL, 7.0], ["a note", Look.note_ink, Look.note_paper, 4.5],
			["a note card on enamel", Look.note_paper, Look.enamel, 1.3],
			["lit words", Look.LIT, Look.BACK, 7.0], ["words beside them", Look.QUIET, Look.BACK, 7.0], ["reels", Look.INK, Look.DRUM, 7.0],
		]:
			var got: float = ratio.call(pair[1], pair[2])
			check(got >= pair[3], "%s, %s: %.1f to 1" % [pair[0], "night" if night else "day", got])
	Look.set_night(false)


## Every message has to be read on the open table, above its buttons.
func _problems_fit() -> void:
	for room in [75, 180, 420, 900]:
		var size := Look.fitted(Look.BOLD, "The Addams Family", room, 84, 18)
		check(size == 18 or Look.width(Look.BOLD, "The Addams Family", size) <= room, "fitted text stays in bounds")
		check(size == 84 or Look.width(Look.BOLD, "The Addams Family", size + 1) > room, "fitted text uses the room")
	var long_name := "Farside Speedway and the Lost Machines of the Northern Coast Special Edition"
	check(not Large.IMAGE.intersects(Large.TITLE), "large print art and title do not overlap")
	check(Large.IMAGE.end.y <= 420 and Large.TITLE.end.y <= 420, "large print art and title stay in the top area")
	var title := Look.layout(Look.BOLD, long_name, Large.TITLE.size, 132, 64, 4)
	check(title.rows.size() <= 4 and title.pitch * title.rows.size() <= Large.TITLE.size.y, "long large-print title fits beside the art")
	for bounds in [[Vector2(1740, 1080), 260, 90], [Vector2(960, 800), 144, 64]]:
		var fit := Look.layout(Look.lamp(), long_name, bounds[0], bounds[1], bounds[2], 5)
		check(fit.rows[-1].ends_with("Edition") and fit.pitch * fit.rows.size() <= bounds[0].y, "fallback retains the last word")
		for row in fit.rows:
			check(Look.width(Look.lamp(), row, fit.size) <= bounds[0].x, "fallback width")
	for word in ["X".repeat(100), "e\u0301".repeat(100)]:
		var rows := Look.wrapped(Look.BOLD, word, 440, 64)
		check("".join(rows) == word and Array(rows).all(func(row): return not row.begins_with("\u0301") and Look.width(Look.BOLD, row, 64) <= 440), "grapheme breaks")
	var two := "PinballX did not open. Press Start to try opening PinballX again, or press Exit to stay here."
	var height := Look.alarm_height(two, 1024)
	check(height == 106 and 130 - (height - 58) + height <= Leave.BUTTONS.position.y - 16, "two rows clear the choices")

	for text in [
		"It failed.", "Visual Pinball X does not close. Restart the PC if it stays on the screen.",
		"Zaccaria Pinball could not be started (Windows error 1223).",
		"Tables can't be started, because a part of Inlane has stopped. Leave and open Inlane again.",
	]:
		var set_ := Look.problem_rows(text, 1000.0, 42, 2)
		same(" ".join(set_.rows), text, "nothing is missing")
		check(set_.rows.size() <= 2 and set_.size >= 34, "readable: %d rows in %d" % [set_.rows.size(), set_.size])
		for row in set_.rows:
			check(Look.width(Look.SEMIBOLD, row, set_.size) <= 1000.0 - set_.indent, "fits: " + row)
	var path := Look.problem_rows("The table file is missing: C:\\Tables\\" + "long".repeat(18) + ".vpx", 1000.0, 42, 3)
	check(Array(path.rows).all(func(row): return Look.width(Look.SEMIBOLD, row, path.size) <= 1000.0 - path.indent), "a long file name fits too")


func _programs_fit() -> void:
	var all := PackedStringArray(["Visual Pinball X", "Visual Pinball 9", "Pinball Arcade", "Pinball FX3", "Future Pinball", "Zaccaria Pinball"])
	for room in [1080.0, 1740.0]:
		for count in range(1, all.size() + 1):
			var names := all.slice(0, count)
			var programs := Glass._programs(names, room)
			var what := "%d programs in %d" % [count, room]
			var plain := " ".join(programs.rows).replace(Look.TIED, " ")
			same(plain, "On this cabinet in " + Glass._joined(names), what + ": nothing is missing")
			check(programs.rows.size() <= 2, what + ": at most two rows")
			for row in programs.rows:
				check(Look.width(Look.MEDIUM, row, programs.size) <= room, what + ": fits")
	same(Glass._programs(all.slice(0, 1), 1080.0).size, 62, "one program is not made smaller")
	var four := Glass._programs(all.slice(0, 4), 1080.0)
	check(four.rows.size() == 2 and four.size >= 56, "four programs stay large: %d" % four.size)
	for name_ in all.slice(0, 4):
		check(Array(four.rows).any(func(row): return name_.replace(" ", Look.TIED) in row), "%s is not split" % name_)


func _preparing() -> void:
	var library := _open()
	var picture := Image.create_empty(320, 180, false, Image.FORMAT_RGB8)
	picture.fill(Color.GREEN)
	_write_bytes("Media/Future Pinball/Table Images/Gold Strike (Gottlieb 1975).png", picture.save_png_to_buffer())
	_write_bytes("Media/Other/Wheel Images/The Addams Family (Bally 1992).png", picture.save_jpg_to_buffer())
	_write("Media/Visual Pinball/Backglass Images/twd.png", "this is not a picture")
	var before := _fingerprint()
	var target := folder.path_join("pictures")
	var prepare := Prepare.new(target, Media.new(folder, library.titles))
	var black := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	_write_bytes("Media/Future Pinball/Backglass Images/Gold Strike.png", black.save_png_to_buffer())
	for name in ["Table 1 (Gottlieb 1966)", "Table 2 (Gottlieb 1971)", "The Walking Dead"]:
		_write("Media/Future Pinball/Table Videos/%s.mp4" % name, "the same film")
	for name in ["Table 4", "Table 4 Classic", "Table 4 Remake"]:
		_write("Media/Future Pinball/Table Videos/%s.mp4" % name, "a film of its own")
	_write("Media/Pinball FX3/Table Videos/BALLY_Addams.mp4", "a film")
	_write_bytes("Media/Pinball FX3/Table Images/BALLY_Addams.png", picture.save_png_to_buffer())
	var media := Media.new(folder, library.titles)
	media.scan()
	same(media.find(_game(library, "Table 1"), "table"), "", "one film for three tables is a stand-in")
	check(media.find(_game(library, "The Addams Family"), "table").ends_with("Table Images/BALLY_Addams.png"), "a picture wins over a film")
	DirAccess.remove_absolute(folder.path_join("Media/Pinball FX3/Table Videos/BALLY_Addams.mp4"))
	DirAccess.remove_absolute(folder.path_join("Media/Pinball FX3/Table Images/BALLY_Addams.png"))
	check(media._own["future pinball/table/film"].has("table 4 classic"), "variants may share a film")
	check(media.find(_game(library, "Table 4"), "table").ends_with("Table 4.mp4"), "a film named by the table title")
	_write_bytes("pictures/%s.tile.jpg" % Prepare.file_id(_game(library, "Table 1")), picture.save_jpg_to_buffer())
	_write("pictures/0123456789abcdef.mark.webp", "left over")
	var personal := ["family.full.jpg", "0123456789abcdef.copy.tile.jpg", "notacacheentry00.logo.webp",
		"0123456789abcde.glass.jpg", "0123456789abcdef.jpg"]
	for file in personal:
		_write("pictures/" + file, "keep me")
	_write("pictures/notes.txt", "not ours")
	var legacy := ["frame0.png", "frame1.png", "frame2.png", "frame3.png", "look0-01.jpg", "look0-14.jpg", "look1-01.jpg", "look2-07.jpg", "look3-14.jpg"]
	for file in legacy:
		_write("pictures/" + file, "not ours")
	var near := ["frame4.png", "look0-00.jpg", "look0-15.jpg", "look0-01.png"]
	for file in near:
		_write("pictures/" + file, "not ours")
	same(prepare.plan(library.games), 5, "pictures to prepare")
	check(not FileAccess.file_exists(target.path_join("0123456789abcdef.mark.webp")), "pictures of unknown tables go")
	for file in legacy:
		same(FileAccess.get_file_as_string(target.path_join(file)), "not ours", "legacy scratch-looking file %s stays" % file)
	for file in near:
		same(FileAccess.get_file_as_string(target.path_join(file)), "not ours", "similar file %s stays" % file)
	check(FileAccess.file_exists(target.path_join("notes.txt")), "other files stay")
	for file in personal:
		same(FileAccess.get_file_as_string(target.path_join(file)), "keep me", "unrelated picture survives cleanup")
	prepare.start()
	while not prepare.poll():
		OS.delay_msec(5)
	check(prepare.has(_game(library, "Gold Strike"), "table"), "picture found by description")
	check(prepare.has(_game(library, "The Addams Family"), "logo"), "logo borrowed, with a wrong file ending")
	same(prepare.problems.size(), 2, "damaged picture reported")
	check(not prepare.has(_game(library, "Gold Strike"), "glass"), "a black picture is no picture")
	check(not FileAccess.file_exists(target.path_join(Prepare.file_id(_game(library, "Table 1")) + ".tile.jpg")), "pictures of tables without a source are cleared away")
	var base := target.path_join(Prepare.file_id(_game(library, "Gold Strike")))
	same(Image.load_from_file(base + ".tile.jpg").get_size(), Pictures.TILE, "tile written")
	var again := Prepare.new(target, Media.new(folder, library.titles))
	same(again.plan(library.games), 0, "nothing to do the second time")
	for file in legacy:
		same(FileAccess.get_file_as_string(target.path_join(file)), "not ours", "with no film work %s still stays" % file)
	DirAccess.remove_absolute(base + ".tile.jpg")
	same(again.plan(library.games), 1, "a lost thumbnail is prepared again")
	again.start()
	while not again.poll():
		OS.delay_msec(5)
	check(FileAccess.file_exists(base + ".tile.jpg"), "lost thumbnail restored")
	_write_bytes("Media/Future Pinball/Table Images/Gold Strike (Gottlieb 1975).png", picture.save_png_to_buffer() + PackedByteArray([0]))
	same(Prepare.new(target, Media.new(folder, library.titles)).plan(library.games), 1, "a changed picture is read again")
	_write_bytes("Media/Future Pinball/Table Images/Gold Strike (Gottlieb 1975).png", picture.save_png_to_buffer())
	_write("scalar/index.json", JSON.stringify({"recipe": Prepare.RECIPE, "pictures": 7}))
	check(Prepare.new(folder.path_join("scalar"), Media.new(folder, library.titles))._index.is_empty(), "a scalar picture index is ignored")
	var cut := Prepare.new(folder.path_join("cut-off"), Media.new(folder, library.titles))
	cut.plan(library.games)
	cut.start()
	while cut._done < 5:
		OS.delay_msec(5)
	cut._saved_at = -Prepare.SAVE_EVERY * 2
	cut.poll()
	same(Prepare.new(folder.path_join("cut-off"), Media.new(folder, library.titles)).plan(library.games), 0, "progress survives a sudden end")
	cut.stop()
	same(_fingerprint(), before, "PinballX's files are untouched")
	var offline := Prepare.new(target, Media.new(folder.path_join("offline"), library.titles))
	same(offline.plan(library.games), 0, "offline media schedules no preparation")
	for file in legacy:
		same(FileAccess.get_file_as_string(target.path_join(file)), "not ours", "offline scan keeps loose file %s" % file)
	check(FileAccess.file_exists(base + ".tile.jpg"), "offline media keeps prepared artwork")
	check(offline._index.get(Prepare.file_id(_game(library, "Gold Strike")) + "/table") == "ready", "offline media keeps the cache index")
	_pausing(library)
	same(Prepare.new(folder.path_join("halt"), Media.new(folder, library.titles)).poll(), true, "nothing to wait for before any work")
	for game in library.games:
		var name_: String = game.versions[0].description
		if name_ == "Inlane" or name_ == "Old":
			continue
		_write_bytes("Media/Future Pinball/Table Images/%s.png" % name_, picture.save_png_to_buffer())
		_write_bytes("Media/Future Pinball/Backglass Images/%s.png" % name_, picture.save_png_to_buffer())
	var busy := Prepare.new(folder.path_join("halt"), Media.new(folder, library.titles))
	var work := busy.plan(library.games)
	check(work > 12, "%d pictures to prepare for the halt" % work)
	busy.start()
	while busy._done < 1:
		OS.delay_msec(5)
	busy.pause()
	same(busy.is_running(), true, "a halt keeps the workers until each has finished its picture")
	for i in 400:
		if busy.poll():
			break
		OS.delay_msec(5)
	check(not busy.is_running(), "then they are gone")
	var slow := Prepare.new(folder.path_join("slow"), Media.new(folder, library.titles))
	slow._tasks.append(WorkerThreadPool.add_task(func(): OS.delay_msec(80)))
	slow.pause()
	check(not slow.poll(), "a slow worker stays tracked after pausing")
	while not slow.poll():
		OS.delay_msec(5)
	check(not slow.is_running(), "finished worker is released")
	var left := busy._jobs.size() - busy._done
	same(Prepare.new(folder.path_join("halt"), Media.new(folder, library.titles)).plan(library.games), left, "the index keeps what was finished: %d of %d left" % [left, work])



## Two live instances must not share scratch names in a shared picture folder.
func _film_scratch() -> void:
	var library := _open()
	var image := Image.create_empty(16, 16, false, Image.FORMAT_RGB8)
	image.fill(Color.RED)
	var tool_folder := folder.path_join("tool's folder")
	_write_bytes("tool's folder/film-frame.png", image.save_png_to_buffer())
	_write("first.mp4", "first film")
	_write("second.mp4", "second film")
	var log_path := tool_folder.path_join("film-targets.log")
	var script := "#!/bin/sh\nhere=$(dirname \"$0\")\nlast=\nfor argument in \"$@\"; do\n\tlast=\"$argument\"\ndone\nprintf '%s\\n' \"$last\" >> \"$here/film-targets.log\"\ncp \"$here/film-frame.png\" \"$last\"\nsleep 0.2\n"
	_write("tool's folder/copy-frame.sh", script)
	FileAccess.set_unix_permissions(tool_folder.path_join("copy-frame.sh"), 448)
	var shared := folder.path_join("shared-pictures")
	for file in ["frame0.png", "look0-01.jpg"]:
		_write("shared-pictures/" + file, "not ours")
	var media := Media.new(folder, library.titles)
	var first := Prepare.new(shared, media)
	var second := Prepare.new(shared, media)
	first.film_tool = tool_folder.path_join("copy-frame.sh")
	second.film_tool = first.film_tool
	var done := {}
	var lock := Mutex.new()
	var one := WorkerThreadPool.add_task(func():
		var picture := first._frame(folder.path_join("first.mp4"))
		lock.lock()
		done["one"] = picture != null
		lock.unlock()
	)
	var two := WorkerThreadPool.add_task(func():
		var picture := second._frame(folder.path_join("second.mp4"))
		lock.lock()
		done["two"] = picture != null
		lock.unlock()
	)
	while not (WorkerThreadPool.is_task_completed(one) and WorkerThreadPool.is_task_completed(two)):
		OS.delay_msec(5)
	WorkerThreadPool.wait_for_task_completion(one)
	WorkerThreadPool.wait_for_task_completion(two)
	same(done, {"one": true, "two": true}, "both live instances keep their film frame")
	var lines := FileAccess.get_file_as_string(log_path).strip_edges().split("\n", false)
	same(lines.size(), 2, "each live instance ran once")
	if lines.size() == 2:
		check(lines[0] != lines[1], "their scratch paths do not collide")
		for line in lines:
			check("inlane-frame" in line and not line.begins_with(shared), "scratch stays private: " + line)
	for file in ["frame0.png", "look0-01.jpg"]:
		same(FileAccess.get_file_as_string(shared.path_join(file)), "not ours", "loose shared file stays after live film work")


## The blank check runs through the real Prepare pipeline: _flat() composites
## onto black first, then is_blank() samples the RGB image. Resizing straight
## RGBA before compositing would not be equivalent.
func _blank_pipeline() -> void:
	var library := _open()
	var target := folder.path_join("blank-pictures")
	# Alternating opaque black and transparent white pixels. Over black the
	# transparent white contributes nothing, so every flattened pixel is black.
	var mixed := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			mixed.set_pixel(x, y, Color.BLACK if (x + y) % 2 == 0 else Color(1, 1, 1, 0))
	_write_bytes("Media/Future Pinball/Table Images/Gold Strike (Gottlieb 1975).png", mixed.save_png_to_buffer())
	# Partially transparent light pixels on black: alpha 0.5 white over black
	# flattens to mid-gray, which is not blank.
	var partial := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	partial.fill(Color(1, 1, 1, 0.5))
	_write_bytes("Media/Future Pinball/Table Images/The Addams Family (Bally 1992).png", partial.save_png_to_buffer())
	var prepare := Prepare.new(target, Media.new(folder, library.titles))
	prepare.plan(library.games)
	prepare.start()
	while not prepare.poll():
		OS.delay_msec(5)
	# The mixed image flattens to all-black, so it is blank and no tile is
	# written. The index records "blank".
	same(prepare._index.get(Prepare.file_id(_game(library, "Gold Strike")) + "/table"), "blank", "alternating black and transparent white is blank after flattening")
	check(not FileAccess.file_exists(target.path_join(Prepare.file_id(_game(library, "Gold Strike")) + ".tile.jpg")), "no tile written for a blank picture")
	# The partially transparent light pixels flatten to mid-gray, which is
	# not blank, so a tile is written.
	same(prepare._index.get(Prepare.file_id(_game(library, "The Addams Family")) + "/table"), "ready", "partially transparent light pixels are not blank")
	check(FileAccess.file_exists(target.path_join(Prepare.file_id(_game(library, "The Addams Family")) + ".tile.jpg")), "tile written for a non-blank picture")


func _many_stand_ins() -> void:
	var library := _open()
	for i in 300:
		_write("bulk/Media/System/Table Videos/Bulk %03d (Gottlieb 1992).mp4" % i, "the same film")
	var media := Media.new(folder.path_join("bulk"), library.titles)
	media.scan()
	check(media._own.get("system/table/film", {}).is_empty(), "many same-size stand-in films are discarded")
	same(media._shared.size(), 300, "each stand-in still has a shared-media key")
	check(media._shared.values().all(func(items): return items.is_empty()), "shared-media lists are filtered once")


## A table has to start at once, also while films are being read.
func _pausing(library: Library) -> void:
	_write("slow-tool.sh", "#!/bin/sh\nsleep 0.3\n")
	FileAccess.set_unix_permissions(folder.path_join("slow-tool.sh"), 448)
	for i in range(3, 9):
		_write("Media/Future Pinball/Table Videos/Table %d (Gottlieb %d).mp4" % [i, 1961 + i * 5], "film" + "!".repeat(i))
	var prepare := Prepare.new(folder.path_join("paused"), Media.new(folder, library.titles))
	prepare.film_tool = folder.path_join("slow-tool.sh")
	var work := prepare.plan(library.games)
	prepare.start()
	while prepare._next < prepare._tasks.size():
		OS.delay_msec(1)
	var began := Time.get_ticks_msec()
	prepare.pause()
	var claimed := prepare._next
	prepare.poll()
	check(Time.get_ticks_msec() - began < 100, "pausing does not wait for a film")
	while not prepare.poll():
		OS.delay_msec(5)
	check(prepare._done > 0 and prepare._done < work, "every worker finishes the picture it is at, and no more")
	same([prepare._next, prepare._done], [claimed, claimed], "none begins after the pause")
	var left := Prepare.new(folder.path_join("paused"), Media.new(folder, library.titles)).plan(library.games)
	same(left, work - prepare._done, "the rest is still to do")
	same(prepare.plan(library.games), left, "and the same object can go on")
	for i in range(3, 9):
		DirAccess.remove_absolute(folder.path_join("Media/Future Pinball/Table Videos/Table %d (Gottlieb %d).mp4" % [i, 1961 + i * 5]))


## Artwork saved under a file name with the Windows-invalid characters of the title removed.
func _sanitised() -> void:
	var titles := Titles.new()
	var bytes := Image.create_empty(40, 60, false, Image.FORMAT_RGB8).save_png_to_buffer()
	_write_bytes("Media/VPX/Table Images/Blade Runner 2049.png", bytes)
	_write_bytes("Media/VPX/Wheel Images/A C D.png", bytes)
	var media := Media.new(folder, titles)
	media.scan()
	var game := Game.new()
	game.id = "sanitised-0"
	game.title = "Blade Runner? 2049"
	game.versions = [{"system": "VPX", "file": "br2049.vpx", "description": "Blade Runner? 2049", "title": "Blade Runner? 2049"}]
	same(media.find(game, "table").get_file(), "Blade Runner 2049.png", "a title with ? finds its cleaned file name")
	var spaced := Game.new()
	spaced.id = "sanitised-1"
	spaced.title = "A C ? D"
	spaced.versions = [{"system": "VPX", "file": "acd.vpx", "description": "A C ? D", "title": "A C ? D"}]
	same(media.find(spaced, "logo").get_file(), "A C D.png", "left-over double spaces are collapsed")
	for pair in [["AC/DC", "ACDC"], ["Back\\Slash", "BackSlash"], ["Who Dunnit ?", "Who Dunnit"]]:
		var file := "Media/VPX/Backglass Images/%s.png" % pair[1]
		_write_bytes(file, bytes)
		media.scan()
		var game_with := Game.new()
		game_with.id = "sanitised-" + pair[1]
		game_with.title = pair[0]
		game_with.versions = [{"system": "VPX", "file": "x.vpx", "description": pair[0], "title": pair[0]}]
		same(media.find(game_with, "glass").get_file(), pair[1] + ".png", "%s finds %s" % pair)
		DirAccess.remove_absolute(folder.path_join(file))
	var none := Game.new()
	none.id = "sanitised-2"
	none.title = "Nowhere * At All"
	none.versions = [{"system": "VPX", "file": "none.vpx", "description": "Nowhere * At All", "title": "Nowhere * At All"}]
	same(media.find(none, "table"), "", "a title with no artwork stays without one")
	DirAccess.remove_absolute(folder.path_join("Media/VPX/Table Images/Blade Runner 2049.png"))
	DirAccess.remove_absolute(folder.path_join("Media/VPX/Wheel Images/A C D.png"))


func _other_pictures() -> void:
	var library := _open()
	var game := _game(library, "Gold Strike")
	var photo := Image.create_empty(128, 72, false, Image.FORMAT_RGB8)
	photo.fill(Color.YELLOW)
	var bytes := photo.save_png_to_buffer()
	var cache := folder.path_join("more")
	var base := Prepare.file_id(game)
	_write_bytes("more/" + base + ".glass.jpg", photo.save_jpg_to_buffer())
	var art := Art.new()
	art.folder = cache
	root.add_child(art)
	var detail := art.texture(game, "detail")
	for i in 100:
		if detail:
			break
		await process_frame
		detail = art.texture(game, "detail")
	check(detail != null and detail.get_size() == Vector2(Pictures.TILE), "backglass alone supplies a wall picture")
	art.free()
	_write("more/Gold Strike.directb2s", '<DirectB2S><Images><BackglassImage Value="%s"/></Images></DirectB2S>' % Marshalls.raw_to_base64(bytes))
	var version: Dictionary = game.versions[0]
	version.system = "VPX"
	version.table_folder = cache
	var media := Media.new(cache, library.titles)
	var path := media.find(game, "glass")
	check(path.ends_with(".directb2s") and Embedded.backglass(path).get_size() == photo.get_size(), "embedded VPX backglass")
	var local := Prepare.new(cache.path_join("embedded"), Media.new(cache, library.titles))
	same(local.plan([game]), 1, "embedded artwork can be prepared without Media")
	_write_bytes("more/Media/VPX/Wheel Images/Gold Strike.png", bytes)
	_write_bytes("more/Media/VPX/Backglass Images/Gold Strike.png", bytes)
	version.description = "Gold: Strike"
	version.file = "other"
	media.scan()
	check(media.find(game, "logo").ends_with("Gold Strike.png"), "Windows filename without the colon")
	version.file = "Gold Strike"
	check(media.find(game, "glass").ends_with("Gold Strike.png"), "PinballX picture wins over embedded one")
	_write_bytes("more/Media/VPX/Table Images/Gold Strike.png", bytes)
	version.description = "Gold: Strike (Gottlieb 1975)"
	version.file = "cryptic"
	media.scan()
	check(media.find(game, "table").ends_with("Gold Strike.png"), "picture named by the table title")
	_write_bytes("more/Media/VPX/Table Images/Explicit.png", bytes)
	library.titles.picture_names["VPX/" + version.description] = ["Explicit"]
	media.scan(library.games)
	check(media.find(game, "table").ends_with("Explicit.png"), "explicit picture wins over the title")
	var disc := PackedByteArray()
	disc.resize(22 * Embedded.SECTOR)
	var volume := 16 * Embedded.SECTOR
	disc[volume] = 1
	for i in 5:
		disc[volume + 1 + i] = "CD001".unicode_at(i)
	disc.encode_u32(volume + 158, 17)
	disc.encode_u32(volume + 166, Embedded.SECTOR)
	_disc_entry(disc, 17 * Embedded.SECTOR, "PSP_GAME", 18, Embedded.SECTOR)
	_disc_entry(disc, 18 * Embedded.SECTOR, "ICON0.PNG;1", 19, bytes.size())
	for i in bytes.size():
		disc[19 * Embedded.SECTOR + i] = bytes[i]
	_write_bytes("more/A - B.iso", disc)
	version.system = "PSP"
	version.file = "A-B.iso"
	path = media.find(game, "logo")
	check(path.ends_with("A - B.iso") and Embedded.psp(path, "logo").get_size() == photo.get_size(), "PSP icon from the disc")
	check(Embedded.psp(path, "glass") == null, "no background on this disc")
	disc.encode_u32(volume + 166, 0xFFFFFFFF)
	_write_bytes("more/bad.iso", disc)
	check(Embedded.psp(cache.path_join("bad.iso"), "logo") == null, "invalid disc extent")


func _disc_entry(data: PackedByteArray, at: int, name: String, sector: int, length: int) -> void:
	data[at] = 33 + name.length()
	data.encode_u32(at + 2, sector)
	data.encode_u32(at + 10, length)
	data[at + 32] = name.length()
	for i in name.length():
		data[at + 33 + i] = name.unicode_at(i)


func _fingerprint() -> String:
	var text := ""
	for path in ["Config/PinballX.ini", "Databases/Statistics.ini", "Databases/Future Pinball/Future Pinball.xml"]:
		text += FileAccess.get_md5(folder.path_join(path))
	return text


## The numbers in the middle are the maker and the product, 1234:0111. The two after "0300" are a
## checksum of the name.
func _controller() -> void:
	check(Main.is_controller("0300ab12341200001101000000000000"), "the plunger controller")
	check(not Main.is_controller("030000005e0400008e02000000000000"), "a gamepad is none")
	check(not Main.is_controller(""), "nor is a device that is gone")


func _app() -> void:
	var before := _fingerprint()
	var path := folder.path_join("favourites.cfg")
	var art := Art.new()
	art.folder = folder.path_join("pictures")
	root.add_child(art)
	var app := App.new()
	app.library = _open()
	app.art = art
	app.store = Store.new(path)
	var seen: Array[Game] = []
	app.lit.connect(func(game): seen.append(game))
	root.add_child(app)
	await process_frame
	same(app.wall.current().title, "The Addams Family", "opens on the first favourite")
	same(seen[-1], app.wall.current(), "backglass follows")
	app.act("previous")
	var arcade := _game(app.library, "1942")
	same([app.wall.current(), app.wall.sections[app.wall.section()].name], [arcade, Views.ARCADE_SHORTCUT], "left Tilt reaches the arcade")
	app.act("start")
	app.act("start")
	app.history = History.new(folder.path_join("arcade.json"))
	app.played(arcade.versions[0], 120)
	app.act("exit")
	same([app.wall.current(), app.wall.sections[app.wall.section()].name], [arcade, Views.ARCADE_SHORTCUT], "game returns to the arcade occurrence")
	app.act("next")
	same(app.wall.current().title, "The Addams Family", "right Tilt wraps back to favourites")
	same(app.type_letter("g"), true, "a letter finds a title")
	same([app.wall.current().title, app.console.find], ["Gold Strike", "G"], "the first G title")
	same(app.type_letter("o"), true, "a second letter narrows the search")
	same([app.wall.current().title, app.console.find], ["Gold Strike", "GO"], "still Gold Strike")
	same(app.type_letter("x"), false, "a query without a match")
	same([app.wall.current().title, app.console.find], ["Gold Strike", "GOX"], "stays on the last match")
	app._typed_at = Time.get_ticks_msec() / 1000.0 - App.TYPE_WAIT - 0.1
	app._process(0.016)
	same(app.console.find, "", "a search ends after a pause")
	app.show_view(Views.LETTERS)
	app.type_letter("t")
	app.type_letter("h")
	app.type_letter("e")
	same([app.wall.current().title, app.console.find], ["The Addams Family", "THE"], "a title with a leading article is found")
	app.show_view(Views.MINE, _game(app.library, "The Addams Family"))
	app.act("launch")
	same([app.view, app.wall.current().title], [Views.LETTERS, "The Addams Family"], "the same table stays lit")
	app.act("right")
	same(app.wall.current().title, "Cat & Mouse's House", "right")
	app.act("start")
	check(app.sheet.is_open(), "start opens the table")
	app.act("next")
	app.act("launch")
	same([app.view, app.sheet.reading, app.may_rest()], [Views.LETTERS, true, true], "Launch opens Details, which may rest like the table under it")
	app.act("start")
	check(app.sheet.reading and not app.sheet.busy, "Start never passes through Details")
	app.act("exit")
	same(app.sheet.choices().size(), 2, "no maker and no year, no such choices")
	same(app.sheet.choice, 0, "tilt has only one version here")
	app.act("exit")
	check(not app.sheet.is_open(), "back to the wall")
	app.show_view(Views.MINE, _game(app.library, "Table 3"))
	app.act("start")
	app.act("right")
	app.act("start")
	check(_game(app.library, "Table 3").favourite, "added to favourites")
	same(app.wall.sections[0].games.size(), 2, "favourites grew")
	same(app.wall.current().title, "Table 3", "still on the same table")
	app.act("right")
	app.act("start")
	same([app.view, app.wall.current().title, app.sheet.is_open()], [Views.MAKERS, "Table 4", false], "next by the maker")
	app.act("start")
	for i in 7:
		app.act("right")
	same(app.sheet.choice, 3, "stops at the last choice")
	app.act("start")
	same([app.view, app.wall.sections[app.wall.section()].name], [Views.DECADES, "1980s"], "next from the decade")
	var fresh := _open()
	Store.new(path).apply(fresh.games)
	check(_game(fresh, "Table 3").favourite and _game(fresh, "The Addams Family").favourite, "favourites are kept")
	Store.new(path).set_favourite(_game(fresh, "The Addams Family"), false)
	var third := _open()
	Store.new(path).apply(third.games)
	check(not _game(third, "The Addams Family").favourite, "a favourite of PinballX can be removed here")
	app.hold(1)
	var start := app.wall.index
	for i in 30:
		app._process(0.05)
	check(app.wall.index > start + 4, "holding moves on")
	app.release(-1)
	check(app._held == 1, "the other flipper does not stop it")
	app.release(1)
	start = app.wall.index
	app._process(1.0)
	same(app.wall.index, start, "letting go stops")
	var section := app.wall.section()
	app.act("previous")
	same(app.wall.pace, Wall.Pace.REST, "a single jump leaves the light on")
	app.hold(-1, true)
	# The first repeat comes after 0.4 seconds, then there are five in a second.
	for i in 22:
		app._process(0.05)
	same(app.wall.section(), posmod(section - 5, app.wall.sections.size()), "holding tilt goes on from section to section")
	same(app.wall.pace, Wall.Pace.RUSH, "in the dark, because every step changes the whole wall")
	app.release(-1)
	check(app._held == -1, "a flipper does not stop it")
	app.hold(-1)
	check(not app._by_section, "the control pressed last counts")
	app.release(-1)
	check(app._held == -1 and app._by_section, "then the one that is still held goes on")
	for i in 22:
		app._process(0.05)
	same(app.wall.pace, Wall.Pace.RUSH, "and darkens the wall again")
	app.release(-1, true)
	app._process(0.6)
	same([app._held, app.wall.pace], [0, Wall.Pace.REST], "letting go turns the light on again")
	app.hold(1)
	for i in 10:
		app._process(0.05)
	same(app.wall.pace, Wall.Pace.RUN, "a held flipper tones the wall down")
	app.act("start")
	app._process(0.05)
	same(app.wall.pace, Wall.Pace.REST, "opening a table ends that")
	app.act("exit")
	# Move directly across row boundaries in either direction. Check the actual
	# light and scroll position before any frames have a chance to settle.
	for pause in [0.32, 0.25, 0.20, 1.0 / 6]:
		app._process(1.0)
		app.wall.select(0)
		app.settle()
		for i in 16:
			app.act("spin_right" if i < 8 else "spin_left")
			same(app.wall.scroll, app.wall._wanted(), "a spinner step reaches its row immediately")
			same(app.wall._glow[app.wall.index], 1.0, "the selection is lit immediately")
			app._process(pause)
			app.wall._process(pause)
			same([app.wall.pace, app.wall.gloom, app.wall.rush], [Wall.Pace.REST, 0.0, 0.0], "full light at %s s, step %d" % [pause, i])
		same(app.wall.index, 0, "turning back reaches the original table")
	for pause in [[0.4, Wall.Pace.REST], [0.15, Wall.Pace.RUN], [0.05, Wall.Pace.RUSH]]:
		app._process(1.0)
		app.wall.select(0)
		for i in 8:
			app.act("spin_right")
			app._process(pause[0])
			if i == 1:
				same(app.wall.pace, Wall.Pace.REST, "two steps are not a run")
		same(app.wall.pace, pause[1], "a spinner with %s seconds between steps" % pause[0])
		if pause[1] == Wall.Pace.RUSH:
			check(app.wall.slides, "a fast spin still slides")
	for i in 5:
		app.act("spin_left")
		app._process(0.25)
	same(app.wall.pace, Wall.Pace.REST, "slowing to a browse restores full light")
	for i in 12:
		app._process(0.05)
		app.act("spin_left" if i % 2 else "spin_right")
	same(app.wall.pace, Wall.Pace.RUN, "rapid reversals keep protection without alternating signs")
	app._process(1.0)
	app.wall.select(0)
	app.settle()
	app.act("down")
	app._process(0.01)
	app.wall._process(0.01)
	check(app.wall.slides and app.wall.scroll != app.wall._wanted(), "one row slides")
	app.act("down")
	app._process(0.1)
	app.wall._process(0.01)
	check(not app.wall.slides and app.wall.scroll == app.wall._wanted(), "the next one soon after it does not")
	app.act("right")
	check(app.wall.slides, "a flipper always slides")
	for i in 12:
		app.act("spin_right")
		app._process(0.01)
	check(not app.wall.slides, "the wildest spin does not")
	app.hold(1)
	app._process(0.4)
	check(app.wall.slides, "but a held flipper does, whatever came before")
	app.let_go()
	app._process(1.0)
	app.act("launch")
	same(app.wall.pace, Wall.Pace.REST, "another order leaves the light on")
	app._process(0.2)
	app.act("launch")
	same(app.wall.pace, Wall.Pace.RUSH, "but not two of them at once")
	app.settle()
	same([app.wall.pace, app.wall.gloom, app.wall.rush], [Wall.Pace.REST, 0.0, 0.0], "a picture for the documentation is not dark")
	app._process(1.0)
	same(_fingerprint(), before, "PinballX's files are untouched by the app")
	app.free()
	# It waits for pictures that are still being read when it leaves the tree.
	root.remove_child(art)
	art.free()


func _launching() -> void:
	var launcher := Main.new()
	var recovered := {"section": "System_1", "system": "Arcade", "file": "1942", "engine": "E"}
	var machine := History.name_of(recovered)
	launcher.library.settings["System_1"] = {"executable": "res://tests/missing-program"}
	launcher._missing[machine] = true
	check(not launcher._refusal(recovered).is_empty(), "a missing program stays refused")
	# Stand in for the restored program with a known file. Nothing runs.
	launcher.library.settings["System_1"].executable = "res://tests/run.gd"
	same(launcher._refusal(recovered), "", "a program that came back can be launched again")
	check(machine not in launcher._missing, "the stale launch failure is forgotten")
	launcher.free()

	var settings := Library.ini("""
[VisualPinball]
WorkingPath=C:\\Visual Pinball
TablePath=C:\\Visual Pinball\\Tables
Executable=VPinball992.exe
Parameters=/play "[TABLEPATH]\\[TABLEFILE]"
LaunchBeforeEnabled=True
LaunchBeforeWorkingPath=C:\\Tools
LaunchBeforeExecutable=ResetRotation.exe
LaunchBeforeHideWindow=True
LaunchBeforeWaitForExit=True
LaunchAfterEnabled=False
LaunchAfterExecutable=notepad.exe
[PinballFX3]
WorkingPath=C:\\Steam
Executable=Steam.exe
Parameters=-applaunch 442120 "-table_[TABLEFILE]"
Process=Pinball FX3.exe
[PinballArcade]
Executable=PinballArcadeCabinet.exe
[System_1]
Name=MAME
SystemType=0
WorkingPath=C:\\MAME
Executable=mame64.exe
Parameters=[TABLEFILE]
LaunchBeforeEnabled=True
[System_3]
Name=AdvanceMAME
SystemType=0
WorkingPath=C:\\advancemame\\
Executable=D:\\else\\advmame.exe
Parameters=[tablefilewoext]
[System_4]
Name=Empty
""")
	var files := ["C:\\Visual Pinball\\Tables\\TAF 2.0.1.vpt", "C:\\Visual Pinball\\Tables\\Full.vpt"]
	var exists := func(path: String) -> bool: return path in files
	var plan := func(section: String, file: String, broken := "", program := "") -> Dictionary:
		return Launch.plan({"section": section, "file": file, "engine": "E", "broken": broken, "program": program}, settings, exists)
	var fields: Dictionary = plan.call("VisualPinball", "TAF 2.0.1")
	same(fields.exe, "C:\\Visual Pinball\\VPinball992.exe", "program")
	same(fields.args, "/play \"C:\\Visual Pinball\\Tables\\TAF 2.0.1.vpt\"", "the ending of the file is found")
	same(fields.dir, "C:\\Visual Pinball", "folder")
	same([fields.before_exe, fields.before_args, fields.before_hide, fields.before_wait], ["C:\\Tools\\ResetRotation.exe", "", "1", "1"], "command before")
	check("after_exe" not in fields, "a command that is switched off is left out")
	check("process" not in fields, "no other program to wait for")
	same(plan.call("VisualPinball", "Full.vpt").args, "/play \"C:\\Visual Pinball\\Tables\\Full.vpt\"", "a name that has its ending")
	same(plan.call("VisualPinball", "gone"), {"problem": "The table file is missing: C:\\Visual Pinball\\Tables\\gone"}, "missing table")
	fields = plan.call("VisualPinball", "Full.vpt", "", "VPinballX64.exe")
	same([fields.exe, fields.args], ["C:\\Visual Pinball\\VPinballX64.exe", "/play \"C:\\Visual Pinball\\Tables\\Full.vpt\""], "a table that needs another version of the program")
	var unc := "\\\\server\\share\\VPinball.exe"
	same(plan.call("VisualPinball", "Full.vpt", "", unc).exe, unc, "absolute alternate program")
	same(plan.call("System_3", "mm.zip", "", "advmess.exe").exe, "D:\\else\\advmess.exe", "in the folder of the usual one")
	same(plan.call("VisualPinball", "Full.vpt").exe, "C:\\Visual Pinball\\VPinball992.exe", "and only for that table")
	fields = plan.call("PinballFX3", "WMS_Funhouse")
	same([fields.args, fields.process], ["-applaunch 442120 \"-table_WMS_Funhouse\"", "Pinball FX3.exe"], "Steam")
	same(fields.start, 13, "Enter starts a game in its menus")
	check("start" not in plan.call("System_1", "1942"), "everywhere else it is 1")
	check("before_exe" not in plan.call("System_1", "1942"), "a command without a program is left out")
	same(plan.call("System_1", "1942").args, "1942", "names stay as they are")
	var network := settings.duplicate(true)
	network["System_1"]["executable"] = "\\\\server\\share\\mame64.exe"
	same(Launch.plan({"section": "System_1", "file": "1942", "engine": "E"}, network, exists).exe, "\\\\server\\share\\mame64.exe", "a UNC program path stays absolute")
	fields = plan.call("System_3", "mm.zip")
	same([fields.exe, fields.args], ["D:\\else\\advmame.exe", "mm"], "full path, and a name without its ending")
	check("does not say" in plan.call("PinballArcade", "x").problem, "Pinball Arcade without a place in its menu")
	same(Launch.walk("3x2", 50), "50000 13 2500 40 700 13 2500 0 200 39 200 39 200 40 700 13 1200 13 4000 0", "a walk through its menu")
	same([Launch.walk("1x1", 9), Launch.walk("0x4", 9), Launch.walk("x", 9)], ["9000 13 2500 40 700 13 2500 0 700 13 1200 13 4000 0", "", ""], "the first table, and nonsense")
	same([Launch.walk("999999999x999999999", 9), Launch.walk("3x21", 9), Launch.walk("2ax3", 9), Launch.walk("-2x3", 9)], ["", "", "", ""], "impossible menu grids are rejected")
	check("no program" in plan.call("System_4", "x").problem, "no program")
	check("no program" in plan.call("System_9", "x").problem, "no section")
	same(plan.call("System_1", "x", "Gone.").problem, "Gone.", "known to be broken")
	same(Main.refusal_text({"broken": "Gone."}, "Gone."), "Gone.", "a broken add-on keeps its reason")
	same(Main.refusal_text({}, "The table file is missing: C:\\x"), "Table file missing. Choose another table.", "missing file")
	same(Main.refusal_text({}, "PinballX has no program set for E."), "No program set in PinballX. Choose another table.", "no program")
	same(Main.refusal_text({}, "Something else."), "Table unavailable. Choose another table.", "unknown failure")
	var broken := "This add-on for Pinball Arcade no longer works, because its author's server is gone."
	var broken_rows := Look.problem_rows(broken, 1000.0, 40, 2)
	check(" ".join(broken_rows.rows) == broken and broken_rows.rows.size() <= 2, "a broken add-on reason fits")
	same(Launch.line({"exe": "a\tb", "args": "x\ny"}), "play\texe=a b\targs=x y", "one line for the runner")


func _arguments() -> void:
	same(Main._option(PackedStringArray(["--pinballx"]), "--pinballx", "usual"), "usual", "a trailing folder flag keeps the default")
	same(Main._option(PackedStringArray(["--pinballx", "mine"]), "--pinballx", "usual"), "mine", "a folder follows its flag")
	same(Main._option(PackedStringArray(["--pinballx", "--desktop"]), "--pinballx", "usual"), "--desktop", "the next word still belongs to the flag")
	same(Main._option(PackedStringArray(["--runner"]), "--runner", ""), "", "a trailing runner flag is absent")


func _history() -> void:
	var path := folder.path_join("history.json")
	var library := _open()
	var game := _game(library, "Gold Strike")
	var history := History.new(path)
	history.apply(library.games)
	same([game.starts, game.last_played], [0, 0], "nothing played")
	check(history.add(game, game.versions[1], 20, 1000), "a short look")
	same(game.starts, 0, "does not count")
	check(history.add(game, game.versions[1], 100, 2000) and history.add(game, game.versions[1], 60, 3000), "two visits")
	same([game.starts, game.seconds, game.last_played, game.versions[1].last], [2, 160, 3000, 3000], "count at once")
	var again := _open()
	game = _game(again, "Gold Strike")
	History.new(path).apply(again.games)
	same([game.starts, game.seconds, game.last_played, game.versions[1].last], [2, 160, 3000, 3000], "and after a restart")
	var adams := _game(again, "The Addams Family")
	var starts := adams.starts
	check(History.new(path).add(adams, adams.versions[0], 50, 2000000000), "on top of PinballX's history")
	same([adams.starts, adams.last_played], [starts + 1, 2000000000], "both add up")
	_write("broken.json", "{\"a")
	History.new(folder.path_join("broken.json")).apply(again.games)
	check(FileAccess.file_exists(folder.path_join("broken.json.damaged")), "a malformed history is kept as a damaged backup")
	_write("odd.json", "{\"Future Pinball/Gold Strike\": 7}")
	History.new(folder.path_join("odd.json")).apply(again.games)
	same(game.starts, 2, "a damaged file adds nothing")
	var odd_path := folder.path_join("odd.json")
	for invalid in [7, null, {"starts": [], "last": 4000, "seconds": 60},
			{"starts": 1, "last": 4000, "seconds": -2}, {"starts": 1, "last": 1e30, "seconds": 80}]:
		var record := {History.name_of(game.versions[0]): invalid,
			History.name_of(game.versions[1]): {"starts": 2, "last": 3000, "seconds": 160}}
		_write("odd.json", JSON.stringify(record))
		var repaired := History.new(odd_path)
		var loaded := _open()
		var pair := _game(loaded, "Gold Strike")
		repaired.apply(loaded.games)
		same([pair.starts, pair.seconds, pair.last_played], [2, 160, 3000], "only the healthy version counts")
		check(repaired.add(pair, pair.versions[0], 5, 4000), "a glance is ignored")
		same(FileAccess.get_file_as_string(odd_path), JSON.stringify(record), "no rewrite for a short visit")
		check(repaired.add(pair, pair.versions[0], 90, 5000), "new visit replaces a malformed entry")
		loaded = _open()
		History.new(odd_path).apply(loaded.games)
		pair = _game(loaded, "Gold Strike")
		same([pair.starts, pair.seconds, pair.last_played], [3, 250, 5000], "both versions survive restart")
	_write("nested.json", JSON.stringify({History.name_of(game.versions[1]): {"starts": -4, "seconds": "bad", "last": -1}}))
	var nested := _open()
	History.new(folder.path_join("nested.json")).apply(nested.games)
	same([_game(nested, "Gold Strike").starts, _game(nested, "Gold Strike").seconds], [0, 0], "invalid history counts are ignored")
	_write("repair.json", JSON.stringify({History.name_of(game.versions[1]): "bad"}))
	var repair := History.new(folder.path_join("repair.json"))
	check(repair.add(game, game.versions[1], 60, 4000), "a malformed record can be replaced by a valid visit")
	var restored := _open()
	History.new(folder.path_join("repair.json")).apply(restored.games)
	same([_game(restored, "Gold Strike").starts, _game(restored, "Gold Strike").seconds], [1, 60], "the repaired history survives restart")
	check(not History.new(folder.path_join("no/such/history.json")).add(game, game.versions[0], 99, 5), "says when it cannot save")
	_power_cut(game.versions[1])


## The cabinet loses power while the history is saved, or soon after. Nothing whole is lost, and
## nothing that has lost comes back.
func _power_cut(version: Dictionary) -> void:
	var kept := folder.path_join("kept.json")
	var table := _game(_open(), "Gold Strike")
	var visits := func(total: int) -> String:
		return JSON.stringify({History.name_of(version): {"starts": total, "last": 3000, "seconds": 60 * total}})
	var count := func() -> int:
		var saved := _open()
		History.new(kept).apply(saved.games)
		return _game(saved, "Gold Strike").starts
	var beside := func() -> Array:
		return [FileAccess.file_exists(kept + History.ASIDE), FileAccess.file_exists(kept + History.FRESH)].map(func(there): return int(there))
	check(History.new(kept).add(table, version, 60, 4000), "a first save")
	same([count.call(), beside.call()], [1, [0, 0]], "and nothing lies beside it")
	check(History.new(kept).add(table, version, 60, 5000), "a second save")
	same([count.call(), beside.call()], [2, [1, 0]], "with the first one put aside")
	# Between the two names: the old file is aside, and the new text has no name yet.
	DirAccess.remove_absolute(kept)
	_write("kept.json.new", visits.call(7))
	same([count.call(), beside.call()], [7, [1, 0]], "then the new text counts, and the old one stays aside")
	DirAccess.remove_absolute(kept)
	_write("kept.json.new", "{\"Future")
	same([count.call(), beside.call()], [1, [0, 0]], "an unfinished text gives way to the whole one before, and goes")
	# Soon after a save: the file is there, but what it held did not reach the disk.
	_write("kept.json.old", visits.call(9))
	_write("kept.json", "{\"nothing")
	same(count.call(), 9, "a damaged file gives way to the save before")
	check(FileAccess.file_exists(kept + ".damaged"), "and is kept as evidence")
	DirAccess.remove_absolute(kept + ".damaged")
	# The file is damaged and a whole newer text lies beside it, with and without an old file.
	for old: bool in [true, false]:
		_write("kept.json", "{\"nothing")
		_write("kept.json.new", visits.call(12))
		if old:
			_write("kept.json.old", visits.call(9))
		else:
			DirAccess.remove_absolute(kept + History.ASIDE)
		same([count.call(), beside.call()], [12, [int(old), 0]], "a damaged file gives way to the newer whole text beside it")
		same(FileAccess.get_file_as_string(kept + ".damaged"), "{\"nothing", "and is kept")
		DirAccess.remove_absolute(kept + ".damaged")
	_write("kept.json", visits.call(9))
	var whole := History.new(kept)
	check(whole.add(table, version, 60, 6000) and count.call() == 10, "and saving goes on")
	# After the new text was written and before the old file was moved. The whole file wins, twice.
	_write("kept.json.new", visits.call(7))
	same([count.call(), beside.call()], [10, [1, 0]], "a finished text beside a whole file has lost")
	same(count.call(), 10, "and stays lost at the next start")
	_write("kept.json.new", "{\"Future")
	same([count.call(), beside.call()], [10, [1, 0]], "so has an unfinished one")
	check(History.new(kept).add(table, version, 60, 7000) and count.call() == 11, "the next save goes on from the whole file")
	# Taken away on purpose: a new history begins, and the old one does not come back.
	DirAccess.remove_absolute(kept)
	same(count.call(), 0, "a file that was taken away stays away")
	check(History.new(kept).add(table, version, 60, 8000) and count.call() == 1, "a new one begins")
	same(beside.call(), [0, 0], "without the old one beside it")
	# What a power cut leaves on disk can be zeros where text was.
	var zeros := PackedByteArray()
	zeros.resize(64)
	_write("kept.json.old", visits.call(9))
	_write_bytes("kept.json", zeros)
	same(count.call(), 9, "a file of zeros gives way to the save before")
	DirAccess.remove_absolute(kept + ".damaged")
	# A move that fails, as when another program holds a name. Here a folder lies where the damaged
	# file should go. Nothing may be written over the good save beside it.
	_write("kept.json.old", visits.call(9))
	_write("kept.json", "{\"damaged\":")
	DirAccess.make_dir_absolute(kept + ".damaged")
	History.recover(kept, History.complete_history)
	same(History._unsettled.has(kept), true, "the file is remembered")
	same(History.write_safely(kept, visits.call(1)), ERR_FILE_CANT_WRITE, "nothing is saved over a save that could not be put back")
	same([FileAccess.get_file_as_string(kept), FileAccess.get_file_as_string(kept + History.ASIDE), FileAccess.file_exists(kept + History.FRESH)], ["{\"damaged\":", visits.call(9), false], "and every file is as it was")
	DirAccess.remove_absolute(kept + ".damaged")
	same(count.call(), 9, "the next start puts the old file back")
	same(FileAccess.get_file_as_string(kept + ".damaged"), "{\"damaged\":", "and keeps the damaged one")
	check(History.new(kept).add(table, version, 60, 9500) and count.call() == 10, "then saving goes on")
	# A whole text that could not be given its name, here because the folder is read-only. It is
	# the last whole save, and nothing is written over it either. (365 is r-x for everybody, which
	# holds no rename in; 493 puts the folder back.)
	DirAccess.remove_absolute(kept)
	DirAccess.remove_absolute(kept + History.ASIDE)
	DirAccess.remove_absolute(kept + ".damaged")
	_write("kept.json.new", visits.call(7))
	FileAccess.set_unix_permissions(folder, 365)
	History.recover(kept, History.complete_history)
	FileAccess.set_unix_permissions(folder, 493)
	same(History._unsettled.has(kept), true, "the file is remembered")
	same(History.write_safely(kept, visits.call(1)), ERR_FILE_CANT_WRITE, "nothing is saved over a text that waits")
	same(FileAccess.get_file_as_string(kept + History.FRESH), visits.call(7), "the whole text is as it was")
	same([count.call(), beside.call()], [7, [0, 0]], "the next start gives it its name, with nothing left beside")


## A cabinet of its own, so that the counts in the other tests stay simple.
func _tiltburst() -> void:
	var usual := folder
	folder = usual.path_join("with-tiltburst")
	var place := folder.path_join("Tiltburst")
	var entry := _entry("Tiltburst", "Tiltburst", "", "2026")
	_write("Config/PinballX.ini", "[System_14]\nName=Tiltburst\nEnabled=True\nSystemType=0\nWorkingPath=%s\nExecutable=tiltburst.exe\nParameters=\n[System_15]\nName=PinPort\nEnabled=True\nWorkingPath=%s\nExecutable=PinPort.exe\n" % [place, place])
	_write("Databases/Tiltburst/Tiltburst.xml", "<menu>" + entry + entry + "</menu>")
	_write("Databases/PinPort/PinPort.xml", "<menu>" + _entry("PinPort", "PinPort", "", "2026") + "</menu>")
	var library := _open()
	same(library.games.map(func(game): return game.title), ["PinPort", "Tiltburst"], "without its tables the game itself is there")
	_write("Tiltburst/tables/widows-wake/table.json", JSON.stringify({"meta": {"name": "Widow's Wake", "author": "Tiltburst"}}))
	_write("Tiltburst/tables/night-hive/table.json", JSON.stringify({"meta": {"name": "Night Hive", "author": "Tiltburst"}}))
	_write("Tiltburst/tables/plain/table.json", "{\"meta\": {}, \"playfield\": {}}")
	_write("Tiltburst/tables/nameless/table.json", "{\"meta\": {\"name\": \"\", \"author\": \"Someone\"}}")
	_write("Tiltburst/tables/damaged/table.json", "{\"meta\"")
	_write("Tiltburst/tables/empty/rules.lua", "")
	_write("Media/PinPort/readme.txt", "no pictures")
	var painting := Image.create_empty(100, 200, false, Image.FORMAT_RGB8)
	painting.fill(Color.RED)
	painting.fill_rect(Rect2i(0, 40, 100, 80), Color.BLUE)
	_write_bytes("Tiltburst/tables/night-hive/cabinet.png", painting.save_png_to_buffer())
	library = _open()
	same(library.games.map(func(game): return game.title), ["nameless", "Night Hive", "PinPort", "Widow's Wake"], "its tables take its place, once each")
	var hive := _game(library, "Night Hive")
	same([hive.origin(), hive.engines(), hive.versions.size()], ["Tiltburst 2026", PackedStringArray(["Tiltburst"]), 1], "facts of a table")
	same(History.name_of(hive.versions[0]), "Tiltburst/night-hive", "every table has its own history")
	var fields := Launch.plan(hive.versions[0], library.settings)
	same(fields.exe.replace("\\", "/"), place.path_join("tiltburst.exe"), "one program for all")
	same(fields.args, "--table \"night-hive\"", "told which table to open")
	same(Launch.plan(_game(library, "PinPort").versions[0], library.settings).args, "", "other games are started as before")
	var media := Media.new(folder, library.titles)
	media.scan()
	same([media.find(hive, "table"), media.find(hive, "logo")], [place.path_join("tables/night-hive/cabinet.png"), ""], "its painting is the picture")
	same(media.find(_game(library, "Widow's Wake"), "table"), "", "a table without a painting")
	var prepare := Prepare.new(folder.path_join("pictures"), media)
	same(prepare.plan(library.games), 2, "playfield and backglass")
	prepare.start()
	while not prepare.poll():
		OS.delay_msec(5)
	var base := folder.path_join("pictures").path_join(Prepare.file_id(hive))
	var glass := Image.load_from_file(base + ".glass.jpg")
	same(glass.get_size(), Vector2i(200, 160), "the backglass is the part with the main figure")
	check(glass.get_pixel(100, 6).b > 0.8 and glass.get_pixel(100, 153).b > 0.8, "and nothing else")
	check(Image.load_from_file(base + ".full.jpg").get_pixel(200, 20).r > 0.8, "the playfield is complete")
	same(Tiltburst.tables({"executable": "tiltburst.exe"}), [] as Array[Dictionary], "an entry without a folder")
	check(not Tiltburst.is_painting(folder.path_join("Media/PinPort/Backglass Images/cabinet.png")), "a backglass that has the same file name stays whole")
	_write_bytes("Media/Tiltburst/Backglass Images/Night Hive.png", Image.create_empty(160, 120, false, Image.FORMAT_RGB8).save_png_to_buffer())
	_write_bytes("Media/Tiltburst/Wheel Images/Night Hive.png", Image.create_empty(60, 30, false, Image.FORMAT_RGBA8).save_png_to_buffer())
	media.scan()
	same([media.find(hive, "glass"), media.find(hive, "logo")], [folder.path_join("Media/Tiltburst/Backglass Images/Night Hive.png"), folder.path_join("Media/Tiltburst/Wheel Images/Night Hive.png")], "its own backglass and logo in PinballX's folder count first")
	same(media.find(hive, "table"), place.path_join("tables/night-hive/cabinet.png"), "the painting stays its playfield")
	folder = usual


func _playing() -> void:
	var art := Art.new()
	art.folder = folder.path_join("pictures")
	root.add_child(art)
	var app := App.new()
	app.library = _open()
	app.art = art
	app.store = Store.new(folder.path_join("f2.cfg"))
	app.history = History.new(folder.path_join("h2.json"))
	app.sheet.ask = func(version): return "" if version.engine != "Pinball FX3" else "Not here."
	app.can_play = true
	var asked := []
	var left := [0]
	app.play.connect(func(game, version): asked.append([game.title, version.engine, version.file]))
	app.leave.connect(func(): left[0] += 1)
	root.add_child(app)
	await process_frame
	app.show_view(Views.MINE, _game(app.library, "The Walking Dead"))
	app.act("start")
	same([app.sheet.choices()[0].lines, app.sheet._playable.size()], [["PLAY"], 1], "one version")
	app.act("exit")
	app.sheet.ask = func(_version): return ""
	app.show_view(Views.MINE, _game(app.library, "The Addams Family"))
	app.act("start")
	same(app.sheet.choices().filter(func(c): return c.id == app.sheet.PLAY).map(func(c): return c.version.engine), ["Pinball FX3"], "one Play for both programs, with the one played last")
	app.act("next")
	same(app.sheet.choices()[0].version.engine, "Visual Pinball 9", "tilt changes the program")
	app.act("next")
	same(app.sheet.choices()[0].version.engine, "Pinball FX3", "and goes round")
	app.act("exit")
	app.sheet.ask = func(version): return "" if version.engine != "Pinball FX3" else "Not here."
	app.show_view(Views.MINE, _game(app.library, "The Walking Dead"))
	app.act("start")
	app.act("start")
	same(asked, [["The Walking Dead", "Visual Pinball 9", "twd"]], "start twice plays")
	for action in ["start", "right", "exit", "launch"]:
		app.act(action)
	same([asked.size(), app.sheet.is_open(), left[0]], [1, true, 0], "buttons belong to the game")
	app.played(app.sheet.game.versions[0], 0, "It did not start.")
	same([app.sheet.busy, app.sheet.problem, app.sheet.game.starts], ["", "It did not start.", 0], "says what happened")
	app.act("start")
	same([asked.size(), app.sheet.problem], [2, ""], "and tries again")
	var said := []
	app.says.connect(func(rows): said.append(" ".join(rows)))
	app.played(app.sheet.game.versions[0], 44)
	same([app.sheet.after, said], [0, []], "a short look is no game")
	app.act("start")
	app.sheet.choice = 1
	app.played(app.sheet.game.versions[0], 200)
	same([app.sheet.game.starts, app.wall.current().title], [1, "The Walking Dead"], "played")
	same([app.sheet.after, app.sheet.choice, said], [3, 0, ["GAME OVER"]], "says how long, and offers another go")
	same(app.wall.sections[app.wall.section()].name, "Recently played", "the wall behind it is up to date")
	app.act("start")
	app.played(app.sheet.game.versions[0], 50, "Game still open. Restart the PC if it stays on screen.")
	same([app.sheet.game.starts, app.sheet.after, said], [2, 0, ["GAME OVER", ""]], "a game that is hard to close counts without celebrating")
	app.act("exit")
	same([app.sheet.is_open(), app.leaving.visible], [false, false], "exit closes the table")
	same([app.sheet.after, said[-1]], [0, ""], "and the game is forgotten")
	app.show_view(Views.LETTERS, _game(app.library, "Gold Strike"))
	app.act("start")
	same(app.sheet._playable.map(func(v): return v.note), ["", "Margoni"], "two versions of one program")
	app.act("right")
	app.act("previous")
	same([app.sheet.version_at, app.sheet.choice], [1, 0], "tilt changes the version and returns to Play")
	app.act("start")
	same(asked[-1][2], "Gold Strike M", "the second version")
	app.played(app.sheet.game.versions[1], 300)
	app.act("exit")
	app.act("start")
	same([app.sheet.version_at, app.sheet.choice], [1, 0], "opens on the version played last")
	app.act("down")
	same(app.sheet.choices()[app.sheet.choice].lines[0], "Next by Gottlieb", "down goes to the choice below")
	app.act("up")
	same(app.sheet.choice, 0, "and up again")
	app.act("up")
	same(app.sheet.choice, 0, "nothing above")
	app.act("exit")
	app.sheet.ask = func(_version): return "Not here."
	app.act("start")
	same([app.sheet.choices()[0].lines[0], app.sheet.refusal, app.sheet.choice], ["Back to the wall", "Not here.", 0], "a table that cannot be started")
	app.act("start")
	check(not app.sheet.is_open(), "start twice does no harm there")
	app.act("exit")
	check(app.leaving.visible, "exit on the wall asks")
	check(app.wall.modulate.v < 0.5, "the wall steps back")
	app.act("start")
	same([app.leaving.visible, left[0]], [false, 0], "stay is the first choice")
	same(app.wall.modulate, Color.WHITE, "and is lit again")
	app.act("exit")
	app.act("exit")
	same([app.leaving.visible, left[0]], [false, 0], "exit twice stays as well")
	app.act("exit")
	app.act("right")
	app.act("start")
	same([left[0], app.leaving.waiting], [1, true], "go to PinballX")
	app.act("start")
	app.act("exit")
	same(left[0], 1, "only once")
	app.stay("It did not open.")
	app.act("exit")
	check(not app.leaving.visible, "can stay after a failure")
	_shutdown(app)
	same(left[0], 1, "shutdown never requests PinballX")
	app.can_play = false
	app.act("exit")
	same(left[0], 2, "without the runner there is no question")
	app.free()
	# It waits for pictures that are still being read when it leaves the tree.
	root.remove_child(art)
	art.free()


## Somebody walks away from an open menu. It must not stay on the screen all night.
func _left_open(app: App) -> void:
	var asked := []
	app.shutdown.connect(func(): asked.append("shutdown"))
	app.leave.connect(func(): asked.append("leave"))
	app.act("launch")
	same([app.sheet.reading, app.may_rest()], [true, true], "Details give way")
	app.show_off()
	check(not app.sheet.reading, "and close, so that the next table can be seen")
	for i in 200:
		await process_frame
	check(app.is_resting(), "another table after Details")
	app.wake()
	for page in [Leave.CABINET, Leave.OPTIONS, Leave.CONFIRM]:
		app.leaving.open(page)
		check(app.may_rest(), "a menu gives way")
		app.show_off()
		check(not app.leaving.visible, "and closes")
		app.wake()
		app.leaving.open(page)
		app.sleep()
		check(not app.leaving.visible, "also when everything goes dark")
		app.wake()
	same(asked, [], "without doing anything")
	app.leaving.open()
	app.leaving.waiting = true
	check(not app.may_rest(), "but PinballX or the shutdown is on its way")
	app.leaving.visible = false
	app.leaving.waiting = false
	app.act("start")


func _dressing_up() -> void:
	var art := Art.new()
	art.folder = folder.path_join("parade")
	DirAccess.make_dir_recursive_absolute(art.folder)
	root.add_child(art)
	var app := App.new()
	app.library = _open()
	app.art = art
	app.store = Store.new(folder.path_join("f3.cfg"))
	app.can_play = true
	app.sheet.ask = func(version): return "No." if version.engine == "Pinball FX3" else ""
	var picture := Image.create_empty(16, 16, false, Image.FORMAT_RGB8)
	for game in app.library.games:
		for ending in [".full.jpg", ".glass.jpg"]:
			picture.save_jpg(art.folder.path_join(Prepare.file_id(game) + ending))
	app.library.games[0].kind = "arcade game"
	root.add_child(app)
	await process_frame
	var line := app._line_up()
	check(line.size() > 3 and app.library.games[0] not in line, "%d tables to dress up as, no arcade games" % line.size())
	check(line.all(func(game): return game.versions.any(func(version): return version.engine != "Pinball FX3")), "only tables that can be started")
	app.act("launch")
	app.act("right")
	var before := [app.view, app.wall.index]
	app.act("exit")
	app.show_off()
	for i in 90:
		await process_frame
	same([app.sheet.is_open(), app.sheet.idle, app.leaving.visible], [true, true, false], "another table instead of the question")
	same([app.view, app.wall.index], before, "the wall keeps its place")
	app.wake()
	same([app.sheet.is_open(), app.view, app.wall.index], [false] + before, "and shows it again")
	check(not app.is_resting(), "the rest is over, although the picture still shrinks")
	app.hold(1)
	check(not app.may_rest(), "somebody holds a flipper")
	app.release(1)
	check(app.may_rest(), "and lets go")
	app.show_off()
	for i in 90:
		await process_frame
	var first := app.sheet.game
	app.show_off()
	for i in 200:
		await process_frame
	check(app.sheet.game != first and app.sheet.idle, "the next one follows")
	var shown := app.sheet.game
	app.take()
	same([app.sheet.is_open(), app.sheet.idle, app.wall.current(), app.sheet.busy], [true, false, shown, ""], "Start keeps the table and does not play yet")
	await _left_open(app)
	app.act("exit")
	app.show_off()
	check(app._next != null, "a table waits to be shown")
	app.pull(0.6)
	same([app._next, app.is_pulled()], [null, true], "a pull cancels the table that was about to be shown")
	app.pull(0.0)
	app.act("start")
	check(not app.sheet.idle, "a table opened later is an ordinary one")
	_handover(app)
	app.free()
	root.remove_child(art)
	art.free()


## An opened table gives way to the idle show. The fade takes a quarter of a second, and a button
## in it must never reach the table that goes.
func _handover(app: App) -> void:
	var opened := app.sheet.game
	var other: Game = app.library.games.filter(func(game): return game != opened and app._can_be_suggested(game))[0]
	app.sheet.settle()
	app.sheet.after = 5
	app.sheet.rebuild()
	app.sheet.swap(other, Rect2())
	app.sheet._process(0.1)
	same([app.is_resting(), app.sheet.game], [true, opened], "the cabinet rests as soon as the fade begins")
	check(not app.sheet.looks_idle(), "and the table does not change its layout before it is dark")
	app.take()
	for i in 20:
		app.sheet._process(0.1)
	same([app.sheet.game, app.sheet.idle, app.sheet.busy], [opened, false, ""], "Start in the fade keeps the table that is still shown")
	same(app.sheet.choices()[0].label, "PLAY", "and it is ready for a new player")
	app.sheet.swap(other, Rect2())
	for i in 20:
		app.sheet._process(0.1)
	same([app.sheet.game, app.sheet.idle, app.sheet.looks_idle()], [other, true, true], "without a button the other table comes")
	app.sheet.swap(opened, Rect2())
	app.sheet._process(0.1)
	check(app.sheet.looks_idle(), "from one idle table to the next it stays one")
	for i in 20:
		app.sheet._process(0.1)
	app.sheet.swap(other, Rect2())
	for i in 20:
		app.sheet._process(0.1)
	app.wake()
	# Programs can disappear while the line of tables waits.
	var ask := app.sheet.ask
	app._parade = [opened, other] as Array[Game]
	app.sheet.ask = func(version): return "Gone." if version in opened.versions else ""
	app.show_off()
	same(app._next, other, "a table that cannot be started any more is left out")
	app._next = null
	app.sheet.ask = ask
	# GAME OVER belongs to the table, also when only the way back is left.
	var said := []
	var hear := func(rows): said.append(rows)
	app.says.connect(hear)
	app.sheet.open(opened, Rect2())
	app.sheet.after = 5
	app._choose(Sheet.BACK)
	same([app.sheet.after, said], [0, [PackedStringArray()]], "Back to the wall clears GAME OVER")
	app.says.disconnect(hear)


## The idle table says how to go on, in large print too, and its lines stay where they are.
func _idle_print() -> void:
	var sheet := Sheet.new()
	sheet.size = App.SIZE
	sheet.art = Art.new()
	var game := _game(_open(), "Gold Strike")
	for large in [false, true]:
		sheet.large_print = large
		var sizes := sheet.idle_sizes()
		if large:
			check(sizes.x >= 64 and sizes.y >= 64 and sizes.z >= 64, "as large as the other commands at 200 %")
		else:
			same(sizes, Vector3i(44, 54, 42), "the usual sizes")
		# START and its sentence share a row, and the flippers' line keeps room for its arrows.
		check(Sheet.MARGIN + Look.key_width("START", sizes.x) + 20 + Look.width(Look.SEMIBOLD, "opens this table", sizes.y) <= App.SIZE.x - Sheet.MARGIN, "START and its sentence fit in one row")
		var span := Look.width(Look.SEMIBOLD, "FLIPPER BUTTONS SHOW ALL TABLES", sizes.z)
		check((App.SIZE.x - span) / 2 - 60 >= sizes.z, "the flippers' line leaves room for its arrows")
		check(1706 + sizes.x * 0.72 < 1840 - sizes.z * 0.56, "the two lines do not touch")
		check(1840 + sizes.z * 0.56 <= App.SIZE.y, "the last line stays on the screen")
		sheet.open(game, Rect2())
		sheet.idle = true
		sheet.amount = 1.0
		root.add_child(sheet)
		sheet.set_process(false)
		sheet.queue_redraw()
		await process_frame
		await process_frame
		root.remove_child(sheet)
	sheet.art.free()
	sheet.free()


## The wall remembers where the player was when Inlane closed.
func _resume() -> void:
	var art := Art.new()
	art.folder = folder.path_join("pictures")
	root.add_child(art)
	var path := folder.path_join("resume.cfg")

	var open := func() -> App:
		var app := App.new()
		app.library = _open()
		app.art = art
		app.store = Store.new(folder.path_join("fr.cfg"))
		app.resume = Resume.new(path)
		root.add_child(app)
		return app

	var app: App = open.call()
	await process_frame
	same([app.view, app.wall.current().title], [Views.MINE, "The Addams Family"], "without a memory everything opens as before")
	app.act("launch")
	app.act("right")
	var chosen := app.wall.current()
	var section: String = app.wall.sections[app.wall.section()].name
	app._process(0.5)
	check(not FileAccess.file_exists(path), "not written while the wall may still be moving")
	for i in 8:
		app._process(0.25)
	check(FileAccess.file_exists(path), "written once the wall settles")
	var saved := Resume.new(path).read()
	same([saved.get("view"), saved.get("section"), saved.get("game")], ["A to Z", section, chosen.id], "arrangement, section and table")
	app.free()

	var again: App = open.call()
	await process_frame
	same([again.view, again.wall.current().id], [Views.LETTERS, chosen.id], "the player finds the table where it was left")
	same(again.wall.sections[again.wall.section()].name, section, "in its section")
	again.free()

	Resume.new(path).write("A to Z", "No such section", chosen.id)
	var anywhere: App = open.call()
	await process_frame
	same(anywhere.wall.current().id, chosen.id, "a section that is gone still finds the table")
	anywhere.free()

	Resume.new(path).write("Makers", "Gottlieb", "gone-1900")
	var lost: App = open.call()
	await process_frame
	same([lost.view, lost.wall.index], [Views.MAKERS, 0], "the arrangement outlives a table that is gone")
	lost.free()

	Resume.new(path).write("Nowhere", "", chosen.id)
	var odd: App = open.call()
	await process_frame
	same([odd.view, odd.wall.current().title], [Views.MINE, "The Addams Family"], "an unknown arrangement opens as before")
	odd.free()

	_write(path, "this is not a ConfigFile at all")
	var corrupt: App = open.call()
	await process_frame
	same([corrupt.view, corrupt.wall.current().title], [Views.MINE, "The Addams Family"], "a damaged memory opens as before")
	corrupt.free()

	_write(path, "[position]\nview=3\nsection=4\ngame=5\n")
	var wrong: App = open.call()
	await process_frame
	same([wrong.view, wrong.wall.current().title], [Views.MINE, "The Addams Family"], "wrong types open as before")
	wrong.free()

	root.remove_child(art)
	art.free()


## Start on the empty screen reads the lists again.
func _retry() -> void:
	_write("retry/Config/PinballX.ini", "[VisualPinball]\nEnabled=True\n")
	_write("retry/Databases/Visual Pinball/Visual Pinball.xml", "<menu></menu>")
	var library := Library.new()
	library.open(folder.path_join("retry"), "")
	check(library.games.is_empty() and not library.problem.is_empty(), "no tables, a reason")
	var art := Art.new()
	art.folder = folder.path_join("retry-pictures")
	root.add_child(art)
	var app := App.new()
	app.library = library
	app.art = art
	app.store = Store.new(folder.path_join("retry.cfg"))
	var lit: Array = []
	app.lit.connect(func(game): lit.append(game))
	root.add_child(app)
	await process_frame
	check(not app.problem.is_empty() and not app.wall.visible and not app.console.visible, "the empty screen")
	same(lit, [null], "the backglass is told there is nothing")
	app.load_library()
	same([app.problem, app._loaded], [library.problem, library.revision], "loading the same revision again changes nothing")
	# Now tables are switched on.
	_write("retry/Databases/Visual Pinball/Visual Pinball.xml", "<menu>"
		+ _entry("taf", "The Addams Family (Midway 1992)", "Midway", "1992")
		+ _entry("bk", "Black Knight (Williams 1980)", "Williams", "1980")
		+ _entry("tz", "Twilight Zone (Williams 1993)", "Williams", "1993") + "</menu>")
	library.open(folder.path_join("retry"), "")
	same(library.games.size(), 3, "the new list has the tables")
	app.load_library()
	same([app.problem, app.wall.visible, app.wall.current().title], ["", true, "The Addams Family"], "the wall is back after the retry")
	check(app.sheet.peers.size() == 3 and app.console.views.size() == 5, "peers and orders were rebuilt")
	app.load_library()
	same(app._loaded, library.revision, "and not applied twice")
	# And off again.
	_write("retry/Databases/Visual Pinball/Visual Pinball.xml", "<menu></menu>")
	library.open(folder.path_join("retry"), "")
	app.load_library()
	check(not app.problem.is_empty() and not app.wall.visible, "an empty reload returns to the empty screen")
	same(lit[-1], null, "the backglass is cleared again")
	app.free()
	root.remove_child(art)
	art.free()


## The plunger picks a table: a favourite, one that was played before, or a new one.
func _shooting() -> void:
	var art := Art.new()
	art.folder = folder.path_join("parade")
	root.add_child(art)
	var app := App.new()
	app.library = _open()
	app.art = art
	app.store = Store.new(folder.path_join("f5.cfg"))
	app.can_play = true
	app.sheet.ask = func(version): return "No." if version.engine == "Pinball FX3" else ""
	var games := app.library.games
	for i in games.size():
		games[i].kind = "arcade game" if i == 0 else ""
		games[i].favourite = i in [0, 1, 2, 3]
		games[i].last_played = 100 if i in [0, 1, 4, 5] else 0
		for version in games[i].versions:
			version.engine = "Pinball FX3" if i == 6 else "Future Pinball"
	var lit: Array[Game] = []
	app.lit.connect(func(game): lit.append(game))
	root.add_child(app)
	await process_frame
	for part: Node in [app, app.wall, app.ball]:
		part.set_process(false)
	app.show_view(Views.LETTERS, games[1])
	var asked := [0]
	app.sheet.ask = func(version): asked[0] += 1; return "No." if version.engine == "Pinball FX3" else ""
	app.pools()
	same(asked[0], games.size() - 1, "every version is checked once, and the arcade game not at all")
	app.pools()
	same(asked[0], games.size() - 1, "and the answer is remembered for the next pull")
	app.forget_refusals()
	app.pools()
	same(asked[0], games.size() * 2 - 2, "until a game is over")
	var lists := app.pools()
	same(lists[0], [games[2], games[3]], "favourites without the arcade game and the current table")
	same(lists[1], [games[4], games[5]], "played before, and no favourites")
	check(games[6] not in lists[2] and lists[2].size() == games.size() - 7, "never played, and only what can be started")
	app.pull(0.2)
	same(Array(app.console.counts), [lists[0].size(), lists[1].size(), lists[2].size()], "real counts after exclusions")
	same([app.console.shots.size(), app.is_pulled(), app.may_rest()], [3, true, false], "a pull shows three plates")
	app.pull(0.0)
	same([app.is_pulled(), app.wall.current(), app.may_rest()], [false, games[1], true], "eased back: nothing happens")
	var before := lit.size()
	app.pull(0.2)
	app.shoot(0.2)
	check(app.ball.flying and app.wall.unlit and lit.size() == before, "the ball flies, and the backglass waits")
	check(app.wall.current() in [games[2], games[3]], "to a favourite after a short pull")
	app.pull(0.9)
	check(not app.is_pulled(), "no second pull meanwhile")
	var target := app.wall.current()
	app.shoot(0.9)
	same(app.wall.current(), target, "and no second shot")
	for i in 25:
		app.ball._process(0.05)
	same([app.ball.flying, app.wall.unlit, lit[-1], app.sheet.is_open()], [false, false, target, false], "it lands, and the table is lit but not opened")
	app.shoot(0.6)
	same([app.ball.flying, app.wall.current()], [false, target], "a shot whose pull showed no plates does nothing")
	app.pull(0.6)
	app.shoot(0.6)
	check(app.wall.current() in [games[4], games[5]], "a longer pull: played before")
	target = app.wall.current()
	check(not app.act("start"), "a press during the flight")
	same([app.ball.flying, app.sheet.is_open(), app.wall.current(), lit[-1], app.console._game], [false, false, target, target, target], "only ends it, with the same table everywhere")
	app.settle()
	same(app.wall.dusk, 1.0, "the light is back")
	app.pull(1.0)
	app.shoot(1.0)
	app.settle()
	check(app.wall.current().last_played == 0 and not app.wall.current().favourite, "a full pull: never played")
	app.act("start")
	target = app.wall.current()
	app.pull(1.0)
	app.shoot(1.0)
	same([app.is_pulled(), app.ball.flying, app.wall.current()], [false, false, target], "nothing while a table is open")
	app.act("exit")
	app.act("exit")
	app.pull(1.0)
	app.shoot(1.0)
	same([app.leaving.visible, app.is_pulled(), app.ball.flying], [true, false, false], "nor in the exit menu")
	app.act("exit")
	# Many new tables: none comes twice within ten shots.
	var many := games.duplicate()
	for i in 12:
		var extra := Game.new()
		extra.id = "extra%d" % i
		extra.title = "Extra %d" % i
		extra.letter = "E"
		extra.versions = [{"engine": "Future Pinball", "note": "", "section": "FuturePinball"}] as Array[Dictionary]
		many.append(extra)
	app.library.games = many
	app.show_view(Views.LETTERS)
	app._shots.clear()
	var hit := []
	for i in 10:
		app.pull(1.0)
		app.shoot(1.0)
		app.settle()
		hit.append(app.wall.current())
	check(range(10).all(func(i): return hit.count(hit[i]) == 1), "ten shots, ten tables")
	for game in many:
		game.favourite = false
		game.last_played = 0
	app.pull(0.13)
	same(app.console.shots, PackedStringArray(["NEVER PLAYED"]), "an empty pool has no plate")
	app.pull(0.0)
	many[1].favourite = true
	app.pull(0.2)
	check(app.console.shots.size() == 2 and app.console.counts[0] == 1, "only two populated pools")
	app.pull(0.0)
	for i in 3:
		app.pull(0.2)
		app.shoot(0.2)
		app.settle()
		same(app.wall.current(), many[1], "a pool of one has to repeat it")
	target = app.wall.current()
	app.pull(0.2)
	app.sheet.ask = func(_version): return "No."
	app.shoot(0.2)
	app.settle()
	same([app.is_pulled(), app.ball.flying, app.wall.current(), app.wall.dusk], [false, false, target, 1.0], "a shot whose pool has broken puts the light back")
	app.pull(1.0)
	check(app.is_pulled() and app.console.shots.is_empty(), "empty pool holds the explanation until release")
	app.shoot(1.0)
	same([app.is_pulled(), app.ball.flying, app.wall.current()], [false, false, target], "without a table that can be started nothing happens")
	app.sheet.ask = func(_version): return ""
	app.wall.still = true
	app.pull(1.0)
	app.shoot(1.0)
	same([app.ball.flying, lit[-1]], [false, app.wall.current()], "reduced motion: there at once, without a ball")
	same([Ball.path(0.0, Vector2(300, 700)), Ball.path(1.0, Vector2(300, 700))], [Ball.LANE, Vector2(300, 700)], "the way of the ball")
	for time in [Ball.UP, Ball.OVER]:
		check(Ball.path(time - 0.0001, Vector2(300, 700)).distance_to(Ball.path(time, Vector2(300, 700))) < 3.0, "without a jump at %.2f s" % time)
	app.free()
	root.remove_child(art)
	art.free()


## Reduced motion, and the lamps that go out and come on again.
func _lamps() -> void:
	var art := Art.new()
	art.folder = folder.path_join("parade")
	root.add_child(art)
	var app := App.new()
	app.library = _open()
	app.art = art
	app.store = Store.new(folder.path_join("f4.cfg"))
	app.can_play = true
	var glass := Glass.new()
	glass.art = art
	app.lit.connect(glass.show_table)
	app.lamps.connect(glass.light)
	app.sheet.ask = func(_version): return ""
	root.add_child(app)
	root.add_child(glass)
	await process_frame
	# From here on the test alone moves the time on.
	for part: Node in [app, app.wall, app.sheet, glass]:
		part.set_process(false)
	app.settle()
	glass.settle()
	app.dim(0.45, 0.12)
	app._process(0.05)
	check(app.wall.dusk < 1.0 and app.wall.dusk > 0.45, "the light goes down")
	for i in 3:
		app._process(0.05)
	same(app.wall.dusk, 0.45, "and ends exactly where it should")
	# Every picture that arrives draws the wall, too.
	while not (art._waiting.is_empty() and art._loading.is_empty() and art._loaded.is_empty()):
		await process_frame
	await process_frame
	await process_frame
	var drawn := [0]
	app.wall.draw.connect(func(): drawn[0] += 1)
	for i in 5:
		app._process(0.05)
		await process_frame
	same(drawn[0], 0, "then the wall is not drawn any more")
	app.dim(1.0, 0.6)
	app._process(5.0)
	check(app.wall.dusk < 0.7, "a long first frame does not swallow the change")
	app.settle()
	same(app.wall.dusk, 1.0, "settle ends it")
	app.shutdown.connect(func(): pass)
	for action in ["exit", "right", "right", "right", "right", "start", "right", "start"]:
		app.act(action)
	for i in 20:
		app._process(0.05)
		glass._process(0.05)
	same([app.leaving.waiting, app.wall.dusk, glass._warm[0], glass._warm[5]], [true, 0.0, 0.0, 0.0], "all lamps go out for a shutdown")
	app.stay("The PC is still on.")
	for i in 20:
		app._process(0.05)
		glass._process(0.05)
		await process_frame
	same([app.wall.dusk, glass._warm[0], glass._warm[5]], [1.0, 1.0, 1.0], "and come on again if it is refused")
	var bare := Glass.new()
	bare.art = art
	for on in [false, true]:
		bare.light(on)
		for i in 40:
			bare._process(0.05)
	same([bare._on, bare._game], [true, null], "also without a single table")
	bare.free()
	app.act("exit")
	for part in [app.wall, app.sheet, glass]:
		part.still = true
	app.show_view(Views.LETTERS)
	app.wall.select(0)
	app.settle()
	app.wall.select(app.wall.cells.size() - 1)
	app.wall._process(0.016)
	same([app.wall.scroll, app.wall._glow[app.wall.index], app.wall._glow.get(0, 0.0)], [app.wall._wanted(), 1.0, 0.0], "reduced motion: the wall is there at once")
	app.dim(0.45, 0.12)
	app._process(0.016)
	same(app.wall.dusk, 0.45, "and so is its light")
	app.settle()
	app._moved()
	# The pause before the backglass follows stays. Its picture has to be there, too.
	glass._process(Glass.PAUSE)
	for i in 100:
		if glass._is_loaded():
			break
		await process_frame
	glass._process(0.016)
	var digits := glass._digits()
	same([glass._game, glass._warm[0], glass._warm[5]], [app.wall.current(), 1.0, 1.0], "the bulbs")
	check(range(4).all(func(i): return digits[i] < 0 or glass._reels[i] == digits[i]), "and the reels")
	app.act("start")
	app.sheet._process(0.06)
	check(absf(app.sheet.amount - 0.5) < 0.01, "a table fades in")
	app.sheet._process(0.07)
	same(app.sheet.amount, 1.0, "within 120 ms")
	app.wall.pace = Wall.Pace.RUSH
	app.wall._process(0.016)
	check(app.wall.gloom < 1.0 and app.wall.gloom > 0.0, "the dark of a fast run still comes gradually")
	check(app.wall.rush < 1.0 and app.wall.rush > 0.0, "and so does its sign")
	app.free()
	glass.free()
	root.remove_child(art)
	art.free()


func _shutdown(app: App) -> void:
	var requests := []
	app.shutdown.connect(func(): requests.append("shutdown"))
	var question := app.leaving
	var before := app.wall.current()
	for action in ["exit", "right", "right", "right", "start"]:
		app.act(action)
	same([question.choice, requests.size(), app.may_rest()], [Leave.TEXT, 0, true], "three right opens Display, no shutdown")
	for large in [false, true]:
		question.large_print = large
		question.still = large
		question.parade = not large
		same(question.label(Leave.TEXT), "Text 100%" if large else "Text 200%", "text choice names the next size")
		same(question.label(Leave.MOTION), "Motion full" if large else "Motion reduced", "motion choice names the next state")
		same(question.label(Leave.SHOW), "Idle show on" if large else "Idle show off", "idle choice names the next state")
	question.large_print = false
	question.still = false
	question.parade = true
	app.act("exit")
	same(question.choice, Leave.DISPLAY, "back on Display")
	app.act("exit")
	for action in ["exit", "left", "right", "right", "right", "right", "right"]:
		app.act(action)
	same(question.choice, Leave.POWER, "shutdown is last and does not wrap")
	app.act("start")
	same([question.choice, question.waiting, requests.size()], [Leave.CANCEL, false, 0], "confirmation defaults to Cancel")
	app.act("start")
	same([question.visible, requests.size()], [false, 0], "a double press cancels safely")
	for action in ["exit", "spin_right", "slide_right", "right", "right", "start", "left", "up", "down", "launch"]:
		app.act(action)
	same(question.choice, Leave.CANCEL, "no other direction can select shutdown")
	app.act("right")
	same(question.choice, Leave.SHUT_DOWN, "right selects the confirmation")
	app.act("left")
	same(question.choice, Leave.CANCEL, "left returns to Cancel")
	app.act("right")
	app.act("exit")
	same([question.visible, requests.size(), app.wall.current()], [false, 0, before], "Exit cancels and restores the same table")
	for action in ["exit", "right", "right", "right", "right", "start", "right", "start", "start", "exit", "left"]:
		app.act(action)
	same([requests.size(), question.waiting, question.visible], [1, true, true], "exactly one shutdown request while waiting")
	app.stay("The PC is still on.")
	same([question.choice, question.problem, question.waiting], [Leave.STAY, "The PC is still on.", false], "a failure returns to Stay here")
	app.act("start")
	same([requests.size(), question.visible], [1, false], "back to the wall without retrying")


## The idle show cannot run without the idle timer, and the choice says so.
func _display_choices() -> void:
	var question := Leave.new()
	question.open(Leave.OPTIONS)
	check(question.choices().all(func(item): return item.enabled), "every display choice can be used")
	question.timer_off = true
	same(question.label(Leave.SHOW), "Timer off", "a disabled timer offers no action")
	same(question.choices().map(func(item): return item.enabled), [true, true, false, true], "only the idle show is off limits")
	question.free()


## What the app reports, in the order in which it happens.
func _sounding() -> void:
	var art := Art.new()
	art.folder = folder.path_join("parade")
	root.add_child(art)
	var app := App.new()
	app.library = _open()
	app.art = art
	app.store = Store.new(folder.path_join("f6.cfg"))
	app.can_play = true
	app.sheet.ask = func(_version): return ""
	var heard := []
	app.heard.connect(func(event): heard.append(event))
	var after := func(actions: Array) -> Array:
		heard.clear()
		for action in actions:
			app.act(action)
		return heard.duplicate()
	root.add_child(app)
	await process_frame
	for part: Node in [app, app.wall, app.ball]:
		part.set_process(false)
	same(heard, [], "nothing when Inlane opens")
	app.show_view(Views.LETTERS)
	same(after.call(["left", "right", "spin_left", "spin_right", "slide_left", "slide_right", "up", "down"]), [], "choosing a table makes no sound")
	same(after.call(["next", "previous"]), ["next", "previous"], "another section")
	same(after.call(["launch"]), ["press"], "another order")
	app.show_view(Views.LETTERS)
	heard.clear()
	app.act("next")
	app.hold(1, true)
	for i in 14:
		app._process(0.05)
	app.let_go()
	same(heard, ["next", "hurry", "hurry"], "a held Tilt runs from the second section on")
	same(after.call(["start", "left", "right", "next", "exit"]), ["press", "press"], "a table opens and closes")
	same(after.call(["exit", "right", "exit"]), ["press", "press"], "so does the exit menu")
	same(after.call(["start", "start", "start", "exit"]), ["press", "play"], "a table starts, and then it has the sound")
	app.played(app.sheet.game.versions[0], 200)
	same(heard[-1], "over", "it is over")
	heard.clear()
	app.played(app.sheet.game.versions[0], 0, "It did not start.")
	same(heard, [], "it did not start")
	app.act("exit")
	app.show_off()
	app.sleep()
	app.wake()
	same(heard, ["press"], "nothing while nobody plays")
	for game in app.library.games:
		game.kind = ""
	for hit in [["favourite", true, 100], ["known", false, 100], ["new", false, 0]]:
		for game in app.library.games:
			game.favourite = hit[1]
			game.last_played = hit[2]
		app.pull(1.0)
		app.shoot(1.0)
		heard.clear()
		app.ball._process(Ball.DOWN)
		same(heard, [hit[0]], "the ball lands")
	# The switch is in the exit menu, stays there and says what it will do.
	var wanted := []
	app.sound_wanted.connect(func(on): wanted.append(on))
	same(after.call(["exit", "right", "right", "start", "start"]), ["press"], "the switch makes no sound of its own")
	same([app.leaving.choice, app.leaving.visible, wanted], [Leave.SOUND, true, [false, false]], "asks to turn the sound off")
	app.leaving.sound = false
	app.act("start")
	same([app.leaving.label(Leave.SOUND), wanted[-1]], ["Turn sound on", true], "and on again")
	for of in [Leave.STAY, Leave.GO, Leave.SOUND, Leave.DISPLAY, Leave.POWER]:
		for on in [true, false]:
			app.leaving.sound = on
			check(Look.width(Look.SEMIBOLD, app.leaving.label(of), 32) <= 168.0, "fits: " + app.leaving.label(of))
	app.free()
	root.remove_child(art)
	art.free()


func _broken() -> void:
	var library := Library.new()
	check(not library.open(folder.path_join("nothing")), "no PinballX")
	check("not found" in library.problem, "says so")
	_write("empty/Config/PinballX.ini", "[System_1]\nName=X\nEnabled=True\n")
	check(not library.open(folder.path_join("empty")), "no lists")
	check("no tables" in library.problem, "says so too")
	var app := App.new()
	var art := Art.new()
	app.library = library
	app.art = art
	app.store = Store.new(folder.path_join("f.cfg"))
	root.add_child(app)
	for action in ["left", "right", "start", "launch", "up", "next"]:
		app.act(action)
	check(app.problem != "", "stays on the message")
	app.can_play = true
	for action in ["exit", "right", "right", "right", "right", "start"]:
		app.act(action)
	same(app.leaving.choice, Leave.CANCEL, "can still reach shutdown with an empty library")
	app.act("exit")
	check(not app.leaving.visible, "can cancel with an empty library")
	same([app.may_rest(), app.is_resting()], [true, false], "an empty library may go dark")
	app.show_off()
	app.sleep()
	same([app.modulate, app.is_resting(), app.may_rest()], [Color.BLACK, false, true], "it goes dark without a table to show")
	app.wake()
	same(app.modulate, Color.WHITE, "and a touch brings the message back")
	app.free()
	art.free()


## Night has its own print, also on the apron that says that no table can be shown.
func _night() -> void:
	var library := Library.new()
	library.open(folder.path_join("nothing"), "")
	var app := App.new()
	app.library = library
	app.art = Art.new()
	app.store = Store.new(folder.path_join("night.cfg"))
	root.add_child(app)
	var main := Main.new()
	main.app = app
	main.glass = Glass.new()
	main.settings = Settings.new(folder.path_join("night-hours.cfg"))
	var drawn := [0]
	var count := func(): drawn[0] += 1
	app.draw.connect(count)
	for i in 3:
		await process_frame
	for hours in [[0, 24, true], [8, 8, false]]:
		main.settings.write("night", "from", hours[0])
		main.settings.write("night", "to", hours[1])
		main._minute = -1
		drawn[0] = 0
		main._read_clock()
		same([main._night, Look.enamel.v < 0.3], [hours[2], hours[2]], "night from %d to %d" % hours.slice(0, 2))
		for i in 3:
			await process_frame
		check(drawn[0] > 0, "the empty screen is drawn again for the %s" % ("night" if hours[2] else "day"))
		drawn[0] = 0
		for i in 3:
			await process_frame
		same(drawn[0], 0, "and then it rests")
	app.draw.disconnect(count)
	Look.set_night(false)
	main.sound.free()
	main.glass.free()
	main.free()
	app.free()


func _remove(path: String) -> void:
	for sub in DirAccess.get_directories_at(path):
		_remove(path.path_join(sub))
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

## Control missing media and arrival order without depending on the shuffled idle list.
func _sparse() -> void:
	var app := App.new()
	app.library = _open()
	var art := Art.new()
	art.folder = folder.path_join("sparse")
	app.art = art
	app.store = Store.new(folder.path_join("sparse.cfg"))
	root.add_child(app)
	# A real line has no arcade games, and the first entry is one.
	var fit := app.library.games.filter(app._can_be_suggested)
	var a: Game = fit[0]
	var b: Game = fit[1]
	app._parade.assign([a, b])
	app.show_off()
	app._dress_up()
	same(app._next, a, "idle waits for the first pair")
	app._asked_at -= 5001
	app._dress_up()
	same(app._next, b, "five seconds without art advances one candidate")
	var tile := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGB8))
	for kind in ["full", "glass"]:
		art._ready_ones[Prepare.file_id(a) + Art.FILES[kind]] = tile
	art._ready_ones[Prepare.file_id(b) + Art.FILES.full] = tile
	app._dress_up()
	check(not app.is_resting() and app._next == b, "late first pair and half the second leave the wall up")
	art._ready_ones[Prepare.file_id(b) + Art.FILES.glass] = tile
	app._dress_up()
	check(app.is_resting() and app.sheet.game == b, "only a complete current pair is shown")
	app.wake()
	app.show_view(Views.LETTERS, a)
	app.act("start")
	app.sheet.settle()
	var shown := []
	app.lit.connect(func(game): shown.append(game))
	app._next = b
	app._dress_up()
	app.sheet._process(0.1)
	check(shown.is_empty(), "backglass stays on the open table during the fade")
	app.take()
	app.sheet._process(0.4)
	same([app.sheet.game, app.sheet.busy, app.sheet.idle], [a, "", false], "Start cancels the incoming idle table")
	shown.clear()
	app._next = b
	app._dress_up()
	app.sheet._process(0.4)
	same([app.sheet.game, app.sheet.idle, shown], [b, true, [b]], "backglass changes at the actual swap")
	app.take()
	same(app.wall.current(), b, "Start keeps the visible idle machine")
	app._next = a
	app._dress_up()
	app.sleep()
	app.sheet._process(0.4)
	same(app.sheet.game, b, "sleep cancels a pending fade")
	app.wake()
	for game in app.library.games:
		art._missing[Prepare.file_id(game) + Art.FILES.full] = true
	app._next = fit[2]
	app._dress_up()
	check(app._next == null and not app.is_resting(), "last missing picture stops requests")
	app.show_off()
	check(app._next == null and not app.is_resting(), "no eligible art leaves the wall")
	app.free()
	art.free()

func _related() -> void:
	var games: Array[Game] = []
	for i in 4:
		var game := Game.new()
		game.id = "id%d" % i
		game.title = ["Fish Tales", "Getaway", "Twin", "Twin"][i]
		game.sort_key = game.title
		game.year = 1992 + i
		game.maker = "Williams"
		game.versions = [{"engine": "Test", "note": "", "section": "Test"}]
		games.append(game)
		var peers := Views.peers(games)
		if i == 0:
			same(peers, {}, "no promise for a sole maker or sole table in a decade")
		else:
			same([peers[game.id][Views.MAKERS], peers[game.id][Views.DECADES]], ["id0", "id0"], "wrap at %d peers" % games.size())
			same(peers[games[i - 1].id][Views.MAKERS], game.id, "different years are distinct")
	games[1].maker = "wILLIAMS"
	games[2].maker = "Independent"
	games[3].maker = ""
	var fish := games[0]
	fish.favourite = true
	fish.last_played = 10
	games[1].rating = 9
	games[1].rating_source = "IPDB"
	var app := App.new()
	app.library = Library.new()
	app.library.games = games
	app.can_play = true
	app.art = Art.new()
	app.store = Store.new(folder.path_join("related.cfg"))
	root.add_child(app)
	for section in ["Favourites", "Recently played"]:
		app.show_view(Views.MINE, fish, section)
		for action in ["start", "right", "right", "start"]:
			app.act(action)
		same([app.view, app.wall.current(), app.console.back], [Views.MAKERS, games[1], "My tables"], "exact peer within Others")
		for action in ["start", "right", "right", "right", "start", "left", "start", "exit"]:
			app.act(action)
		app.pull(0.5)
		app.act("exit")
		app.wake()
		app.act("exit")
		same([app.view, app.wall.current(), app.wall.sections[app.wall.section()].name], [Views.MINE, fish, section], "nested jump and cancelled pull restore the exact occurrence")
		app.act("exit")
		check(app.leaving.visible, "second Exit opens Cabinet")
		app.act("exit")
	app.show_view(Views.MINE, fish, "Favourites")
	for action in ["start", "right", "right", "start", "left", "start", "right", "start", "exit", "exit"]:
		app.act(action)
	same([fish.favourite, app.wall.current(), app.wall.sections[app.wall.section()].name], [false, fish, "Recently played"], "deleted occurrence falls back to ID")
	app.show_view(Views.RATINGS, fish)
	for action in ["start", "right", "right", "start", "exit"]:
		app.act(action)
	same(app.wall.current(), fish, "Ratings return is not a reorder")
	for action in ["start", "right", "right", "start", "launch"]:
		app.act(action)
	check(not app._return and app.wall.current() == games[1], "deliberate Ratings reorder clears return and starts at top")
	app.show_view(Views.LETTERS, games[2])
	app.act("start")
	check(not app.sheet.choices().any(func(c): return c.id == Sheet.MAKER), "a singleton has no maker command")
	app.act("right")
	app.act("right")
	app.act("start")
	app.library.games = games.slice(0, 2)
	app.act("exit")
	same(app.wall.current(), fish, "removed machine falls back to first cell")
	for action in ["start", "right", "right", "start", "start", "start"]:
		app.act(action)
	app.played(app.sheet.game.versions[0], 45)
	app.act("exit")
	check(not app._return.is_empty(), "play preserves a return")
	app.pull(0.8)
	app.shoot(0.8)
	app.act("exit")
	check(not app._return and not app.leaving.visible, "landing consumes Exit and clears the return")
	for action in ["start", "right", "right", "start", "start"]:
		app.act(action)
	app.sheet.idle = true
	app.take()
	check(not app._return, "taking the idle machine clears the return")
	for action in ["right", "right", "start"]:
		app.act(action)
	app.library.games.clear()
	app.act("exit")
	check(app.problem and not app.wall.visible and not app.console.visible, "empty library on restoration")
	app.art.free()
	app.free()

func _reading_and_saves() -> void:
	var store := Store.new(folder.path_join("missing/cannot-save.cfg"))
	var library := _open()
	var one := _game(library, "Table 1")
	var two := _game(library, "Table 2")
	check(store.set_favourite(one, true) != OK and not one.favourite, "failed write keeps model")
	store._path = folder.path_join("second-save.cfg")
	same(store.set_favourite(two, true), OK, "next write works")
	var reloaded := _open()
	Store.new(store._path).apply(reloaded.games)
	check(not _game(reloaded, "Table 1").favourite and _game(reloaded, "Table 2").favourite, "no ghost after restart")
	one.favourite = false
	_write("bad-favourites.cfg", "[favourites]\n%s=\"yes\"\n" % one.id)
	Store.new(folder.path_join("bad-favourites.cfg")).apply([one])
	check(not one.favourite, "a non-boolean favourite override is ignored")
	var sheet := Sheet.new()
	one.title = "Farside Speedway and the Lost Machines of the Northern Coast Special Edition"
	one.scores = [{"name": "É".repeat(100), "score": 987654321012345}]
	for i in 3:
		one.versions.append(one.versions[0].merged({"engine": "Program " + str(i)}, true))
	sheet.open(one, Rect2())
	sheet.turn(-1)
	sheet.step(1)
	sheet.advice = "Watch the left ramp. ".repeat(120) + "End of note."
	for large in [false, true]:
		sheet.large_print = large
		sheet.read_details("Unabridged section")
		var text := ""
		for page in sheet.details.pages:
			check(not page.is_empty() and not page[-1].get("keep", false), "a heading keeps its first line")
			var spoken := PackedStringArray()
			var last := 0.0
			for line in page:
				check(line.y - line.height / 2 >= last - 0.01, "a line starts below the one before it")
				last = line.y + line.height / 2
				spoken.append(" ".join(line.parts.map(func(part): return part.text)))
				for part in line.parts:
					text += part.text + " "
					check(part.x + Look.width(part.face, part.text, part.size) <= sheet.details.width, "measured Details row")
			same(sheet.details.spoken(), "\n".join(spoken), "spoken page follows the visible headings and scores")
			sheet.details.step(1)
			check(sheet.details.top() + last <= (1500 if large else 1790), "the buttons stay free")
		check("Edition" in text and "Unabridged section" in text and "End of note." in text and "Program 2" in text and "987,654,321,012,345" in text, "all overflow text and scores")
		sheet.details.step(1000)
		check(sheet.details.page > 0 and sheet.details.page == sheet.details.pages.size() - 1, "last page clamps")
		sheet.details.step(-1000)
		same(sheet.details.page, 0, "first page clamps")
		check("Page 1 of" in sheet.details.position(), "says that there is more")
		sheet.read_details("")
		same([sheet.choice, sheet.version_at], [1, 3], "retains action and version")
		check("Owner's note" in text, "names the owner's note")
	_score_card(two)
	sheet.ask = func(_version): return "Game starter stopped. Restart Inlane."
	sheet.choice = 0
	sheet.revalidate()
	same(sheet.choices()[sheet.choice].id, Sheet.BACK, "lost runner removes Play safely")
	sheet.free()
	# The favourites survive a power cut in the same way. What it leaves on disk is an empty file,
	# zeros, or text that stops and goes on with zeros. The last reads as whole, so its bytes are
	# looked at.
	var power := folder.path_join("power.cfg")
	var zeros := PackedByteArray()
	zeros.resize(64)
	var padded := "[machines]\n".to_utf8_buffer()
	padded.append_array(zeros)
	for damaged: PackedByteArray in [PackedByteArray(), zeros, padded]:
		var saves := Store.new(power)
		check(saves.set_favourite(one, true) == OK and saves.set_favourite(two, true) == OK, "two saves of the favourites")
		check(FileAccess.file_exists(power + History.ASIDE), "with the first one put aside")
		_write_bytes("power.cfg", damaged)
		var reread := _open()
		Store.new(power).apply(reread.games)
		same([_game(reread, "Table 1").favourite, _game(reread, "Table 2").favourite], [true, false], "a damaged file gives way to the save before")
		check(FileAccess.file_exists(power + ".damaged"), "and is kept")
		DirAccess.remove_absolute(power + ".damaged")
	# A move that fails, here because a folder lies where the damaged file should go. Nothing is
	# saved over the good save beside it, and the favourite stays as it was.
	var before := Store.new(power)
	check(before.set_favourite(two, true) == OK, "one more save")
	_write_bytes("power.cfg", zeros)
	DirAccess.make_dir_absolute(power + ".damaged")
	var aside := FileAccess.get_file_as_bytes(power + History.ASIDE)
	var stuck := Store.new(power)
	check(stuck.set_favourite(one, false) != OK and one.favourite, "nothing is saved over a save that could not be put back")
	same([FileAccess.get_file_as_bytes(power + History.ASIDE), FileAccess.file_exists(power + History.FRESH)], [aside, false], "and the good file is as it was")
	DirAccess.remove_absolute(power + ".damaged")
	var freed := _open()
	Store.new(power).apply(freed.games)
	same([_game(freed, "Table 1").favourite, _game(freed, "Table 2").favourite], [true, false], "the next start puts the old file back")


func _score_card(game: Game) -> void:
	var card := Details.new()
	game.title = "Night Ferry"
	game.maker = "Aurora"
	game.year = 1979
	game.kind = "solid state"
	game.rating = 0
	game.starts = 0
	game.seconds = 0
	game.last_played = 0
	game.scores.clear()
	game.versions.assign([{"system": "A", "engine": "Pinball FX3", "file": "x", "note": ""}])
	card.prepare(game, "A to Z  ·  N", "Pinball FX3", "Pinball FX3", "", "", false)
	same(card.spoken(), "Night Ferry\nAurora 1979 solid state\nPlayed Never\nRating Not rated\nPlays in Pinball FX3\nOn the wall A to Z · N", "only what is known, with labels")
	same([card.position(), card.pages.size()], ["", 1], "one page needs no number")
	var low := card.top()
	check(low > 1200, "a short card leaves the playfield in sight")
	game.scores.assign([{"name": "ACE", "score": 2100}, {"name": "", "score": 0}])
	card.prepare(game, "", "", "", "", "", false)
	check("High score\nACE 2,100" in card.spoken(), "a single score in reading order")
	check(card.pages[0].any(func(line): return line.parts[-1].right and line.parts[-1].text == "2,100"), "score right aligned")
	for large in [false, true]:
		card.prepare(game, "", "", "", "Ramp\nReturn", "Fault ".repeat(100), large)
		var together := false
		for i in card.pages.size():
			card.page = i
			if "Owner's note" in card.spoken():
				together = "Ramp" in card.spoken() and "Return" in card.spoken()
		check(together, "keep a short note together at a page boundary")
	game.starts = 12
	game.seconds = 12040
	game.last_played = 1763150400
	game.scores.assign([{"name": "ACE", "score": 184250300}, {"name": "", "score": 0}, {"name": "", "score": 830}])
	game.versions.append({"system": "B", "engine": "Pinball FX", "file": "y", "note": ""})
	card.prepare(game, "", "Pinball FX3  ·  Version 1 of 2", "Pinball FX3", "", "", false)
	var text := card.spoken()
	check("High scores\n1 ACE 184,250,300\n2 830\n" in text, "places, without the empty slot")
	check("Played 12 times, 3 h 21 min in all\nLast played 14 November 2025" in text, "how often, how long and when")
	check("Also in Pinball FX" in text and card.top() < low, "the other program, and the card comes up further")
	card.prepare(game, "", "", "", "", "The file is missing.", false)
	check("Problem The file is missing." in card.spoken() and "Made for Pinball FX3, Pinball FX" in card.spoken(), "a table that cannot start")
	check(card.pages[0].any(func(line): return line.get("fault", false) and line.parts[0].text == "Problem"), "flag availability before scores")
	same([Game.duration(20), Game.duration(3540), Game.duration(3600), Game.duration(7260)], ["1 min", "59 min", "1 h", "2 h 1 min"], "lengths")


func _late_glass() -> void:
	var glass := Glass.new()
	var art := Art.new()
	glass.art = art
	var games := _open().games.slice(0, 3)
	var a: Game = games[0]
	var b: Game = games[1]
	var c: Game = games[2]
	a.year = 1964
	b.year = 1992
	c.year = 2003
	var image := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGB8))
	glass.show_table(a)
	glass.settle()
	glass.show_table(b)
	glass._process(0.13)
	check(art._waiting.is_empty() and glass._digits()[1] == 9 and glass._digits()[2] == 6, "pending year and requests wait")
	glass._process(0.02)
	check(not art._waiting.is_empty() and glass._game == a, "unresolved B keeps A")
	glass.show_table(c)
	glass._process(0.49)
	same(glass._game, a, "C has its own deadline")
	glass._process(0.02)
	same([glass._game, Array(glass._digits())], [c, [2, 0, 0, 3]], "text and year switch by 500 ms")
	for game in [c, b]:
		art._ready_ones[Prepare.file_id(game) + Art.FILES.glass] = image
		glass.refresh()
		glass._process(0.1)
		same(glass._game, c, "late arrival cannot select a different machine")
	glass.clock = "2318"
	glass.show_table(b)
	glass._process(0.1)
	same(Array(glass._digits()), [2, 3, 1, 8], "clock has priority even with a pending year")
	glass.clock = "2319"
	glass._process(0.2)
	same(Array(glass._digits()), [2, 3, 1, 9], "minute rolls at idle")
	glass.show_table(null)
	glass._process(0.6)
	same(glass._game, null, "an empty selection clears the glass")
	glass.show_table(null)
	glass._process(0.6)
	same(glass._game, null, "and again while nothing is pending")
	for reel in [[2.0, "2"], [2.49, "2"], [2.5, "3"], [2.51, "3"], [2.99, "3"], [9.0, "9"], [9.49, "9"], [9.5, "0"], [9.51, "0"], [9.99, "0"]]:
		var at: float = reel[0]
		var visible: Array[String] = []
		for step in [0, 1]:
			if Glass._reel_shows(fposmod(at, 1.0), step):
				visible.append(Glass._reel_digit(at, step))
		same(visible.size(), 1, "exactly one reel digit at %.2f" % at)
		if visible.size() == 1:
			same(visible[0], reel[1], "reel digit at %.2f" % at)
	# Regression: repeated null notifications must not postpone the clear.
	# Set up _game nonnull and _next null, then hammer show_table(null).
	glass.show_table(a)
	glass.settle()
	same(glass._game, a, "game is on screen")
	glass.show_table(null)
	glass._process(0.1)
	same([glass._game, glass._next], [a, null], "null is pending, game still shown")
	for i in 3:
		glass.show_table(null)
		glass._process(0.1)
	same(glass._game, a, "repeated nulls within DEADLINE keep the game")
	glass._process(0.1)
	same(glass._game, null, "repeated nulls past DEADLINE clear the glass")
	# Ordinary debounce still works: a real game change follows the usual path.
	glass.show_table(b)
	glass._process(0.1)
	same(glass._game, null, "a new game waits for its own debounce")
	glass._process(0.4)
	same(glass._game, b, "the new game appears after the deadline")
	glass.free()
	art.free()

func _neighbours() -> void:
	var app := App.new()
	app.library = _open()
	app.art = Art.new()
	app.store = Store.new(folder.path_join("geometry.cfg"))
	app.can_play = true
	root.add_child(app)
	app.show_view(Views.LETTERS)
	for i in app.wall.cells.size():
		for action in ["slide_left", "slide_right", "up", "down"]:
			app.wall.select(i)
			var cells := app.wall.cells
			var box: Rect2 = cells[i].rect
			var best := i
			var distance := INF
			for j in cells.size():
				var delta: Vector2 = cells[j].rect.get_center() - box.get_center()
				if action in ["up", "down"]:
					if delta.y * (1 if action == "down" else -1) <= 0:
						continue
				elif delta.y != 0 or delta.x * (1 if action == "slide_right" else -1) <= 0:
					continue
				var cost := absf(delta.y) * 10000 + absf(delta.x)
				if cost < distance:
					best = j
					distance = cost
			app.act(action)
			same(app.wall.index, best, "wall geometry %s %d" % [action, i])
	for game in app.library.games:
		for allowed in [true, false]:
			app.sheet.ask = func(_v): return "" if allowed else "Unavailable"
			app.sheet.open(game, Rect2())
			var list := app.sheet.choices()
			for i in list.size():
				for action in ["slide_left", "slide_right", "up", "down"]:
					app.sheet.choice = i
					var best := i
					var distance := INF
					for j in list.size():
						var delta: Vector2 = list[j].box.get_center() - list[i].box.get_center()
						if action in ["up", "down"]:
							if delta.y * (1 if action == "down" else -1) <= 0:
								continue
						elif delta.y != 0 or delta.x * (1 if action == "slide_right" else -1) <= 0:
							continue
						if delta.length() < distance:
							best = j
							distance = delta.length()
					app.act(action)
					same(app.sheet.choice, best, "sheet geometry %s %d" % [action, i])
					check(not list[i].box.intersects(list[best].box) or best == i, "no overlapping targets")
			app.act("exit")
	for page in [Leave.CABINET, Leave.OPTIONS, Leave.CONFIRM]:
		for i in page.size():
			for action in ["slide_left", "slide_right", "up", "down"]:
				app.leaving.open(page, page[i])
				var by := -1 if action == "slide_left" else 1 if action == "slide_right" else 0
				var at := clampi(i + by, 0, page.size() - 1)
				var actions := app.leaving.choices()
				app.act(action)
				same(app.leaving.choice, actions[at].id, "menu geometry %s %d" % [action, i])
				check(at == i or (actions[at].box.position.x - actions[i].box.position.x) * by > 0, "menu order agrees with rectangles")
	app.art.free()
	app.free()
