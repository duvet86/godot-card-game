class_name Rival
extends RefCounted
## The computer player. It tries each legal action on a copy of the match, scores the
## result and takes the best. It never looks at your hand, your deck or what your traps are.
## The Hard rival does the same with whole sequences of actions.

## In the order of the menu on the home screen.
enum Level { RELAXED, SHARP, HARD }

const LEVEL_NAMES: Array[String] = ["Relaxed", "Sharp", "Hard"]

## How many sequences Hard keeps at each step, and how many actions ahead it looks.
const PLANS_KEPT := 5
const PLAN_LENGTH := 6
const TRAP_RISK := 1.2
## What it's worth to leave the other side a spark short.
const EBB_VALUE := 1.2
## What a power is worth on a creature, apart from what its health adds.
const POWER_VALUE := 1.5
## What each point of extra damage is worth while it waits for the next attack.
const BOOST_VALUE := 0.7
## What Hard thinks an unseen card, and an evolution ready for one of its creatures, are worth.
const CARD_VALUE := 1.2
const EVOLUTION_VALUE := 2.0
## How much Hard minds the damage you could do in reply.
const REPLY_WEIGHT := 0.6


static func choose(m: MatchState, level := Level.SHARP) -> Dictionary:
	if level == Level.HARD:
		return _plan(m)
	var side := m.active
	var hidden := m.players[1 - side].traps
	var bare := m.copy()
	bare.history.clear()
	bare.players[1 - side].traps = ["", "", ""]
	var now := _score(bare, side)

	var options: Array[Dictionary] = []
	var best := {}
	var best_gain := 0.05
	for action in _worth_trying(m):
		var after := bare.copy()
		after.apply(action)
		var gain := _score(after, side) - now
		if action.type == "infuse":
			gain = maxf(gain, _best_attack(after, action.lane, side) - now) - _spare_cost(m.players[side], action.hand)
		# A face-down card makes attacking in that lane a little less tempting.
		if action.type == "attack" and hidden[action.lane] != "":
			gain -= TRAP_RISK
		if gain > 0.05:
			options.append(action)
		if gain > best_gain:
			best_gain = gain
			best = action
	if options.is_empty():
		return {type = "end"}
	# The relaxed rival often picks something reasonable instead of the best.
	if level == Level.RELAXED and randf() < 0.5:
		return options.pick_random()
	return best


## Every legal action, except ending the turn and infusing with any but the least useful card.
static func _worth_trying(m: MatchState) -> Array[Dictionary]:
	var me := m.players[m.active]
	var actions := m.legal_actions()
	var spare := -1
	for action in actions:
		if action.type == "infuse" and (spare == -1 or _spare_cost(me, action.hand) < _spare_cost(me, spare)):
			spare = action.hand
	return actions.filter(func(a: Dictionary) -> bool:
		return a.type != "end" and (a.type != "infuse" or a.hand == spare))


## How much would be lost by giving up this creature card. 0 if it's stuck in the hand for good.
static func _spare_cost(me: PlayerState, index: int) -> float:
	var card := Cards.find(me.hand[index])
	if card.form == 1:
		if me.lanes.has(null):
			return 3.0
		return 0.5 if me.hand.any(func(id: String) -> bool: return Cards.find(id).evolves_from == card.id) else 0.0
	if me.lanes.any(func(k: Kith) -> bool: return k != null and k.card.id == card.evolves_from):
		return 3.0
	if me.hand.has(card.evolves_from):
		return 1.0
	# It knows what it put in its own deck, though not in what order.
	return 0.8 if me.deck.has(card.evolves_from) else 0.0


## The best score after attacking from this lane.
static func _best_attack(m: MatchState, lane: int, side: int) -> float:
	var best := -INF
	for action in m.legal_actions():
		if action.type == "attack" and action.lane == lane:
			var after := m.copy()
			after.apply(action)
			best = maxf(best, _score(after, side))
	return best


static func _score(m: MatchState, side: int) -> float:
	if m.winner != -1:
		return 1000.0 if m.winner == side else -1000.0
	var me := m.players[side]
	var foe := m.players[1 - side]
	var total := (me.health - foe.health) * 2 + me.hand.size() * 1.2 + me.spark * 0.1 \
			+ (foe.ebbed - me.ebbed) * EBB_VALUE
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
			+ k.boost * BOOST_VALUE + (POWER_VALUE + k.health_left() * 0.2 if k.power else 0.0) \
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


# ---------- Hard ----------

## Finds the best sequence of actions for the rest of the turn and returns its first one.
## It is called again after every action, so it can change its mind when something happens.
static func _plan(m: MatchState) -> Dictionary:
	var side := m.active
	var start := m.copy()
	start.history.clear()
	var foe := start.players[1 - side]
	var trapped: Array[bool] = []
	for lane in MatchState.LANES:
		trapped.append(foe.traps[lane] != "")
	foe.traps = ["", "", ""]
	foe.hand.clear()

	var best := {}
	var best_value := _plan_value(start, side) + 0.05
	# Each plan is {state, first action, trapped lanes not yet attacked, bonus}.
	var plans: Array[Dictionary] = [{state = start, first = {}, trapped = trapped, bonus = 0.0}]
	var seen := {}
	for step in PLAN_LENGTH:
		var longer: Array[Dictionary] = []
		for plan in plans:
			var before: MatchState = plan.state
			for action in _worth_trying(before):
				var after := before.copy()
				after.apply(action)
				var next := {state = after, first = plan.first if plan.first else action,
						trapped = plan.trapped, bonus = plan.bonus}
				if action.type == "attack" and plan.trapped[action.lane]:
					next.trapped = plan.trapped.duplicate()
					next.trapped[action.lane] = false
					next.bonus -= TRAP_RISK
				if action.type == "infuse":
					next.bonus -= _spare_cost(before.players[side], action.hand)
				var drew := _forget_drawn_cards(before, after, action, side)
				next.bonus += drew * CARD_VALUE
				next.value = _plan_value(after, side) + next.bonus
				if next.value > best_value:
					best_value = next.value
					best = next.first
				# It can't plan with cards it hasn't seen, so a draw ends the plan. Infusing doesn't,
				# because the point of it is the attack that follows.
				if after.winner != -1 or (drew > 0 and action.type != "infuse"):
					continue
				# The same actions in another order usually lead to the same place.
				var place := _describe(after, side)
				if not seen.has(place):
					seen[place] = true
					longer.append(next)
		if longer.is_empty():
			break
		longer.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.value > b.value)
		plans = longer.slice(0, PLANS_KEPT)
	return best if best else {type = "end"}


## Takes cards just drawn back out of the hand, so the plan can't use what they are.
## Returns how many there were. Fetching a chosen card isn't a draw.
static func _forget_drawn_cards(before: MatchState, after: MatchState, action: Dictionary, side: int) -> int:
	var hand := before.players[side].hand
	if action.type == "charm" and Cards.find(hand[action.hand]).effect == CardData.Effect.FETCH:
		return 0
	var kept := hand.size() - (1 if action.has("hand") else 0)
	var drew := after.players[side].hand.size() - kept
	after.players[side].hand.resize(kept)
	return drew


static func _describe(m: MatchState, side: int) -> String:
	var me := m.players[side]
	var hand := me.hand.duplicate()
	hand.sort()
	var parts := [me.spark, me.shifted, me.infused, hand, me.traps, m.players[1 - side].health, m.players[1 - side].ebbed]
	for p in m.players:
		for k in p.lanes:
			parts.append([k.uid, k.card.id, k.damage, k.shield, k.burn, k.rooted, k.guarding, k.power, k.boost, k.attacked_turn] if k else [])
	return str(parts)


## How good the match looks if the turn ended here.
static func _plan_value(m: MatchState, side: int) -> float:
	var total := _score(m, side)
	if m.winner != -1:
		return total
	var me := m.players[side]
	var foe := m.players[1 - side]
	for lane in MatchState.LANES:
		var mine := me.lanes[lane]
		if mine == null:
			continue
		# The reply below measures what guarding is worth.
		total -= _guard_value(mine, foe.lanes[lane])
		if me.hand.any(func(id: String) -> bool: return Cards.find(id).evolves_from == mine.card.id):
			total += EVOLUTION_VALUE
	return total - _worst_reply(me, foe) * REPLY_WEIGHT


## The most harm the creatures now facing `me` could do next turn with the spark they'll have.
static func _worst_reply(me: PlayerState, foe: PlayerState) -> float:
	# Best {harm, health lost} for each amount of spark spent so far.
	var totals: Dictionary[int, Vector2] = {0: Vector2.ZERO}
	var spark := mini(MatchState.MAX_SPARK, foe.spark_cap + 1) - foe.ebbed
	for lane in MatchState.LANES:
		var attacker := foe.lanes[lane]
		if attacker == null or attacker.rooted:
			continue
		var updated := totals.duplicate()
		for i in attacker.card.moves.size():
			var harm := _harm(attacker, i, me.lanes[lane])
			for spent: int in totals:
				var cost := spent + attacker.card.moves[i].cost
				var sum := totals[spent] + harm
				if cost <= spark and (not updated.has(cost) or sum.x > updated[cost].x):
					updated[cost] = sum
		totals = updated
	var worst := 0.0
	for sum: Vector2 in totals.values():
		worst = maxf(worst, sum.x + (100.0 if sum.y >= me.health else 0.0))
	return worst


## What one attack would cost its target's owner: (harm as a score, health lost).
static func _harm(attacker: Kith, move: int, target: Kith) -> Vector2:
	var damage := MatchState.attack_damage(attacker, move, target)
	if target == null:
		return Vector2(damage * 2.0, damage)
	var hurt := maxi(0, damage - target.shield)
	if hurt < target.health_left():
		return Vector2(hurt, 0)
	var lost := 0 if target.guarding else target.card.form
	return Vector2(_creature_value(target) + lost * 2.0, lost)
