extends RefCounted
## The player's settings, kept between runs in user://settings.cfg: the
## window's size, place and full screen (WIN-4), and whether moves between
## views are cut short (SCR-7). Keys are "section/name", such as
## "window/size".
##
## Made with an empty path, it keeps everything in memory and never touches
## the disk: tests and tools use that, so they never read or write the
## player's own file.

const PATH := "user://settings.cfg"

var path: String
var _config := ConfigFile.new()


func _init(at: String = PATH) -> void:
	path = at
	if not path.is_empty() and FileAccess.file_exists(path):
		_config.load(path)


func get_value(key: String, default: Variant = null) -> Variant:
	return _config.get_value(key.get_slice("/", 0), key.get_slice("/", 1), default)


## Sets a value and saves the file at once.
func set_value(key: String, value: Variant) -> void:
	_config.set_value(key.get_slice("/", 0), key.get_slice("/", 1), value)
	save()


func save() -> void:
	if not path.is_empty():
		_config.save(path)
