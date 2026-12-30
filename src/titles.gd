extends RefCounted
## Turns the names in PinballX's lists into titles for people, and decides
## which entries are the same table in different programs.

const CORRECTIONS := "res://data/corrections.json"
const ACCENTS := {
	"ä": "a", "á": "a", "à": "a", "â": "a", "å": "a", "ã": "a", "ç": "c",
	"é": "e", "è": "e", "ê": "e", "ë": "e", "í": "i", "ì": "i", "î": "i", "ï": "i",
	"ñ": "n", "ö": "o", "ó": "o", "ò": "o", "ô": "o", "õ": "o", "ø": "o",
	"ü": "u", "ú": "u", "ù": "u", "û": "u", "ß": "ss", "æ": "ae",
}
## Brands that sold the same machines under each other's names.
const FAMILIES := {
	"bally": "williams", "midway": "williams", "bally midway": "williams",
	"sega": "stern", "data east": "stern",
}
const FIRST_ZEN_YEAR := 2003

var ignored_pictures: Array = []
var picture_names := {}
var shared_pictures := {}
## Programs in PinballX's lists that cannot work any more, and why.
var broken := {}
var _titles := {}
var _makers := {}
var _makers_lower := {}
## A parenthetical is maker and year metadata. When the maker group is empty
## the content is a bare year: the year is still read so that same-title
## machines with different years stay distinct, and the parenthetical is
## stripped from the title by clean().
var _maker_year := RegEx.create_from_string("\\s*\\(([^()]*?)[ ,-]*((?:19|20)\\d\\d)\\)")
var _brackets := RegEx.create_from_string("\\s*(\\([^()]*\\)|\\[[^\\]]*\\])")
var _version := RegEx.create_from_string("(?i)[ _-]+v?\\d+([.-]\\d+)+\\w?$|[ _]v\\d+$")
var _words := RegEx.create_from_string("\\b(the|a|an|and)\\b|&")
var _symbols := RegEx.create_from_string("[^a-z0-9]")
## A letter of another script, such as Japanese or Cyrillic, and what is no letter or digit in any.
var _foreign := RegEx.create_from_string("[^\\P{L}\\p{Latin}]")
var _symbols_everywhere := RegEx.create_from_string("[^\\p{L}\\p{N}]")
var _spaces := RegEx.create_from_string("\\s{2,}")


func _init() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CORRECTIONS))
	if data is Dictionary:
		_titles = data.titles
		_makers = data.makers
		for key in _makers:
			_makers_lower[key.to_lower()] = _makers[key]
		ignored_pictures = data.ignored_pictures
		picture_names = data.picture_names
		shared_pictures = data.shared_pictures
		broken = data.broken


## {title, maker, year, note} read from one list entry. The note is what
## follows the maker and year, such as the name of the table's author.
func read(description: String, listed_maker := "", listed_year := "") -> Dictionary:
	var text := description.strip_edges()
	var note := ""
	var found := _maker_year.search(text)
	var maker := listed_maker.strip_edges()
	var year := listed_year.to_int() if listed_year.strip_edges().is_valid_int() else 0
	if found:
		var rest := text.substr(found.get_end()).strip_edges()
		if rest.begins_with("- "):
			note = rest.substr(2).strip_edges()
		if maker.is_empty():
			maker = found.get_string(1).strip_edges()
		if year == 0:
			year = found.get_string(2).to_int()
		text = text.substr(0, found.get_start())
	elif " - " in text and ")" in text and text.rfind(" - ") > text.rfind(")"):
		note = text.substr(text.rfind(" - ") + 3).strip_edges()
		text = text.substr(0, text.rfind(" - "))
	if description in _titles:
		text = _titles[description]
	else:
		text = clean(text)
	return {"title": text, "maker": fix_maker(maker), "year": year, "note": note}


func clean(raw: String) -> String:
	var text := _brackets.sub(raw, "", true)
	text = _version.sub(text, "")
	text = text.replace("_", " ")
	for prefix in ["Universal - ", "Universal- ", "Bethesda - "]:
		text = text.trim_prefix(prefix)
	text = text.trim_suffix(" - Remake").trim_suffix(" VPX")
	return _spaces.sub(text, " ", true).strip_edges()


func fix_maker(raw: String) -> String:
	var maker := raw.strip_edges()
	if _makers.has(maker):
		return _makers[maker]
	return _makers_lower.get(maker.to_lower(), maker)


## Letters and digits only, so that small differences in spelling do not matter.
func legacy_key(title: String) -> String:
	return _symbols.sub(_words.sub(plain(title), "", true), "", true)


func key(title: String) -> String:
	var text := _words.sub(plain(title), "", true)
	var symbols := _symbols_everywhere if _foreign.search(text) else _symbols
	var letters := symbols.sub(text, "", true)
	# "The!" has none left, and all titles without any would be the same table.
	return letters if letters else plain(title).strip_edges()


func sort_key(title: String) -> String:
	var text := plain(title)
	for article in ["the ", "a ", "an "]:
		if text.begins_with(article):
			text = text.substr(article.length())
			break
	return text.lstrip("'\"(")


func letter(title: String) -> String:
	var first := sort_key(title).left(1).to_upper()
	return first if first >= "A" and first <= "Z" else "0–9"


func plain(title: String) -> String:
	var text := title.to_lower()
	for accent in ACCENTS:
		if accent in text:
			text = text.replace(accent, ACCENTS[accent])
	return text


## Zen Studios remakes old machines and lists them with the original year. A
## table from its own time is a different game that shares the name.
func same_maker(a: String, b: String, year: int) -> bool:
	var x := _family(a, year)
	var y := _family(b, year)
	return x == y or x.is_empty() or y.is_empty()


func _family(maker: String, year: int) -> String:
	var name := maker.to_lower()
	if name.begins_with("zen") and year < FIRST_ZEN_YEAR:
		return ""
	return FAMILIES.get(name, name)
