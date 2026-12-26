class_name TestErrors
extends Logger
## Counts script errors. Without this, a test that crashes would end early and
## count as passed.

var _count := 0
## Errors can come from other threads.
var _lock := Mutex.new()


func count() -> int:
	_lock.lock()
	var now := _count
	_lock.unlock()
	return now


func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
		_editor_notify: bool, type: int, _backtraces: Array[ScriptBacktrace]) -> void:
	if type == Logger.ERROR_TYPE_SCRIPT:
		_lock.lock()
		_count += 1
		_lock.unlock()
