extends RefCounted
## No provider is configured by default. A round owns at most one reward and
## every request has a token, so delayed or duplicate callbacks are harmless.
const Provider := preload("res://scripts/rewarded_ad_provider.gd")
signal availability_changed
signal continue_earned

var provider: Provider
var _eligible := false
var _consumed := false
var _next_request := 1
var _pending := 0

func set_provider(value: Provider) -> void:
	if provider != null:
		provider.finished.disconnect(_on_finished)
		provider.readiness_changed.disconnect(_refresh)
	_pending = 0
	provider = value
	if provider != null:
		provider.finished.connect(_on_finished)
		provider.readiness_changed.connect(_refresh)
	_refresh()

func begin_run() -> void:
	_eligible = false
	_consumed = false
	_pending = 0
	_refresh()

func set_eligible(value: bool) -> void:
	_eligible = value
	if not value:
		_pending = 0
	_refresh()

func can_request() -> bool:
	return _eligible and not _consumed and _pending == 0 and provider != null and provider.is_ready()

func request() -> bool:
	if not can_request():
		return false
	var token := _next_request
	_next_request += 1
	_pending = token
	_refresh()
	if not provider.show_rewarded(token):
		_on_finished(token, false)
		return false
	return true

func _on_finished(request_id: int, earned: bool) -> void:
	if request_id == 0 or request_id != _pending:
		return
	_pending = 0
	if earned and _eligible and not _consumed:
		_consumed = true
		_eligible = false
		continue_earned.emit()
	_refresh()

func _refresh() -> void:
	availability_changed.emit()
