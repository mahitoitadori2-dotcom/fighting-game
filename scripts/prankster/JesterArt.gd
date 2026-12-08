class_name JesterArt
extends RefCounted
## JESTER's portrait for the roster / dialogue (the drawing itself is PranksterArt).


static func draw_portrait(c: CanvasItem, t: float) -> void:
	PranksterArt.draw_portrait(c, "jester", t)
