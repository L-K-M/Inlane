extends RefCounted
## Talks to InlaneRunner.exe, which starts and closes the games and swaps
## places with PinballX. See native/runner.cpp for the words they use.

signal said(event: PackedStringArray)

const HELPER := "InlaneRunner.exe"

var _host := {}
var _rest := PackedByteArray()
var _next_look := 0


func open(program := "", words: Array = []) -> bool:
	if program.is_empty():
		program = OS.get_executable_path().get_base_dir().path_join(HELPER)
		if OS.get_name() != "Windows" or not FileAccess.file_exists(program):
			return false
	_rest.clear()
	_host = OS.execute_with_pipe(program, words, false)
	return is_open()


func is_open() -> bool:
	return not _host.is_empty()


func send(line: String) -> bool:
	if not is_open():
		return false
	var pipe: FileAccess = _host.stdio
	pipe.store_buffer((line + "\n").to_utf8_buffer())
	pipe.flush()
	return pipe.get_error() in [OK, ERR_FILE_EOF, ERR_BUSY]


func poll() -> void:
	if not is_open():
		return
	var pipe: FileAccess = _host.stdio
	var waiting := pipe.get_length()
	if waiting > 0:
		_rest.append_array(pipe.get_buffer(mini(waiting, 4096)))
		_deliver()
		return
	var now := Time.get_ticks_msec()
	if now >= _next_look:
		_next_look = now + 1000
		if not OS.is_process_running(_host.pid):
			close()
			said.emit(PackedStringArray(["lost"]))


func _deliver() -> void:
	var at := _rest.find(10)
	while at >= 0:
		var line := _rest.slice(0, at).get_string_from_utf8().strip_edges()
		_rest = _rest.slice(at + 1)
		if line:
			said.emit(line.split("\t"))
		at = _rest.find(10)


func close() -> void:
	if is_open():
		_host.stdio.close()
		_host.stderr.close()
		_host = {}
