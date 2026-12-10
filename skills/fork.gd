class_name Fork
extends Resource
## A Fork (see GLOSSARY.md): one of the places on a Skill where the player chooses a Branch. It
## opens at a Skill level and offers two or more Branches; the player chooses one or none (see
## Skill.choose()). It is on the line, or follows a Branch (see `after`).

## The Skill level it opens at, 1 or more. One on the line that opens at 1 is always open.
@export var skill_level := 1
## The Branches it offers, two or more.
@export var branches: Array[Branch] = []
## The Branch it follows, of an earlier Fork of its Skill that opens at a lower Skill level
## (Skill.choose() counts on it to let go; tests/test_content.gd checks it): it is offered, and
## open, only while that Branch is chosen. Null for a Fork on the line, offered whatever was chosen
## before it.
@export var after: Branch
