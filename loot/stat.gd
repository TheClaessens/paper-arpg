class_name Stat
extends Object
## The Stats of the player's Character (see GLOSSARY.md): what each is called, where it starts without any
## Gear, and how it reads. Worn Gear raises them, by its prefixes and suffixes (Affix).

enum Id { DAMAGE, CRITICAL_CHANCE, CRITICAL_DAMAGE, COOLDOWN, HEALTH, ARMOUR, SPEED, HEALTH_PER_KILL }

const WORDS: Array[String] = ["damage", "critical chance", "critical damage", "cooldown", "health", "armour", "speed", "health per kill"]
## Where each starts. Health starts at the Character's own (see Satchel.stat()).
const STARTS: Array[float] = [100.0, 5.0, 150.0, 100.0, 0.0, 0.0, 100.0, 0.0]
## Those counted in Health points; the others are percentages.
const POINTS: Array[Id] = [Id.HEALTH, Id.HEALTH_PER_KILL]


## `value` as it reads on the Gear screen: "112%", or "120" Health.
static func value_line(id: Id, value: float) -> String:
	return "%d%s" % [roundi(value), "" if id in POINTS else "%"]


## What `amount` of it on a piece of Gear reads: "+8% damage", "-4% cooldown", "+12 health".
static func amount_line(id: Id, amount: int) -> String:
	return "%s%s" % [change(id, amount), " " + WORDS[id]]


## `amount` of it with its sign. More of a Stat always helps, and a Cooldown helps by getting shorter.
static func change(id: Id, amount: int) -> String:
	return "%+d%s" % [-amount if id == Id.COOLDOWN else amount, "" if id in POINTS else "%"]
