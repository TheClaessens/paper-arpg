class_name Branch
extends Resource
## A Branch (see GLOSSARY.md): one of a Fork's options, written for its Skill. It is made of an own
## Modifier, a Synergy, or both; at least one is set.

## What the player reads.
@export var title := ""
## What the player sees of it on the Skill page: a stand-in glyph (standin_art/) on its button.
@export var icon: Texture2D
## Its own Modifier: changes only its Skill, always, so it has no filter. Null when it has none.
@export var modifier: Modifier
## Its Synergy: applies by its filter to every Skill of the Character while this Branch is chosen
## and its Skill sits in a Skill slot (see Player.activation_modifiers()). Null when it has none.
@export var synergy: Modifier
