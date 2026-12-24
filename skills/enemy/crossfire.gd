class_name Crossfire
extends Object
## The Hit of an Enemy's Skill on the other Enemies, for the Skills that hurt those too. The Character the
## Enemy was after deals it, so whom it kills counts as killed by them.


## The Hit `character`'s Skill makes on other Enemies from `made`, its Damage times `factor`.
static func hit(character: Character, made: Snapshot, factor: float) -> Hit:
	var numbers := made.numbers.duplicate()
	numbers[Skill.DAMAGE] *= factor
	var enemy := character as Enemy
	var dealer := enemy.quarry() if enemy else null
	return Hit.new(Snapshot.of(made.tags, numbers, []), dealer, false, Faction.layer(character.faction))
