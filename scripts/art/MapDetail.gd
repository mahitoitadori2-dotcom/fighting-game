class_name MapDetail
extends RefCounted
## MAP SURFACE DETAIL (2026-12-05, "upgrade the graphics for maps").
## Every map is drawn as flat vector shapes (baked into one mesh per layer). These two shaders give
## those shapes a hand-painted surface WITHOUT redrawing any map and without reading the screen
## (cheap enough for phones):
##
##   BACKDROP (HellBackground, ArenaBackground, VoidBackground): soft paint mottling + horizontal
##     brush strokes on every shape, and GLOWING things (lava, lit windows, crystals, runes) slowly
##     breathe. (A screen vignette was tried: it drew a bright ring on the web build - removed.)
##   Dark colours get a stronger texture (dark_boost), or the dark Story maps would show nothing;
##   very light ones (marble, pale skies) a weaker one, or they look dirty.
##   GROUND (ArenaGround floors, CaveWall walls, StoryPlatform ledges): world-anchored stone grain
##     at two scales, hairline cracks (a cell pattern, only in patches), deeper rock darker
##     (ambient occlusion) and the same breathing on glowing seams.
##
## Black outlines and near-black pixels are left alone, so the cartoon look stays crisp.
## Quality: POTATO = off, FAST (phones) = grain + light only, REGULAR / REAL = everything.
## Parallax layers that repeat (ArenaBackground / VoidBackground) pass their repeat width as `tile`:
## the noise then repeats with them, so no seam jumps when the layer wraps around.

static var on := true                     # Red-console / soak switch (?soak=...&nomapdetail)
static var _shaders := {}
static var _mats: Array[WeakRef] = []

const COMMON := """
float h12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
vec2 wrapi(vec2 i, vec2 w) {
	return vec2(w.x > 0.5 ? mod(i.x, w.x) : i.x, w.y > 0.5 ? mod(i.y, w.y) : i.y);
}
float vnoise(vec2 p, vec2 w) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = h12(wrapi(i, w));
	float b = h12(wrapi(i + vec2(1.0, 0.0), w));
	float c = h12(wrapi(i + vec2(0.0, 1.0), w));
	float d = h12(wrapi(i + vec2(1.0, 1.0), w));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
float dark_boost(float lum) {                            // Dark maps: the same texture must still show
	return (1.0 + 1.6 * (1.0 - smoothstep(0.06, 0.42, lum))) * (1.0 - 0.6 * smoothstep(0.55, 0.9, lum));
}
bool glowing(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	return mx > 0.72 && (mx - mn) > 0.38 * mx;
}
"""

const BACKDROP := """
shader_type canvas_item;
uniform float strength = 1.0;
uniform float fine = 1.0;
uniform float tile = 0.0;
varying vec2 lp;
%s
float cs(float base) {                                   // Cell size that fits the layer's repeat width
	return tile > 0.0 ? tile / max(1.0, floor(tile / base + 0.5)) : base;
}
void vertex() { lp = VERTEX; }
void fragment() {
	vec4 c = COLOR;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float a = cs(64.0);
	float b = cs(16.0);
	float k = cs(32.0);
	if (strength > 0.0 && c.a > 0.02 && lum > 0.035) {
		if (glowing(c.rgb)) {
			float n = vnoise(lp / a, vec2(tile / a, 0.0));
			c.rgb *= 1.0 + 0.12 * strength * (0.5 + 0.5 * sin(TIME * 1.4 + n * 6.2832));
		} else {
			float t = (vnoise(lp / a, vec2(tile / a, 0.0)) - 0.5) * 0.13;
			t += fine * (vnoise(lp / b, vec2(tile / b, 0.0)) - 0.5) * 0.08;
			t += fine * (vnoise(lp * vec2(1.0 / k, 0.125), vec2(tile / k, 0.0)) - 0.5) * 0.05;
			c.rgb *= 1.0 + t * strength * dark_boost(lum);
		}
	}
	COLOR = c;
}
"""

const GROUND := """
shader_type canvas_item;
uniform float strength = 1.0;
uniform float fine = 1.0;
uniform float depth = 300.0;
varying vec2 lp;
%s
void vertex() { lp = VERTEX; }
void fragment() {
	vec4 c = COLOR;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	if (strength > 0.0 && c.a > 0.02 && lum > 0.035) {
		if (glowing(c.rgb)) {
			float n = vnoise(lp / 48.0, vec2(0.0));
			c.rgb *= 1.0 + 0.16 * strength * (0.5 + 0.5 * sin(TIME * 1.8 + n * 6.2832 + lp.x * 0.01));
		} else {
			float t = (vnoise(lp / 46.0, vec2(0.0)) - 0.5) * 0.20;
			t += (vnoise(lp / 11.0, vec2(0.0)) - 0.5) * 0.11;
			if (fine > 0.5) {
				t += (h12(floor(lp / 3.0)) - 0.5) * 0.06;          // Fine sand / mineral grit
				vec2 g = lp / 62.0;                                  // Hairline cracks: cell edges
				vec2 gi = floor(g);
				vec2 gf = fract(g);
				float f1 = 8.0;
				float f2 = 8.0;
				for (int y = -1; y <= 1; y++) {
					for (int x = -1; x <= 1; x++) {
						vec2 o = vec2(float(x), float(y));
						vec2 r = o + vec2(h12(gi + o), h12(gi + o + 17.3)) - gf;
						float d = dot(r, r);
						if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
					}
				}
				float edge = sqrt(f2) - sqrt(f1);
				float pt = vnoise(lp / 170.0, vec2(0.0));
				if (edge < 0.035 && pt > 0.6) {
					t -= 0.17 + 0.10 * (1.0 - smoothstep(0.1, 0.5, lum));
				} else if (edge < 0.075 && pt > 0.6) {
					t += 0.05;                                       // Lit lip beside the crack
				}
			}
			c.rgb *= 1.0 + t * strength * dark_boost(lum);
		}
		if (depth > 0.0 && lp.y > 0.0) {
			c.rgb *= 1.0 - 0.22 * strength * smoothstep(20.0, depth, lp.y);
		}
	}
	COLOR = c;
}
"""


static func _shader(kind: String) -> Shader:
	if not _shaders.has(kind):
		var s := Shader.new()
		s.code = (BACKDROP if kind == "backdrop" else GROUND) % COMMON
		_shaders[kind] = s
	return _shaders[kind]


## A backdrop material. tile = the repeat width of a scrolling parallax layer (0 = it doesn't wrap).
static func backdrop(tile: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("backdrop")
	m.set_shader_parameter("tile", tile)
	_track(m)
	return m


## A ground / wall material. depth = how far below the top it gets darker (0 = no darkening).
static func ground(depth: float = 300.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("ground")
	m.set_shader_parameter("depth", depth)
	_track(m)
	return m


static func _track(m: ShaderMaterial) -> void:
	_mats = _mats.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	_mats.append(weakref(m))
	_apply(m)


static func _apply(m: ShaderMaterial) -> void:
	var lv := GraphicsSettings.level
	m.set_shader_parameter("strength", 1.0 if on and lv > GraphicsSettings.POTATO else 0.0)
	m.set_shader_parameter("fine", 1.0 if lv >= GraphicsSettings.REGULAR else 0.0)


## Graphics level changed (GraphicsSettings.apply) or the switch flipped: update every live map material.
static func refresh() -> void:
	for w: WeakRef in _mats:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			_apply(m)
