class_name PixelArt
extends CanvasGroup
## PIXEL ART (2026-11-21, user: "Pixel Art", hybrid style, medium 3 px pixels).
## Every Fighter (heroes, enemies, bosses, minions, replay puppets) is drawn inside one of these:
##     Fighter -> PixelArt (this CanvasGroup) -> Pose (shared animation offsets) -> Visuals (the art)
## The group renders the vector art, then this shader snaps it to a grid of PX game units: one
## colour per cell (sampled at the cell centre), hard edges, see-through parts DITHERED (no soft
## alpha), colours posterized a little. The grid is anchored to the fighter's feet, so the pixels
## move WITH the fighter and never "swim" over its body.
## The important parts of the 7 playable fighters are also hand-pixelled (PixelSprite).
## Off: Settings > Graphics POTATO (phones that need every frame), or PixelArt.enabled = false.
## SURFACE DETAIL (2026-12-05, user: "more detail to textures of characters and enemies") - in the same
## pass, so EVERY hero / enemy / boss gets it, and it sits on the fighter's own pixel grid (moves with it):
##   * texture speckles: single pixels one colour step lighter / darker on FLAT areas, in small clusters,
##     like hand-placed texture (each fighter has its own pattern - `seed`)
##   * height light: the head a little brighter than the feet (light from above)
##   * inner contours (REGULAR+): where two colours meet with no black line between them (cloth / skin,
##     plates, stripes), the darker side gets a darker pixel line - "selective outlining"
##   * a second, softer shade band further inside the bottom / right edge (REGULAR+): more volume
## FAST (phones) keeps only the two cheap ones (no extra screen reads).

const PX := 3.0                          # Pixel size in game units (fighters are ~64 x 128)
static var enabled := true
static var rim_on := true                # Edge light / shade (8 extra screen reads per pixel; REGULAR+ only)
static var detail_on := true             # SURFACE DETAIL (speckles, height light; contours + 2nd band on REGULAR+)

const SHADER_CODE := """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float px = 3.0;                  // Cell size in SCREEN pixels
uniform vec2 origin = vec2(0.0);         // Grid anchor (the feet) in screen pixels
uniform float levels = 14.0;             // Colour steps per channel
uniform float rim = 1.0;                 // MODEL SHADING (2026-11-24): light on top edges, shade on bottom edges
uniform float detail = 1.0;              // SURFACE DETAIL (2026-12-05): speckles + height light
uniform float body_h = 384.0;            // The fighter's height in screen pixels (height light)
uniform float seed = 0.0;                // Each fighter's own speckle pattern

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453);
}

vec4 col_at(vec2 cl, vec2 o, float p, vec2 sps) {
	vec4 k = textureLod(screen_texture, ((cl + 0.5) * p + o) * sps, 0.0);
	if (k.a > 0.0001) {
		k.rgb /= k.a;
	}
	return k;
}

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {                   // 4x4 ordered dither threshold, 0..1
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

float alpha_at(vec2 cl, vec2 o, float p, vec2 sps) {
	return textureLod(screen_texture, ((cl + 0.5) * p + o) * sps, 0.0).a;
}

void fragment() {
	vec2 sp = SCREEN_UV / SCREEN_PIXEL_SIZE;
	vec2 cell = floor((sp - origin) / px);
	vec2 uv = ((cell + 0.5) * px + origin) * SCREEN_PIXEL_SIZE;
	vec4 c = textureLod(screen_texture, uv, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	float a = c.a > bayer4(cell) * 0.96 + 0.02 ? 1.0 : 0.0;   // Dithered transparency, hard edges
	vec3 rgb = floor(c.rgb * levels + 0.5) / levels;           // Gentle posterize
	float lum = dot(rgb, vec3(0.3, 0.59, 0.11));
	if (a > 0.5 && detail > 0.0 && lum > 0.07) {
		// Height light: feet -> head = a little darker -> a little brighter
		float hy = clamp(-(cell.y + 0.5) * px / max(body_h, 1.0), 0.0, 1.0);
		rgb *= mix(1.0, mix(0.82, 1.07, smoothstep(0.0, 0.85, hy)), detail);
		bool even = true;
		if (rim > 0.0) {
			// Inner contours: compare with the cell to the right and below
			vec4 rc = col_at(cell + vec2(1.0, 0.0), origin, px, SCREEN_PIXEL_SIZE);
			vec4 dc = col_at(cell + vec2(0.0, 1.0), origin, px, SCREEN_PIXEL_SIZE);
			float rl = dot(rc.rgb, vec3(0.3, 0.59, 0.11));
			float dl = dot(dc.rgb, vec3(0.3, 0.59, 0.11));
			float rd = (rc.a > 0.5 && rl > 0.07) ? distance(rc.rgb, c.rgb) : 0.0;
			float dd = (dc.a > 0.5 && dl > 0.07) ? distance(dc.rgb, c.rgb) : 0.0;
			even = rd < 0.08 && dd < 0.08;
			if ((rd > 0.17 && lum < rl) || (dd > 0.17 && lum < dl)) {
				rgb *= 1.0 - 0.36 * detail;                          // The darker side gets the line
			}
			// Second, softer shade band 3-4 cells inside the bottom / right edge
			float far_dn = min(alpha_at(cell + vec2(0.0, 3.0), origin, px, SCREEN_PIXEL_SIZE), alpha_at(cell + vec2(3.0, 4.0), origin, px, SCREEN_PIXEL_SIZE));
			if (far_dn < 0.3) {
				rgb *= 1.0 - 0.16 * detail;
			}
		}
		// Texture speckles: whole palette steps in short 2-pixel strokes, only on flat areas
		// (on very dark colours light ones are rare: they would read as static, not texture)
		if (even) {
			float n = hash(floor(cell / vec2(2.0, 1.0)) + vec2(0.0, floor(cell.x / 2.0)) * 0.37);
			float hi = lum < 0.2 ? 0.96 : 0.84;
			if (n > hi) {
				rgb += vec3(1.0 / levels) * detail;
			} else if (n < 0.15) {
				rgb -= vec3(1.0 / levels) * detail;
			}
		}
		rgb = clamp(rgb, 0.0, 1.0);
	}
	// Shading: the cells just inside the TOP / LEFT edge catch the light, the BOTTOM / RIGHT edge
	// is in shade. The black outline itself is left alone (it stays crisp).
	if (a > 0.5 && rim > 0.0 && dot(rgb, vec3(0.3, 0.59, 0.11)) > 0.07) {
		float up = min(alpha_at(cell + vec2(0.0, -1.0), origin, px, SCREEN_PIXEL_SIZE), alpha_at(cell + vec2(0.0, -2.0), origin, px, SCREEN_PIXEL_SIZE));
		float lf = min(alpha_at(cell + vec2(-1.0, 0.0), origin, px, SCREEN_PIXEL_SIZE), alpha_at(cell + vec2(-2.0, 0.0), origin, px, SCREEN_PIXEL_SIZE));
		float dn = min(alpha_at(cell + vec2(0.0, 1.0), origin, px, SCREEN_PIXEL_SIZE), alpha_at(cell + vec2(0.0, 2.0), origin, px, SCREEN_PIXEL_SIZE));
		float rt = min(alpha_at(cell + vec2(1.0, 0.0), origin, px, SCREEN_PIXEL_SIZE), alpha_at(cell + vec2(2.0, 0.0), origin, px, SCREEN_PIXEL_SIZE));
		if (up < 0.3 || lf < 0.3) {
			rgb = mix(rgb, vec3(1.0, 0.97, 0.90), 0.34 * rim);
		} else if (dn < 0.3 || rt < 0.3) {
			rgb *= 1.0 - 0.26 * rim;
		}
	}
	COLOR = vec4(rgb, a) * COLOR;
}
"""

static var _shader: Shader


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader


## Is pixel art on right now? (POTATO graphics turn it off: it costs one extra pass per fighter.)
static func active() -> bool:
	return enabled and GraphicsSettings.level != GraphicsSettings.POTATO


var _mat: ShaderMaterial


func _ready() -> void:
	fit_margin = 12.0
	clear_margin = 12.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mat = ShaderMaterial.new()
	_mat.shader = shader()
	_mat.set_shader_parameter("seed", float(get_instance_id() % 97))   # Each fighter its own speckles
	_apply()


func _apply() -> void:
	material = _mat if active() else null


func _process(_delta: float) -> void:
	if (material != null) != active():
		_apply()                                  # Graphics setting changed
	if material == null:
		return
	# Cell size + grid anchor in window pixels (camera zoom and the window stretch included)
	var vp := get_viewport()
	if vp == null:
		return
	var xf := vp.get_final_transform() * get_global_transform_with_canvas()
	var s := absf(xf.get_scale().y)
	_mat.set_shader_parameter("px", maxf(PX * s, 1.0))
	# Edge shading costs 8 extra screen reads per pixel: PC graphics levels only (phones start on FAST,
	# where it was barely visible anyway - /nolags 2026-11-25: 11.5 -> 17.3 fps in the golem crowd)
	_mat.set_shader_parameter("rim", 1.0 if rim_on and GraphicsSettings.level >= GraphicsSettings.REGULAR else 0.0)
	_mat.set_shader_parameter("origin", xf.origin)
	_mat.set_shader_parameter("detail", 1.0 if detail_on else 0.0)
	var f := get_parent() as Fighter
	if f != null and f.data != null:
		_mat.set_shader_parameter("body_h", maxf(f.data.body_size.y * s, 8.0))
