extends RefCounted
## AUTO CHART (Rhythm Maker only): a FIRST DRAFT of bars from the music itself, to edit by hand after.
## Reads the song's WAV (16-bit PCM), finds the ONSETS (the moments the sound suddenly gets louder,
## measured per short frame as the rise of energy in a low and a high band), snaps them to the grid and
## turns them into bars:
##   - which lane: the onset's "brightness" (high band vs low band) picks it - low thumps go left / down,
##     bright hits go up / right - so a melody that climbs climbs across the lanes too
##   - long notes: an onset followed by a loud stretch with no new onset becomes a HOLD
##   - density: a limit of bars per beat (`max_per_beat`) and a minimum gap keep it playable
##   - sides: CALL AND RESPONSE - every `phrase` beats the singer flips (guards, then the Architect),
##     like the real songs; or all for one side
## It never touches the existing bars outside the range it fills, and the Maker can undo it.

const FRAME := 1024                      # Samples per analysis frame (~23 ms at 44.1 kHz)
const HOP := 512


## The onsets of a WAV: [[time s, strength 0..1, brightness 0..1, sustain s], ...]
static func onsets(wav: AudioStreamWAV, sensitivity: float = 0.5) -> Array:
	var out := []
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS:
		return out
	var data := wav.data
	var ch := 2 if wav.stereo else 1
	var rate := float(wav.mix_rate)
	var frames := data.size() / (2 * ch)
	if frames < FRAME * 4:
		return out
	# Per frame: total energy, high-band energy (a first difference = a crude high-pass)
	var energy := PackedFloat32Array()
	var bright := PackedFloat32Array()
	var f := 0
	while f + FRAME < frames:
		var e := 0.0
		var hi := 0.0
		var prev := 0.0
		var i := 0
		while i < FRAME:
			var v := float(data.decode_s16((f + i) * 2 * ch)) / 32768.0
			e += v * v
			var d := v - prev
			hi += d * d
			prev = v
			i += 2                                       # Every other sample is plenty for this
		energy.append(e)
		bright.append(hi)
		f += HOP
	# Novelty: the positive rise of log energy, against a moving average (adaptive threshold)
	var n := energy.size()
	var nov := PackedFloat32Array()
	nov.resize(n)
	for k in range(1, n):
		var a := log(1.0 + energy[k] * 100.0)
		var b := log(1.0 + energy[k - 1] * 100.0)
		nov[k] = maxf(0.0, a - b)
	var win := 16
	var thresh_k := lerpf(2.2, 1.1, clampf(sensitivity, 0.0, 1.0))
	var max_nov := 0.0001
	for k in n:
		max_nov = maxf(max_nov, nov[k])
	var hop_s := float(HOP) / rate
	var last := -1.0
	for k in range(1, n - 1):
		if nov[k] < nov[k - 1] or nov[k] < nov[k + 1]:
			continue                                     # Only local peaks
		var s0 := maxi(0, k - win)
		var s1 := mini(n, k + win)
		var avg := 0.0
		for j in range(s0, s1):
			avg += nov[j]
		avg /= float(s1 - s0)
		if nov[k] < avg * thresh_k + max_nov * 0.04:
			continue
		var t := float(k) * hop_s
		if t - last < 0.07:
			continue
		last = t
		var br := bright[k] / maxf(0.000001, energy[k])
		# Sustain: how long the energy stays above half of this onset's level
		var lvl := energy[k]
		var j2 := k + 1
		while j2 < n and energy[j2] > lvl * 0.5 and nov[j2] < avg * thresh_k:
			j2 += 1
		out.append([t, nov[k] / max_nov, br, float(j2 - k) * hop_s])
	# Brightness 0..1 across this song (rank-based, so every song spreads over all 4 lanes)
	var brs := []
	for o: Array in out:
		brs.append(float(o[2]))
	brs.sort()
	for o: Array in out:
		var idx := brs.bsearch(float(o[2]))
		o[2] = float(idx) / maxf(1.0, float(brs.size() - 1))
	return out


## Turns onsets into bars for the song between beats `from_b` and `to_b`.
##   side: "player" / "guard" / "both" (call and response every `phrase` beats, the guards first)
## Returns the new note Dictionaries (not yet in the song).
static func chart(song: Dictionary, ons: Array, from_b: float, to_b: float, snap: float, side: String = "both",
		phrase: float = 8.0, max_per_beat: float = 2.0, min_strength: float = 0.15) -> Array:
	var spb := 60.0 / maxf(1.0, float(song.get("bpm", 120.0)))
	var off := float(song.get("offset", 0.0))
	var notes := []
	var used := {}
	var per_beat := {}
	var last_lane := {"guard": -1, "player": -1}
	for o: Array in ons:
		if float(o[1]) < min_strength:
			continue
		var b := snappedf((float(o[0]) - off) / spb, snap)
		if b < from_b or b >= to_b:
			continue
		var who := side
		if side == "both":
			who = "guard" if int(floorf((b - from_b) / phrase)) % 2 == 0 else "player"
		var beat_key := "%s:%d" % [who, int(floorf(b))]
		if float(per_beat.get(beat_key, 0)) >= max_per_beat:
			continue
		var lane := clampi(int(float(o[2]) * 4.0), 0, 3)
		if lane == int(last_lane[who]) and float(o[1]) > 0.6:
			lane = (lane + 1 + int(b * 4.0) % 3) % 4        # A strong hit on the same lane twice: move it
		var key := "%s:%d:%d" % [who, lane, roundi(b * 1000.0)]
		if used.has(key):
			continue
		used[key] = true
		per_beat[beat_key] = float(per_beat.get(beat_key, 0)) + 1.0
		last_lane[who] = lane
		var hold := 0.0
		var sus_b := float(o[3]) / spb
		if sus_b >= 1.0:
			hold = minf(4.0, snappedf(sus_b, maxf(snap, 0.25)) - maxf(snap, 0.25))
		notes.append({"b": b, "l": lane, "s": who, "h": maxf(0.0, hold)})
	return notes


## How many onsets fall in each beat (for the Maker's status line): [count, beats covered]
static func coverage(song: Dictionary, ons: Array) -> Vector2:
	var spb := 60.0 / maxf(1.0, float(song.get("bpm", 120.0)))
	var off := float(song.get("offset", 0.0))
	var beats := {}
	for o: Array in ons:
		beats[int(floorf((float(o[0]) - off) / spb))] = true
	return Vector2(ons.size(), beats.size())


## A tempo GUESS from the onsets (75-190 BPM): the most common gap between onsets (near neighbours count
## the most), folded into that range.
static func guess_bpm(ons: Array) -> float:
	if ons.size() < 8:
		return 0.0
	var hist := {}
	for i in range(1, ons.size()):
		for j in range(i + 1, mini(ons.size(), i + 5)):
			var gap := float(ons[j][0]) - float(ons[i][0])
			if gap <= 0.05:
				continue
			var bpm := 60.0 / gap
			while bpm < 75.0:
				bpm *= 2.0
			while bpm > 190.0:
				bpm /= 2.0
			var key := roundi(bpm)
			var near := 1.0 / pow(float(j - i), 1.5)          # Neighbouring hits say the most about the beat
			hist[key] = float(hist.get(key, 0.0)) + (float(ons[i][1]) + float(ons[j][1])) * near
	var best := 0
	var best_v := -1.0
	for k: int in hist:
		var v := float(hist[k]) + float(hist.get(k - 1, 0.0)) * 0.5 + float(hist.get(k + 1, 0.0)) * 0.5
		if v > best_v:
			best_v = v
			best = k
	return float(best)
