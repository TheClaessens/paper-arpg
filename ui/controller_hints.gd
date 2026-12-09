class_name ControllerHints
extends HBoxContainer
## A menu screen's Controller hints (see GLOSSARY.md), shown at its bottom right while a
## controller is in use: per hint, a disc in its button's colour with the button's letter, then
## the word for what it does. The screen shows the row only while a controller is in use.

## The hints in order, button letter to word: {"A": "Select", "B": "Resume"}. The Theme colours
## A, B and Y (ControllerHintA, ...).
@export var hints: Dictionary[String, String] = {}


# Built here from `hints`, so a screen sets its hints in the Inspector and nothing else.
func _ready() -> void:
	for button in hints:
		var disc := PanelContainer.new()
		disc.theme_type_variation = StringName("ControllerHint" + button)
		disc.custom_minimum_size = Vector2.ONE * 36.0
		var letter := Label.new()
		letter.theme_type_variation = &"ControllerHintLetter"
		letter.text = button
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		disc.add_child(letter)
		var word := Label.new()
		word.theme_type_variation = &"ControllerHintWord"
		word.text = hints[button]
		var hint := HBoxContainer.new()
		hint.add_child(disc)
		hint.add_child(word)
		add_child(hint)


## Changes the word of `button`'s hint ("Y" to "Fireball page"), or hides the hint for "".
func set_word(button: String, word: String) -> void:
	var hint := get_child(hints.keys().find(button)) as Control
	hint.visible = word != ""
	(hint.get_child(1) as Label).text = word
