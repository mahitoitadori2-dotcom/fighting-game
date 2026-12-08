class_name JokerArt
extends RefCounted
## JOKER's portrait for the roster / dialogue (the drawing itself is PranksterArt).


static func draw_portrait(c: CanvasItem, t: float) -> void:
	PranksterArt.draw_portrait(c, "joker", t)
