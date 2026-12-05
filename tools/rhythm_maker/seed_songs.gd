extends SceneTree
## One-off: writes the starting song files into the game (data/rhythm). Run headless:
##   godot --headless --path tools/rhythm_maker -s seed_songs.gd
func _init() -> void:
	var root := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var Chart: GDScript = load(root.path_join("scripts/rhythm/RhythmChart.gd"))
	var dir := root.path_join("data/rhythm")
	DirAccess.make_dir_recursive_absolute(dir)
	var songs := [["chair_1", "chair", "THE ELECTRIC CHAIR I"], ["chair_2", "chair", "THE ELECTRIC CHAIR II"], ["cross_1", "cross", "THE CROSS"],
		["rip_1", "rip", "THE RIPPING MACHINE I"], ["rip_2", "rip", "THE RIPPING MACHINE II"], ["rip_3", "rip", "THE RIPPING MACHINE III"]]
	for s: Array in songs:
		var path := dir.path_join(String(s[0]) + ".json")
		if FileAccess.file_exists(path):
			continue
		var song: Dictionary = Chart.default_song(String(s[0]), String(s[1]))
		song["title"] = String(s[2])
		Chart.save_file(path, song)
		print("SEED ", path)
	# A short DEMO so you can see how it plays: the guard calls, the Architect answers
	var demo: Dictionary = Chart.default_song("demo", "chair")
	demo["title"] = "DEMO (delete me)"
	demo["length"] = 34.0
	var pat := [0, 1, 2, 3, 3, 2, 1, 0]
	for bar in 4:
		for i in 8:
			demo["notes"].append({"b": 2.0 + bar * 8.0 + i * 0.5, "l": pat[(i + bar) % 8], "s": "guard", "h": 0.0})
			demo["notes"].append({"b": 6.0 + bar * 8.0 + i * 0.5, "l": pat[(i + bar) % 8], "s": "player", "h": 1.0 if i == 7 else 0.0})
	demo["effects"] = [{"b": 2.0, "k": "focus_guard", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""},
		{"b": 6.0, "k": "focus_player", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""},
		{"b": 6.0, "k": "zap", "d": 1.5, "v": 0.8, "c": "#ffffff", "t": ""},
		{"b": 14.0, "k": "flash", "d": 0.5, "v": 0.7, "c": "#9fd0ff", "t": ""},
		{"b": 18.0, "k": "text", "d": 2.0, "v": 1.0, "c": "#ffffff", "t": "TYUI?"},
		{"b": 22.0, "k": "shake", "d": 1.0, "v": 0.8, "c": "#ffffff", "t": ""},
		{"b": 30.0, "k": "focus_both", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""}]
	Chart.save_file(dir.path_join("demo.json"), demo)
	print("SEED demo")
	quit()
