class_name StatList
extends VBoxContainer
## The eight Stats in the Gear comparison. Use the Satchel's rules for the current and resulting values.

var _changes: Array[String] = []


func show_stats(satchel: Satchel, area: GearPiece.Area, instead: Gear) -> void:
	var worn: Array[Gear] = []
	for place: GearPiece.Area in GearPiece.Area.values():
		var gear := instead if place == area else satchel.worn(place)
		if gear:
			worn.append(gear)
	_changes.clear()
	for id: Stat.Id in Stat.Id.values():
		var now := satchel.stat(id)
		var then := satchel.stat_with(id, worn)
		var change := roundi(then - now)
		var words := "%s  %s" % [Stat.WORDS[id].capitalize(), Stat.value_line(id, now)]
		var role := &"post_ink"
		_changes.append("%+d" % change if change else "")
		if change:
			var better := (change > 0) != (id == Stat.Id.COOLDOWN)
			var delta := "%+d%s" % [change, "" if id in Stat.POINTS else "%"]
			words += " → %s (%s)" % [Stat.value_line(id, then), delta]
			role = &"post_green" if better else &"post_red"
		var line := get_child(id + 1) as Label
		line.text = words
		line.add_theme_color_override(&"font_color", line.get_theme_color(role, &"Sticker"))


func change_line(id: Stat.Id) -> String:
	return _changes[id]
