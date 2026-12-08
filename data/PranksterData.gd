class_name PranksterData
extends CharacterData
## JESTER and JOKER (lore by the user, 2026-12-06: BELLY OF THE MONSTROSITY). Two humans living in the
## sewers under the Storm, named that way because they like to spread havoc in the Storm. They love
## EXPLOSIVES and FLAMES and they are AGILE: light, fast, high jumps, low HP.
## Every number of both kits lives here (make("jester") / make("joker") fill in the differences).
## Balance target: Architect / Warrior (100 HP, ~10-20 dmg moves on 6-12 s cooldowns); they trade HP
## for speed (92 HP, 370 run speed, 800 jump).
##
## JESTER (green + gold) - the TRAPPER: plants bombs, hops away leaving firecrackers, fans flame.
##   1 Bomb Plant      a bomb on the floor (3 at most): goes off when a foe walks near, or after its fuse
##   2 Firecracker Hop a backflip that drops a string of firecrackers where he stood
##   3 Flame Fan       a short cone of fire in front: damage + it sets them BURNING
##   G1 Bomb Spin      spins with lit bombs on chains: hits all around for a moment, then they all go off
##   G2 Minefield      throws mines across the floor in front of him
##   G3 The Grand Finale  a giant firework: shot up, it bursts into a rain of fire over the whole arena
## JOKER (silver + blue) - the THROWER / RUSHER: grenades, rolls through you, kicks with burning feet.
##   1 Grenade Toss    a grenade in an arc, explodes where it lands
##   2 Smoke Roll      a fast roll forward THROUGH foes (can't be hit while rolling), leaves fire behind
##   3 Fire Wheel      a cartwheel kick with burning feet: dashes forward, two hits
##   G1 Sticky Bomb    a thrown bomb that STICKS to the first foe it touches, then goes off
##   G2 Bomb Spin      (the same spin as Jester's G1, bigger, longer)
##   G3 The Big Laugh  grenades in every direction, then one huge blast around him

@export var kind := "jester"

@export_group("Shared")
@export var burn_ticks := 4                     # BURNING: this many ticks, 0.5 s apart
@export var burn_damage := 1

@export_group("Jester 1: Bomb Plant")
@export var plant_cooldown := 5.0
@export var plant_max := 3
@export var plant_fuse := 7.0                   # Goes off by itself after this
@export var plant_arm := 0.5                    # Can't go off for this long after being placed
@export var plant_trigger := 70.0               # A foe this close sets it off
@export var plant_radius := 110.0
@export var plant_damage := 11
@export var plant_knockback := Vector2(380, -420)

@export_group("Jester 2: Firecracker Hop")
@export var hop_cooldown := 6.0
@export var hop_speed := Vector2(-430, -760)    # Backwards + up
@export var hop_crackers := 4
@export var hop_cracker_damage := 3
@export var hop_cracker_radius := 60.0

@export_group("Jester 3: Flame Fan")
@export var fan_cooldown := 7.0
@export var fan_startup := 0.22
@export var fan_range := 190.0
@export var fan_damage := 9

@export_group("Joker 1: Grenade Toss")
@export var grenade_cooldown := 4.5
@export var grenade_speed := Vector2(560, -620)
@export var grenade_radius := 105.0
@export var grenade_damage := 11
@export var grenade_knockback := Vector2(360, -380)

@export_group("Joker 2: Smoke Roll")
@export var roll_cooldown := 6.0
@export var roll_time := 0.34
@export var roll_speed := 820.0
@export var roll_fire_damage := 4               # The flames left behind (once per foe)

@export_group("Joker 3: Fire Wheel")
@export var wheel_cooldown := 7.0
@export var wheel_startup := 0.16
@export var wheel_time := 0.42
@export var wheel_speed := 560.0
@export var wheel_damage := 7                   # x2 hits

@export_group("G: Bomb Spin")
@export var spin_time := 1.6
@export var spin_radius := 115.0
@export var spin_tick := 0.25
@export var spin_tick_damage := 3
@export var spin_blast_damage := 10
@export var spin_blast_radius := 150.0

@export_group("Jester G2: Minefield")
@export var mines := 5
@export var mine_damage := 9

@export_group("Joker G1: Sticky Bomb")
@export var sticky_fuse := 1.6
@export var sticky_damage := 18
@export var sticky_speed := 780.0

@export_group("G3: Grand Finale / Big Laugh")
@export var finale_sparks := 16
@export var finale_spark_damage := 4
@export var laugh_grenades := 8
@export var laugh_blast_damage := 22
@export var laugh_blast_radius := 220.0


static func make(k: String) -> PranksterData:
	var d := PranksterData.new()
	d.kind = k
	if k == "joker":
		d.character_name = "Joker"
		d.max_hp = 95
		d.move_speed = 360.0
		d.jump_force = 790.0
		d.punch_damage = 5
	return d


func _init() -> void:
	character_name = "Jester"
	body_size = Vector2(52, 124)
	max_hp = 92
	move_speed = 370.0
	acceleration = 2800.0
	jump_force = 800.0
	punch_damage = 4
	punch_startup = 0.09
	punch_recovery = 0.16
	punch_size = Vector2(60, 36)
	punch_offset = Vector2(42, -78)
	punch_knockback = Vector2(240, -120)
	grab_escape_presses = 6
	gauge_enabled = true
	onslaught_move_types = {"plant": "", "hop": "", "fan": "", "grenade": "", "roll": "", "wheel": ""}   # No Onslaught versions
	ai_move_ranges = {"plant": Vector2(0, 240), "hop": Vector2(0, 160), "fan": Vector2(0, 190),
		"grenade": Vector2(160, 560), "roll": Vector2(120, 380), "wheel": Vector2(60, 300)}
