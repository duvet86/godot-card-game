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


## What infusing does, as the end of a sentence.
static func infusing() -> String:
	return "for %d spark, its next attack does %d more damage and you swap this card for a new one. You can't undo it." % [
			MatchState.INFUSE_COST, MatchState.INFUSE_DAMAGE]


## Whether giving this card up is the only thing it can be used for.
static func only_infuses(hand: int, actions: Array[Dictionary]) -> bool:
	var uses := actions.filter(func(a: Dictionary) -> bool: return a.get("hand", -1) == hand)
	return not uses.is_empty() and uses.all(func(a: Dictionary) -> bool: return a.type == "infuse")


## Why a card can't be used now: [badge, full sentence].
static func blocked_by(state: MatchState, card: CardData) -> PackedStringArray:
	var me := state.players[0]
	if card.evolves_from:
		var base := Cards.find(card.evolves_from).name
		var waiting := me.lanes.filter(func(k: Kith) -> bool: return k != null and k.card.id == card.evolves_from)
		if waiting.is_empty():
			return ["Needs " + base, "%s evolves from %s, so get a %s into a lane first." % [card.name, base, base]]
		if waiting.all(func(k: Kith) -> bool: return k.played_turn == state.turn or k.evolved_turn == state.turn):
			return ["Next turn", "Your %s can evolve from next turn." % base]
	if card.cost > me.spark:
		return ["Costs %d" % card.cost, "%s costs %d spark and you have %d. Spark refills every turn." % [card.name, card.cost, me.spark]]
	if card.kind == CardData.Kind.TRAP:
		return ["Lanes set", "Each lane can hold one trap, and yours are all set."]
	if card.form == 1:
		return ["Lanes full", "Your three lanes are full."]
	return ["No use yet", "Nothing for %s to do right now. %s" % [card.name, card.text]]


## What Guard or Move ("shift") costs and does for the player's creature, or why it can't be used
## now: [short note, full sentence].
static func order_note(state: MatchState, lane: int, type: String) -> PackedStringArray:
	var me := state.players[0]
	var kith := me.lanes[lane]
	var who := kith.card.name
	if type == "shift":
		if me.shifted:
			return ["Used this turn", "You've already moved a creature this turn. You can move one again next turn."]
		if kith.rooted:
			return ["Rooted", "%s is rooted, so it can't move or attack this turn." % who]
		var beside := [lane - 1, lane + 1].filter(func(to: int) -> bool: return to >= 0 and to < MatchState.LANES)
		if beside.all(func(to: int) -> bool: return me.lanes[to] != null and me.lanes[to].rooted):
			return ["Blocked", "%s has nowhere to go: the creature beside it is rooted." % who]
		return ["Free, once a turn", "Move: %s goes to a glowing lane beside it, or swaps with the creature there. It's free, and doesn't use its attack." % who]
	if kith.guarding:
		return ["Guarding now", "%s is guarding until your next turn: it takes half damage, and you lose no health if it's knocked out." % who]
	if kith.rooted:
		return ["Rooted", "%s is rooted, so it can't guard this turn." % who]
	if kith.played_turn == state.turn:
		return ["New this turn", "%s has just arrived. It can attack or guard from next turn." % who]
	if kith.attacked_turn == state.turn:
		return ["Already attacked", "%s has already attacked, and guarding takes the place of an attack." % who]
	return ["Uses its attack", "Guard: %s won't attack this turn. Until your next turn it takes half damage, and you lose no health if it's knocked out." % who]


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
	if can.call("infuse") and "attack" in learned and actions.any(func(a: Dictionary) -> bool: return a.type == "infuse" and only_infuses(a.hand, actions)):
		return {id = "infuse", text = "A card marked Infuse has no other use now. Drag it onto a creature to swap it for a new card. For %d spark, that creature's next attack does %d more damage." % [
				MatchState.INFUSE_COST, MatchState.INFUSE_DAMAGE]}
	if can.call("guard") and "attack" in learned:
		return {id = "guard", text = "A creature in danger? Press Guard under its attacks. It gives up its attack and takes half damage until your next turn."}
	if can.call("shift") and "attack" in learned:
		return {id = "shift", text = "Once a turn, you can move a creature to the lane beside it. Drag it there, or press Move and choose a lane."}
	if can.call("charm"):
		return {id = "charm", text = "Cream cards are charms: one-off tricks. Drag one onto its target to use it."}
	if can.call("end") and not actions.any(func(a: Dictionary) -> bool: return a.type == "attack"):
		return {id = "end", text = "New creatures attack from your next turn. When you're done, press End turn."}
	return {}


# ---------- Tips for the details panel, about one card or creature ----------

## What the player can do right now with a card in their hand, or why they can't use it.
static func about_card(state: MatchState, hand: int) -> String:
	if state.active != 0 or state.winner != -1:
		return ""
	var card := Cards.find(state.players[0].hand[hand])
	var actions := state.legal_actions()
	var uses := actions.filter(func(a: Dictionary) -> bool: return a.get("hand", -1) == hand)
	var blocked := blocked_by(state, card)
	# The panel already shows what the card does.
	var reason := blocked[1].trim_suffix(" " + card.text)
	if uses.is_empty():
		return reason
	if only_infuses(hand, actions):
		return "%s Or infuse a creature with it: %s" % [reason, infusing()]
	if card.kind == CardData.Kind.TRAP:
		return "Drag it into one of your lanes. It springs when your rival attacks there."
	if card.kind == CardData.Kind.CHARM:
		match card.target:
			CardData.Target.ALLY: return "Drag it onto one of your creatures."
			CardData.Target.ENEMY: return "Drag it onto one of your rival's creatures."
		return "Drag it above your hand to use it."
	if card.evolves_from:
		return "Drag it onto your %s to evolve it. It keeps any damage it has taken." % Cards.find(card.evolves_from).name
	for action in uses:
		var foe := state.players[1].lanes[action.lane]
		if action.type == "play" and foe and CardData.BEATS[card.element] == foe.card.element:
			return "Drag it into the lane facing %s, which it's strong against. It can attack from next turn." % foe.card.name
	return "Drag it into an empty lane. It can attack from next turn."


## What matters about a creature in a lane right now.
static func about_creature(state: MatchState, side: int, lane: int) -> String:
	var kith := state.players[side].lanes[lane]
	var foe := state.players[1 - side].lanes[lane]
	var parts: PackedStringArray = []
	if side == 0 and state.active == 0:
		for i in state.players[0].hand.size():
			var card := Cards.find(state.players[0].hand[i])
			if card.evolves_from == kith.card.id:
				if state.legal_actions().has({type = "evolve", hand = i, lane = lane}):
					parts.append("You can evolve it into %s now." % card.name)
				else:
					parts.append("You have %s in your hand to evolve it into." % card.name)
				break
		if kith.played_turn == state.turn:
			parts.append("It can attack from next turn.")
	if foe:
		var whose := "your " if side == 1 else ""
		if CardData.BEATS[kith.card.element] == foe.card.element:
			parts.append("It does %d extra damage to %s%s." % [MatchState.ELEMENT_BONUS, whose, foe.card.name])
		elif CardData.BEATS[foe.card.element] == kith.card.element:
			parts.append("It takes %d extra damage from %s%s." % [MatchState.ELEMENT_BONUS, whose, foe.card.name])
	if not kith.guarding:
		parts.append("If it's knocked out, %s %d health." % ["you lose" if side == 0 else "your rival loses", kith.card.form])
	return " ".join(parts)
