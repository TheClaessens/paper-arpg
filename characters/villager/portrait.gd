class_name Portrait
extends Resource
## A Portrait (see GLOSSARY.md): the cut-out head of the fox or of a Villager, shown beside the ribbon
## of a Conversation, with one texture for each of its six Expressions. Each texture is the whole
## head on the same square canvas, lined up with the others, so an Expression changes the face and
## the head stays put.

## The six Expressions a Portrait can show. Named ExpressionId because GDScript refuses a member
## called Expression (an engine class has that name). Lines save it as a number: only add at the end.
enum ExpressionId { NEUTRAL, SMIRK, ANGRY, SURPRISED, WORRIED, LAUGHING }

## The speaker's name, on the name tab while they speak. Empty: no name tab shows.
@export var name := ""
@export var neutral: Texture2D
@export var smirk: Texture2D
@export var angry: Texture2D
@export var surprised: Texture2D
@export var worried: Texture2D
@export var laughing: Texture2D


## The texture of `expression`, or null if the Portrait has none for it.
func texture_for(expression: ExpressionId) -> Texture2D:
	match expression:
		ExpressionId.SMIRK:
			return smirk
		ExpressionId.ANGRY:
			return angry
		ExpressionId.SURPRISED:
			return surprised
		ExpressionId.WORRIED:
			return worried
		ExpressionId.LAUGHING:
			return laughing
	return neutral
