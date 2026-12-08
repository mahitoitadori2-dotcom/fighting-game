class_name PranksterAI
extends BaseAI
## CPU brain for JESTER and JOKER (agile bombers who love flames).
##   JESTER (trapper): plants bombs between himself and the foe, hops away when they get close (leaving
##     firecrackers), fans flame point-blank. G: Bomb Spin up close, Minefield at mid range, Grand Finale.
##   JOKER (thrower / rusher): grenades at range, rolls through them when pressed, Fire Wheel to close in.
##     G: Sticky Bomb at range, Bomb Spin up close, Big Laugh when they are near.


func think() -> void:
	var me := f as Prankster
	if me == null:
		return
	if try_block(140.0):
		return
	var b := bars()
	if me.kind == "joker":
		_joker(b)
	else:
		_jester(b)
	if chance(0.03):
		press_now("jump")                         # Agile: they hop around a lot


func _jester(b: int) -> void:
	if b >= 3 and dist < 520.0 and chance(0.4):
		press("ultimate")
		return
	if b == 2 and dist > 140.0 and dist < 420.0 and chance(0.35):
		press("ultimate")
		return
	if b == 1 and dist < 120.0 and chance(0.4):
		press("ultimate")
		return
	if cd_ready("fan") and dist < 170.0 and chance(0.5):
		press("move3")
		return
	if cd_ready("hop") and dist < 110.0 and chance(0.35):
		press("move2")
		return
	if cd_ready("plant") and dist > 90.0 and dist < 260.0 and chance(0.4):
		press("move1")
		return
	if dist < 85.0:
		if chance(0.55):
			press("attack")
		elif chance(0.3):
			retreat()
		return
	if dist > 320.0:
		approach()
	elif dist < 180.0 and chance(0.3):
		retreat()
	else:
		approach()


func _joker(b: int) -> void:
	if b >= 3 and dist < 260.0 and chance(0.45):
		press("ultimate")
		return
	if b == 2 and dist < 130.0 and chance(0.4):
		press("ultimate")
		return
	if b == 1 and dist > 160.0 and dist < 500.0 and chance(0.35):
		press("ultimate")
		return
	if cd_ready("grenade") and dist > 170.0 and dist < 540.0 and chance(0.45):
		press("move1")
		return
	if cd_ready("wheel") and dist > 70.0 and dist < 280.0 and chance(0.35):
		press("move3")
		return
	if cd_ready("roll") and dist > 120.0 and dist < 360.0 and chance(0.2):
		press("move2")
		return
	if dist < 85.0:
		if chance(0.6):
			press("attack")
		return
	approach()
