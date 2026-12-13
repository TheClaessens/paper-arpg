class_name SkillPage
extends Control
## The Skill page (see GLOSSARY.md): a Menu screen for one of the player's Skills, opened from the
## Skill bar view's page button (see PauseMenu). For now only Back and the Skill's title: the page
## that draws the Skill tree is being designed (.scratch/skill-tree-nodes/, ticket 03). On a
## controller its Controller hints show.

## Back was pressed.
signal back_pressed

## Whose Skills it shows. The pause menu hands it its own.
var player: Player

@onready var _content: Control = %Content
@onready var _name: Label = %SkillName
@onready var _hints: ControllerHints = %Hints


func _ready() -> void:
	(%Back as Button).pressed.connect(back_pressed.emit)
	get_viewport().size_changed.connect(_layout)
	_layout()


## Shows `skill`.
func show_skill(skill: Skill) -> void:
	_name.text = skill.title


## Shows the Controller hints while a controller is the device in use. Handed by the pause menu.
func show_device(device: InputDevice.Device) -> void:
	_hints.visible = device == InputDevice.Device.CONTROLLER


## Closes what is open on the page. Whether there was something to close: nothing yet, so Back
## leaves the page.
func back() -> bool:
	return false


func _layout() -> void:
	var inside := SafeArea.within_margin(self)
	_content.position = inside.position
	_content.size = inside.size
