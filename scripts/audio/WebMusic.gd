class_name WebMusic
extends RefCounted
## WEB ONLY (2026-12-08): the story + boss music is NOT in the game download. It is a second pack,
## music.pck (~30 MB), next to the game on the website; it downloads in the background once the menu is
## up and is then added to the game's files (ProjectSettings.load_resource_pack). Until it is in, a
## story / boss track simply doesn't play yet - SoundManager starts it the moment the pack arrives.
## The menu, fight, torture-song and Madness music stay in the main download (always there at once).
## Built by tools/export_all.sh (preset "WebMusic", file list from tools/web_music_files.py).

const PACK_URL := "music.pck"
const LOCAL := "/tmp/ubmusic.pck"
const PROBE := "res://audio/music/story_magma.wav"     # A track that is only in music.pck on the web

static var _state := 0                     # 0 = not started, 1 = downloading, 2 = in, 3 = failed
static var _req: HTTPRequest
static var tries := 0


## true while the web build is still waiting for its music pack (missing tracks are not "missing").
static func pending() -> bool:
	return OS.has_feature("web") and _state < 2 and not ResourceLoader.exists(PROBE)


static func is_in() -> bool:
	return _state == 2


## Starts the background download (once). Called by GraphicsSettings when the game is up.
static func start(tree: SceneTree) -> void:
	if not pending() or _state == 1:
		return
	_state = 1
	tries += 1
	_req = HTTPRequest.new()
	_req.process_mode = Node.PROCESS_MODE_ALWAYS
	_req.download_chunk_size = 1 << 20            # 1 MB a frame (the default 64 KB takes minutes)
	_req.timeout = 240.0
	tree.root.add_child(_req)
	_req.request_completed.connect(_done)
	var base := String(JavaScriptBridge.eval("window.location.href.split('?')[0].split('#')[0].replace(/[^/]*$/, '')", true))
	if _req.request(base + PACK_URL) != OK:
		_fail("request not sent")


static func _done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	_req.queue_free()
	_req = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or body.is_empty():
		_fail("result %d, http %d" % [result, code])
		return
	var f := FileAccess.open(LOCAL, FileAccess.WRITE)
	if f == null:
		_fail("write error %d" % FileAccess.get_open_error())
		return
	f.store_buffer(body)
	f.close()
	body.clear()
	if not ProjectSettings.load_resource_pack(LOCAL, false):  # (false: never replace the game's own files)
		_fail("pack not loaded")
		return
	_state = 2
	print("WEB MUSIC: music pack in (%s)" % ("ok" if ResourceLoader.exists(PROBE) else "PROBE MISSING"))
	SoundManager.music_pack_arrived()


static func _fail(why: String) -> void:
	_state = 3
	print("WEB MUSIC: download failed (%s)" % why)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tries < 3:                     # Try again a bit later (a phone may lose signal)
		tree.create_timer(20.0 * tries, true, false, true).timeout.connect(func() -> void:
			_state = 0
			start(tree))
