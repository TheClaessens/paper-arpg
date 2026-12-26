class_name Checkpoint
extends Resource
## One Checkpoint (see GLOSSARY.md): a Character level at which the player learns a Skill.

## The Character level.
@export_range(2, 100, 1, "or_greater") var level := 2
## The scenes of the Skills it opens. None: the player learns one of those still left.
@export var skills: Array[PackedScene] = []
