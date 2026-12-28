@tool
class_name ArenaSkill
extends Skill
## One activation runs from the first warning through the last Recovery. The Enemy still handles
## Aggro, choosing a target, activating the Skill and cutting it short on death.

enum Pattern { HOOKJAW, BREAKWATER, CRAB, CUTTER, BINDER, PRESS }
enum Step { WALK, TRACK, LOCK, FIRE, SNAG, SWELL, SECOND_WAVE, FOLDS, RECOVER, WAIT }

const POST := preload("res://skills/enemy/arena/post.tscn")
const POSTS: Array[Vector2] = [Vector2(5.5, 8.5), Vector2(9.5, 11.5)]
const FLOODGATE_POSTS: Array[Vector2] = [Vector2(9.5, 8.5), Vector2(5.5, 11.5)]
const CORE := 1.9
## The Damage in the scenes of the Mooring Crab and the Blind Press, which their other strikes are written
## against.
const CRAB_DAMAGE := 34.0
const PRESS_DAMAGE := 22.0

@export var pattern := Pattern.HOOKJAW
@export_group("Harpoon Sounds")
@export var track_sound: AudioStream
@export var lock_sound: AudioStream
@export var release_sound: AudioStream
@export var snag_sound: AudioStream
@export_group("Wave Sounds")
@export var swell_sound: AudioStream
@export var wave_sound: AudioStream
@export_group("Fold Sounds")
@export var fold_mark_sound: AudioStream
@export var fold_strike_sound: AudioStream
@export var clamp_sound: AudioStream

## The Floodgate adds a folding lane to each cable volley.
var floodgate := false

var _made: Snapshot
var _cycle := 0
var _phase := 1
var _step := Step.WALK
var _age := 0.0
var _duration := 0.0
var _target := Vector2.ZERO
var _velocity := Vector2.ZERO
var _turn := 0.0
var _folds: ArenaFolds
var _extra := ArenaFolds.new()
var _extra_age := 0.0
var _waves: Array[ArenaWave] = []
var _posts: Array[Node3D] = []
var _positions: Array[Vector2] = POSTS
var _spent := -1
var _snag := -1
var _shot := 0
var _next_side := 0.0
var _second_wave := false
var _way := Vector2.RIGHT
var _reach := 0.0
var _previous_tip := 0.0
var _tip := 0.0
var _struck: Dictionary[int, bool] = {}
var _previous_positions: Dictionary[int, Vector2] = {}

@onready var _use := $SkillUse as SkillUse
@onready var _marks := $Marks as ArenaMarks


## The Boss bar shows the same Health thresholds as the next Wind-up uses.
func phase_marks() -> Array[float]:
	match pattern:
		Pattern.CRAB: return [0.68, 0.36]
		Pattern.PRESS: return [0.68, 0.33]
	return []


func _activate(made: Snapshot, aim: Vector3) -> void:
	_made = made
	_cycle += 1
	_target = _flat(character.global_position + aim)
	_read_target()
	if pattern == Pattern.CUTTER or pattern == Pattern.BINDER or pattern == Pattern.PRESS:
		_choose_phase()
		_folds = ArenaFolds.new()
		if pattern == Pattern.PRESS:
			_folds.press(_target, _cycle % 2 == 0, _phase)
		else:
			_folds.mark(_target, _cycle % 2 == 0, pattern == Pattern.BINDER, _velocity)
		_enter(Step.FOLDS, _folds.opens, &"wind_up")
		Sounds.play(fold_mark_sound)
		return
	if pattern != Pattern.BREAKWATER and _posts.is_empty():
		_positions = FLOODGATE_POSTS if floodgate else POSTS
		for point in _positions:
			var post := POST.instantiate() as Node3D
			_marks.add_child(post)
			post.position = _world(point)
			_posts.append(post)
	if floodgate:
		# The fold lands at lock and clears before release. A separate repeating timer
		# could put it across the moving gap, especially after a snag or a second shot.
		_extra_age = 0.0
		_extra.floodgate(_target, _cycle % 2 == 0)
		Sounds.play(fold_mark_sound)
	_enter(Step.WALK, 0.78 if pattern == Pattern.CRAB else 0.95, &"walk")


func _read_target(delta := 0.0) -> void:
	var quarry := (character as Enemy).quarry()
	var previous := _velocity
	if quarry and not quarry.is_underground:
		_target = _flat(quarry.global_position)
		_velocity = _flat(quarry.velocity)
	else:
		_velocity = Vector2.ZERO
	if delta > 0.0 and previous.length() > 0.5 and _velocity.length() > 0.5:
		var turn := previous.angle_to(_velocity) / delta
		_turn = lerpf(_turn, turn if absf(turn) < 5.0 else 0.0, minf(delta * 6.0, 1.0))
	else:
		_turn = 0.0


func _choose_phase() -> void:
	# Lock the whole volley before its first mark. Health lost during it changes only the next one.
	var fraction := character.health.current / character.health.max_health
	_phase = 1
	for mark in phase_marks():
		if fraction <= mark:
			_phase += 1


func _enter(step: Step, seconds: float, pose: StringName) -> void:
	_step = step
	_age = 0.0
	_duration = seconds
	_use.running_pose = pose
	_use.recovery_fraction = 1.0 if step == Step.SNAG or step == Step.RECOVER else 0.0


func go_on(delta: float) -> bool:
	if delta <= 0.0:
		return true
	_read_target(delta)
	delta *= _use.speed_factor
	_age += delta
	_marks.clear()
	if _step == Step.WALK or _step == Step.FOLDS:
		_move(delta)
	if _step == Step.TRACK:
		_aim()
	if _step == Step.FIRE:
		_previous_tip = _tip
		_tip = minf(_reach, _age * _cable_speed())
	_run_folds(delta)
	for wave in _waves:
		if wave.age < wave.warning and wave.age + delta >= wave.warning:
			_strike(wave_sound)
		wave.advance(delta)
		wave.draw(_marks)
	for node in get_tree().get_nodes_in_group(Faction.group(Faction.Id.PLAYER)):
		var victim := node as Character
		if victim.health.is_dead():
			continue
		_check_strikes(victim)
		if victim is Player and not victim.is_underground:
			var feet := _flat(victim.global_position)
			_marks.label(feet, "•", Color.WHITE, 0.035)
			if pattern == Pattern.BREAKWATER:
				# The gap has to be within walking distance even if an Ally drew Aggro.
				_target = feet
	if not _waves.is_empty() and _waves[0].has_left_room():
		_waves.pop_front()
	_show_cable()
	_show_recovery()
	_marks.finish()
	if _age >= _duration:
		return _advance()
	return true


func _run_folds(delta: float) -> void:
	if _step == Step.FOLDS:
		if _folds.clamps(_age - delta, _age):
			_strike(clamp_sound if clamp_sound else fold_strike_sound)
		if _folds.strikes(_age - delta, _age):
			_strike(fold_strike_sound)
		_folds.draw(_marks, _age)
	if floodgate and _extra_age < _extra.opens:
		_extra_age += delta
		_extra.draw(_marks, _extra_age)
		if _extra.strikes(_extra_age - delta, _extra_age):
			_strike(fold_strike_sound)


func _show_recovery() -> void:
	if _use.recovery_fraction <= 0.0:
		return
	_use.recovery_fraction = maxf(1.0 - _age / _duration, 0.0)
	var at := _flat(character.global_position)
	_marks.ring(at, 1.25, 0.1, ArenaMarks.GOLD, 0.0, TAU * _use.recovery_fraction)
	if _step == Step.SNAG:
		_marks.label(at, "Snagged", ArenaMarks.GOLD, 3.1)


func _advance() -> bool:
	match _step:
		Step.WALK:
			_choose_phase()
			if pattern == Pattern.BREAKWATER:
				_tide(false)
			else:
				_track(1)
		Step.TRACK:
			_enter(Step.LOCK, 0.64 if pattern == Pattern.HOOKJAW else (0.52 if _shot == 2 else 0.59), &"wind_up")
			Sounds.play(lock_sound)
		Step.LOCK:
			if pattern == Pattern.HOOKJAW:
				# A sidestep after lock cannot change which side the last harpoon came from.
				_next_side = -1.0 if _way.x < 0.0 else 1.0
			_strike(release_sound)
			_tip = 0.0
			_enter(Step.FIRE, maxf(0.18, _reach / _cable_speed()), &"strike")
		Step.FIRE:
			if _snag >= 0:
				_spent = _snag
				Sounds.play(snag_sound)
				_enter(Step.SNAG, 2.45 if pattern == Pattern.CRAB else 2.7, &"tired")
			elif pattern == Pattern.HOOKJAW and _shot < 4:
				_track(_shot + 1)
			elif pattern == Pattern.HOOKJAW:
				_enter(Step.RECOVER, 1.15, &"tired")
			elif _shot == 1 and _phase >= 2:
				_track(2)
			else:
				_tide(false)
		Step.SNAG:
			if pattern == Pattern.HOOKJAW:
				return _end_cycle()
			_tide(false)
		Step.SWELL:
			if pattern == Pattern.BREAKWATER and not _second_wave:
				# Give the fox the whole first crossing before aiming the next gap.
				if _waves.is_empty():
					_tide(true)
			elif pattern == Pattern.CRAB and _phase == 3 and not _second_wave:
				_enter(Step.SECOND_WAVE, 0.52, &"idle")
			else:
				_enter(Step.RECOVER, 1.45 if pattern == Pattern.BREAKWATER else 0.91, &"tired")
		Step.SECOND_WAVE:
			_tide(true)
		Step.FOLDS:
			_enter(Step.RECOVER, _folds.rest, &"tired")
		Step.RECOVER:
			# The Enemy can lose its quarry to Burrow between activations. Keep the current one
			# running until the front clears the room.
			_enter(Step.WAIT, 0.0, &"idle")
		Step.WAIT:
			if not _waves.is_empty():
				return true
			return _end_cycle()
	return true


func _end_cycle() -> bool:
	_use.recovery_fraction = 0.0
	_use.running_pose = &"walk"
	_marks.clear()
	_marks.finish()
	return false


func cut_short() -> void:
	_silence_warnings()
	_end_cycle()
	_waves.clear()
	_marks.hide()


func _exit_tree() -> void:
	if _made:
		_silence_warnings()


# Only one Boss warns in a Level. Let the sound of any strike already landed play out.
func _silence_warnings() -> void:
	for warning: AudioStream in [track_sound, lock_sound, swell_sound, fold_mark_sound]:
		Sounds.stop(warning)


func _strike(sound_to_play: AudioStream) -> void:
	Sounds.play(sound_to_play)
	character.standee.release(&"strike")


func _move(delta: float) -> void:
	var at := _flat(character.global_position)
	var side := 1.0 if at.x > _target.x else -1.0
	var destination := _target + Vector2(3.0 * side, 0.0)
	var speed := 1.7
	match pattern:
		Pattern.BREAKWATER:
			destination = ArenaFolds.FLOOR.get_center()
			speed = 3.2
		Pattern.HOOKJAW, Pattern.CRAB:
			if pattern == Pattern.HOOKJAW and _next_side != 0.0:
				side = _next_side
			destination = _target + Vector2(side * 4.2, sin(_cycle * 1.9) * 2.3)
			speed = 3.5
		Pattern.PRESS:
			destination = ArenaFolds.FLOOR.get_center() + Vector2(3.0, -0.5) * (1 if _cycle % 2 else -1)
			speed = 2.9
	destination = destination.clamp(Vector2(3.8, 3.0), Vector2(11.2, 15.0))
	var next := at.move_toward(destination, speed * delta)
	for index in _posts.size():
		var point := _positions[index]
		if next.distance_to(point) < 2.1:
			next = point + (next - point).normalized() * 2.1
	character.move_and_collide(_world(next - at))
	character.global_position.y = 0.0
	character.standee.face(_world(_target - at))


func _track(shot: int) -> void:
	_struck.clear()
	_previous_positions.clear()
	_shot = shot
	var seconds := 0.54 if shot == 1 else 0.39
	if pattern == Pattern.HOOKJAW:
		seconds = 0.81 if shot == 1 else 0.35
	_enter(Step.TRACK, seconds, &"wind_up")
	_aim()
	Sounds.play(track_sound)


func _aim() -> void:
	var at := _flat(character.global_position)
	var lead := 0.0
	if pattern == Pattern.CRAB:
		lead = 0.53 if _shot == 2 else (0.28 if _cycle > 1 else 0.0)
	elif _cycle > 2:
		lead = 0.64 + at.distance_to(_target) / _cable_speed()
	# Aim along the middle of a steady turn. A runner can still reverse after the lock.
	lead /= _use.speed_factor
	var ahead := _target + _velocity.rotated(_turn * lead * 0.5) * lead
	var predicted := ahead.clamp(ArenaFolds.FLOOR.position, ArenaFolds.FLOOR.end)
	_way = at.direction_to(predicted)
	if _way.is_zero_approx():
		_way = Vector2.DOWN
	character.standee.face(_world(_way))
	var floor := ArenaFolds.FLOOR
	var edge := Vector2(floor.end.x if _way.x > 0 else floor.position.x,
			floor.end.y if _way.y > 0 else floor.position.y)
	_reach = minf((edge.x - at.x) / _way.x if _way.x != 0.0 else INF,
			(edge.y - at.y) / _way.y if _way.y != 0.0 else INF)
	_snag = -1
	for i in _positions.size():
		var relative := _positions[i] - at
		var along := relative.dot(_way)
		if i != _spent and along > 1.0 and along < _reach and absf(relative.cross(_way)) < 0.65:
			_snag = i
			_reach = along


func _cable_speed() -> float:
	return 35.0 if pattern == Pattern.HOOKJAW else 72.0


func _half_width() -> float:
	return 0.5 if pattern == Pattern.HOOKJAW else 0.74


func _show_cable() -> void:
	var at := _flat(character.global_position)
	var end := at + _way * _reach
	var warning := _step == Step.TRACK or _step == Step.LOCK
	for i in _posts.size():
		_posts[i].scale.y = 0.15 if _spent == i and _step != Step.SNAG else 1.0
		if warning and _snag == i:
			_marks.ring(_positions[i], 0.65, 0.16, ArenaMarks.MINT)
	if warning:
		var side := _way.orthogonal() * _half_width()
		var fill := Color(ArenaMarks.RED, 0.5 if _step == Step.LOCK else 0.24)
		_marks.line(at, end, _half_width() * 2.0, fill)
		_marks.border(at + side, end + side, ArenaMarks.RED)
		_marks.border(at - side, end - side, ArenaMarks.RED)
		for index in floori(_reach):
			_marks.arrow(at + _way * (index + fmod(_age * 3.0, 1.0)), _way, ArenaMarks.CREAM)
		if _snag >= 0:
			_marks.line(end, end + _way * 3.0, _half_width() * 2.0, Color(ArenaMarks.MINT, 0.5))
		if pattern == Pattern.CRAB:
			_marks.disc(at, CORE, fill)
			_marks.ring(at, CORE, 0.1, ArenaMarks.RED)
		if _step == Step.LOCK:
			_marks.label(at, "Post!" if _snag >= 0 else "Locked", ArenaMarks.CREAM, 3.1)
	elif _step == Step.FIRE or _step == Step.SNAG:
		var tip := at + _way * _tip
		_marks.line(at, tip, 0.23, ArenaMarks.INK)
		_marks.line(at, tip, 0.12, ArenaMarks.GOLD)
		if _step == Step.FIRE and _previous_tip < _tip:
			var side := _way.orthogonal() * _half_width()
			_marks.border(tip - side, tip + side, ArenaMarks.RED)
		_marks.arrow(tip, _way, ArenaMarks.CREAM)


func _tide(second: bool) -> void:
	_second_wave = second
	var side := 1.0 if (_cycle + int(second)) % 2 == 0 else -1.0
	var phase := _phase if pattern == Pattern.CRAB else 0
	var wave := ArenaWave.new(_flat(character.global_position), _target, _velocity, phase, side, second)
	_waves.append(wave)
	_enter(Step.SWELL, wave.warning + (1.74 if pattern == Pattern.BREAKWATER and second else 0.0), &"wind_up")
	Sounds.play(swell_sound)


func _check_strikes(victim: Character) -> void:
	var id := victim.get_instance_id()
	var point := _flat(victim.global_position)
	for wave in _waves:
		if wave.hits(id, point) and not victim.is_underground:
			_land(victim, 38.0 / CRAB_DAMAGE if pattern == Pattern.CRAB else 1.0)
	if _step == Step.FIRE or (_step == Step.LOCK and _age >= _duration):
		_check_cable(victim, point - _flat(character.global_position))
	if victim.is_underground:
		return
	if floodgate and _extra.hits(id, point, _extra_age):
		_land(victim, 22.0 / CRAB_DAMAGE)
	if _step == Step.FOLDS and _folds.hits(id, point, _age):
		var extra := 0.0
		if pattern == Pattern.PRESS:
			extra = 6.0 if _phase == 3 else (2.0 if _phase == 2 else 0.0)
		_land(victim, 1.0 + extra / PRESS_DAMAGE)


func _check_cable(victim: Character, relative: Vector2) -> void:
	var id := victim.get_instance_id()
	var previous: Vector2 = _previous_positions.get(id, relative)
	_previous_positions[id] = relative
	if victim.is_underground or id in _struck:
		return
	if _step == Step.LOCK and pattern == Pattern.CRAB and relative.length() < CORE:
		_struck[id] = true
		_land(victim, 38.0 / CRAB_DAMAGE)
	elif _step == Step.FIRE and _tip_hits(previous, relative):
		_struck[id] = true
		_land(victim, 32.0 / CRAB_DAMAGE if pattern == Pattern.CRAB and _shot == 2 else 1.0)


# The tip and the fox move in the same step. Test the lane at the instant
# their distances along the shot agree, even on a diagonal sidestep.
func _tip_hits(previous: Vector2, current: Vector2) -> bool:
	var before := previous.dot(_way) - _previous_tip
	var after := current.dot(_way) - _tip
	if _previous_tip >= _tip or before < 0.0 or after >= 0.0:
		return false
	var crossing := previous.lerp(current, before / (before - after))
	return absf(crossing.cross(_way)) < _half_width()


func _land(victim: Character, factor: float) -> void:
	var values := _made.numbers.duplicate()
	values[DAMAGE] *= factor
	var hit := _hit(Snapshot.of(_made.tags, values, []), false)
	var direction := character.global_position.direction_to(victim.global_position)
	hit.land({victim.hurtbox: direction})


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


static func _world(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)
