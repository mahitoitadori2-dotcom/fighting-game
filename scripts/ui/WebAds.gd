class_name WebAds
extends RefCounted
## OPTIONAL REWARD ADS (web build only, 2026-12-08). The player CHOOSES to watch one and gets a
## cosmetic reward - never anything that helps to win, never an ad forced between fights.
## The page (web_shell/shell.html) owns the ad network: window.ubAds.ready / window.ubAds.show(done).
## While no ad network is set up (ready = false), available() is false and no ad button is shown.

static var _js_cb: JavaScriptObject                # Kept alive while an ad is on screen
static var _on_done: Callable
static var showing := false


static func available() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("!!(window.ubAds && window.ubAds.ready)", true))


## Shows a reward ad; on_done(watched: bool) is called when it is over (false = skipped / no ad).
static func show_reward(on_done: Callable) -> void:
	if not available() or showing:
		on_done.call(false)
		return
	showing = true
	_on_done = on_done
	_js_cb = JavaScriptBridge.create_callback(_finished)
	var win := JavaScriptBridge.get_interface("window")
	win.ubAdDone = _js_cb
	JavaScriptBridge.eval("window.ubAds.show(function (ok) { window.ubAdDone(!!ok); });", true)


static func _finished(args: Array) -> void:
	showing = false
	var ok := args.size() > 0 and bool(args[0])
	var cb := _on_done
	_on_done = Callable()
	if cb.is_valid():
		cb.call(ok)
