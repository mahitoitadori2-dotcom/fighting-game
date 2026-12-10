class_name BellyFire
extends RefCounted
## BY THE FIRE (level 174, BELLY OF THE MONSTROSITY - lore by the user, 2026-12-06). After the film
## "belly_reveal": the chat at the fireplace with JESTER (green + gold) and JOKER (silver + blue).
## They are named that because they like to spread havoc in the Storm; the guards don't patrol the sewers
## because the two of them are down here, and they like explosives.
## Three things to do (as often as you like, until you leave):
##   SPAR with Jester or Joker   a friendly fight (PranksterFoe "spar_*"). Win -> achievement. Lose -> no
##                               harm done: they stop when you are nearly down.
##   ASK ABOUT THE STORM         the one NEW thing they know: Storm material can't be hurt by elemental or
##                               natural damage - only by brute force.
##   LEAVE                       ends the level. You pick who comes with you (StoryProgress.jj_hero): that
##                               one is your fighter in level 178.

const LOSE_AT := 0.2                       # The spar stops when you are down to this much HP

const INTRO := [
	["jester", "Sit, sit. Mind the crates. Some of them are... loud."],
	["H", "Who ARE you two?"],
	["jester", "I'm Jester."],
	["joker", "Joker."],
	["joker", "We like to spread a little havoc in the Storm. The names kind of stuck."],
	["jester", "Green and gold, that's me. Silver and blue is him. In case you forget."],
	["nightmare_lord", "The sewers are quiet. No patrols at all. I wondered why."],
	["joker", "Because we're down here."],
	["jester", "And we like explosives. The guards learned to stay away."],
]
const MENU := ["Spar with Jester", "Spar with Joker", "Ask about the Storm", "Leave"]
const ASK := [
	["H", "What do you know about the Storm?"],
	["joker", "Not much more than you. But one thing we learned the hard way."],
	["jester", "Its stuff - the black mass, all of it - fire doesn't touch it. Lightning doesn't. Ice, poison, nothing."],
	["joker", "Nothing elemental. Nothing natural. Only brute force. Hit it hard enough and it breaks."],
	["jester", "That's why we stopped trying to burn it."],
	["jester", "...We still burn everything else, though."],
]
const SPAR_START := {
	"jester": [["jester", "Ha! Finally someone fun. Watch your feet."]],
	"joker": [["joker", "Sure. Don't cry when you lose."]],
}
const SPAR_WON := {
	"jester": [["jester", "Okay, okay! You hit like a falling wall."]],
	"joker": [["joker", "...Fine. That was good. Don't tell her I said that."]],
}
const SPAR_LOST := {
	"jester": [["jester", "Not so strong now, huh? ...Sorry. Couldn't help it."]],
	"joker": [["joker", "Told you. Up you get."]],
}
const LEAVE := [
	["H", "We have to go. Up there."],
	["joker", "Up there. Through the guards."],
	["jester", "Then you'll want explosives. And someone who knows where to put them."],
	["H", "...", ["Jester, come with us.", "Joker, come with us."]],
]
const LEAVE_PICK := {
	"jester": [["jester", "Knew it'd be me."], ["joker", "I'll keep the fire going. Bring her back in one piece."]],
	"joker": [["joker", "Obviously."], ["jester", "I'll keep the fire going. Bring him back in one piece."]],
}


static func play(m: StoryManager) -> void:
	CombatManager.fight_active = false
	m.wave_text = ""
	m._letterbox(true)
	SoundManager.play_music("story_belly_fire")
	var cx := m._center_x
	var fire := Campfire.new()
	m.add_child(fire)
	fire.global_position = Vector2(cx, m._ground_y)
	var px := m.player.global_position.x
	if absf(px - cx) < 160.0:
		px = cx - 260.0
	m.player.global_position.x = px
	var side := 1.0 if px < cx else -1.0
	var jester := NightmareOffer.Actor.spawn(m, "jester", Vector2(cx + side * 150.0, m._ground_y), -int(side))
	var joker := NightmareOffer.Actor.spawn(m, "joker", Vector2(cx + side * 270.0, m._ground_y), -int(side))
	var nl := NightmareOffer.Actor.spawn(m, "nightmare_lord", Vector2(px - side * 140.0, m._ground_y), int(side))
	var other: NightmareOffer.Actor = null
	if m.hero == "warrior" or m.hero == "architect":
		other = NightmareOffer.Actor.spawn(m, "architect" if m.hero == "warrior" else "warrior", Vector2(px - side * 250.0, m._ground_y), int(side))
	ArenaCamera.focus = fire
	ArenaCamera.focus_zoom = 0.95
	await _talk(m, INTRO)
	var auto_step := 0
	while true:
		if m._over:
			return
		var pick := await _talk(m, [["H", "...", MENU]])
		if StoryManager.autoplay:                                   # Tests: spar Jester, ask, then leave
			pick = [0, 2, 3][mini(auto_step, 2)]
			auto_step += 1
		match pick:
			0, 1:
				var kind := "jester" if pick == 0 else "joker"
				var actor := jester if pick == 0 else joker
				await _talk(m, SPAR_START[kind])
				var won: bool = await _spar(m, kind, actor)
				if m._over:
					return
				await _talk(m, SPAR_WON[kind] if won else SPAR_LOST[kind])
			2:
				await _talk(m, ASK)
				if not StoryManager.autoplay:
					Achievements.unlock("jj_storm_talk")
			_:
				var who: int = await _talk(m, LEAVE)
				if StoryManager.autoplay:
					who = 0
				var kind2 := "joker" if who == 1 else "jester"
				StoryProgress.jj_hero = kind2
				StoryProgress.save_progress()
				await _talk(m, LEAVE_PICK[kind2])
				break
	ArenaCamera.focus = null
	m._show_banner("JESTER AND JOKER", "NEW FIGHTERS: JESTER + JOKER", Color(0.95, 0.76, 0.22))
	SoundManager.play_sfx("ultimate")
	Effects.explosion(m, fire.global_position + Vector2(0, -60), 70.0, true, true)
	await m._wait(2.6)
	m._hide_banner()
	m._letterbox(false)
	for a in [jester, joker, nl, other, fire]:
		if a != null and is_instance_valid(a):
			a.queue_free()
	if StoryManager.autoplay:
		print("STORY autoplay: by the fire -> %s comes along" % StoryProgress.jj_hero)


## A friendly fight. Returns true if you won. They stop when you are nearly down (no game over).
static func _spar(m: StoryManager, kind: String, actor: Node2D) -> bool:
	m._letterbox(false)
	actor.visible = false
	var foe := m._spawn_enemy("spar_" + kind, actor.global_position + Vector2(0, -40))
	m.wave_text = "SPAR: " + kind.to_upper()
	CombatManager.fight_active = true
	SoundManager.play_music("boss_jj_spar")
	ArenaCamera.focus = null
	var won := false
	while true:
		await m.get_tree().process_frame
		if m._over:
			return false
		if foe == null or not is_instance_valid(foe) or foe.is_dead:
			won = true
			break
		if m.player.hp <= int(float(m.player.data.max_hp) * LOSE_AT):
			break
	CombatManager.fight_active = false
	m._clear_hazards()
	for b in m.get_tree().get_nodes_in_group("prankster_bombs"):
		b.queue_free()
	if foe != null and is_instance_valid(foe) and not foe.is_dead:
		m._alive = 0
		foe.queue_free()
	await m._wait(1.6 if won else 0.4)                              # Won: the K.O. body fades out (1.45 s) before the talk pauses the game
	if foe != null and is_instance_valid(foe):
		foe.queue_free()
	m.player.hp = m.player.data.max_hp                               # Friendly: back to full
	m.player.health_changed.emit(m.player.hp, m.player.data.max_hp)
	actor.visible = true
	m.wave_text = ""
	m._letterbox(true)
	SoundManager.play_music("story_belly_fire")
	if won and not StoryManager.autoplay:
		Achievements.unlock("spar_" + kind)
	if StoryManager.autoplay:
		print("STORY autoplay: spar %s -> %s" % [kind, "WON" if won else "lost"])
	return won


## Plays lines ("H" = you). Returns the picked option (-1 = none).
static func _talk(m: StoryManager, src: Array) -> int:
	var lines: Array = []
	for l: Array in src:
		var who := String(l[0])
		if who == "H":
			who = m.hero
		var out := [who, String(l[1])]
		if l.size() > 2:
			out.append(l[2])
		lines.append(out)
	for lbl in [m._banner, m._sub]:
		(lbl as CanvasItem).modulate.a = 0.0
	var box := DialogueBox.play(m, lines)
	await box.finished
	return box.choice


## The fire in the middle of the camp (flickers; light on the floor).
class Campfire extends Node2D:
	var _t := 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		if GraphicsSettings.bg_should_redraw():
			queue_redraw()

	var _keep: Array = []

	func _draw() -> void:
		if GraphicsSettings.bake_art():
			_keep = MeshCanvas.paint(self, _paint)
		else:
			_keep = []
			_paint(self)

	func _paint(c: Variant) -> void:
		var fl := 1.0 + 0.08 * sin(_t * 13.0) + 0.05 * sin(_t * 7.3)
		c.draw_circle(Vector2(0, -20), 220.0 * fl, Color(1.0, 0.5, 0.15, 0.07))
		c.draw_circle(Vector2(0, -20), 110.0 * fl, Color(1.0, 0.6, 0.2, 0.10))
		for i in 7:                                                   # Stones around it
			var a := PI + float(i) / 6.0 * PI
			c.draw_circle(Vector2(cos(a) * 44.0, 4.0 + sin(a) * 6.0), 9.0, Color(0.25, 0.24, 0.22))
		c.draw_line(Vector2(-34, 0), Vector2(30, -12), Color(0.30, 0.18, 0.08), 9.0)
		c.draw_line(Vector2(-30, -12), Vector2(34, 0), Color(0.26, 0.15, 0.07), 9.0)
		var w := 5.0 * sin(_t * 11.0)
		var s := 34.0 * fl
		c.draw_colored_polygon(PackedVector2Array([Vector2(-s, -4), Vector2(-s * 0.5 + w, -s * 1.5), Vector2(w, -s * 2.4), Vector2(s * 0.5 + w, -s * 1.4), Vector2(s, -4)]), Color(1.0, 0.45, 0.10))
		c.draw_colored_polygon(PackedVector2Array([Vector2(-s * 0.5, -4), Vector2(w * 0.5, -s * 1.5), Vector2(s * 0.5, -4)]), Color(1.0, 0.85, 0.35))
		for i in 4:                                                   # Sparks rising
			var k := fmod(_t * 0.8 + float(i) * 0.25, 1.0)
			c.draw_circle(Vector2(sin(_t * 3.0 + float(i) * 2.0) * 16.0, -40.0 - k * 120.0), 2.5 * (1.0 - k), Color(1.0, 0.8, 0.3, 1.0 - k))
