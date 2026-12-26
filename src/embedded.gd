extends RefCounted
## Artwork that ships with the game, used when PinballX has no matching file.

const Pictures := preload("res://src/pictures.gd")
const SECTOR := 2048
const MAX_IMAGE := 4 * 1024 * 1024


## Visual Pinball backglasses carry a base64 picture in an XML attribute.
static func backglass(path: String) -> Image:
	var xml := XMLParser.new()
	if FileAccess.get_size(path) > 128 * 1024 * 1024 or xml.open(path) != OK:
		return null
	while xml.read() == OK:
		if xml.get_node_type() == XMLParser.NODE_ELEMENT and xml.get_node_name() == "BackglassImage":
			var encoded := xml.get_named_attribute_value_safe("Value")
			return Pictures.decode(Marshalls.base64_to_raw(encoded))
	return null


## Read just the PSP menu icon or background, without mounting the disc.
static func psp(path: String, kind: String) -> Image:
	var disc := FileAccess.open(path, FileAccess.READ)
	if not disc:
		return null
	var volume := _extent(disc, 16, SECTOR)
	if volume.size() != SECTOR or volume[0] != 1 or volume.slice(1, 6).get_string_from_ascii() != "CD001":
		return null
	# ISO 9660 primary volume descriptor, then root and PSP_GAME directories.
	var root := _extent(disc, volume.decode_u32(158), volume.decode_u32(166))
	var menu := _child(disc, root, "PSP_GAME")
	return Pictures.decode(_child(disc, menu, "ICON0.PNG" if kind == "logo" else "PIC1.PNG"))


static func _extent(disc: FileAccess, sector: int, length: int) -> PackedByteArray:
	var offset := sector * SECTOR
	if length <= 0 or length > MAX_IMAGE or offset + length > disc.get_length():
		return PackedByteArray()
	disc.seek(offset)
	return disc.get_buffer(length)


static func _child(disc: FileAccess, folder: PackedByteArray, name: String) -> PackedByteArray:
	var at := 0
	while at + 33 <= folder.size():
		var length := folder[at]
		if length == 0:
			at += SECTOR - at % SECTOR
			continue
		var end := at + 33 + folder[at + 32]
		if end > at + length or at + length > folder.size():
			break
		if folder.slice(at + 33, end).get_string_from_ascii().get_slice(";", 0) == name:
			return _extent(disc, folder.decode_u32(at + 2), folder.decode_u32(at + 10))
		at += length
	return PackedByteArray()
