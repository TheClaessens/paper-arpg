class_name Game
extends Node
## The game scene: the pixelated view with World and the player's Character in it, and the HUD.
## It changes Levels (see GLOSSARY.md), starting in a Dungeon: see change_level(). When the player
## dies, it restarts the Level they died in.
## When the player's Character asks to talk to a Villager, it starts that Villager's Conversation on
## the ConversationView and turns the two Standees toward each other; while the Conversation shows,
## the Skill bar, the Health and Experience and the maps hide.
## After the Act it holds the Depot, and the Rounds the player goes out on from there (see Round): it leads
## from one Dungeon of a Round to the next, and back to the Depot when the Round is finished or lost.
## It hands each Villager (the `reachables` group) the device in use, for its hint, as it
## hands it to the HUD.

const DUNGEON := preload("res://scenes/dungeon.tscn")
## The small Level with one Villager, the bunny, that the `talk` console command changes to.
const VILLAGER_GARDEN := "res://scenes/villager_garden.tscn"
## Where the player goes on after the Act, and the Dungeons of the Rounds that start there.
const DEPOT := "res://scenes/rounds/depot.tscn"
const ROUND_DUNGEON := "res://scenes/rounds/round_dungeon.tscn"
## What shows after the last Level of an Act.
const ENDING := "res://ui/ending.tscn"
const TITLE_SCREEN := "res://ui/title_screen.tscn"
## The Seed of a Level that has none. Handed to change_level(): a random Seed, for a Dungeon.
const NO_SEED := -1
## How much of the world the camera shows from top to bottom, in world units. A Level of an Act may ask
## for more (ActLevel.view_height).
const VIEW_HEIGHT := 6.0
## How many Enemies of a Dungeon left behind are freed each frame.
const FREED_A_FRAME := 3

## A playable study can start in a particular Level. The Exit still leads to a fresh Dungeon.
@export var opening_level: PackedScene = DUNGEON
@export var opening_seed := NO_SEED
## The only Skills the player starts with, as an Act starts them. Empty: those of the player's scene.
@export var starting_skills: Array[PackedScene] = []

## Shows the world. Hidden under the pause menu.
@export var view: PixelatedView
## The camera on the player's Character.
@export var camera: Camera3D
## Holds the player's Character, then the Level and anything a Skill leaves in the world.
@export var world: Node3D
@export var player: Player
@export var pause_menu: PauseMenu
@export var map_hud: MapHud
@export var skill_bar_hud: SkillBarHud
@export var status_hud: StatusHud
@export var level_up: LevelUp
## The way to the Learn screen, while a Skill waits to be learned.
@export var learn_button: LearnButton
@export var learn_screen: LearnScreen
@export var boss_bar: BossBar
## A few words over the game for a moment: a Round's Depth and Seal.
@export var banner: Banner
## What to try next, in the act and the Depot.
@export var tips: Tips
## Where a Conversation shows.
@export var conversation_view: ConversationView
## Shows the special piece of an Act.
@export var gear_reveal: GearReveal
## The device in use, which the game hands to the screens that follow it.
@export var input_device: InputDevice
## How long after the player's Standee has sunk the Level restarts, in seconds.
@export var restart_delay := 1.5
## The Music and the Air in every Level (see GLOSSARY.md).
@export var music: AudioStream
@export var air: AudioStream
## The Sound of coming back beside the Postbox after dying in the Act.
@export var back_again_sound: AudioStream

## Where random Seeds come from: a generator randomized as it is made. A test seeds it before
## the game enters the tree to pin the Seeds it gets, the first Dungeon's included.
var seeds := RandomNumberGenerator.new()

## What the player has reached: the Save, or one that is never written when there is none.
var progress: SaveGame
var _round: Round # the Round the player is on, or null
var _level: Node3D # the Level the game is in
var _seed := NO_SEED # its Seed
var _next_plan: DungeonPlan # of the Round's next Dungeon, made ahead on another thread, or null
var _restart: SceneTreeTimer # the restart the player's death set going, or null
var _left_behind: Array[Node] = [] # Enemies of a Dungeon left, out of the tree and still to be freed
var _hidden_hud: Array[Control] = [] # the HUD pieces a Conversation hid, to show again as it ends


# Registered while in the tree, as the Player's commands are.
func _enter_tree() -> void:
	Console.register(&"level", _cmd_level, &"World", "<path>", "Change to the Level at a res:// path.")
	Console.register(&"dungeon", _cmd_dungeon, &"World", "[<seed>]", "Change to a new Dungeon, random Seed if none.")
	Console.register(&"round", _cmd_round, &"World", "<depth>", "Start a Round at a Depth.")
	Console.register(&"talk", _cmd_talk, &"World", "", "Go to the villager garden, to talk to the bunny.")


# Out of the tree, nothing else frees them.
func _exit_tree() -> void:
	for enemy in _left_behind:
		enemy.free()
	_left_behind.clear()
	_plan_next(null)


# Freed all at once, a Dungeon's Enemies make the frame that changes Levels a long one.
func _process(_delta: float) -> void:
	for i in mini(FREED_A_FRAME, _left_behind.size()):
		(_left_behind.pop_back() as Node).free()


func _ready() -> void:
	player.sunk.connect(_on_player_sunk)
	player.health.restored.connect(_call_off_restart)
	input_device.changed.connect(pause_menu.show_device)
	input_device.changed.connect(map_hud.show_device)
	input_device.changed.connect(skill_bar_hud.show_device)
	input_device.changed.connect(learn_button.show_device)
	input_device.changed.connect(learn_screen.show_device)
	input_device.changed.connect(_show_device_to_reachables)
	player.use_requested.connect(_use)
	pause_menu.leave_chosen.connect(_leave)
	player.killed.connect(_count_kill)
	conversation_view.started.connect(_hide_hud)
	conversation_view.ended.connect(_show_hud)
	if not starting_skills.is_empty():
		player.start_with(starting_skills)
		player.satchel.start_anew()
	pause_menu.opened.connect(_rest.bind(true))
	pause_menu.closed.connect(_rest.bind(false))
	pause_menu.closed.connect(save)
	learn_button.pressed.connect(learn_screen.open)
	learn_screen.opened.connect(_rest.bind(true))
	learn_screen.closed.connect(_rest.bind(false))
	learn_screen.learned.connect(_on_learned)
	_rest(false)
	var opening := opening_level
	progress = SaveGame.current if SaveGame.current else SaveGame.new()
	if SaveGame.current:
		SaveGame.current.give_to(player)
		tips.done = progress.tips # one list: what it adds is kept with the Save
		if player.skills.is_empty(): # none of them is in the game any more
			player.start_with(starting_skills)
		opening = _level_to_go_on_in()
	change_level(opening.instantiate() as Node3D, opening_seed)


## Saves the phone's battery while the pause menu or the Learn screen hides the world: the world isn't drawn,
## and the screen only when something on it changes.
func _rest(resting: bool) -> void:
	view.visible = not resting
	OS.low_processor_usage_mode = resting


# The phone may stop a game it put in the background at any moment, without a word.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if SaveGame.current and _level:
			_take_what_lies()
		save()


## Writes the Save, if this game has one: what the player has now, and the Level it is in.
func save() -> void:
	if SaveGame.current == null or _level == null:
		return
	if _level is ActLevel:
		progress.level = _level.scene_file_path
	progress.keep(player)
	var error := progress.write()
	if error != OK:
		push_error("The Save couldn't be written: %s" % error_string(error))


## Where the Save goes on: the Depot after the Act, or its Level of the Act, or the first one when the game
## no longer has it.
func _level_to_go_on_in() -> PackedScene:
	var path := progress.level_file()
	var level := SaveGame.scene_of(path, ActLevel if path != DEPOT else Depot)
	return level if level else opening_level


## Changes to `level`, a Level's scene instanced and not yet in the tree. A Dungeon is laid out
## from `seed`, or from a random Seed with NO_SEED; any other Level has none. The player's Skills,
## Skill bar and Cooldowns carry over unchanged.
func change_level(level: Node3D, seed := NO_SEED) -> void:
	# Only the Console can change Levels during a Conversation, which ends with the Level it was in.
	# First, so the HUD it shows again is then set for the new Level.
	conversation_view.close()
	# The one place that tells a Dungeon and a Level of an Act from other Levels.
	var act_level := level as ActLevel
	if act_level:
		act_level.exit_reached.connect(_leave_act_level, CONNECT_DEFERRED) # deferred as a Dungeon's is
		act_level.rocks_reached.connect(_at_rocks)
	var depot := level as Depot
	if depot:
		depot.round_chosen.connect(start_round, CONNECT_DEFERRED)
	var dungeon := level as Dungeon
	var round_dungeon := level as RoundDungeon
	if round_dungeon == null:
		_round = null
	player.character_level.kill_factor = _round.depth if _round else 1
	_seed = NO_SEED
	if dungeon:
		_seed = seed if seed != NO_SEED else _random_seed(seeds)
		dungeon.seed = _seed
		# Deferred to the end of the physics step that noticed it: the physics engine is still
		# reporting, and a Level's colliders can't leave the tree then.
		dungeon.exit_reached.connect(_leave_round_dungeon if round_dungeon else _to_new_dungeon, CONNECT_DEFERRED)
	_clear_world()
	world.add_child(level) # last, after the player's Character, so the player takes their physics step first
	_level = level
	_show_device_to_reachables(input_device.device)
	banner.clear()
	if depot:
		depot.show_depths(progress.deepest, progress.rounds)
	if act_level:
		boss_bar.show_boss(act_level.boss)
		camera.size = act_level.view_height
	elif round_dungeon:
		boss_bar.show_boss(round_dungeon.guardian())
		camera.size = round_dungeon.view_height()
		banner.say(_round.heading(), _round.seal_line())
	else:
		boss_bar.show_boss(null)
		camera.size = Depot.VIEW_HEIGHT if depot else VIEW_HEIGHT
	pause_menu.show_leave("Back to depot" if _round else "Back to title")
	Music.play(music, air)
	if act_level and act_level.boss and act_level.boss_music:
		act_level.boss.noticed.connect(Music.play.bind(act_level.boss_music, air))
		act_level.boss.health.died.connect(Music.play.bind(null, air)) # until the next Level
	if not dungeon: # a Round is Dungeons only, and says itself when it starts
		player.satchel.start_round()
	for chest: LootChest in get_tree().get_nodes_in_group(LootChest.GROUP):
		chest.remember(player.satchel)
	tips.teaches = act_level != null or depot != null
	player.come_up() # a burrow ends with the Level it was in
	player.global_position = (level.get_node("Entrance") as Node3D).global_position
	player.velocity = Vector3.ZERO
	player.health.restore() # even from 0, which ends the player's death
	map_hud.show_level(level) # after the player is on the Entrance, where the Explored cells start
	if _seed == NO_SEED:
		pause_menu.hide_seed()
	else:
		pause_menu.show_seed(_seed)
	_plan_next(round_dungeon)
	_load_ahead()
	save()


## Has `dungeon` start on the plan of the Dungeon after it, or drops the one there is: with null, or in a
## Round's last Dungeon.
func _plan_next(dungeon: RoundDungeon) -> void:
	if _next_plan:
		_next_plan.finish()
	_next_plan = null
	if dungeon and not _round.is_last():
		var peek := RandomNumberGenerator.new() # a copy, so `seeds` still draws the same Seeds in the same order
		peek.seed = seeds.seed
		peek.state = seeds.state
		_next_plan = dungeon.plan_next(_random_seed(peek))


## A random Seed runs from 0 to 999 999, so it's short to read and type.
static func _random_seed(from: RandomNumberGenerator) -> int:
	return from.randi_range(0, 999_999)


## Takes the old Level out of the world, with anything of the player's still in flight.
func _clear_world() -> void:
	if _level:
		world.remove_child(_level) # now, so two Levels' navmeshes and colliders never overlap for a frame
		if _level is Dungeon:
			_left_behind.append_array((_level as Dungeon).give_up_packs())
		_level.queue_free()
	for child in world.get_children():
		if child != player:
			world.remove_child(child)
			child.queue_free()


## A new Level from the scene in `file`, for change_level().
func _new_level(file: String) -> Node3D:
	return (LoadAhead.take(file) as PackedScene).instantiate() as Node3D


## Starts loading what the ways out of the Level lead to, and holds the Level itself, for a restart.
func _load_ahead() -> void:
	if _level is ActLevel:
		var next := (_level as ActLevel).next
		LoadAhead.want([_level.scene_file_path, next if next else ENDING])
	elif _level is Depot:
		var files: PackedStringArray = [ROUND_DUNGEON]
		for depth in (_level as Depot).depths():
			files.append(RoundDungeon.look_file(depth))
		LoadAhead.want(files)
	elif _round:
		LoadAhead.want([DEPOT, ROUND_DUNGEON, RoundDungeon.look_file(_round.depth)])
	else:
		LoadAhead.want([_level.scene_file_path])


func _cmd_level(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: level <path>"
	var path := args[0]
	if not ResourceLoader.exists(path, "PackedScene"):
		return "No Level at %s" % path
	var level := (load(path) as PackedScene).instantiate()
	if not (level is Node3D and level.has_node("Entrance")):
		level.free()
		return "No Level at %s" % path
	if level is RoundDungeon:
		level.free()
		return "Use `round <depth>` for a Dungeon of a Round"
	change_level(level as Node3D)
	return _changed_to()


func _cmd_dungeon(args: PackedStringArray) -> String:
	if args.size() > 1 or args.size() == 1 and not (args[0].is_valid_int() and args[0].to_int() >= 0):
		return "Usage: dungeon [<seed>]"
	change_level(DUNGEON.instantiate() as Node3D, args[0].to_int() if args.size() == 1 else NO_SEED)
	return _changed_to()


func _cmd_round(args: PackedStringArray) -> String:
	if args.size() != 1 or not args[0].is_valid_int() or args[0].to_int() < 1:
		return "Usage: round <depth>"
	start_round(args[0].to_int())
	var seal := _round.seal_line()
	return "%s, %s%s" % [_changed_to(), _round.heading(), ", " + seal if seal else ""]


## Hands `device`, the device in use, to every Villager in the tree, for its hint: the
## Level's, as the old Level has left the tree. It finds them by their group, as the player's Character
## does (Player.update_reach()).
func _show_device_to_reachables(device: InputDevice.Device) -> void:
	for thing: Reachable in get_tree().get_nodes_in_group(Reachable.GROUP):
		thing.show_device(device)


## Uses `thing`, within the player's reach: talks to a Villager.
func _use(thing: Reachable) -> void:
	if thing is Villager:
		_talk_to(thing as Villager)


## Starts `villager`'s Conversation, the fox on the left, and turns the player's Standee and the
## Villager's toward each other (edge case 5). Nothing while it can't start (the Console is open).
func _talk_to(villager: Villager) -> void:
	if not conversation_view.start(villager.conversation, player.portrait, villager.portrait):
		return
	player.face_toward(villager.global_position)
	villager.face_toward(player.global_position)


## Hides the Skill bar, the Health and Experience and the maps while a Conversation shows. Hiding the
## map HUD keeps the Map overlay as it was (edge case 6). The Pause button stays, inert (edge case 7).
func _hide_hud() -> void:
	for piece: Control in [skill_bar_hud, status_hud, map_hud, boss_bar, banner, level_up, learn_button, tips]:
		if piece.visible: # the map HUD shows nothing outside a Dungeon, and stays so
			piece.hide()
			_hidden_hud.append(piece)


func _show_hud() -> void:
	for piece in _hidden_hud:
		piece.show()
	_hidden_hud.clear()


func _cmd_talk(args: PackedStringArray) -> String:
	if not args.is_empty():
		return "Usage: talk"
	return _cmd_level([VILLAGER_GARDEN])


## Restarts the Level once restart_delay has passed. A timer of the game's, so a pause or a
## hitstop holds it.
func _on_player_sunk() -> void:
	_restart = get_tree().create_timer(restart_delay, false)
	_restart.timeout.connect(_restart_level)


## The player was restored before their death's restart came: it doesn't come.
func _call_off_restart() -> void:
	if _restart:
		_restart.timeout.disconnect(_restart_level)
		_restart = null


## Restarts the Level from its scene file, a Dungeon with its own Seed. A Round is lost: back to the Depot.
func _restart_level() -> void:
	_restart = null
	_take_what_lies()
	if _round:
		_lose_round()
		return
	change_level(_new_level(_level.scene_file_path), _seed)
	if _level is ActLevel: # beside its Postbox
		Sounds.play(back_again_sound)


## What still lies on the ground of the Level comes along, whichever way the player leaves it: a chest stays
## open, so what it left would be gone for good.
func _take_what_lies() -> void:
	for drop: Drop in get_tree().get_nodes_in_group(Drop.GROUP):
		drop.take(player)
	for gold: Gold in get_tree().get_nodes_in_group(Gold.GROUP):
		gold.collect(player)


func _to_new_dungeon() -> void:
	_take_what_lies()
	change_level(DUNGEON.instantiate() as Node3D)


## Starts a Round at `depth`, with the Seal that Depth has now.
func start_round(depth: int) -> void:
	_plan_next(null) # it was of the Round before
	player.satchel.start_round()
	_round = Round.new(depth, Round.seal_for(depth, progress.rounds))
	_to_next_round_dungeon()


func _to_next_round_dungeon() -> void:
	_round.number += 1
	var dungeon := _new_level(ROUND_DUNGEON) as RoundDungeon
	dungeon.round = _round
	dungeon.makes_far_later = true
	dungeon.plan = _next_plan
	change_level(dungeon)


## On to the Round's next Dungeon, or back to the Depot with the Round finished. A player who died on the
## way out has lost it.
func _leave_round_dungeon() -> void:
	if player.health.is_dead():
		return
	_take_what_lies()
	if not _round.is_last():
		_to_next_round_dungeon()
		return
	progress.deepest = maxi(progress.deepest, _round.depth)
	progress.rounds += 1
	_to_depot("Depth %d cleared" % _round.depth, _round.summary())


## Back to the Depot with the Round lost: the player died in it, or left it.
func _lose_round() -> void:
	_to_depot("Round lost", "Experience and loot stay with you")


## Back to the Depot, which says `heading` and `line`.
func _to_depot(heading: String, line: String) -> void:
	change_level(_new_level(DEPOT))
	banner.say(heading, line)


## The pause menu's way out: from a Round to the Depot, from anywhere else to the title, all saved.
func _leave() -> void:
	_take_what_lies()
	if _round:
		_lose_round()
		return
	save()
	await _show_what_was_special()
	LoadAhead.change_scene(get_tree(), TITLE_SCREEN)


## Waits for the player's answer to the Act's special piece, if it lay there still and came along just now.
func _show_what_was_special() -> void:
	if gear_reveal.is_waiting():
		await gear_reveal.answered
		save() # with what they answered


func _count_kill(_victim: Character) -> void:
	if _round:
		_round.kills += 1


func _physics_process(delta: float) -> void:
	if _round:
		_round.seconds += delta


## The player stands before the rocks that only Burrow leads past: they can learn it now, and see where.
func _at_rocks() -> void:
	if not player.learning.has_learned():
		player.learning.top_up()
		learn_button.jump()


## A Skill was learned and put in `slot`, on the Learn screen at `from`.
func _on_learned(slot: int, from: Vector2) -> void:
	skill_bar_hud.welcome(slot, from)
	save()


## On to the next Level of the Act, or to the ending after its last.
func _leave_act_level() -> void:
	_take_what_lies()
	var next := (_level as ActLevel).next
	if next:
		change_level(_new_level(next))
	else:
		progress.act_finished = true
		save()
		await _show_what_was_special()
		LoadAhead.change_scene(get_tree(), ENDING)


## The console's answer after a change: the Level, and its Seed if it has one.
func _changed_to() -> String:
	if _seed == NO_SEED:
		return "Level %s" % _level.scene_file_path
	return "Level %s, Seed %d" % [_level.scene_file_path, _seed]
