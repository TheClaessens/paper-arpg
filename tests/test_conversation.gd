extends GutTest
## The bunny's Conversation as it ships: six Lines, the speakers taking turns, the fox first. Their
## text and Expressions are the developer's to change, so they aren't checked here.

const BUNNY_CONVERSATION := preload("res://characters/villager/bunny_conversation.tres")


func test_the_bunnys_conversation_has_six_lines_taking_turns_from_the_fox() -> void:
	var lines := BUNNY_CONVERSATION.lines
	assert_eq(lines.size(), 6, "six Lines")
	for i in lines.size():
		var expected := Line.Speaker.PLAYER if i % 2 == 0 else Line.Speaker.VILLAGER
		assert_eq(lines[i].speaker, expected, "Line %d" % (i + 1))
