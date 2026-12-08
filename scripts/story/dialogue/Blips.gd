class_name Blips
extends RefCounted
## DIALOGUE VOICE BLIPS (Undertale / Deltarune style): every character "talks" with its own tiny
## blip sound while its text types out. The blips are made here in code (no sound files): a short
## tone with its own pitch, wave, brightness, growl and pitch-glide per character.
##
##   Blips.stream("satan")  -> AudioStreamWAV (cached)
##
## PROFILE: f = base pitch (Hz)   wave = "pulse" | "saw" | "tri" | "sine" | "square"
##          dur = seconds   soft = 0..1 (darker = more filtered)   noise = 0..1 (growl / rasp)
##          glide = pitch change over the blip (0.08 = rises 8%: proud / bright)
##          sub = 0..1 (adds the octave below: weight)   vib = pitch wobble 0..1

const RATE := 22050

const PROFILES := {
	# ----- Heroes -----
	"architect": {"f": 150.0, "wave": "pulse", "dur": 0.055, "soft": 0.45, "noise": 0.0, "glide": -0.02, "sub": 0.15},   # Human, regular, a bit deep
	"warrior": {"f": 92.0, "wave": "saw", "dur": 0.07, "soft": 0.75, "noise": 0.06, "glide": -0.04, "sub": 0.45},        # Dark and deep
	"enlightened": {"f": 330.0, "wave": "tri", "dur": 0.06, "soft": 0.2, "noise": 0.0, "glide": 0.09, "sub": 0.0, "vib": 0.4},   # Feminine, proud
	"trainer": {"f": 210.0, "wave": "tri", "dur": 0.06, "soft": 0.5, "noise": 0.02, "glide": 0.06, "sub": 0.15, "vib": 0.3},   # Warm, wise, a little musical
	"town_m": {"f": 150.0, "wave": "saw", "dur": 0.055, "soft": 0.6, "noise": 0.05, "glide": 0.0, "sub": 0.2},       # Ordinary townsfolk
	"town_f": {"f": 290.0, "wave": "tri", "dur": 0.05, "soft": 0.6, "noise": 0.03, "glide": 0.05, "sub": 0.0},
	"town_old": {"f": 125.0, "wave": "saw", "dur": 0.075, "soft": 0.75, "noise": 0.12, "glide": -0.08, "sub": 0.2, "vib": 0.5},
	"town_child": {"f": 420.0, "wave": "square", "dur": 0.04, "soft": 0.4, "noise": 0.02, "glide": 0.15, "sub": 0.0},
	"volcano_slave": {"f": 105.0, "wave": "saw", "dur": 0.07, "soft": 0.7, "noise": 0.2, "glide": -0.05, "sub": 0.3},    # Rough, tired, smoky
	"kharleming_sacrifice": {"f": 620.0, "wave": "square", "dur": 0.03, "soft": 0.15, "noise": 0.35, "glide": 0.25, "sub": 0.0, "vib": 1.0},   # A metal screech
	"stranger": {"f": 118.0, "wave": "tri", "dur": 0.075, "soft": 0.55, "noise": 0.12, "glide": 0.10, "sub": 0.3, "vib": 1.0},   # Hollow, wavering, old
	"jester": {"f": 205.0, "wave": "tri", "dur": 0.045, "soft": 0.35, "noise": 0.04, "glide": 0.12, "sub": 0.05, "vib": 0.3},   # Quick, cheeky
	"joker": {"f": 135.0, "wave": "pulse", "dur": 0.055, "soft": 0.5, "noise": 0.06, "glide": 0.05, "sub": 0.25},             # Dry, low, amused
	"figure": {"f": 120.0, "wave": "sine", "dur": 0.08, "soft": 0.7, "noise": 0.15, "glide": -0.04, "sub": 0.4},               # A voice in the dark
	"narrator": {"f": 210.0, "wave": "sine", "dur": 0.04, "soft": 0.3, "noise": 0.0, "glide": 0.0, "sub": 0.0},
	# ----- Story bosses -----
	"blinded_lord": {"f": 175.0, "wave": "saw", "dur": 0.06, "soft": 0.5, "noise": 0.25, "glide": 0.05, "sub": 0.0, "vib": 0.6},     # Raspy, unhinged
	"architect_chorus": {"f": 110.0, "wave": "square", "dur": 0.09, "soft": 0.6, "noise": 0.0, "glide": 0.0, "sub": 0.6},         # Many metal voices
	"blasphemy_caeser": {"f": 85.0, "wave": "saw", "dur": 0.08, "soft": 0.7, "noise": 0.35, "glide": -0.06, "sub": 0.5},          # A hissing serpent god
	"atomic": {"f": 240.0, "wave": "square", "dur": 0.05, "soft": 0.2, "noise": 0.4, "glide": 0.0, "sub": 0.0, "vib": 0.9},        # Crackling, unstable
	"forge_mother": {"f": 130.0, "wave": "square", "dur": 0.07, "soft": 0.5, "noise": 0.15, "glide": -0.03, "sub": 0.3},          # Clanking iron
	"arch_golem": {"f": 70.0, "wave": "square", "dur": 0.1, "soft": 0.8, "noise": 0.05, "glide": 0.0, "sub": 0.7},               # Stone, very low
	"escapist": {"f": 420.0, "wave": "tri", "dur": 0.035, "soft": 0.2, "noise": 0.05, "glide": 0.12, "sub": 0.0},                # Quick, giggly
	"masker": {"f": 160.0, "wave": "sine", "dur": 0.08, "soft": 0.5, "noise": 0.0, "glide": -0.08, "sub": 0.2, "vib": 0.3},       # Hollow
	"shining": {"f": 520.0, "wave": "sine", "dur": 0.09, "soft": 0.1, "noise": 0.0, "glide": 0.02, "sub": 0.0},                  # A bell
	"void_massacre": {"f": 300.0, "wave": "pulse", "dur": 0.025, "soft": 0.3, "noise": 0.5, "glide": 0.0, "sub": 0.0},          # Clicking legs
	"needle": {"f": 460.0, "wave": "tri", "dur": 0.045, "soft": 0.15, "noise": 0.0, "glide": 0.15, "sub": 0.0},                  # A child, squeaky
	"brothers": {"f": 140.0, "wave": "pulse", "dur": 0.06, "soft": 0.4, "noise": 0.0, "glide": 0.0, "sub": 0.0, "duet": 1.5},     # Two voices at once
	"animal_lord": {"f": 80.0, "wave": "saw", "dur": 0.08, "soft": 0.6, "noise": 0.5, "glide": -0.05, "sub": 0.5},               # A growl of a dozen beasts
	"executor": {"f": 62.0, "wave": "saw", "dur": 0.1, "soft": 0.85, "noise": 0.1, "glide": -0.04, "sub": 0.7},                  # Slow, crushing
	"mother_nature": {"f": 260.0, "wave": "sine", "dur": 0.07, "soft": 0.3, "noise": 0.0, "glide": 0.03, "sub": 0.1, "vib": 0.5},  # Warm
	"false_god": {"f": 120.0, "wave": "saw", "dur": 0.06, "soft": 0.4, "noise": 0.45, "glide": 0.06, "sub": 0.3},                # Crackling fire
	"satan": {"f": 58.0, "wave": "saw", "dur": 0.09, "soft": 0.7, "noise": 0.3, "glide": -0.05, "sub": 0.8},                     # A deep growl
	"the_sun": {"f": 560.0, "wave": "sine", "dur": 0.08, "soft": 0.05, "noise": 0.0, "glide": 0.04, "sub": 0.0, "duet": 2.0},      # Bright, bell-like
	"first_prime": {"f": 125.0, "wave": "pulse", "dur": 0.08, "soft": 0.4, "noise": 0.0, "glide": 0.0, "sub": 0.4, "duet": 1.5},  # A gong in the voice
}

## Speakers that are NOT voices (machines, bells, swarms, beasts): they keep the plain blip.
const NON_VOICE := ["kharleming_sacrifice", "atomic", "forge_mother", "arch_golem", "shining", "void_massacre",
	"animal_lord", "the_sun", "architect_chorus"]
## Vowel formants (Hz, an adult voice): F1, F2. Scaled up for higher voices.
const VOWELS := {"a": Vector2(730, 1090), "e": Vector2(530, 1840), "i": Vector2(300, 2250), "o": Vector2(570, 840), "u": Vector2(320, 870)}

static var _cache := {}


## SPEECH-LIKE blip: the character's tone shaped into a vowel (formants), picked from the letter
## being typed - the dialogue babbles in that character's voice. Non-voices get the plain blip.
static func syllable(id: String, ch: String) -> AudioStreamWAV:
	if not PROFILES.has(id):
		id = "narrator"
	if id in NON_VOICE:
		return stream(id)
	var c := ch.to_lower()
	var v := c if VOWELS.has(c) else String(VOWELS.keys()[c.unicode_at(0) % 5]) if c.length() > 0 else "a"
	var key := id + ":" + v
	if _cache.has(key):
		return _cache[key]
	var p: Dictionary = PROFILES[id]
	var f0: float = p.get("f", 200.0)
	var dur: float = float(p.get("dur", 0.06)) * 1.35
	var noise: float = p.get("noise", 0.0)
	var glide: float = p.get("glide", 0.0)
	var vib: float = p.get("vib", 0.0)
	var fm: Vector2 = VOWELS[v] * clampf(pow(f0 / 120.0, 0.3), 0.85, 1.5)
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	# Two resonators (F1, F2) on a buzzy glottal source + a breathy consonant onset
	var r1 := exp(-PI * 90.0 / RATE)
	var r2 := exp(-PI * 120.0 / RATE)
	var c1 := 2.0 * r1 * cos(TAU * fm.x / RATE)
	var c2 := 2.0 * r2 * cos(TAU * fm.y / RATE)
	var y1a := 0.0
	var y1b := 0.0
	var y2a := 0.0
	var y2b := 0.0
	var ph := 0.0
	var peak := 0.0001
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / float(RATE)
		var k := float(i) / float(n)
		var f := f0 * (1.0 + glide * k) * (1.0 + vib * 0.03 * sin(t * 60.0))
		ph = fmod(ph + f / RATE, 1.0)
		var src := (ph * 2.0 - 1.0) * 0.8 + noise * 0.6 * (rng.randf() * 2.0 - 1.0)
		if t < 0.012:
			src += (rng.randf() * 2.0 - 1.0) * 0.9 * (1.0 - t / 0.012)     # Consonant puff
		var o1 := src * (1.0 - r1) + c1 * y1a - r1 * r1 * y1b
		y1b = y1a
		y1a = o1
		var o2 := src * (1.0 - r2) + c2 * y2a - r2 * r2 * y2b
		y2b = y2a
		y2a = o2
		var env := minf(t / 0.008, 1.0) * pow(1.0 - k, 1.3)
		var s := (o1 + o2 * 0.6) * env
		buf[i] = s
		peak = maxf(peak, absf(s))
	for i in n:
		data.encode_s16(i * 2, clampi(int(buf[i] / peak * 0.6 * 32767.0), -32767, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	_cache[key] = w
	return w


static func stream(id: String) -> AudioStreamWAV:
	if not PROFILES.has(id):
		id = "narrator"
	if _cache.has(id):
		return _cache[id]
	var p: Dictionary = PROFILES[id]
	var f0: float = p.get("f", 200.0)
	var dur: float = p.get("dur", 0.06)
	var soft: float = p.get("soft", 0.3)
	var noise: float = p.get("noise", 0.0)
	var glide: float = p.get("glide", 0.0)
	var sub: float = p.get("sub", 0.0)
	var vib: float = p.get("vib", 0.0)
	var duet: float = p.get("duet", 0.0)
	var wave := String(p.get("wave", "sine"))
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	var ph2 := 0.0
	var ph3 := 0.0
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	for i in n:
		var t := float(i) / float(RATE)
		var k := float(i) / float(n)
		var f := f0 * (1.0 + glide * k) * (1.0 + vib * 0.03 * sin(t * 60.0))
		ph = fmod(ph + f / RATE, 1.0)
		ph2 = fmod(ph2 + f * 0.5 / RATE, 1.0)
		ph3 = fmod(ph3 + f * maxf(duet, 1.0) / RATE, 1.0)
		var s := _wave(wave, ph)
		s += sub * _wave("sine", ph2)
		if duet > 0.0:
			s = s * 0.6 + 0.5 * _wave(wave, ph3)
		s += noise * (rng.randf() * 2.0 - 1.0)
		lp += (s - lp) * (1.0 - soft * 0.9)                   # Darker = smoother
		var env := minf(t / 0.004, 1.0) * pow(1.0 - k, 1.6)       # Quick attack, falling tail
		var v := clampi(int(lp * env * 0.55 * 32767.0), -32767, 32767)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	_cache[id] = w
	return w


static func _wave(kind: String, ph: float) -> float:
	match kind:
		"saw":
			return ph * 2.0 - 1.0
		"square":
			return 1.0 if ph < 0.5 else -1.0
		"pulse":
			return 1.0 if ph < 0.25 else -0.35
		"tri":
			return 4.0 * absf(ph - 0.5) - 1.0
	return sin(ph * TAU)
