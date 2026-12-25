extends GutTest
## One piece of Gear (.scratch/gear-and-loot/spec.md): how many prefixes and suffixes each Rarity rolls, its
## name, and what a critical Hit does.

const Fixture := preload("res://tests/fixture.gd")

var rolls := RandomNumberGenerator.new()
var candle: GearPiece = load("res://characters/player/gear/pieces/candle_helmet.tres")


func before_each() -> void:
	rolls.seed = 4


func _prefixes(gear: Gear) -> int:
	return gear.affixes.keys().filter(func(affix: Affix) -> bool: return affix.is_prefix()).size()


func test_each_rarity_has_its_number_of_stats_inside_their_rolls() -> void:
	for turn in 60:
		for tier: Rarity.Tier in Rarity.Tier.values():
			var gear := Gear.rolled(candle, tier, 0, rolls)
			assert_eq(gear.affixes.size(), Gear.AFFIXES[tier])
			if tier == Rarity.Tier.RARE or tier == Rarity.Tier.LEGENDARY:
				assert_eq(_prefixes(gear), 1, "one of each")
			assert_eq(gear.stamps.size(), int(tier == Rarity.Tier.LEGENDARY))
			assert_eq(gear.has_power(), tier == Rarity.Tier.LEGENDARY)
			for affix in gear.affixes:
				var least := (affix.least + affix.most) / 2.0 if tier >= Rarity.Tier.EPIC else float(affix.least)
				assert_between(float(gear.affixes[affix]), least, float(affix.most))


func test_the_name_says_what_it_rolled() -> void:
	var gear := Gear.plain(candle)
	assert_eq(gear.title(), "Candle helmet")
	gear.affixes = {Affix.named(&"roots"): 12}
	assert_eq(gear.title(), "Candle helmet of Roots")
	gear.affixes = {Affix.named(&"roots"): 12, Affix.named(&"brisk"): 4, Affix.named(&"sharp"): 8}
	assert_eq(gear.title(), "Brisk candle helmet of Roots")
	assert_eq("|".join(gear.stat_lines()), "-4% cooldown|+8% damage|+12 health")
	gear.rarity = Rarity.Tier.LEGENDARY
	assert_eq(gear.title(), "Candle helmet", "its own name")


func test_every_affix_has_its_file() -> void:
	var stats: Array[Stat.Id] = []
	for id: StringName in Affix.PREFIXES + Affix.SUFFIXES:
		var affix := Affix.named(id)
		assert_eq(affix.id, id)
		assert_lte(affix.least, affix.most)
		stats.append(affix.stat)
	stats.sort()
	assert_eq(stats.size(), Stat.WORDS.size())
	for id: Stat.Id in Stat.Id.values():
		assert_eq(stats[id], id, "one for each Stat")
	assert_null(Affix.named(&"wooden"))


func test_a_critical_hit_does_more_and_is_marked() -> void:
	var zombie := Fixture.zombie_at(self, Vector3.ZERO, true)
	zombie.health.set_most(1000.0)
	zombie.health.current = 1000.0
	var landed: Array[Hit] = []
	zombie.hurtbox.hit_taken.connect(func(hit: Hit, _direction: Vector3) -> void: landed.append(hit))
	for chance: float in [0.0, 100.0]:
		var numbers: Dictionary[StringName, float] = {Skill.DAMAGE: 10.0, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0,
				Skill.CRITICAL_CHANCE: chance, Skill.CRITICAL_DAMAGE: 150.0}
		zombie.hurtbox.take_hit(Hit.new(Snapshot.new([], numbers, [], []), null, false), Vector3.RIGHT)
	assert_eq(landed.map(func(hit: Hit) -> bool: return hit.is_critical), [false, true])
	assert_eq(zombie.health.current, 975.0)
