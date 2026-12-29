class_name Tips
extends RefCounted
## Tips for new players. Each one stops appearing once they have done that thing.


static func enabled() -> bool:
	return Save.setting("tips", true)


## Turning tips back on starts them again from the beginning.
static func set_enabled(on: bool) -> void:
	Save.set_setting("tips", on)
	if on:
		Save.set_setting("learned", [])


static func learn(action_type: String) -> void:
	var learned: Array = Save.setting("learned", [])
	if action_type not in learned:
		Save.set_setting("learned", learned + [action_type])


## {id, text} for the most useful tip right now, or {}.
static func suggest(actions: Array[Dictionary]) -> Dictionary:
	if not enabled():
		return {}
	var learned: Array = Save.setting("learned", [])
	var can := func(type: String) -> bool:
		return type not in learned and actions.any(func(a: Dictionary) -> bool: return a.type == type)
	if can.call("evolve"):
		return {id = "evolve", text = "You can evolve! Drag the bright card onto its earlier form. It keeps its place and can still attack."}
	if can.call("attack"):
		return {id = "attack", text = "Time to attack. Click a white move on your creature. The circle is its spark cost; the big number is its damage."}
	if can.call("play"):
		return {id = "play", text = "Drag a bright card into one of your lanes, or click the card and then the lane."}
	if can.call("set") and "play" in learned:
		return {id = "set", text = "Slate-blue cards are traps. Drag one into a lane to set it face down. It springs when your rival attacks there."}
	if can.call("guard") and "attack" in learned:
		return {id = "guard", text = "A creature in danger? Press Guard instead of attacking. It takes half damage until your next turn."}
	if can.call("shift") and "attack" in learned:
		return {id = "shift", text = "Once a turn, you can move a creature to the lane beside it. Drag it there, or press Move and choose a lane."}
	if can.call("charm"):
		return {id = "charm", text = "Cream cards are charms: one-off tricks. Drag one onto its target to use it."}
	if can.call("end") and not actions.any(func(a: Dictionary) -> bool: return a.type == "attack"):
		return {id = "end", text = "New creatures attack from your next turn. When you're done, press End turn."}
	return {}
