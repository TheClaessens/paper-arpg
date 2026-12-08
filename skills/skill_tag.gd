class_name SkillTag
## The Skill tags (see GLOSSARY.md), each declared once. Game code names a tag by its constant; a
## scene or a Modifier file writes its text, and tests/test_content.gd checks that text is in ALL.

const SPELL := &"Spell"
const ATTACK := &"Attack"
const MELEE := &"Melee"
const PROJECTILE := &"Projectile"
const FIRE := &"Fire"
## Only ever implied (see TagPass.IMPLIED_TAGS).
const ELEMENTAL := &"Elemental"
## Also a behaviour: a projectile with it passes through the first Hurtbox its Hit lands on.
const PIERCE := &"Pierce"

## A Skill that moves its own Character onto a Landing spot. Also a behaviour: the player's
## activation of one doesn't squash its Standee.
const MOVEMENT := &"Movement"

## A Skill whose activation lands its Hit itself, not only through a Burst.
const DAMAGING := &"Damaging"

## Every Skill tag.
const ALL: Array[StringName] = [
	SPELL, ATTACK, MELEE, PROJECTILE, FIRE, ELEMENTAL, PIERCE, MOVEMENT, DAMAGING,
]
