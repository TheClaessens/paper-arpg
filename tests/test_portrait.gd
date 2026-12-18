extends GutTest
## Portraits: one texture per Expression, and the shipped ones, the fox's and the bunny's, have
## all six.

const FOX := preload("res://characters/player/fox_portrait.tres")
const FOX_BARE := preload("res://characters/player/gear/fox_bare_portrait.tres")
const BUNNY := preload("res://characters/villager/bunny_portrait.tres")


func test_each_expression_has_its_own_texture() -> void:
	var portrait := Portrait.new()
	var textures: Array[Texture2D] = []
	for i in Portrait.ExpressionId.size():
		textures.append(PlaceholderTexture2D.new())
	portrait.neutral = textures[Portrait.ExpressionId.NEUTRAL]
	portrait.smirk = textures[Portrait.ExpressionId.SMIRK]
	portrait.angry = textures[Portrait.ExpressionId.ANGRY]
	portrait.surprised = textures[Portrait.ExpressionId.SURPRISED]
	portrait.worried = textures[Portrait.ExpressionId.WORRIED]
	portrait.laughing = textures[Portrait.ExpressionId.LAUGHING]
	for expression: Portrait.ExpressionId in Portrait.ExpressionId.values():
		assert_eq(portrait.texture_for(expression), textures[expression], str(Portrait.ExpressionId.keys()[expression]))


func test_the_shipped_portraits_have_a_texture_for_every_expression() -> void:
	for portrait: Portrait in [FOX, FOX_BARE, BUNNY]:
		for expression: Portrait.ExpressionId in Portrait.ExpressionId.values():
			assert_not_null(portrait.texture_for(expression), "%s %s" % [portrait.resource_path, Portrait.ExpressionId.keys()[expression]])


func test_the_player_shows_the_fox_as_its_appearance_prints_it() -> void:
	var player: Player = autofree(preload("res://characters/player/player.tscn").instantiate())
	assert_same(player.portrait, (player.get_node("Appearance") as Appearance).portrait)
	assert_eq(player.portrait.name, "FOX")
