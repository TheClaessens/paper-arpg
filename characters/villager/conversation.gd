class_name Conversation
extends Resource
## A Conversation (see GLOSSARY.md): one talk between the player and a Villager, a straight list of
## Lines with no choices. It is the same every time: it starts at its first Line.

## Its Lines, in the order they are said.
@export var lines: Array[Line] = []
