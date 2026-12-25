class_name Rarity
extends Object
## The four Rarities (see GLOSSARY.md) of a Stamp or a piece of Gear. Their colours are the Theme's, in its
## Rarity type, under the words here.

enum Tier { COMMON, RARE, EPIC, LEGENDARY }

const WORDS: Array[StringName] = [&"common", &"rare", &"epic", &"legendary"]


## The Rarity of `item`, a Stamp or a piece of Gear (Gear).
static func of(item: Resource) -> Tier:
	var stamp := item as Stamp
	return (stamp.grade - 1) as Tier if stamp else (item as Gear).rarity


## Its colour on `control`, from its Theme.
static func colour(control: Control, tier: Tier) -> Color:
	return control.get_theme_color(WORDS[tier], &"Rarity")


## As the player reads it: "Epic".
static func word(tier: Tier) -> String:
	return String(WORDS[tier]).capitalize()
