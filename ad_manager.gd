extends Node
## Единая точка рекламы для Судоку.
##
## Android: нативный плагин SudokuAds (Яндекс Реклама / РСЯ).
## Всё остальное (редактор, Windows, тесты): плагина нет, и вызывающий код
## показывает встроенный симулятор рекламы из main.gd.
##
## API:
##   request(kind, on_done) -> bool
##       kind: "hint" | "second_chance" | "rewarded" | "interstitial"
##       (награды показываются через rewarded-блок, см. NATIVE_KINDS).
##       true  - SDK покажет рекламу и вызовет on_done(outcome);
##       false - SDK нет (или вид не распознан), вызывающий показывает симулятор.
##       outcome: "complete" | "cancel" | "error".
##   banner(visible) - баннер 320x50 внизу экрана (только Android).

const PLUGIN_NAME := "SudokuAds"

## Вид награды в игре -> тип блока в нативном плагине.
## Плагин принимает только "rewarded" и "interstitial"; подсказка и второй шанс
## показываются через rewarded-блок.
const NATIVE_KINDS := {
	"rewarded": "rewarded",
	"hint": "rewarded",
	"second_chance": "rewarded",
	"interstitial": "interstitial",
}

var native = null
var _token := ""
var _callback := Callable()
var _banner_wanted := false

func _ready() -> void:
	if OS.get_name() == "Android" and Engine.has_singleton(PLUGIN_NAME):
		native = Engine.get_singleton(PLUGIN_NAME)
		native.ad_result.connect(_on_native_result)

## Есть ли настоящий рекламный SDK (на Android всегда true).
func has_sdk() -> bool:
	return native != null

## Тестовые (демо) рекламные блоки вместо живых.
func is_test_ads() -> bool:
	return native != null and native.mode() == "official_test"

func request(kind: String, on_done: Callable) -> bool:
	if native == null or _callback.is_valid():
		return false
	var native_kind: String = str(NATIVE_KINDS.get(kind, ""))
	if native_kind == "":
		return false
	_callback = on_done
	_token = Crypto.new().generate_random_bytes(16).hex_encode()
	native.request_ad(native_kind, _token)
	return true

func _on_native_result(id: String, outcome: String) -> void:
	if id != _token:
		return
	var callback := _callback
	_token = ""
	_callback = Callable()
	if callback.is_valid():
		callback.call(outcome if outcome in ["complete", "cancel", "error"] else "error")

func banner(visible_now: bool) -> void:
	if native == null or _banner_wanted == visible_now:
		return
	_banner_wanted = visible_now
	if visible_now:
		native.show_banner()
	else:
		native.hide_banner()

func cancel() -> void:
	if native != null and _token != "":
		native.cancel_request(_token)
	_token = ""
	_callback = Callable()
