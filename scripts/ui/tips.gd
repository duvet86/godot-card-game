class_name Tips
extends RefCounted
## Tips for new players. Each one stops appearing once they have done that thing.

## Effects with a tip of their own, named after their field on MoveData.
const EFFECTS := ["stoke", "tend", "ram", "drift", "ebb"]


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


## Call before the player attacks: they now know the effects that make a difference to it.
static func learn_attack(state: MatchState, action: Dictionary) -> void:
	for effect: String in EFFECTS:
		if _matters(state, action, effect):
			learn(effect)


## Whether an attack has this effect and it would do something at the moment.
static func _matters(state: MatchState, action: Dictionary, effect: String) -> bool:
	var me := state.players[state.active]
	var kith := me.lanes[action.lane]
	var foe := state.players[1 - state.active].lanes[action.lane]
	if not kith.card.moves[action.move].get(effect):
		return false
	match effect:
		"stoke": return foe != null and foe.burn > 0
		"tend": return me.lanes.any(func(k: Kith) -> bool: return k != null and k.damage > 0)
		"ram": return kith.shield > 0
	return true


## A tip about an attack that has an effect the player hasn't used yet, or {}.
static func effect_tip(state: MatchState, actions: Array[Dictionary], learned: Array) -> Dictionary:
	for effect: String in EFFECTS:
		if effect in learned:
			continue
		for action in actions:
			if action.type != "attack" or not _matters(state, action, effect):
				continue
			var kith := state.players[state.active].lanes[action.lane]
			var move := kith.card.moves[action.move]
			var text := ""
			match effect:
				"stoke": text = "%s is burning, so use %s on it. Stoke adds %d damage against a burning creature." % [
						state.players[1 - state.active].lanes[action.lane].card.name, move.name, move.stoke]
				"tend": text = "%s has Tend: besides attacking, it heals all your creatures by %d." % [move.name, move.tend]
				"ram": text = "%s has Shield %d, and %s has Ram, which adds that Shield to its damage." % [
						kith.card.name, kith.shield, move.name]
				"drift": text = "%s has Drift: after it, you may change lanes once more this turn. Hit, then slip away." % move.name
				"ebb": text = "%s has Ebb: it leaves your rival %d less spark next turn." % [move.name, move.ebb]
			return {id = effect, text = text}
	return {}


## Whether this card can't do anything except infuse.
static func _stuck(hand: int, actions: Array[Dictionary]) -> bool:
	return not actions.any(func(a: Dictionary) -> bool: return a.get("hand", -1) == hand and a.type != "infuse")


## {id, text} for the most useful tip right now, or {}.
static func suggest(state: MatchState, actions: Array[Dictionary]) -> Dictionary:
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
	var effect := effect_tip(state, actions, learned)
	if effect:
		return effect
	if can.call("set") and "play" in learned:
		return {id = "set", text = "Slate-blue cards are traps. Drag one into a lane to set it face down. It springs when your rival attacks there."}
	if can.call("infuse") and "attack" in learned and actions.any(func(a: Dictionary) -> bool: return a.type == "infuse" and _stuck(a.hand, actions)):
		return {id = "infuse", text = "A card marked Infuse has no other use now. Drag it onto a creature: for 1 spark, its next attack does %d more damage." % MatchState.INFUSE_DAMAGE}
	if can.call("guard") and "attack" in learned:
		return {id = "guard", text = "A creature in danger? Press Guard instead of attacking. It takes half damage until your next turn."}
	if can.call("shift") and "attack" in learned:
		return {id = "shift", text = "Once a turn, you can move a creature to the lane beside it. Drag it there, or press Move and choose a lane."}
	if can.call("charm"):
		return {id = "charm", text = "Cream cards are charms: one-off tricks. Drag one onto its target to use it."}
	if can.call("end") and not actions.any(func(a: Dictionary) -> bool: return a.type == "attack"):
		return {id = "end", text = "New creatures attack from your next turn. When you're done, press End turn."}
	return {}
