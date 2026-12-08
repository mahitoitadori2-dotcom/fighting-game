class_name WebSaves
extends RefCounted
## THE BROWSER'S SAVES (web build only: Settings > SAVES).
## On the website every save (Story, achievements, records, replays, settings...) lives inside the
## browser's own storage for this site - there is no save folder to copy, and clearing the browser's
## data (or a different browser / phone) means starting over. So the web build can:
##   DOWNLOAD A COPY  - every save file packed into one .ubsave file (JSON, each file in base64),
##                      handed to the browser as a download
##   LOAD A COPY      - pick a .ubsave file (the browser's file picker); it is checked, then the
##                      saves in this browser are REPLACED by it and the page restarts, so every
##                      part of the game reads the restored saves fresh
##   AUTO BACKUP (2026-12-08) - a second copy of the small saves (Story, achievements, records,
##                      settings; not replays) kept in the browser's localStorage, refreshed every 30 s
##                      and when the page is hidden. If the main save storage comes back EMPTY one day
##                      while the backup is there, the game puts the backup back by itself at start.
##                      (Same device + browser only: for another device use DOWNLOAD / LOAD A COPY.)
## While a copy is being written (`restoring`), nothing may save over it (PlayRecords checks it).

const MAGIC := "universal_beatdown_saves"
const VERSION := 1
const SKIP_DIRS := ["logs", "shader_cache", "vulkan", "photos"]

static var restoring := false
static var _js_cb: JavaScriptObject                # Kept alive while the browser's file picker is open
static var _on_picked: Callable
static var _backup_hash := 0

const BACKUP_KEY := "ub_save_backup"
const BACKUP_MAX := 3_500_000                     # Characters (localStorage holds ~5 MB a site)
const KEY_SAVES := ["story.cfg", "achievements.cfg", "records.cfg"]


static func available() -> bool:
	return OS.has_feature("web")


## Every save file: its path inside user:// -> its bytes (the top folder and one level of sub-folders).
static func collect() -> Dictionary:
	var out := {}
	_walk("user://", "", out, 0)
	return out


static func _walk(dir: String, rel: String, out: Dictionary, depth: int) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if not f.begins_with("."):
			out[rel + f] = FileAccess.get_file_as_bytes(dir.path_join(f))
	if depth >= 1:
		return
	for sub in d.get_directories():
		if not sub.begins_with(".") and not SKIP_DIRS.has(sub):
			_walk(dir.path_join(sub), rel + sub + "/", out, depth + 1)


## The files packed into one .ubsave (JSON text).
static func pack(files: Dictionary) -> PackedByteArray:
	var enc := {}
	for k: String in files:
		enc[k] = Marshalls.raw_to_base64(files[k] as PackedByteArray)
	return JSON.stringify({"magic": MAGIC, "version": VERSION, "made": Time.get_datetime_string_from_system(), "files": enc}).to_utf8_buffer()


## A .ubsave read back: {"made": "...", "files": {path: bytes}}, or {} when it is not a save copy.
static func unpack(text: String) -> Dictionary:
	var json := JSON.new()
	if text.strip_edges().is_empty() or json.parse(text) != OK:          # (Quietly: any file may be picked)
		return {}
	var data: Variant = json.data
	if not (data is Dictionary) or String((data as Dictionary).get("magic", "")) != MAGIC:
		return {}
	var raw: Variant = (data as Dictionary).get("files", {})
	if not (raw is Dictionary):
		return {}
	var files := {}
	for k: String in raw:
		if k.contains("..") or k.begins_with("/") or k.contains(":"):
			continue                                           # (Only plain names inside user://)
		files[k] = Marshalls.base64_to_raw(String(raw[k]))
	if files.is_empty():
		return {}
	return {"made": String((data as Dictionary).get("made", "")), "files": files}


## "4 DEC 2026, 18:22" from "2026-12-04T18:22:10"
static func pretty_date(iso: String) -> String:
	var d := iso.split("T")
	if d.size() < 2:
		return iso
	var ymd := d[0].split("-")
	const MONTHS := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	if ymd.size() < 3:
		return iso
	return "%d %s %s, %s" % [int(ymd[2]), MONTHS[clampi(int(ymd[1]) - 1, 0, 11)], ymd[0], d[1].substr(0, 5)]


## DOWNLOAD A COPY. Returns the number of files packed (0 = nothing to save / not the web).
static func download() -> int:
	if not available():
		return 0
	var files := collect()
	if files.is_empty():
		return 0
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	JavaScriptBridge.download_buffer(pack(files), "universal_beatdown_saves_%s.ubsave" % stamp, "application/json")
	return files.size()


## LOAD A COPY, step 1: the browser's file picker. `on_picked(copy)` gets unpack()'s result ({} = not a
## save copy). Must be called straight from a button press (browsers only open pickers after a tap).
static func pick(on_picked: Callable) -> void:
	if not available():
		return
	_on_picked = on_picked
	_js_cb = JavaScriptBridge.create_callback(_got_file)
	var win := JavaScriptBridge.get_interface("window")
	win.ubSavePicked = _js_cb
	JavaScriptBridge.eval("""(function () {
		var i = document.createElement('input');
		i.type = 'file'; i.accept = '.ubsave,application/json'; i.style.display = 'none';
		i.onchange = function () {
			var f = i.files && i.files[0];
			i.remove();
			if (!f) { return; }
			var r = new FileReader();
			r.onload = function () { window.ubSavePicked(String(r.result)); };
			r.onerror = function () { window.ubSavePicked(''); };
			r.readAsText(f);
		};
		document.body.appendChild(i);
		i.click();
	})()""", true)


static func _got_file(args: Array) -> void:
	var text := String(args[0]) if not args.is_empty() else ""
	if _on_picked.is_valid():
		_on_picked.call_deferred(unpack(text))


## LOAD A COPY, step 2 (after the player said YES): replace the saves in this browser, then restart the
## page a moment later (the browser needs that moment to store the files for good).
static func restore(copy: Dictionary) -> bool:
	var files: Dictionary = copy.get("files", {})
	if not available() or files.is_empty():
		return false
	restoring = true
	for old: String in collect():                              # Saves the copy does not have go too
		if not files.has(old):
			DirAccess.remove_absolute("user://" + old)
	for k: String in files:
		var path := "user://" + k
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_buffer(files[k] as PackedByteArray)
			f.close()
	JavaScriptBridge.eval("setTimeout(function () { window.location.reload(); }, 1800);", true)
	return true


## The small saves only (no replays / Boss Rush ghosts): what the automatic backup keeps.
static func backup_files() -> Dictionary:
	var out := {}
	var all := collect()
	for k: String in all:
		if k.ends_with(".cfg") and not k.contains("/"):
			out[k] = all[k]
	return out


## Refreshes the localStorage backup when the saves changed since the last one.
static func backup_now() -> void:
	if not available() or restoring:
		return
	var files := backup_files()
	if files.is_empty():
		return
	var h := files.hash()
	if h == _backup_hash:
		return
	var text := pack(files).get_string_from_utf8()
	if text.length() > BACKUP_MAX:
		return
	JavaScriptBridge.eval("try { localStorage.setItem('%s', %s); } catch (e) {}" % [BACKUP_KEY, JSON.stringify(text)], true)
	_backup_hash = h


## At start: the main saves are gone but the backup is there -> put it back (the page restarts).
static func restore_backup_if_lost() -> bool:
	if not available():
		return false
	for k: String in KEY_SAVES:
		if FileAccess.file_exists("user://" + k):
			return false                                       # Saves are here: nothing lost
	var v: Variant = JavaScriptBridge.eval("(function () { try { return localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()" % BACKUP_KEY, true)
	var copy := unpack(str(v) if v != null else "")
	if copy.is_empty():
		return false
	var has_key := false
	for k: String in KEY_SAVES:
		has_key = has_key or (copy["files"] as Dictionary).has(k)
	if not has_key:
		return false
	print("WEB SAVES: the main saves were empty - restoring the backup from %s" % String(copy.get("made", "")))
	return restore(copy)
