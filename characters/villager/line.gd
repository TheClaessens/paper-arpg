class_name Line
extends Resource
## A Line (see GLOSSARY.md): what one speaker says in one ribbon of a Conversation, with the
## Expression each Portrait shows meanwhile. Both Portraits take theirs from every Line, the one not
## speaking too.

## Who says a Line: the player's fox or the Villager. Saved as a number: only add at the end.
enum Speaker { PLAYER, VILLAGER }

## Who says it: the name tab shows beside that speaker's Portrait.
@export var speaker := Speaker.PLAYER
## The Expression the fox's Portrait shows during this Line.
@export var player_expression := Portrait.ExpressionId.NEUTRAL
## The Expression the Villager's Portrait shows during this Line.
@export var villager_expression := Portrait.ExpressionId.NEUTRAL
## What is said: at most two rows on the ribbon. The developer's to write.
@export_multiline var text := ""
