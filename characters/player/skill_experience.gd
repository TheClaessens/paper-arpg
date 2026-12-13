class_name SkillExperience
extends Node
## How the player's Skills earn Skill Experience (see GLOSSARY.md) and rise in Skill level. Each
## kill of the player's gives the same amount to every Skill in a Skill slot (see earn_kill()); each
## Skill level gained gives that Skill one point for its own tree (Skill.points). The Skill keeps
## its own Skill level and Skill Experience; this holds only the rule and its numbers.

## Placeholder: the Skill Experience one kill gives each slotted Skill.
@export_range(0, 1000, 1, "or_greater") var per_kill := 1
## Placeholder: Skill level n needs n times this much Skill Experience to reach n + 1.
@export_range(1, 1000, 1, "or_greater") var per_skill_level := 5
## Placeholder: the highest Skill level. A Skill there earns no more.
@export_range(1, 100, 1, "or_greater") var highest_skill_level := 20


## The Skill Experience `skill`'s Skill level now needs to rise by one.
func needed(skill: Skill) -> int:
	return skill.skill_level * per_skill_level


## Gives one kill's Skill Experience to each of `slotted`, once for a Skill listed twice.
func earn_kill(slotted: Array[Skill]) -> void:
	var earned: Array[Skill] = []
	for skill in slotted:
		if skill not in earned:
			earned.append(skill)
			earn(skill, per_kill)


## Gives `skill` `amount` Skill Experience, raising its Skill level and giving it a point each time
## it reaches what the Skill level needs; what is past it counts toward the next. At the highest
## Skill level it earns nothing, and what was past it is dropped.
func earn(skill: Skill, amount: int) -> void:
	if skill.skill_level >= highest_skill_level:
		return
	skill.skill_experience += amount
	while skill.skill_experience >= needed(skill) and skill.skill_level < highest_skill_level:
		skill.skill_experience -= needed(skill)
		skill.skill_level += 1
		skill.points += 1
	if skill.skill_level >= highest_skill_level:
		skill.skill_experience = 0
