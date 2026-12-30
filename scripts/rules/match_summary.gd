class_name MatchSummary
extends RefCounted
## Adds up a match as it's played, for the result screen. It only watches, so the match knows
## nothing about it, and the rival doesn't copy it while thinking.

## Per side: damage dealt to creatures and straight to health, knockouts, traps sprung.
var damage: Array[int] = [0, 0]
var knockouts: Array[int] = [0, 0]
var traps: Array[int] = [0, 0]
## When the side now ahead on health took the lead: {side, turn, text, health}.
## Once the match is over, that's the winner. Empty while health is level.
var turning := {}

## By Kith.uid: {side, card, damage, knockouts}.
var _creatures: Dictionary[int, Dictionary] = {}
## Kith.uid of a burning creature to the uid of whoever set it alight, or 0 for a trap.
var _burned_by: Dictionary[int, int] = {}


## Call after every action, while its events are still there. `said` is how many lines the
## history had before it.
func note(state: MatchState, said: int) -> void:
	for side in 2:
		for kith in state.players[side].lanes:
			if kith:
				_creature(kith.uid, side).card = kith.card.id
	var attacker := 0
	for e in state.events:
		match e.type:
			"attack":
				attacker = e.uid
				_creature(e.uid, e.side).card = e.card
			"burn": _burned_by[e.uid] = e.by
			"trap": traps[e.side] += 1
			"hit":
				# Whatever hurts a creature always comes from the other side.
				damage[1 - e.side] += e.amount
				_credit(attacker, e, "damage", e.amount)
			"ko":
				knockouts[1 - e.side] += 1
				_credit(attacker, e, "knockouts", 1)
			"health":
				if e.direct:
					damage[1 - e.side] += e.amount
					_creatures[attacker].damage += e.amount
	_note_lead(state, said)


## The creature on this side that did the most: {card, damage, knockouts}, or {} if none did any.
func best(side: int) -> Dictionary:
	var top := {}
	for each: Dictionary in _creatures.values():
		if each.side != side or each.damage == 0:
			continue
		if top.is_empty() or each.damage > top.damage \
				or (each.damage == top.damage and each.knockouts > top.knockouts):
			top = each
	return {card = top.card, damage = top.damage, knockouts = top.knockouts} if top else {}


func _creature(uid: int, side: int) -> Dictionary:
	return _creatures.get_or_add(uid, {side = side, card = "", damage = 0, knockouts = 0})


## Gives a creature its share. Damage from traps, thorns and charms belongs to nobody.
func _credit(attacker: int, e: Dictionary, what: String, amount: int) -> void:
	var by := attacker
	if e.cause == "burn":
		by = _burned_by.get(e.uid, 0)
	elif e.cause in ["trap", "thorns"]:
		by = 0
	if by:
		_creatures[by][what] += amount


func _note_lead(state: MatchState, said: int) -> void:
	var health := [state.players[0].health, state.players[1].health]
	if health[0] == health[1]:
		turning = {}
		return
	var side := 0 if health[0] > health[1] else 1
	if turning and turning.side == side:
		return
	var lines: PackedStringArray = []
	for entry in state.history.slice(said):
		if not entry.text.ends_with("won the match."):
			lines.append(entry.text)
	var turn: int = state.history[said].turn if said < state.history.size() else state.turn
	turning = {side = side, turn = turn, text = "\n".join(lines), health = health}
