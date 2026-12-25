class_name TreeNode
extends Resource
## A Node of a Skill tree (see GLOSSARY.md), written for its Skill. Named TreeNode because Godot's
## own Node class takes the name. It takes points from 0 up to highest_rank (see Skill.invest()),
## and is open when any one of its Connections in is met (see Skill.is_open()).
## Each point adds what is written for that point: point n adds modifiers[n - 1] to its own Skill
## and synergies[n - 1] to every Skill of the Character, so the second point need not add what the
## first did. A Socket is a Node with a highest Rank of 1 and no effect of its own.

## What the player reads.
@export var title := ""
## What the player sees of it on the Skill page: a square picture that fills it, cut to its button by a
## SkillPicture (standin_art/pictures/). The Rank covers the middle of its lower edge.
@export var icon: Texture2D
## Its Preview (see GLOSSARY.md), which plays in its panel on the Skill page, or null for none
## (see tools/film_previews.sh).
@export var preview: VideoStream
## Where it stands on the Skill page's map, set by hand: its centre, in pixels from the Skill's own.
@export var position := Vector2.ZERO
## How many points it takes at most, 1 or more. A Socket's is 1.
@export_range(1, 20, 1, "or_greater") var highest_rank := 1
## Whether it is a Socket: with its point in, it holds one Support or is empty (see Skill.socket()).
@export var is_socket := false
## Whether it is a Travel node (see GLOSSARY.md): the Skill page draws it smaller, with what a point adds
## in place of its title. The rules over it are any other Node's.
@export var is_travel := false
## The Connections into it: it is open when any one of them is met. At least one.
@export var connections: Array[Connection] = []
## The Modifier each point adds to its own Skill, in point order: entry n - 1 is point n's. Null, or
## past the end, for a point that adds none.
@export var modifiers: Array[Modifier] = []
## The Synergy each point adds, in point order as `modifiers`: applies by its filter to every Skill
## of the Character while the point is in and its Skill is slotted (see Player.activation_modifiers()).
@export var synergies: Array[Modifier] = []
