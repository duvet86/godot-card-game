class_name Rival
extends RefCounted
## The computer player. It tries each legal action on a copy of the match, scores the
## result and takes the best. It never looks at your hand, your deck or what your traps are.


static func choose(m: MatchState, relaxed := false) -> Dictionary:
	var side := m.active
	var hidden := m.players[1 - side].traps
	var bare := m.copy()
	bare.history.clear()
	bare.players[1 - side].traps = ["", "", ""]
	var now := _score(bare, side)

	var options: Array[Dictionary] = []
	var best := {}
	var best_gain := 0.05
	for action in m.legal_actions():
		if action.type == "end":
			continue
		var after := bare.copy()
		after.apply(action)
		var gain := _score(after, side) - now
		# A face-down card makes attacking in that lane a little less tempting.
		if action.type == "attack" and hidden[action.lane] != "":
			gain -= 1.2
		if gain > 0.05:
			options.append(action)
		if gain > best_gain:
			best_gain = gain
			best = action
	if options.is_empty():
		return {type = "end"}
	# The relaxed rival often picks something reasonable instead of the best.
	if relaxed and randf() < 0.5:
		return options.pick_random()
	return best


static func _score(m: MatchState, side: int) -> float:
	if m.winner != -1:
		return 1000.0 if m.winner == side else -1000.0
	var me := m.players[side]
	var foe := m.players[1 - side]
	var total := (me.health - foe.health) * 2 + me.hand.size() * 1.2 + me.spark * 0.1
	for i in MatchState.LANES:
		var mine := me.lanes[i]
		var theirs := foe.lanes[i]
		if me.traps[i] != "":
			total += 2.6 if mine else 2.4
		if mine:
			total += _creature_value(mine) + _guard_value(mine, theirs)
		if theirs:
			total -= _creature_value(theirs)
		total += _lane_value(mine, theirs) - _lane_value(theirs, mine)
	return total


static func _creature_value(k: Kith) -> float:
	var strongest := 0
	for move in k.card.moves:
		strongest = maxi(strongest, move.damage)
	return 2 + k.health_left() + k.shield * 0.8 + strongest * 1.5 + k.card.form \
			- k.burn * 1.2 - (2.5 if k.rooted else 0.0)


## Values open lanes and good element match-ups.
static func _lane_value(mine: Kith, theirs: Kith) -> float:
	if mine == null:
		return 0.0
	if theirs == null or CardData.BEATS[mine.card.element] == theirs.card.element:
		return 1.5
	return 0.0


## Guarding is worth more when the creature opposite could knock this one out.
static func _guard_value(mine: Kith, theirs: Kith) -> float:
	if not mine.guarding or theirs == null or theirs.rooted:
		return 0.0
	var open := mine.copy()
	open.guarding = false
	var worst := 0
	for i in theirs.card.moves.size():
		worst = maxi(worst, MatchState.attack_damage(theirs, i, open))
	var life := mine.health_left() + mine.shield
	return 3 + mine.card.form * 1.5 if worst >= life and ceili(worst / 2.0) < life else 0.4
