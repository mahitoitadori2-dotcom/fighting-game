extends RefCounted
## RHYTHM MAKER TOOLS (only the Maker uses this; the game never loads it): working on MANY bars at once.
##   SELECTION   the bars inside a box (columns x beats), all of one side, all of a song
##   CLIPBOARD   copy / cut / paste at the cursor (relative to the first selected beat), duplicate
##   EDITS       move by beats, mirror the lanes, swap guards <-> Architect, snap to the grid, remove
##               doubles, stretch (half / double time)
##   STATS       bars per lane and side, the busiest stretch (notes per second), holds, a difficulty
##   WAVEFORM    the music's loudness per small step of beats, drawn next to the grid (WAV files)
## Every function works on the song Dictionary the Maker edits (RhythmChart format) and is static.
## Notes are Dictionaries {b, l, s, h}; a selection is an Array of those SAME Dictionaries (compared with
## is_same, never by value: two equal bars are still two bars).

const SIDES := ["guard", "player"]


# ============================================================
# SELECTION
# ============================================================
## Is this exact note Dictionary in the selection?
static func has_note(sel: Array, n: Dictionary) -> bool:
	for s: Dictionary in sel:
		if is_same(s, n):
			return true
	return false


## The grid column of a note: guards 0-3, the Architect 4-7.
static func col_of(n: Dictionary) -> int:
	return int(n["l"]) + (4 if String(n.get("s", "player")) == "player" else 0)


## Every note whose column is in [c0, c1] and whose beat is in [b0, b1] (a box drawn on the grid).
static func in_box(song: Dictionary, c0: int, c1: int, b0: float, b1: float) -> Array:
	var lo_c := mini(c0, c1)
	var hi_c := maxi(c0, c1)
	var lo_b := minf(b0, b1) - 0.001
	var hi_b := maxf(b0, b1) + 0.001
	var out := []
	for n: Dictionary in song["notes"]:
		var c := col_of(n)
		var b := float(n["b"])
		if c >= lo_c and c <= hi_c and b >= lo_b and b <= hi_b:
			out.append(n)
	return out


## All the notes of one side ("guard" / "player"), or of both ("").
static func all_of(song: Dictionary, side: String = "") -> Array:
	var out := []
	for n: Dictionary in song["notes"]:
		if side == "" or String(n.get("s", "player")) == side:
			out.append(n)
	return out


## The first and last beat of a selection (Vector2(first, last end)); ZERO if empty.
static func span(sel: Array) -> Vector2:
	if sel.is_empty():
		return Vector2.ZERO
	var lo := INF
	var hi := -INF
	for n: Dictionary in sel:
		lo = minf(lo, float(n["b"]))
		hi = maxf(hi, float(n["b"]) + float(n.get("h", 0.0)))
	return Vector2(lo, hi)


# ============================================================
# CLIPBOARD
# ============================================================
## A copy of the selection, beats relative to its first beat (so it pastes anywhere).
static func copy(sel: Array) -> Array:
	var sp := span(sel)
	var out := []
	for n: Dictionary in sel:
		out.append({"b": float(n["b"]) - sp.x, "l": int(n["l"]), "s": String(n.get("s", "player")), "h": float(n.get("h", 0.0))})
	return out


## Pastes a clipboard at beat `at`. Bars that would land exactly on an existing bar (same side, lane,
## beat) are skipped. Returns the NEW notes (the Maker selects them).
static func paste(song: Dictionary, clip: Array, at: float) -> Array:
	var notes: Array = song["notes"]
	var added := []
	for c: Dictionary in clip:
		var n := {"b": snappedf(at + float(c["b"]), 0.0001), "l": int(c["l"]), "s": String(c["s"]), "h": float(c.get("h", 0.0))}
		if find_same_spot(song, n) >= 0:
			continue
		notes.append(n)
		added.append(n)
	sort_notes(song)
	return added


## Index of a note at the same side + lane + beat as `n` (but not `n` itself); -1 if none.
static func find_same_spot(song: Dictionary, n: Dictionary) -> int:
	var notes: Array = song["notes"]
	for i in notes.size():
		var o: Dictionary = notes[i]
		if is_same(o, n):
			continue
		if String(o.get("s", "player")) == String(n["s"]) and int(o["l"]) == int(n["l"]) and absf(float(o["b"]) - float(n["b"])) < 0.001:
			return i
	return -1


## Removes the selected notes from the song. Returns how many went.
static func remove(song: Dictionary, sel: Array) -> int:
	var notes: Array = song["notes"]
	var keep := []
	var gone := 0
	for n: Dictionary in notes:
		if has_note(sel, n):
			gone += 1
		else:
			keep.append(n)
	song["notes"] = keep
	return gone


## Copies the selection right after itself (rounded up to the next whole beat). Returns the copies.
static func duplicate_after(song: Dictionary, sel: Array) -> Array:
	if sel.is_empty():
		return []
	var sp := span(sel)
	var length := maxf(1.0, ceilf(sp.y - sp.x + 0.001))
	return paste(song, copy(sel), sp.x + length)


# ============================================================
# EDITS
# ============================================================
## Moves the selection by `db` beats (never before beat 0).
static func shift(song: Dictionary, sel: Array, db: float) -> void:
	var sp := span(sel)
	if sp.x + db < 0.0:
		db = -sp.x
	for n: Dictionary in sel:
		n["b"] = snappedf(float(n["b"]) + db, 0.0001)
	sort_notes(song)


## Mirrors the lanes: left <-> right, down <-> up (0<->3, 1<->2).
static func mirror(sel: Array) -> void:
	for n: Dictionary in sel:
		n["l"] = 3 - int(n["l"])


## SHUFFLE LANES: every selected bar gets another lane, but bars at the same moment stay on different
## lanes (a chord stays a chord) and no lane is hit twice in a row if it can be helped. `rseed` makes it
## repeatable (the same `rseed` = the same result).
static func shuffle_lanes(sel: Array, rseed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rseed
	var by_time := {}
	for n: Dictionary in sel:
		var k := "%s:%d" % [String(n.get("s", "player")), roundi(float(n["b"]) * 1000.0)]
		if not by_time.has(k):
			by_time[k] = []
		(by_time[k] as Array).append(n)
	var last := {"guard": -1, "player": -1}
	var keys := by_time.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(a.get_slice(":", 1)) < int(b.get_slice(":", 1)))
	for k: String in keys:
		var group: Array = by_time[k]
		var lanes := [0, 1, 2, 3]
		for i in range(3, 0, -1):
			var j := rng.randi() % (i + 1)
			var t: int = lanes[i]
			lanes[i] = lanes[j]
			lanes[j] = t
		var side := k.get_slice(":", 0)
		if group.size() == 1 and int(lanes[0]) == int(last[side]):
			lanes.push_back(lanes.pop_front())                       # (not the same lane again)
		for i in group.size():
			(group[i] as Dictionary)["l"] = int(lanes[i % 4])
		last[side] = int(lanes[0])


## Moves the selection to the other side (the guards' bars become the Architect's and back).
static func swap_side(sel: Array) -> void:
	for n: Dictionary in sel:
		n["s"] = "guard" if String(n.get("s", "player")) == "player" else "player"


## Copies the selection to the OTHER side, `delay` beats later (call and response). Returns the copies.
static func echo_other_side(song: Dictionary, sel: Array, delay: float) -> Array:
	var clip := copy(sel)
	for c: Dictionary in clip:
		c["s"] = "guard" if String(c["s"]) == "player" else "player"
	return paste(song, clip, span(sel).x + delay)


## Puts every selected bar (and its hold end) on the snap grid. Returns how many moved.
static func quantize(song: Dictionary, sel: Array, snap: float) -> int:
	if snap <= 0.0:
		return 0
	var moved := 0
	for n: Dictionary in sel:
		var b := float(n["b"])
		var q := snappedf(b, snap)
		var h := float(n.get("h", 0.0))
		var qh := snappedf(b + h, snap) - q if h > 0.0 else 0.0
		if absf(q - b) > 0.0001 or absf(qh - h) > 0.0001:
			moved += 1
		n["b"] = q
		n["h"] = maxf(0.0, qh)
	sort_notes(song)
	return moved


## Stretches the selection in time around its first beat: 2.0 = half speed, 0.5 = double speed.
static func stretch(song: Dictionary, sel: Array, k: float) -> void:
	var sp := span(sel)
	for n: Dictionary in sel:
		n["b"] = snappedf(sp.x + (float(n["b"]) - sp.x) * k, 0.0001)
		n["h"] = snappedf(float(n.get("h", 0.0)) * k, 0.0001)
	sort_notes(song)


## Removes bars stacked on the same side + lane + beat (keeps the longest hold). Returns how many went.
static func remove_doubles(song: Dictionary) -> int:
	var best := {}
	var order := []
	for n: Dictionary in song["notes"]:
		var key := "%s:%d:%d" % [String(n.get("s", "player")), int(n["l"]), roundi(float(n["b"]) * 1000.0)]
		if not best.has(key):
			best[key] = n
			order.append(key)
		elif float(n.get("h", 0.0)) > float((best[key] as Dictionary).get("h", 0.0)):
			best[key] = n
	var before := (song["notes"] as Array).size()
	var keep := []
	for key: String in order:
		keep.append(best[key])
	song["notes"] = keep
	sort_notes(song)
	return before - keep.size()


## Cuts holds that run into the next bar of the same lane (they could never be played). Returns how many.
static func fix_overlaps(song: Dictionary) -> int:
	var fixed := 0
	for side: String in SIDES:
		for lane in 4:
			var lane_notes := []
			for n: Dictionary in song["notes"]:
				if String(n.get("s", "player")) == side and int(n["l"]) == lane:
					lane_notes.append(n)
			lane_notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["b"]) < float(b["b"]))
			for i in range(lane_notes.size() - 1):
				var a: Dictionary = lane_notes[i]
				var nb := float((lane_notes[i + 1] as Dictionary)["b"])
				var end := float(a["b"]) + float(a.get("h", 0.0))
				if float(a.get("h", 0.0)) > 0.0 and end > nb - 0.125:
					a["h"] = maxf(0.0, nb - 0.25 - float(a["b"]))
					fixed += 1
	return fixed


static func sort_notes(song: Dictionary) -> void:
	(song["notes"] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if absf(float(a["b"]) - float(b["b"])) > 0.0001:
			return float(a["b"]) < float(b["b"])
		return col_of(a) < col_of(b))


# ============================================================
# STATS
# ============================================================
## Everything the TOOLS tab shows about a song.
static func stats(song: Dictionary) -> Dictionary:
	var spb := 60.0 / maxf(1.0, float(song.get("bpm", 120.0)))
	var out := {"guard": [0, 0, 0, 0], "player": [0, 0, 0, 0], "holds": {"guard": 0, "player": 0}, "hold_beats": {"guard": 0.0, "player": 0.0},
		"chords": 0, "first": -1.0, "last": 0.0}
	var by_beat := {}
	for n: Dictionary in song["notes"]:
		var side := String(n.get("s", "player"))
		if not out.has(side):
			continue
		(out[side] as Array)[int(n["l"])] = int((out[side] as Array)[int(n["l"])]) + 1
		var h := float(n.get("h", 0.0))
		if h > 0.0:
			out["holds"][side] = int(out["holds"][side]) + 1
			out["hold_beats"][side] = float(out["hold_beats"][side]) + h
		var b := float(n["b"])
		if side == "player":
			var key := roundi(b * 1000.0)
			by_beat[key] = int(by_beat.get(key, 0)) + 1
		if float(out["first"]) < 0.0 or b < float(out["first"]):
			out["first"] = b
		out["last"] = maxf(float(out["last"]), b + h)
	for k: int in by_beat:
		if int(by_beat[k]) > 1:
			out["chords"] = int(out["chords"]) + 1
	out["nps_peak"] = peak_density(song, "player", 4.0) / (4.0 * spb)
	var total := 0
	for v: int in out["player"]:
		total += v
	var secs := maxf(1.0, (float(out["last"]) - maxf(0.0, float(out["first"]))) * spb)
	out["nps_avg"] = float(total) / secs
	out["player_total"] = total
	out["difficulty"] = difficulty(float(out["nps_avg"]), float(out["nps_peak"]), int(out["chords"]), total)
	out["seconds"] = float(song.get("length", 0.0)) * spb
	return out


## The most notes of one side inside any `window` beats (a sliding window).
static func peak_density(song: Dictionary, side: String, window: float) -> float:
	var beats := PackedFloat32Array()
	for n: Dictionary in song["notes"]:
		if String(n.get("s", "player")) == side:
			beats.append(float(n["b"]))
	beats.sort()
	var best := 0
	var j := 0
	for i in beats.size():
		while beats[i] - beats[j] >= window:
			j += 1
		best = maxi(best, i - j + 1)
	return float(best)


## A rough difficulty from 1 to 10 for the Architect's part (how fast on average, how fast at the worst,
## how many chords, how long). Only a guide for the charter.
static func difficulty(avg_nps: float, peak_nps: float, chords: int, total: int) -> float:
	var d := avg_nps * 0.9 + peak_nps * 0.55 + float(chords) * 0.02 + float(total) * 0.004
	return clampf(snappedf(d, 0.1), 1.0, 10.0)


## A word for a difficulty number.
static func difficulty_word(d: float) -> String:
	if d < 2.5:
		return "EASY"
	if d < 4.5:
		return "NORMAL"
	if d < 6.5:
		return "HARD"
	if d < 8.5:
		return "BRUTAL"
	return "EXTERMINATION"


## The stats as lines of text (the TOOLS tab).
## The song in a few lines of plain text (COPY SUMMARY: to paste into notes or a message).
static func summary_text(song: Dictionary) -> String:
	var st := stats(song)
	var lines := ["%s  -  %s" % [String(song.get("id", "?")).to_upper(), String(song.get("stage", "?")).to_upper()],
		"BPM %.1f   offset %.3f s   %d beats (%d:%02d)" % [float(song.get("bpm", 0.0)), float(song.get("offset", 0.0)), int(song.get("length", 0)), int(float(st["seconds"])) / 60, int(float(st["seconds"])) % 60],
		"Architect: %d bars, guards: %d bars, %d effects" % [int(st["player_total"]), (st["guard"] as Array).reduce(func(a: int, b: int) -> int: return a + b, 0), (song.get("effects", []) as Array).size()],
		"difficulty %.1f (%s)" % [float(st["difficulty"]), difficulty_word(float(st["difficulty"]))]]
	return "\n".join(lines)


static func stats_text(song: Dictionary) -> String:
	var s := stats(song)
	var names := ["LEFT", "DOWN", "UP", "RIGHT"]
	var lines := PackedStringArray()
	lines.append("Length: %.0f beats = %d:%02d" % [float(song.get("length", 0.0)), int(float(s["seconds"])) / 60, int(float(s["seconds"])) % 60])
	for side: String in SIDES:
		var arr: Array = s[side]
		var parts := PackedStringArray()
		var sum := 0
		for l in 4:
			parts.append("%s %d" % [names[l], int(arr[l])])
			sum += int(arr[l])
		lines.append("%s: %d bars  (%s)" % ["GUARDS" if side == "guard" else "ARCHITECT", sum, ", ".join(parts)])
		lines.append("   holds: %d (%.1f beats)" % [int(s["holds"][side]), float(s["hold_beats"][side])])
	lines.append("Your chords (2+ at once): %d" % int(s["chords"]))
	lines.append("Notes per second: %.2f on average, %.2f at the busiest" % [float(s["nps_avg"]), float(s["nps_peak"])])
	lines.append("Difficulty: %.1f / 10  (%s)" % [float(s["difficulty"]), difficulty_word(float(s["difficulty"]))])
	return "\n".join(lines)


# ============================================================
# WAVEFORM (the music, next to the grid)
# ============================================================
## The loudness of a WAV stream for every `step` beats from beat 0 to the song's end (0..1, peak
## normalised). Empty for anything that isn't a 16-bit PCM WAV (OGG / MP3 can't be read sample by sample).
static func wave_peaks(stream: AudioStream, song: Dictionary, step: float = 0.125) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var wav := stream as AudioStreamWAV
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS:
		return out
	var data := wav.data
	var ch := 2 if wav.stereo else 1
	var rate := float(wav.mix_rate)
	var frames := data.size() / (2 * ch)
	var spb := 60.0 / maxf(1.0, float(song.get("bpm", 120.0)))
	var off := float(song.get("offset", 0.0))
	var beats := float(song.get("length", 0.0))
	var n := int(ceilf(beats / step))
	out.resize(n)
	var peak := 0.0001
	for i in n:
		var t0 := off + float(i) * step * spb
		var f0 := int(t0 * rate)
		var f1 := int((t0 + step * spb) * rate)
		f0 = clampi(f0, 0, frames)
		f1 = clampi(f1, 0, frames)
		var hop := maxi(1, (f1 - f0) / 64)                       # 64 samples per step are plenty for a picture
		var m := 0.0
		var f := f0
		while f < f1:
			var v := absf(float(data.decode_s16(f * 2 * ch)) / 32768.0)
			m = maxf(m, v)
			f += hop
		out[i] = m
		peak = maxf(peak, m)
	for i in n:
		out[i] = out[i] / peak
	return out


## Draws the waveform as a strip (x, width) on the grid, using the Maker's beat -> y mapping.
static func draw_wave(g: CanvasItem, peaks: PackedFloat32Array, step: float, x: float, w: float, y_of: Callable, b0: float, b1: float) -> void:
	if peaks.is_empty():
		return
	var i0 := maxi(0, int(floorf(b0 / step)))
	var i1 := mini(peaks.size() - 1, int(ceilf(b1 / step)))
	var col := Color(0.45, 0.75, 1.0, 0.55)
	for i in range(i0, i1 + 1):
		var y := float(y_of.call(float(i) * step))
		var y2 := float(y_of.call(float(i + 1) * step))
		var half := peaks[i] * w * 0.5
		g.draw_rect(Rect2(x + w * 0.5 - half, y, maxf(1.0, half * 2.0), maxf(1.0, y2 - y)), col)
