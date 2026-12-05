extends RefCounted
## BLIPS: the short "voice" sounds of the rhythm songs, made from numbers (no sound files), so they can
## be changed in the RHYTHM MAKER and sound the same in the game. Shared folder: no class_name, no autoloads.
##
## Parameters (RhythmChart.default_blip):
##   wave      "robot" (square + ring buzz: the Architect), "growl" (saw + sub + rumble: the Storm Guards),
##             "square", "saw", "sine", "tri", "noise", "voice" (two formants - a vowel "ah")
##   note      semitones from A3 (220 Hz)       len    seconds
##   glide     semitones it slides over its length
##   vib       vibrato depth (semitones)        vib_rate   vibrato speed (Hz)
##   noise     0..1 noise mixed in              crush  0..1 bit-crush (robotic grit)
##   vol       0..1
##   dark      0..1 low-pass: rounder, darker
## "piano": a struck tone (harmonics that fade fast, a ringing tail). "cyber": the piano through a digital
## FM buzz - the "piano cyber node" sound.
## "sing": a SINGING VOICE like the FNF singers (a buzzing throat shaped by 3 vowel filters - formants), made of
##   several SYLLABLES, each with a consonant, a vowel and its own pitch:
##   syl     1..4 syllables          vowels  "a-o" (a e i o u ae uh eh ee; one more than syl = the last one glides there)
##   cons    "b-d" (b d g p t k s h m n, "" = none) per syllable      melody  "0 3" semitones per syllable
##   shift   formant size (0.8 big / deep .. 1.25 small)   scoop  semitones it slides up into each syllable
##   growl   0..1 a rough under-octave + distortion        buzz   0..1 robot ring buzz
##   glitch  0..1 THE FLU: stutters and drops (a machine forgetting its code)

const RATE := 22050
const WAVES := ["sing", "cyber", "piano", "robot", "growl", "voice", "square", "saw", "sine", "tri", "noise"]
static var _cache := {}
const VOWELS := {"a": [730.0, 1090.0, 2440.0], "e": [530.0, 1840.0, 2480.0], "i": [300.0, 2290.0, 3010.0],
	"o": [570.0, 840.0, 2410.0], "u": [320.0, 870.0, 2240.0], "ae": [660.0, 1720.0, 2410.0], "uh": [560.0, 1190.0, 2390.0],
	"eh": [600.0, 2250.0, 2850.0], "ee": [580.0, 3000.0, 3300.0]}


static func make(p: Dictionary) -> AudioStreamWAV:
	var key := JSON.stringify(p)
	if _cache.has(key):
		return _cache[key]
	var wave := String(p.get("wave", "square"))
	var hold := bool(p.get("hold", false))                          # A LONG NOTE: the sound lasts the whole hold
	var dur := clampf(float(p.get("len", 0.15)), 0.02, 12.0 if hold else 2.0)
	var n := int(dur * RATE)
	if wave == "sing":
		var sw := _pack(_sing(p, n, dur, hold), clampf(float(p.get("vol", 0.6)), 0.0, 1.0), clampf(float(p.get("crush", 0.0)), 0.0, 1.0), clampf(float(p.get("dark", 0.0)), 0.0, 1.0))
		_cache[key] = sw
		return sw
	var base := 220.0 * pow(2.0, float(p.get("note", 0.0)) / 12.0)
	var glide := float(p.get("glide", 0.0))
	var vib := float(p.get("vib", 0.0))
	var vr := float(p.get("vib_rate", 6.0))
	var nz := clampf(float(p.get("noise", 0.0)), 0.0, 1.0)
	var crush := clampf(float(p.get("crush", 0.0)), 0.0, 1.0)
	var vol := clampf(float(p.get("vol", 0.6)), 0.0, 1.0)
	var dark := clampf(float(p.get("dark", 0.0)), 0.0, 1.0)
	var lp_a := lerpf(1.0, 0.08, dark)
	var lpo := 0.0
	var struck := wave == "piano" or wave == "cyber"
	var levels := pow(2.0, lerpf(15.0, 3.0, crush))
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	var ph2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / dur
		var semis := glide * k + vib * sin(TAU * vr * t)
		var f := base * pow(2.0, semis / 12.0)
		ph = fmod(ph + f / RATE, 1.0)
		ph2 = fmod(ph2 + f * 0.5 / RATE, 1.0)
		var v := 0.0
		match wave:
			"robot":
				v = (1.0 if ph < 0.5 else -1.0) * (0.55 + 0.45 * sin(TAU * 60.0 * t))
			"growl":
				v = (2.0 * ph - 1.0) * 0.6 + (2.0 * ph2 - 1.0) * 0.5
				v *= 0.7 + 0.3 * sin(TAU * 23.0 * t)
			"piano", "cyber":
				# Struck harmonics: the high ones die first (a piano-ish hammer tone)
				var pv := 0.0
				for h in 6:
					var hf := float(h + 1)
					var hd := exp(-t * (3.0 + hf * hf * 2.2))
					if hold:                                                     # Held: the strike settles into a steady tone
						hd = (0.62 / hf) + (1.0 - 0.62 / hf) * hd
					pv += sin(TAU * ph * hf * (1.0 + 0.0007 * hf * hf)) / pow(hf, 1.25) * hd
				v = pv * (1.6 if hold else 1.15)
				if wave == "cyber":
					var idx := 2.2 * exp(-t * 9.0)                          # A metallic FM "ping" at the start
					v = v * 0.75 + sin(TAU * ph + idx * sin(TAU * ph * 2.0)) * 0.45 * exp(-t * 6.0)
			"voice":
				var src := 2.0 * ph - 1.0
				lp += (src - lp) * 0.18
				v = lp * 1.6 + sin(TAU * ph * 3.0) * 0.25 + sin(TAU * ph * 5.0) * 0.12
			"square":
				v = 1.0 if ph < 0.5 else -1.0
			"saw":
				v = 2.0 * ph - 1.0
			"sine":
				v = sin(TAU * ph)
			"tri":
				v = 1.0 - 4.0 * absf(ph - 0.5)
			"noise":
				v = rng.randf_range(-1.0, 1.0)
		if nz > 0.0:
			v = lerpf(v, rng.randf_range(-1.0, 1.0), nz)
		if crush > 0.0:
			v = round(v * levels) / levels
		lpo += (v - lpo) * lp_a                                            # dark: a low-pass
		v = lpo
		var env := minf(1.0, t / 0.006) * pow(1.0 - k, 1.6)          # Quick attack, falling tail
		if hold:
			env = minf(1.0, t / 0.004) * clampf((dur - t) / 0.09, 0.0, 1.0) * (0.78 + 0.22 * exp(-t * 7.0)) * (0.94 + 0.06 * sin(TAU * 5.5 * t))
		elif struck:
			env = minf(1.0, t / 0.002) * exp(-t * 2.5 / dur) * minf(1.0, (1.0 - k) * 12.0)
		var s := clampi(int(v * env * vol * 0.85 * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	_cache[key] = w
	return w


## The sustained version of a blip for a long note lasting `seconds`.
static func make_hold(p: Dictionary, seconds: float) -> AudioStreamWAV:
	var q := p.duplicate()
	q["len"] = snappedf(maxf(0.1, seconds) + 0.08, 0.05 if String(p.get("wave", "")) == "sing" else 0.01)
	q["hold"] = true
	return make(q)


static func clear_cache() -> void:
	_cache.clear()


## A metronome tick (the maker).
static func tick(accent: bool) -> AudioStreamWAV:
	return make({"wave": "sine", "note": 31.0 if accent else 24.0, "len": 0.05, "vol": 0.45})


# ============================================================
# THE SINGING VOICE
# ============================================================
static func _words(t: String) -> PackedStringArray:
	return t.replace(",", "-").replace(" ", "-").split("-", false)


static func _formants(name: String, shift: float) -> Array:
	var v: Array = VOWELS.get(name, VOWELS["a"])
	return [float(v[0]) * shift, float(v[1]) * shift, minf(3300.0, float(v[2]) * shift)]


## The voice as floats (-1..1, normalised): syllables of consonant + vowel through three formant filters.
static func _sing(p: Dictionary, n: int, dur: float, hold: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var syl := clampi(int(p.get("syl", 1)), 1, 4)
	var vw := _words(String(p.get("vowels", "a")))
	if vw.is_empty():
		vw = PackedStringArray(["a"])
	var cs := _words(String(p.get("cons", "")))
	var mel := _words(String(p.get("melody", "")))
	var shift := clampf(float(p.get("shift", 1.0)), 0.5, 1.6)
	var growl := clampf(float(p.get("growl", 0.0)), 0.0, 1.0)
	var buzz := clampf(float(p.get("buzz", 0.0)), 0.0, 1.0)
	var breath := clampf(float(p.get("noise", 0.0)), 0.0, 1.0)
	var glitch := clampf(float(p.get("glitch", 0.0)), 0.0, 1.0)
	var scoop := float(p.get("scoop", 1.5))
	var base := 220.0 * pow(2.0, float(p.get("note", 0.0)) / 12.0)
	var glide := float(p.get("glide", 0.0))
	var vib := float(p.get("vib", 0.0))
	var vr := float(p.get("vib_rate", 6.0))
	# Where each syllable starts: a tap splits its length; a hold sings the first ones quickly, then sustains
	var starts: Array[float] = []
	var step := minf(0.11, dur / float(syl)) if hold else dur / float(syl)
	for i in syl:
		starts.append(float(i) * step)
	starts.append(dur)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(p.get("vowels", ""))) + int(base)
	var ph := 0.0
	var ph_sub := 0.0
	var g := 0.0
	var lpn := 0.0
	var f_lo := [0.0, 0.0, 0.0]
	var f_bp := [0.0, 0.0, 0.0]
	var fc := [0.0, 0.0, 0.0]
	var gains := [1.0, 0.7, 0.38]
	var q := [0.12, 0.09, 0.08]                                    # Damping (lower = sharper formant)
	var si := 0
	var peak := 0.0001
	var jitter := 0.0
	for i in n:
		var t := float(i) / RATE
		while si < syl - 1 and t >= starts[si + 1]:
			si += 1
		var s0: float = starts[si]
		var s1: float = starts[si + 1] if si < syl - 1 else dur
		var ts := t - s0
		var sl := maxf(0.02, s1 - s0)
		# Formant targets: from the previous syllable's vowel into this one's, the last may glide on
		if i % 32 == 0:
			var va := _formants(vw[mini(si, vw.size() - 1)], shift)
			var vprev := _formants(vw[mini(maxi(si - 1, 0), vw.size() - 1)], shift)
			var into := smoothstep(0.0, minf(0.06, sl * 0.35), ts)
			var cur := [lerpf(vprev[0], va[0], into), lerpf(vprev[1], va[1], into), lerpf(vprev[2], va[2], into)]
			if si == syl - 1 and vw.size() > syl:
				var vb := _formants(vw[syl], shift)
				var on := smoothstep(0.3, 1.0, ts / sl) if not hold else smoothstep(0.0, 0.5, ts)
				cur = [lerpf(cur[0], vb[0], on), lerpf(cur[1], vb[1], on), lerpf(cur[2], vb[2], on)]
			for k in 3:
				fc[k] = 2.0 * sin(PI * minf(float(cur[k]), 3300.0) / RATE)
			jitter = rng.randf_range(-0.12, 0.12)
		# The consonant at the start of the syllable
		var cn := cs[mini(si, cs.size() - 1)] if not cs.is_empty() else ""
		var cl := 0.0
		match cn:
			"b", "d", "g", "m", "n":
				cl = 0.018
			"p", "t", "k":
				cl = 0.03
			"h":
				cl = 0.035
			"s":
				cl = 0.05
		var voiced := clampf((ts - cl * 0.6) / 0.012, 0.0, 1.0) if cl > 0.0 else minf(1.0, ts / 0.006)
		# Pitch: the note + this syllable's melody + a scoop up into it + glide + vibrato (+ the throat's jitter)
		var semis := (float(mel[mini(si, mel.size() - 1)]) if not mel.is_empty() else 0.0)
		semis += glide * (t / dur) - scoop * exp(-ts / 0.035) + jitter
		var vd := vib * (1.0 + 2.0 * float(hold) * smoothstep(0.15, 0.6, t))
		semis += vd * sin(TAU * vr * t) * smoothstep(0.03, 0.12, t)
		var f := base * pow(2.0, semis / 12.0)
		ph = fmod(ph + f / RATE, 1.0)
		ph_sub = fmod(ph_sub + f * 0.5 / RATE, 1.0)
		# The throat: a soft-edged pulse (+ a growl an octave under) + breath
		var src := 2.0 * ph - 1.0
		g += (src - g) * 0.45
		var throat := g
		if growl > 0.0:
			throat += (1.0 if ph_sub < 0.5 else -1.0) * growl * 0.5 * (0.6 + 0.4 * sin(TAU * 31.0 * t))
		var nz := rng.randf_range(-1.0, 1.0)
		var exc := throat * voiced + nz * (breath * 0.5 * voiced)
		# The consonant noise
		if cl > 0.0 and ts < cl:
			var ck := ts / cl
			match cn:
				"s":
					lpn += (nz - lpn) * 0.25
					exc += (nz - lpn) * 1.2 * sin(PI * ck)
				"h":
					exc += nz * 0.6 * (1.0 - ck)
				"p", "t", "k":
					exc += nz * (1.3 if ck < 0.35 else 0.4) * (1.0 - ck)
				"m", "n":
					exc += sin(TAU * f * t) * 0.6 * (1.0 - voiced)
				_:
					exc += nz * 0.45 * (1.0 - ck) * float(ck < 0.4)
		# Three formant filters (state-variable band-pass)
		var y := 0.0
		for k in 3:
			var hp: float = exc - float(f_lo[k]) - float(q[k]) * float(f_bp[k])
			f_bp[k] = float(f_bp[k]) + float(fc[k]) * hp
			f_lo[k] = float(f_lo[k]) + float(fc[k]) * float(f_bp[k])
			y += float(f_bp[k]) * float(gains[k])
		y += throat * voiced * 0.06
		if buzz > 0.0:
			y *= 1.0 - buzz * 0.55 + buzz * 0.55 * (1.0 if fmod(t * 70.0, 1.0) < 0.5 else -1.0)
		if growl > 0.0:
			y = tanh(y * (1.0 + 3.0 * growl))
		# The syllable's loudness: each one rises, the ones before the last dip out (that's what makes them syllables)
		var env := 1.0
		if si < syl - 1:
			env = smoothstep(0.0, 0.4, 1.0 - ts / sl)
		elif hold:
			env = clampf((dur - t) / 0.07, 0.0, 1.0) * (0.85 + 0.15 * exp(-ts * 6.0))
		else:
			env = pow(clampf(1.0 - maxf(0.0, ts / sl - 0.3) / 0.7, 0.0, 1.0), 0.9)
		env *= minf(1.0, t / 0.004)
		y *= env
		out[i] = y
		peak = maxf(peak, absf(y))
	for i in n:
		out[i] /= peak
	# THE FLU: bits of the voice stutter (a grain repeats) or drop out, like a machine losing its code
	if glitch > 0.0:
		var grain := int(0.028 * RATE)
		var at := int(0.03 * RATE)
		while at + grain * 2 < n:
			var r := rng.randf()
			if r < glitch * 0.35:
				for j in grain:
					out[at + grain + j] = out[at + j]
			elif r < glitch * 0.5:
				for j in grain:
					out[at + j] *= 0.15
			elif r < glitch * 0.6:
				for j in grain:
					out[at + j] = round(out[at + j] * 3.0) / 3.0
			at += grain
	return out


## Floats -> a 16-bit stream, with crush / dark / volume.
static func _pack(x: PackedFloat32Array, vol: float, crush: float, dark: float) -> AudioStreamWAV:
	var n := x.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	var levels := pow(2.0, lerpf(15.0, 3.0, crush))
	var lp_a := lerpf(1.0, 0.08, dark)
	var lpo := 0.0
	for i in n:
		var v := x[i]
		if crush > 0.0:
			v = round(v * levels) / levels
		lpo += (v - lpo) * lp_a
		data.encode_s16(i * 2, clampi(int(lpo * vol * 0.85 * 32767.0), -32768, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


## Every sound a song needs: [blip params, hold seconds (-1 = a tap)] - its 8 blips + each long note.
static func jobs(song: Dictionary, spb: float) -> Array:
	var out := []
	var bl: Dictionary = song.get("blips", {})
	for side: String in bl:
		for b: Dictionary in bl[side]:
			out.append([b, -1.0])
	for nt: Dictionary in song.get("notes", []):
		var h := float(nt.get("h", 0.0))
		var arr: Array = bl.get(String(nt.get("s", "player")), [])
		var l := int(nt.get("l", 0))
		if h > 0.0 and l < arr.size():
			out.append([arr[l], h * spb])
	return out


static func run_job(j: Array) -> void:
	if float(j[1]) < 0.0:
		make(j[0])
	else:
		make_hold(j[0], float(j[1]))


## Makes them all now (already-made ones cost nothing), so nothing is built mid-song.
static func prepare(song: Dictionary, spb: float) -> void:
	for j: Array in jobs(song, spb):
		run_job(j)
