class_name Modifier
extends Resource
## A Modifier (see GLOSSARY.md): an optional filter on Skill tags plus its effects. It applies to
## a Skill that has every tag in its filter, or to every Skill when the filter is empty.

## What it says, as the player would read it: "Spells have 50% reduced cooldown".
@export var title := ""
## What the player sees of it as a Support: a stand-in icon (standin_art/), on the Skill page's Sockets and
## Socket picker. Null for a Modifier that is never a Support.
@export var icon: Texture2D
## The Skill tags a Skill needs, all of them, for this to apply. Empty: every Skill.
@export var filter: Array[StringName] = []
## The Skill tags that keep this from applying to a Skill that has one of them.
@export var not_for: Array[StringName] = []
## Its effects on the Skill's numbers.
@export var number_changes: Array[NumberChange] = []
## Its effects on the Skill's tags. Its tag changes apply in the tag pass (see TagPass); its number
## changes stack with every other Modifier's.
@export var tag_changes: Array[TagChange] = []
## How long it lasts, in seconds, when a Character is given it as a Timed Modifier (see
## Character.give()). Not a number Modifiers change.
@export var lasts := 0.0
## Whether the first of the fox's activations it applies to uses it up, as a Timed Modifier (see
## Player._use_up()).
@export var once := false
## Its Triggers (see Trigger): what a Skill this applies to does at a moment, such as bursting
## where its ball ends or giving a Timed Modifier after a kill.
@export var triggers: Array[Trigger] = []
## Whether a Node with it switches on its Skill's use of Super carrots (see
## Skill.can_spend_super_carrots()).
@export var switches_on_super_carrot := false


## The tags of its filter that `tags` (implied ones already worked out) lack. Whether it
## applies is the tag pass's to say (see TagPass.applies()).
func missing(tags: Array[StringName]) -> Array[StringName]:
	var lacking: Array[StringName] = []
	for tag in filter:
		if tag not in tags:
			lacking.append(tag)
	return lacking


## Those of `tags` that keep it from applying.
func barred_by(tags: Array[StringName]) -> Array[StringName]:
	var barring: Array[StringName] = []
	for tag in not_for:
		if tag in tags:
			barring.append(tag)
	return barring
