class_name Fork
extends Resource
## A Fork (see GLOSSARY.md): one of the places on a Skill where the player chooses a Branch. It
## opens at a Skill level and offers two or more Branches; the player chooses one or none (see
## Skill.choose()).

## The Skill level it opens at, 1 or more. One that opens at 1 is always open.
@export var skill_level := 1
## The Branches it offers, two or more.
@export var branches: Array[Branch] = []
