class_name MeshCanvas
extends RefCounted
## RECORDS 2D drawing into ONE vertex-coloured mesh: draw code written for a CanvasItem
## (draw_rect / draw_colored_polygon / draw_polygon / draw_polyline / draw_line / draw_circle)
## runs against this instead, and the result is drawn with a single draw_mesh() = ONE draw call.
## Godot replays every recorded canvas command each frame and can't batch rects with polygons
## with lines, so a static backdrop of hundreds of shapes cost hundreds of draw calls per frame on
## phones. Same look, one draw call.
# KEEP A REFERENCE to the built mesh (a member var) until the next redraw: draw_mesh only stores the
# mesh's RID, and a mesh freed at the end of _draw renders nothing ("Parameter mesh is null").

var verts := PackedVector2Array()
var cols := PackedColorArray()
var view_size := Vector2(1280, 720)        # Answer for get_viewport_rect() during recording
var xf := Transform2D.IDENTITY               # draw_set_transform (applied to every point)


func get_viewport_rect() -> Rect2:
	return Rect2(Vector2.ZERO, view_size)


func _tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	verts.append(xf * a)
	verts.append(xf * b)
	verts.append(xf * c)
	cols.append(ca)
	cols.append(cb)
	cols.append(cc)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	_tri(a, b, c, col, col, col)
	_tri(a, c, d, col, col, col)


func draw_rect(r: Rect2, col: Color, filled: bool = true, width: float = -1.0, _aa: bool = false) -> void:
	if filled:
		_quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), col)
		return
	var w := maxf(width, 1.0)
	var p := r.position
	var e := r.end
	var hw := w * 0.5
	_quad(Vector2(p.x - hw, p.y - hw), Vector2(e.x + hw, p.y - hw), Vector2(e.x + hw, p.y + hw), Vector2(p.x - hw, p.y + hw), col)
	_quad(Vector2(p.x - hw, e.y - hw), Vector2(e.x + hw, e.y - hw), Vector2(e.x + hw, e.y + hw), Vector2(p.x - hw, e.y + hw), col)
	_quad(Vector2(p.x - hw, p.y + hw), Vector2(p.x + hw, p.y + hw), Vector2(p.x + hw, e.y - hw), Vector2(p.x - hw, e.y - hw), col)
	_quad(Vector2(e.x - hw, p.y + hw), Vector2(e.x + hw, p.y + hw), Vector2(e.x + hw, e.y - hw), Vector2(e.x - hw, e.y - hw), col)


func draw_colored_polygon(pts: PackedVector2Array, col: Color, _uvs: PackedVector2Array = PackedVector2Array(), _tex: Texture2D = null) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	for i in range(0, idx.size(), 3):
		_tri(pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], col, col, col)


func draw_polygon(pts: PackedVector2Array, colors: PackedColorArray, _uvs: PackedVector2Array = PackedVector2Array(), _tex: Texture2D = null) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	for i in range(0, idx.size(), 3):
		var a := idx[i]
		var b := idx[i + 1]
		var c := idx[i + 2]
		var ca := colors[a] if colors.size() > a else colors[0]
		var cb := colors[b] if colors.size() > b else colors[0]
		var cc := colors[c] if colors.size() > c else colors[0]
		_tri(pts[a], pts[b], pts[c], ca, cb, cc)


func draw_line(a: Vector2, b: Vector2, col: Color, width: float = -1.0, _aa: bool = false) -> void:
	var w := maxf(width, 1.0) * 0.5
	var d := b - a
	if d.length() < 0.001:
		return
	var n := d.normalized().orthogonal() * w
	var ext := d.normalized() * w * 0.5                 # Slight overlap so joints close
	_quad(a + n - ext, b + n + ext, b - n + ext, a - n - ext, col)


func draw_polyline(pts: PackedVector2Array, col: Color, width: float = -1.0, _aa: bool = false) -> void:
	for i in range(1, pts.size()):
		draw_line(pts[i - 1], pts[i], col, width)


static var _rings := {}                 # segment count -> unit circle points (no sin / cos per circle)


static func _ring(seg: int) -> PackedVector2Array:
	var r: Variant = _rings.get(seg)
	if r == null:
		var pts := PackedVector2Array()
		for i in seg + 1:
			var a := TAU * float(i) / float(seg)
			pts.append(Vector2(cos(a), sin(a)))
		_rings[seg] = pts
		r = pts
	return r


func draw_circle(p: Vector2, r: float, col: Color, filled: bool = true, width: float = -1.0, _aa: bool = false) -> void:
	if r <= 0.0:
		return
	var seg := clampi(int(r * 0.6), 12, 48)
	var ring := _ring(seg)
	if not filled:
		for i in seg:
			draw_line(p + ring[i] * r, p + ring[i + 1] * r, col, width)
		return
	var c := xf * p
	var prev := xf * (p + ring[0] * r)
	for i in seg:
		var nxt := xf * (p + ring[i + 1] * r)
		verts.append(c)
		verts.append(prev)
		verts.append(nxt)
		cols.append(col)
		cols.append(col)
		cols.append(col)
		prev = nxt


## Like CanvasItem.draw_set_transform: everything drawn after it is moved / rotated / scaled.
func draw_set_transform(pos: Vector2, rot: float = 0.0, scl: Vector2 = Vector2.ONE) -> void:
	xf = Transform2D(rot, scl, 0.0, pos)


func draw_set_transform_matrix(m: Transform2D) -> void:
	xf = m


## Like CanvasItem.draw_arc (an outline along part of a circle).
func draw_arc(center: Vector2, radius: float, start: float, end: float, point_count: int, col: Color, width: float = -1.0, _aa: bool = false) -> void:
	var n := maxi(point_count, 2)
	var pts := PackedVector2Array()
	for i in n:
		var a := lerpf(start, end, float(i) / float(n - 1))
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	draw_polyline(pts, col, width)


## The recorded drawing as one mesh (null if nothing was drawn).
## (Old use: all recorded triangles; text / pictures are dropped - use paint() / draw_to() for those.)
func build() -> ArrayMesh:
	_flush()
	var av := PackedVector2Array()
	var ac := PackedColorArray()
	for op: Array in _ops:
		if int(op[0]) == 0:
			av.append_array(op[1])
			ac.append_array(op[2])
	return _mesh(av, ac)


static func _mesh(v: PackedVector2Array, c: PackedColorArray) -> ArrayMesh:
	if v.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# ===== THINGS A MESH CAN'T HOLD (text, pictures) =====
# They end the current mesh, are kept as a call for the real canvas, and a new mesh starts after
# them - so the drawing ORDER stays exactly the same (a few draw calls more, not hundreds).
# Dots' disc / glow textures and other plain meshes are turned into triangles (no break at all).
var _ops: Array = []                   # [0, verts, cols] or [1, transform, Callable(real canvas)]


func _flush() -> void:
	if verts.is_empty():
		return
	_ops.append([0, verts, cols])
	verts = PackedVector2Array()
	cols = PackedColorArray()


func _extra(cb: Callable) -> void:
	_flush()
	_ops.append([1, xf, cb])


## Records painter(c) into meshes and draws them on ci (order kept). Keep the returned array in a
## member until the next _draw (draw_mesh only stores the mesh's RID).
static func paint(ci: CanvasItem, painter: Callable) -> Array:
	var mc := MeshCanvas.new()
	mc.view_size = ci.get_viewport_rect().size
	painter.call(mc)
	return mc.draw_to(ci)


## Draws everything recorded onto the real canvas ci. Returns the meshes (keep them alive).
func draw_to(ci: CanvasItem) -> Array:
	_flush()
	var keep: Array = []
	for op: Array in _ops:
		if int(op[0]) == 0:
			var m := _mesh(op[1], op[2])
			if m != null:
				keep.append(m)
				ci.draw_mesh(m, null)
		else:
			ci.draw_set_transform_matrix(op[1])
			(op[2] as Callable).call(ci)
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_ops.clear()
	return keep


func draw_texture_rect(tex: Texture2D, rect: Rect2, tile: bool, modulate: Color = Color.WHITE, transpose: bool = false) -> void:
	if tex != null and tex == Dots._disc:
		draw_circle(rect.get_center(), rect.size.x * 0.5, modulate)
		return
	if tex != null and tex == Dots._soft:
		_glow(rect.get_center(), rect.size.x * 0.5, modulate)
		return
	_extra(func(ci: CanvasItem) -> void: ci.draw_texture_rect(tex, rect, tile, modulate, transpose))


func _glow(p: Vector2, r: float, col: Color) -> void:
	var mid := Color(col.r, col.g, col.b, col.a * 0.25)
	var edge := Color(col.r, col.g, col.b, 0.0)
	var seg := clampi(int(r * 0.4), 10, 24)
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float(i + 1) / float(seg)
		var d0 := Vector2(cos(a0), sin(a0)) * r
		var d1 := Vector2(cos(a1), sin(a1)) * r
		_tri(p, p + d0 * 0.5, p + d1 * 0.5, col, mid, mid)
		_tri(p + d0 * 0.5, p + d0, p + d1, mid, edge, edge)
		_tri(p + d0 * 0.5, p + d1, p + d1 * 0.5, mid, edge, mid)


func draw_texture(tex: Texture2D, pos: Vector2, modulate: Color = Color.WHITE) -> void:
	_extra(func(ci: CanvasItem) -> void: ci.draw_texture(tex, pos, modulate))


func draw_texture_rect_region(tex: Texture2D, rect: Rect2, src: Rect2, modulate: Color = Color.WHITE, transpose: bool = false, clip_uv: bool = true) -> void:
	_extra(func(ci: CanvasItem) -> void: ci.draw_texture_rect_region(tex, rect, src, modulate, transpose, clip_uv))


func draw_style_box(sb: StyleBox, rect: Rect2) -> void:
	_extra(func(ci: CanvasItem) -> void: ci.draw_style_box(sb, rect))


## A plain vertex-coloured triangle mesh (like the ones built here) is copied in; anything else is
## drawn as its own call at this point.
func draw_mesh(mesh: Mesh, tex: Texture2D, transform: Transform2D = Transform2D.IDENTITY, modulate: Color = Color.WHITE) -> void:
	if mesh is ArrayMesh and tex == null and mesh.get_surface_count() == 1 \
			and mesh.surface_get_primitive_type(0) == Mesh.PRIMITIVE_TRIANGLES:
		var arr := mesh.surface_get_arrays(0)
		var mv: PackedVector2Array = arr[Mesh.ARRAY_VERTEX] if arr[Mesh.ARRAY_VERTEX] is PackedVector2Array else PackedVector2Array()
		var mc: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
		if not mv.is_empty() and mc.size() == mv.size() and arr[Mesh.ARRAY_INDEX] == null:
			var t := xf * transform
			for i in mv.size():
				verts.append(t * mv[i])
				cols.append(mc[i] * modulate)
			return
	_extra(func(ci: CanvasItem) -> void: ci.draw_mesh(mesh, tex, transform, modulate))


func draw_string(font: Font, pos: Vector2, text: String, align: int = 0, width: float = -1.0, fsize: int = 16, modulate: Color = Color.WHITE, a := 3, b := 0, c := 0, d := 0) -> void:
	_extra(func(ci: CanvasItem) -> void: ci.draw_string(font, pos, text, align, width, fsize, modulate, a, b, c, d))


func draw_string_outline(font: Font, pos: Vector2, text: String, align: int = 0, width: float = -1.0, fsize: int = 16, osize: int = 1, modulate: Color = Color.WHITE, a := 3, b := 0, c := 0, d := 0) -> void:
	_extra(func(ci: CanvasItem) -> void: ci.draw_string_outline(font, pos, text, align, width, fsize, osize, modulate, a, b, c, d))


func draw_multiline_string(font: Font, pos: Vector2, text: String, align: int = 0, width: float = -1.0, fsize: int = 16, max_lines: int = -1, modulate: Color = Color.WHITE) -> void:
	_extra(func(ci: CanvasItem) -> void: ci.draw_multiline_string(font, pos, text, align, width, fsize, max_lines, modulate))


func draw_char(font: Font, pos: Vector2, ch: String, fsize: int = 16, modulate: Color = Color.WHITE) -> void:
	_extra(func(ci: CanvasItem) -> void: ci.draw_char(font, pos, ch, fsize, modulate))


func draw_dashed_line(a: Vector2, b: Vector2, col: Color, width: float = -1.0, dash: float = 2.0, _aligned: bool = true, _aa: bool = false) -> void:
	@warning_ignore("shadowed_global_identifier")
	var len := a.distance_to(b)
	if len < 0.001:
		return
	var d := (b - a) / len
	var t := 0.0
	while t < len:
		draw_line(a + d * t, a + d * minf(t + dash, len), col, width)
		t += dash * 2.0


func draw_multiline(pts: PackedVector2Array, col: Color, width: float = -1.0, _aa: bool = false) -> void:
	for i in range(0, pts.size() - 1, 2):
		draw_line(pts[i], pts[i + 1], col, width)


func draw_polyline_colors(pts: PackedVector2Array, pcols: PackedColorArray, width: float = -1.0, _aa: bool = false) -> void:
	for i in range(1, pts.size()):
		draw_line(pts[i - 1], pts[i], pcols[mini(i, pcols.size() - 1)], width)
