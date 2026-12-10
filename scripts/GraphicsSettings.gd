class_name GraphicsSettings
extends Node
## GRAPHICS QUALITY (autoload "Graphics" applies it on boot; saved in user://graphics.cfg).
##
##   POTATO   really bad, for microwaves: low-res render, 30 FPS cap, tiny particle cap,
##            no trails / embers, plain backgrounds redrawn at 20 FPS.
##   FAST     mobiles + old computers (iPhone 11 target: 40+ FPS): base-res render
##            (no hi-DPI fill cost), 60 FPS cap, fewer sparks, short trails,
##            backgrounds redrawn every other frame, lighter backgrounds.
##   REGULAR  the original graphics (default on PCs; phones start on FAST).
##   REAL     good PCs: glow / bloom on bright things, more sparks, longer trails,
##            bigger particle cap, uncapped frame rate.
##
## Gameplay code reads the static helpers:
##   GraphicsSettings.level                 -> POTATO / FAST / REGULAR / REAL
##   GraphicsSettings.fx_count(n)           -> scaled spark / particle count
##   GraphicsSettings.trail_length(n)       -> scaled trail length (0 = no trail)
##   GraphicsSettings.bg_should_redraw()    -> throttled per-frame background redraws
##   GraphicsSettings.bg_detail()           -> false = skip background decoration

const POTATO := 0
const FAST := 1
const REGULAR := 2
const REAL := 3
const NAMES := ["POTATO", "FAST", "REGULAR", "REAL"]
const DESCS := [
	"Really bad. For microwaves.",
	"For mobiles and old computers.",
	"For normal PCs. The original look.",
	"Way better. For good PCs.",
]
const PATH := "user://graphics.cfg"

const _FX_MULT := [0.35, 0.6, 1.0, 1.6]
const _TRAIL_MULT := [0.0, 0.6, 1.0, 1.5]
const _BG_EVERY := [3, 2, 1, 1]               # Animated backgrounds redraw every N frames
const _MAX_FPS := [30, 60, 0, 0]
const _PARTICLES := [40, 90, -1, 320]          # -1 = original cap (110 phones / 200 PCs)

static var level := REGULAR
static var _loaded := false
## PHONES: automatic lite mode. FPS under LITE_BELOW for a few seconds -> fewer sparks / particles and
## backgrounds redrawn less often (the saved level is untouched); back to normal above LITE_ABOVE.
const LITE_BELOW := 45.0
const LITE_ABOVE := 56.0
static var lite := false
## PHONE TURBO (secret code, web on iPhone / Android only): lite mode always on, fewer sparks /
## particles, 60 FPS cap, no smooth lines, fighters baked, raw input (less input lag), and the
## object pools are emptied on every scene change (less memory -> no Safari page reloads).
static var turbo := false
var _fps_acc := 0.0
var _fps_n := 0
var _fps_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply(get_tree())
	CombatManager.register_inputs()                 # All controls (+ the player's saved keys) from the very start
	QoL.load_settings()                             # Quality of life: shake / flashes / text speed / your last picks
	SecretCodes.boot(get_tree())                    # Secret codes: the Bug Tester overlay comes back if it was on
	if not OS.has_feature("web"):
		QoL.apply_fullscreen()                      # (A web page can only go fullscreen after a tap)
	if OS.has_feature("web"):                        # Web: the story / boss music downloads in the background
		get_tree().create_timer(3.0).timeout.connect(func() -> void: WebMusic.start(get_tree()))
	if WebSaves.available() and not WebSoak.wanted():   # Web: the automatic save backup (WebSaves)
		if not WebSaves.restore_backup_if_lost():
			var bt := Timer.new()
			bt.wait_time = 30.0
			bt.autostart = true
			bt.timeout.connect(WebSaves.backup_now)
			add_child(bt)
	if WebSoak.wanted():                            # Hidden web memory test (?soak=1 in the address)
		var soak := WebSoak.new()
		soak.name = "WebSoak"
		get_tree().root.add_child.call_deferred(soak)


## F11 / Alt+Enter: fullscreen on / off (desktop; in a browser F11 is the browser's own fullscreen).
func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and (k.physical_keycode == KEY_F12 or (OS.has_feature("web") and k.physical_keycode == KEY_QUOTELEFT)):
		if RedConsole.toggle(get_tree()):                 # F12 in a level: THE RED CONSOLE (web: also ` - F12 is the browser's)
			get_viewport().set_input_as_handled()
		return
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_F9 and get_tree().root.get_node_or_null("PhotoMode") == null:
		var cs := get_tree().current_scene                 # F9 in a fight or a replay: PHOTO MODE
		if PauseMenu.in_fight(get_tree()) or (cs != null and cs.find_child("ReplayPlayer", true, false) != null):
			if PauseMenu.is_open:
				PauseMenu.toggle(get_tree())
			PhotoMode.open.call_deferred(get_tree())
			get_viewport().set_input_as_handled()
		return
	if k == null or not k.pressed or k.echo or OS.has_feature("web"):
		return
	if k.physical_keycode == KEY_F11 or (k.physical_keycode == KEY_ENTER and k.alt_pressed):
		get_viewport().set_input_as_handled()
		QoL.set_fullscreen(DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN)


## Esc / controller Start in ANY fight scene opens the PAUSE MENU. Lives here (an autoload that runs
## even while the game is paused), so it also works in The Caves and during a dialogue box.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_menu") and not PauseMenu.is_open and PauseMenu.in_fight(get_tree()):
		get_viewport().set_input_as_handled()
		PauseMenu.toggle(get_tree())


## PHONES: watch the frame rate (2.5 s windows) and switch the lite mode on / off.
var _madness_check := 0.0


func _process(delta: float) -> void:
	_madness_check -= delta
	if _madness_check <= 0.0:                         # MADNESS on -> its presence over every screen
		_madness_check = 1.0
		Madness.load_data()
		MadnessPresence.sync(get_tree())
	if not (OS.has_feature("web_ios") or OS.has_feature("web_android")) or get_tree().paused:
		return
	_fps_acc += Engine.get_frames_per_second()
	_fps_n += 1
	_fps_t += delta
	if _fps_t < 2.5:
		return
	var avg := _fps_acc / maxf(float(_fps_n), 1.0)
	_fps_acc = 0.0
	_fps_n = 0
	_fps_t = 0.0
	if turbo:
		return                                     # Turbo keeps lite mode on all the time
	if not lite and avg < LITE_BELOW:
		lite = true
		OptimizationManager.MAX_PARTICLES = maxi(30, int(OptimizationManager.MAX_PARTICLES * 0.5))
	elif lite and avg > LITE_ABOVE:
		lite = false
		apply(get_tree())                          # Restores the level's particle cap


## AUTO-PAUSE: the window / browser tab loses focus or the phone app goes to the background in a
## fight -> the pause menu opens, so you never come back to a lost fight. (Not in CPU test runs.)
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if not WebSoak.wanted():
			WebSaves.backup_now()                         # (Web: the page may be closed next)
		if TextEntry.just_asked():
			return                                            # (Only the phone's text box took the focus)
		# DEFERRED (2026-11-22): the focus can go away while a scene is being built ("Parent node is busy
		# setting up children, add_child() failed") - open the menu at the end of the frame instead.
		_auto_pause.call_deferred()


func _auto_pause() -> void:
	if is_inside_tree() and not PauseMenu.is_open and not StoryManager.autoplay and PauseMenu.in_fight(get_tree()) \
			and get_tree().root.get_node_or_null("PauseMenu") == null:
		PauseMenu.toggle(get_tree())


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	# Phones (web) start on FAST: base-res render = far less GPU memory on hi-DPI screens.
	var phone := OS.has_feature("web_ios") or OS.has_feature("web_android")
	level = FAST if phone else REGULAR
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		level = clampi(int(cfg.get_value("graphics", "level", level)), POTATO, REAL)


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "level", level)
	cfg.save(PATH)


static func set_level(new_level: int, tree: SceneTree) -> void:
	level = clampi(new_level, POTATO, REAL)
	save_settings()
	apply(tree)


## Engine / window side of the preset. Safe to call any time (changes are live).
static func apply(tree: SceneTree) -> void:
	if tree == null:
		return
	var root := tree.root
	# Low presets render at the 1280x720 base size and upscale: on hi-DPI phones that is
	# ~half the pixels to fill. Regular / Real render at full screen resolution.
	# PHONES (web iOS / Android): the canvas is already at normal (not retina) resolution
	# (project.godot: allow_hidpi.web_ios / .web_android = false), so draw straight at screen size -
	# a fixed 1280x720 render target would be BIGGER than the phone's canvas (wasted GPU + memory).
	var phone := OS.has_feature("web_ios") or OS.has_feature("web_android")
	if phone:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	else:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if level <= FAST else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	# (2D MSAA and FXAA are not supported by the Compatibility renderer: REAL uses glow instead.)
	_apply_glow(root)
	Engine.max_fps = _MAX_FPS[level]
	FighterArt.AA = level >= REGULAR                 # Smooth lines cost 3x the draw calls (phones: off)
	var cap: int = _PARTICLES[level]
	if cap < 0:
		cap = 110 if (OS.has_feature("web_ios") or OS.has_feature("web_android")) else 200
	OptimizationManager.MAX_PARTICLES = cap
	if turbo:
		lite = true
		Engine.max_fps = 60
		FighterArt.AA = false
		OptimizationManager.MAX_PARTICLES = mini(cap, 50)
		Input.use_accumulated_input = false          # Every touch is handled the frame it happens
		if not tree.scene_changed.is_connected(_turbo_scene_changed):
			tree.scene_changed.connect(_turbo_scene_changed)
	MapDetail.refresh()


static func turbo_allowed() -> bool:
	return OS.has_feature("web_ios") or OS.has_feature("web_android")


static func _turbo_scene_changed() -> void:
	if turbo:
		OptimizationManager.clear_pools()


## REAL only: soft bloom on bright things (fire, lights, sparks, impact flashes).
static var _glow_env: WorldEnvironment


static func _apply_glow(root: Window) -> void:
	if level == REAL:
		if _glow_env == null or not is_instance_valid(_glow_env):
			var env := Environment.new()
			env.background_mode = Environment.BG_CANVAS
			env.glow_enabled = true
			env.glow_intensity = 0.45
			env.glow_strength = 0.9
			env.glow_bloom = 0.0
			env.glow_hdr_threshold = 0.85
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
			_glow_env = WorldEnvironment.new()
			_glow_env.name = "RealGlow"
			_glow_env.environment = env
			root.add_child.call_deferred(_glow_env)
	elif _glow_env != null and is_instance_valid(_glow_env):
		_glow_env.queue_free()
		_glow_env = null


# ============================================================
# HELPERS FOR EFFECTS / BACKGROUNDS
# ============================================================
static func fx_count(n: int) -> int:
	return maxi(1, roundi(float(n) * _FX_MULT[level] * (0.5 if lite else 1.0)))


static func trail_length(n: int) -> int:
	return roundi(float(n) * _TRAIL_MULT[level] * (0.5 if lite else 1.0))


## Per-frame animated backgrounds: true on the frames they should redraw.
static func bg_should_redraw() -> bool:
	var every: int = _BG_EVERY[level] + (1 if lite else 0) + (1 if turbo else 0)
	return every <= 1 or Engine.get_process_frames() % every == 0


## false on POTATO: skip clouds, lit windows, embers and other decoration.
static func bg_detail() -> bool:
	return level >= FAST


## true on REGULAR and up: the full original backdrop detail.
static func bg_full() -> bool:
	return level >= REGULAR


## Fighters / enemies are RECORDED into one mesh per redraw (MeshCanvas) instead of hundreds of
## separate shapes: web, phones and FAST / POTATO. REGULAR / REAL on a PC draw straight (smoother edges).
## bake_override: -1 = automatic, 0 = never, 1 = always (tests / A/B).
static var bake_override := -1


static func bake_art() -> bool:
	if turbo:
		return true
	if bake_override >= 0:
		return bake_override == 1
	return OS.has_feature("web") or OS.has_feature("mobile") or level <= FAST
