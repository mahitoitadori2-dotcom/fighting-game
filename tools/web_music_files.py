"""Fills the WebMusic export preset's file list with the story + boss music (2026-12-08).

The web build leaves audio/music/story_* and boss_* out of the main download (export_presets.cfg, preset
"Web", exclude_filter); they go into web/play/music.pck instead, which the game downloads in the background
after the menu is up (scripts/audio/WebMusic.gd). Run before exporting the WebMusic preset, so new tracks are
picked up automatically:   python3 tools/web_music_files.py
"""
import glob
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
files = sorted(glob.glob("audio/music/story_*.wav") + glob.glob("audio/music/boss_*.wav"))
listed = ", ".join('"res://%s"' % f.replace(os.sep, "/") for f in files)
cfg = open("export_presets.cfg", encoding="utf-8").read()
start = cfg.index('name="WebMusic"')
new, n = re.subn(r"export_files=PackedStringArray\([^)]*\)", "export_files=PackedStringArray(%s)" % listed, cfg[start:], count=1)
if n != 1:
    raise SystemExit("WebMusic preset has no export_files line")
open("export_presets.cfg", "w", encoding="utf-8", newline="").write(cfg[:start] + new)
print("WebMusic: %d tracks" % len(files))
