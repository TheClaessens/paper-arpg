extends GutTest
@warning_ignore_start("unsafe_call_argument")
## The fox's Appearance: what each print is made of for every Appearance and treatment, the `gear`
## command, and the session it lasts for. A headless run draws nothing, so these check the 2D nodes
## each print is laid out from; tools/gear_prints.gd checks the drawn pixels in a window.

const Fixture := preload("res://tests/fixture.gd")
const FOX := preload("res://characters/player/gear/fox_gear.tres")
const BARE := preload("res://characters/player/gear/fox_bare_portrait.tres")
const EMBLEM := preload("res://tests/gear_fixture/emblem_cap.tres")
const STAPLE := preload("res://standin_art/fox_gear/paper/staple.png")
const HAT := GearPiece.Area.HEADWEAR
const PAW := GearPiece.Area.CASTING_PAW
const BACK := GearPiece.Area.BACK

var player: Player
var looks: Appearance


func before_each() -> void:
	player = Fixture.player(self)
	looks = player.appearance


func after_each() -> void:
	Appearance.forget_session()


## How many times each texture is drawn in `drawing`.
func _drawn(drawing: Node) -> Dictionary[Texture2D, int]:
	var counts: Dictionary[Texture2D, int] = {}
	for node in drawing.find_children("*", "", true, false):
		var texture: Texture2D = node.get(&"texture")
		if texture:
			counts[texture] = counts.get(texture, 0) + 1
	return counts


## How many pieces of paper `pieces`' Joins draw, a close shadow drawn as a second one: a TEAR is
## fibres over a shadow, or when Exaggerated a layered edge over a shadow under broader fibres; a
## repair shows only when Exaggerated.
func _paper_drawn(pieces: Array[GearPiece], exaggerated: bool) -> int:
	var count := 0
	for piece in pieces:
		for paper in piece.join_paper:
			match paper.kind:
				JoinPaper.Kind.TEAR:
					count += 3 if exaggerated else 2
				JoinPaper.Kind.FIBRES:
					count += 2 if paper.shadow > 0.0 else 1
				_:
					if exaggerated:
						count += 2 if paper.shadow > 0.0 else 1
	return count


func _paper_textures(counts: Dictionary[Texture2D, int]) -> int:
	var count := 0
	for texture: Texture2D in [GearPrint.FIBRES, GearPrint.LAYERS] + GearPrint.REPAIRS.values():
		count += counts.get(texture, 0)
	return count


func _words(appearance: Dictionary) -> String:
	return "%s %s %s" % [appearance[HAT], appearance[PAW], appearance[BACK]]


func test_the_fox_launches_in_the_postal_cap_with_its_natural_paw_and_tail_exaggerated() -> void:
	assert_eq(looks.worn(HAT).word, &"postal")
	assert_eq(looks.worn(PAW).word, &"")
	assert_eq(looks.worn(BACK).word, &"")
	assert_eq(Console.execute("gear"), "gear: hat postal, paw none, back none, style exaggerated")


func test_the_catalogue_holds_twelve_different_appearances() -> void:
	var seen: Array[String] = []
	for appearance in looks.catalogue():
		assert_false(_words(appearance) in seen, _words(appearance))
		seen.append(_words(appearance))
	assert_eq(seen.size(), 12)


## The 144 pose prints before facing: 12 Appearances, two treatments, six poses. Facing mirrors the
## finished print in the Standee, about the foot at its bottom centre.
func test_every_pose_shows_the_body_once_with_exactly_one_of_each_part() -> void:
	var natural_paw := FOX.piece(PAW, &"none")
	var natural_back := FOX.piece(BACK, &"none")
	var checked := 0
	for appearance in looks.catalogue():
		var hat := FOX.piece(HAT, appearance[HAT])
		var paw := FOX.piece(PAW, appearance[PAW])
		var back := FOX.piece(BACK, appearance[BACK])
		var worn: Array[GearPiece] = []
		for piece: GearPiece in [hat, paw, back]:
			if piece:
				worn.append(piece)
		for exaggerated: bool in [false, true]:
			for index in FOX.poses.size():
				var pose := FOX.poses[index]
				var name := "%s, %s, %s" % [_words(appearance), "exaggerated" if exaggerated else "distinct", pose.animation]
				var drawing: Node2D = autofree(GearPrint.pose(FOX, index, hat, paw, back, exaggerated))
				var counts := _drawn(drawing)
				assert_eq(counts.get(pose.texture, 0), 1, name + ": the body")
				for other in FOX.poses:
					if other != pose:
						assert_false(counts.has(other.texture), name + ": another pose")
				assert_eq(counts.get(paw.texture, 0), 1, name + ": its paw")
				assert_eq(counts.get(natural_paw.texture if paw != natural_paw else FOX.piece(PAW, &"zombie").texture, 0), 0,
						name + ": the other paw")
				# The clockwork tail is drawn again in front of the body, its key in one piece or more.
				assert_between(counts.get(back.texture, 0), 1, 1 if back.front.is_empty() else 3, name + ": its Back")
				assert_eq(counts.get(natural_back.texture if back != natural_back else FOX.piece(BACK, &"clockwork").texture, 0), 0,
						name + ": the other Back")
				for each in FOX.pieces_for(HAT):
					assert_eq(counts.get(each.texture, 0), 1 if each == hat else 0, name + ": " + each.word)
				assert_eq(counts.get(FOX.fireball, 0), 1 if pose.fireball else 0, name + ": the Fireball")
				assert_eq(_paper_textures(counts), _paper_drawn(worn, exaggerated), name + ": the Join paper")
				assert_eq(drawing.transform, Transform2D(0.0, FOX.print_reach * FOX.resolution).scaled_local(
						Vector2.ONE * FOX.resolution), name + ": the foot")
				checked += 1
	assert_eq(checked, 144)


## The 36 Portrait combinations: three Headwear choices, two treatments, six Expressions.
func test_every_portrait_shows_its_bare_head_and_only_the_headwear() -> void:
	var checked := 0
	var hats: Array[GearPiece] = FOX.pieces_for(HAT)
	hats.append(null)
	for hat in hats:
		for exaggerated: bool in [false, true]:
			for expression: Portrait.ExpressionId in Portrait.ExpressionId.values():
				var name := "%s, %s, %s" % [hat.word if hat else &"bare", exaggerated, expression]
				var counts := _drawn(autofree(GearPrint.portrait(FOX, expression, hat, exaggerated)) as Node2D)
				assert_eq(counts.get(BARE.texture_for(expression), 0), 1, name + ": the head")
				var drawn := 1 + _paper_textures(counts)
				var worn: Array[GearPiece] = []
				if hat:
					assert_eq(counts.get(hat.texture, 0), 1, name + ": the hat")
					drawn += 1
					worn.append(hat)
				assert_eq(_paper_textures(counts), _paper_drawn(worn, exaggerated), name + ": the Join paper")
				var total := 0
				for count: int in counts.values():
					total += count
				assert_eq(total, drawn, name + ": nothing else, no paw or Back")
				checked += 1
	assert_eq(checked, 36)


func test_each_command_wears_its_choice_and_reports_the_appearance() -> void:
	assert_eq(Console.execute("gear hat airmail"), "gear: hat airmail, paw none, back none, style exaggerated")
	assert_eq(Console.execute("gear paw zombie"), "gear: hat airmail, paw zombie, back none, style exaggerated")
	assert_eq(Console.execute("gear back clockwork"), "gear: hat airmail, paw zombie, back clockwork, style exaggerated")
	assert_eq(Console.execute("gear hat none"), "gear: hat none, paw zombie, back clockwork, style exaggerated")
	assert_null(looks.worn(HAT), "a bare head")
	assert_eq(Console.execute("gear paw none"), "gear: hat none, paw none, back clockwork, style exaggerated")
	assert_eq(looks.worn(PAW), FOX.piece(PAW, &"none"), "removing the paw restores the fox's own")
	assert_eq(Console.execute("gear back none"), "gear: hat none, paw none, back none, style exaggerated")
	assert_eq(looks.worn(BACK), FOX.piece(BACK, &"none"), "removing the Back restores the fox's tail")


func test_the_style_is_set_directly_or_toggled_and_kept_apart_from_the_gear() -> void:
	assert_eq(Console.execute("gear style distinct"), "gear: hat postal, paw none, back none, style distinct")
	assert_eq(Console.execute("gear style distinct"), "gear: hat postal, paw none, back none, style distinct")
	assert_eq(Console.execute("gear style toggle"), "gear: hat postal, paw none, back none, style exaggerated")
	assert_eq(Console.execute("gear style toggle"), "gear: hat postal, paw none, back none, style distinct")
	assert_eq(Console.execute("gear style exaggerated"), "gear: hat postal, paw none, back none, style exaggerated")


func test_reset_restores_the_launch_appearance_and_keeps_the_style() -> void:
	Console.execute("gear hat none")
	Console.execute("gear paw zombie")
	Console.execute("gear back clockwork")
	Console.execute("gear style distinct")
	assert_eq(Console.execute("gear reset"), "gear: hat postal, paw none, back none, style distinct")


func test_invalid_input_gives_the_usage_and_changes_nothing() -> void:
	Console.execute("gear hat airmail")
	var before := Console.execute("gear")
	for wrong: String in ["gear hat", "gear hat cap", "gear hat zombie", "gear paw clockwork", "gear back",
			"gear hat airmail now", "gear style", "gear style loud", "gear style toggle twice", "gear reset now",
			"gear random please", "gear tail clockwork", "gear none"]:
		var answer := Console.execute(wrong)
		assert_string_contains(answer, "gear hat postal|airmail|none", wrong)
		assert_string_contains(answer, "gear style distinct|exaggerated|toggle", wrong)
		assert_eq(Console.execute("gear"), before, wrong)


func test_a_repeated_choice_changes_nothing() -> void:
	var frames := looks.frames
	var portrait := looks.portrait
	for command: String in ["gear hat postal", "gear paw none", "gear back none", "gear style exaggerated", "gear reset"]:
		assert_eq(Console.execute(command), "gear: hat postal, paw none, back none, style exaggerated", command)
	assert_same(looks.frames, frames)
	assert_same(looks.portrait, portrait)


func test_random_picks_one_of_the_twelve_and_keeps_the_style() -> void:
	Console.execute("gear style distinct")
	var seen: Array[String] = []
	for each in 60:
		var picked := Console.execute("gear random")
		var known := false
		for appearance in looks.catalogue():
			known = known or picked == "gear: hat %s, paw %s, back %s, style distinct" % [
					appearance[HAT], appearance[PAW], appearance[BACK]]
		assert_true(known, picked)
		if not picked in seen:
			seen.append(picked)
	assert_gt(seen.size(), 6, "60 picks reach most of the 12")


func test_gear_leaves_gameplay_randomness_alone() -> void:
	seed(1234)
	var expected := [randi(), randf(), randi_range(0, 99)]
	seed(1234)
	for command: String in ["gear random", "gear hat airmail", "gear style toggle", "gear random", "gear reset", "gear random"]:
		Console.execute(command)
	assert_eq([randi(), randf(), randi_range(0, 99)], expected)


## Every view reads the Appearance's own textures, and a change draws into those same textures:
## nothing swaps a view's texture, so no pose restarts, no Expression changes and no Line advances.
func test_every_view_keeps_the_same_textures_through_a_change() -> void:
	var standee := player.get_node("Standee") as Standee
	assert_same(standee.frames, looks.frames)
	assert_same(player.portrait, looks.portrait)
	var textures: Array[Texture2D] = []
	for pose in FOX.poses:
		textures.append(looks.frames.get_frame_texture(pose.animation, 0))
	for expression: Portrait.ExpressionId in Portrait.ExpressionId.values():
		textures.append(looks.portrait.texture_for(expression))
	Console.execute("gear hat airmail")
	Console.execute("gear paw zombie")
	Console.execute("gear style toggle")
	var after: Array[Texture2D] = []
	for pose in FOX.poses:
		after.append(looks.frames.get_frame_texture(pose.animation, 0))
	for expression: Portrait.ExpressionId in Portrait.ExpressionId.values():
		after.append(looks.portrait.texture_for(expression))
	assert_eq(after, textures)
	assert_same(standee.frames, looks.frames)


## Spares (.scratch/fox-gear-mvp2/spec.md): every Gear piece the fox isn't wearing. A natural part
## is never one, and the bare head is no piece at all.
func test_the_spares_are_the_gear_the_fox_isnt_wearing() -> void:
	assert_eq(looks.spare_count(), 3, "at launch the Postal cap is worn")
	looks.wear(HAT, &"none")
	assert_eq(looks.spare_count(), 4, "both hats")
	looks.wear(PAW, &"zombie")
	looks.wear(BACK, &"clockwork")
	assert_eq(looks.spare_count(), 2, "not the fox's own paw and tail")


func test_the_prints_are_the_size_of_the_bodys_reach_and_portrait() -> void:
	var size := Vector2i((FOX.print_size() * FOX.resolution).round())
	for pose in FOX.poses:
		assert_eq(Vector2i(looks.frames.get_frame_texture(pose.animation, 0).get_size()), size, pose.animation)
	assert_eq(Vector2i(looks.portrait.texture_for(Portrait.ExpressionId.NEUTRAL).get_size()), FOX.portrait_size)


## A new player scene, as a game restart would make, wears what the session chose; relaunching the
## game (forgetting the session) brings back the launch Appearance.
func test_the_appearance_lasts_for_the_session() -> void:
	Console.execute("gear hat airmail")
	Console.execute("gear back clockwork")
	Console.execute("gear style distinct")
	var frames := looks.frames
	player.free()
	var next := Fixture.player(self)
	assert_same(next.appearance.frames, frames, "the new scene shows the last prints, not a blank fox")
	assert_eq(Console.execute("gear"), "gear: hat airmail, paw none, back clockwork, style distinct")
	assert_eq(next.appearance.worn(HAT).word, &"airmail")
	Appearance.forget_session()
	assert_eq(Console.execute("gear"), "gear: hat postal, paw none, back none, style exaggerated")


## The surprise hat: a new illustration and its GearPiece, added to the fox's pieces. No pose, command
## or print changes. The normal catalogue keeps its 12 Appearances.
func test_a_third_hat_needs_only_its_illustration_and_configuration() -> void:
	var body := FOX.duplicate() as GearBody
	body.pieces = FOX.pieces.duplicate()
	body.pieces.append(EMBLEM)
	looks.body = body
	assert_eq(looks.catalogue().size(), 16, "four Headwear choices")
	assert_eq(Console.execute("gear hat emblem"), "gear: hat emblem, paw none, back none, style exaggerated")
	for exaggerated: bool in [false, true]:
		for index in body.poses.size():
			var counts := _drawn(autofree(GearPrint.pose(body, index, EMBLEM, body.piece(PAW, &"zombie"),
					body.piece(BACK, &"clockwork"), exaggerated)) as Node2D)
			assert_eq(counts.get(EMBLEM.texture, 0), 1, body.poses[index].animation)
			assert_eq(counts.get(STAPLE, 0), 6 if exaggerated else 0, "its own staple, the paw's and the Back's, each over its shadow")
		for expression: Portrait.ExpressionId in Portrait.ExpressionId.values():
			var counts := _drawn(autofree(GearPrint.portrait(body, expression, EMBLEM, exaggerated)) as Node2D)
			assert_eq(counts.get(EMBLEM.texture, 0), 1)
	looks.body = FOX
	assert_eq(looks.catalogue().size(), 12, "the fox's own catalogue")
