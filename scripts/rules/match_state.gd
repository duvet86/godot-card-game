class_name MatchState
extends RefCounted
## The rules of the game, with no scenes or nodes involved, so it can run in tests.
##
## An action is a Dictionary with a "type" and whichever of these it needs:
##   play / evolve / set  {hand, lane}      charm  {hand, lane} or {hand}
##   infuse {hand, lane}: swaps a creature card for a new one and strengthens a creature's next attack
##   attack {lane, move}  guard {lane}      shift  {lane, to}      end {}
## Ask legal_actions() what is allowed, then pass one to apply().

const START_HEALTH := 16
const LANES := 3
const OPENING_HAND := 5
const HAND_LIMIT := 9
const START_SPARK := 2
const MAX_SPARK := 8
const ELEMENT_BONUS := 2
const INFUSE_COST := 1
const INFUSE_DAMAGE := 2
const FANGS_DAMAGE := 1
const THORNS_DAMAGE := 2
const BRAND_BURN := 2
const REGROW_HEAL := 2

var turn := 0
var active := 0
## 0 or 1 once somebody has won, -1 until then.
var winner := -1
var players: Array[PlayerState] = []
## {turn, side, text} for each thing that has happened.
var history: Array[Dictionary] = []
## What the last action caused, for animation and sound. Whoever shows them clears them.
var events: Array[Dictionary] = []

var _next_uid := 1
var _rng := 0


static func create(decks: Array[DeckData], random_seed: int, first := 0) -> MatchState:
	var m := MatchState.new()
	m._rng = random_seed & 0xffffffff
	m.active = first
	for i in 2:
		assert(decks[i].problems().is_empty(), "Deck %d can't be played" % (i + 1))
		var p := PlayerState.new()
		p.name = ["You", "Rival"][i]
		p.health = START_HEALTH
		p.spark_cap = START_SPARK - 1
		p.deck = decks[i].card_list()
		m.players.append(p)
	for i in 2:
		var p := m.players[i]
		var size := OPENING_HAND + (0 if i == first else 1)
		# Reshuffle until the opening hand has something playable.
		while true:
			m._shuffle(p.deck)
			if p.deck.slice(-size).any(func(id: String) -> bool: return Cards.find(id).form == 1):
				break
		p.hand = p.deck.slice(-size)
		p.deck.resize(p.deck.size() - size)
	m._start_turn()
	return m


func copy() -> MatchState:
	var m := MatchState.new()
	m.turn = turn
	m.active = active
	m.winner = winner
	m._next_uid = _next_uid
	m._rng = _rng
	m.history = history.duplicate()
	for p in players:
		m.players.append(p.copy())
	return m


## A number that differs if anything about the match does, apart from the wording of its history.
## Tells whether a saved match still plays out the same way.
func fingerprint() -> int:
	var parts := [turn, active, winner, _rng]
	for p in players:
		parts.append([p.health, p.spark, p.spark_cap, p.fatigue, p.shifted, p.infused, p.ebbed, p.deck, p.hand, p.discard, p.traps])
		for k in p.lanes:
			parts.append([k.card.id, k.forms, k.damage, k.shield, k.burn, k.rooted, k.rooted_until, k.guarding, k.power, k.boost,
					k.played_turn, k.evolved_turn, k.attacked_turn] if k else [])
	return str(parts).hash()


## Goes back to an earlier copy. Creature ids are never reused, so the board can't mix them up.
func restore(earlier: MatchState) -> void:
	turn = earlier.turn
	active = earlier.active
	winner = earlier.winner
	players = earlier.players
	history = earlier.history
	_rng = earlier._rng
	events.clear()


## Damage `attacker` would do with a move. With nobody in the way, half of it (rounded up)
## reaches the other player's health.
static func attack_damage(attacker: Kith, move: int, defender: Kith) -> int:
	var base := attacker.card.moves[move].damage + attacker.boost
	if attacker.power == CardData.Effect.FANGS:
		base += FANGS_DAMAGE
	if attacker.card.moves[move].ram:
		base += attacker.shield
	if defender == null:
		return ceili(base / 2.0)
	if defender.burn > 0:
		base += attacker.card.moves[move].stoke
	if CardData.BEATS[attacker.card.element] == defender.card.element:
		base += ELEMENT_BONUS
	return ceili(base / 2.0) if defender.guarding else base


func legal_actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if winner != -1:
		return out
	var me := players[active]
	var foe := players[1 - active]

	for hand in me.hand.size():
		var card := Cards.find(me.hand[hand])
		if card.cost > me.spark:
			continue
		if card.kind == CardData.Kind.TRAP:
			for lane in LANES:
				if me.traps[lane] == "":
					out.append({type = "set", hand = hand, lane = lane})
		elif card.kind == CardData.Kind.CHARM:
			if card.target == CardData.Target.NONE:
				out.append({type = "charm", hand = hand})
				continue
			var lanes := me.lanes if card.target == CardData.Target.ALLY else foe.lanes
			for lane in LANES:
				if lanes[lane] and _charm_works(card, lanes[lane]):
					out.append({type = "charm", hand = hand, lane = lane})
		else:
			for lane in LANES:
				var k := me.lanes[lane]
				if card.form == 1 and k == null:
					out.append({type = "play", hand = hand, lane = lane})
				# One evolution per creature per turn, and never on the turn it arrived.
				elif card.form > 1 and k and k.card.id == card.evolves_from \
						and k.played_turn < turn and k.evolved_turn != turn:
					out.append({type = "evolve", hand = hand, lane = lane})
	if not me.infused and me.spark >= INFUSE_COST:
		for hand in me.hand.size():
			if Cards.find(me.hand[hand]).is_creature():
				for lane in LANES:
					if me.lanes[lane] and me.lanes[lane].boost == 0:
						out.append({type = "infuse", hand = hand, lane = lane})

	for lane in LANES:
		var k := me.lanes[lane]
		if k == null:
			continue
		if not me.shifted and not k.rooted:
			for to: int in [lane - 1, lane + 1]:
				if to >= 0 and to < LANES and not (me.lanes[to] and me.lanes[to].rooted):
					out.append({type = "shift", lane = lane, to = to})
		if k.played_turn < turn and not k.rooted and k.attacked_turn != turn:
			out.append({type = "guard", lane = lane})
			for i in k.card.moves.size():
				if k.card.moves[i].cost <= me.spark:
					out.append({type = "attack", lane = lane, move = i})
	out.append({type = "end"})
	return out


## Carries out an action. Returns false, changing nothing, if the rules don't allow it.
func apply(action: Dictionary) -> bool:
	if not legal_actions().has(action):
		push_error("Not allowed: %s" % action)
		return false
	var me := players[active]
	match action.type:
		"play":
			var card := _take_from_hand(action.hand)
			var k := Kith.new()
			k.uid = _next_uid
			k.card = card
			k.forms = [card.id]
			k.played_turn = turn
			_next_uid += 1
			me.lanes[action.lane] = k
			_say("%s played %s." % [me.name, card.name])
		"set":
			me.traps[action.lane] = _take_from_hand(action.hand).id
			_say("%s set a trap face down in lane %d." % [me.name, action.lane + 1])
		"evolve":
			var card := _take_from_hand(action.hand)
			var k := me.lanes[action.lane]
			_say("%s: %s evolved into %s." % [me.name, k.card.name, card.name])
			# Damage carries over; Burn and Root are shaken off.
			k.card = card
			k.forms.append(card.id)
			k.burn = 0
			k.rooted = false
			k.evolved_turn = turn
			events.append({type = "evolve", side = active, lane = action.lane, card = card.id})
		"charm":
			_use_charm(_take_from_hand(action.hand), action.get("lane", -1))
		"infuse":
			var id: String = me.hand.pop_at(action.hand)
			var k := me.lanes[action.lane]
			me.discard.append(id)
			me.spark -= INFUSE_COST
			me.infused = true
			k.boost = INFUSE_DAMAGE
			_say("%s gave up %s to infuse %s." % [me.name, Cards.find(id).name, k.card.name])
			events.append({type = "infuse", side = active, lane = action.lane})
			# Never hurts a player whose deck has run out.
			if me.deck:
				_draw(active, 1)
		"shift":
			var k := me.lanes[action.lane]
			me.lanes[action.lane] = me.lanes[action.to]
			me.lanes[action.to] = k
			me.shifted = true
			_say("%s: %s changed lanes." % [me.name, k.card.name])
		"guard":
			# Uses up the attack. Until its owner's next turn it takes half damage,
			# and losing it costs no health.
			var k := me.lanes[action.lane]
			k.guarding = true
			k.attacked_turn = turn
			_say("%s: %s is guarding." % [me.name, k.card.name])
		"attack":
			_attack(action.lane, action.move)
		"end":
			_end_turn()
	return true


func _take_from_hand(index: int) -> CardData:
	var card := Cards.find(players[active].hand.pop_at(index))
	players[active].spark -= card.cost
	return card


func _charm_works(card: CardData, on: Kith) -> bool:
	if card.is_power():
		return on.power != card.effect
	match card.effect:
		CardData.Effect.HEAL: return on.damage > 0 or on.burn > 0 or on.rooted
		CardData.Effect.REFRESH: return on.attacked_turn == turn
		CardData.Effect.ROOT: return not on.rooted
		CardData.Effect.FETCH:
			return players[active].deck.any(
					func(id: String) -> bool: return Cards.find(id).evolves_from == on.card.id)
	return true


func _use_charm(card: CardData, lane: int) -> void:
	var me := players[active]
	me.discard.append(card.id)
	_say("%s used %s." % [me.name, card.name])
	events.append({type = "charm", side = active, card = card.id})
	var on: Kith = null
	if lane >= 0:
		on = players[active if card.target == CardData.Target.ALLY else 1 - active].lanes[lane]
	if card.is_power():
		on.power = card.effect
	match card.effect:
		CardData.Effect.HEAL:
			on.damage = maxi(0, on.damage - 5)
			on.burn = 0
			on.rooted = false
		CardData.Effect.SHIELD:
			on.shield += 4
		CardData.Effect.REFRESH:
			on.attacked_turn = 0
			on.guarding = false
		CardData.Effect.ROOT:
			on.rooted = true
		CardData.Effect.ZAP:
			_hurt(1 - active, lane, 3, "charm")
		CardData.Effect.DRAW:
			_draw(active, 2)
		CardData.Effect.FETCH:
			for i in me.deck.size():
				if Cards.find(me.deck[i]).evolves_from == on.card.id:
					me.hand.append(me.deck.pop_at(i))
					break
			_shuffle(me.deck)


func _attack(lane: int, move_index: int) -> void:
	var side := active
	var other := 1 - side
	var me := players[side]
	var attacker := me.lanes[lane]
	var move := attacker.card.moves[move_index]
	var target := players[other].lanes[lane]
	var amount := attack_damage(attacker, move_index, target)
	me.spark -= move.cost
	attacker.attacked_turn = turn
	attacker.boost = 0
	events.append({type = "attack", side = side, lane = lane, uid = attacker.uid, card = attacker.card.id, element = attacker.card.element, move = move_index})
	if _spring_trap(lane, amount):
		return

	# Element effects are only reported when they make a difference.
	if move.ram and attacker.shield:
		events.append({type = "ram", side = side, lane = lane})
	if move.stoke and target and target.burn:
		events.append({type = "stoke", side = other, lane = lane})
	if target:
		_say("%s: %s used %s on %s for %d." % [me.name, attacker.card.name, move.name, target.card.name, amount])
		_burn(target, maxi(move.burn, BRAND_BURN if attacker.power == CardData.Effect.BRAND else 0), attacker.uid)
		if move.root:
			target.rooted = true
		_hurt(other, lane, amount)
	else:
		_say("%s: %s used %s for %d, straight to health." % [me.name, attacker.card.name, move.name, amount])
		_lose_health(other, amount, true)
	if move.splash:
		for near: int in [lane - 1, lane + 1]:
			if near >= 0 and near < LANES:
				_hurt(other, near, move.splash)
	attacker.damage = maxi(0, attacker.damage - move.heal)
	attacker.shield += move.shield
	if move.tend:
		for i in LANES:
			var k := me.lanes[i]
			if k and k.damage:
				events.append({type = "tend", side = side, lane = i, amount = mini(k.damage, move.tend)})
				k.damage = maxi(0, k.damage - move.tend)
	if move.drift:
		me.shifted = false
		events.append({type = "drift", side = side, lane = lane})
	if move.ebb > players[other].ebbed:
		players[other].ebbed = move.ebb
		events.append({type = "ebb", side = other, amount = move.ebb})
	if move.draw and winner == -1:
		_draw(side, move.draw)
	if target and target.power == CardData.Effect.THORNS and winner == -1:
		_say("%s: Thorn Coat hurt %s." % [players[other].name, attacker.card.name])
		_hurt(side, lane, THORNS_DAMAGE, "thorns")


## Springs the defender's trap in this lane, for an attack about to do `amount` damage.
## Returns true if the attack is stopped.
func _spring_trap(lane: int, amount: int) -> bool:
	var defender := players[1 - active]
	var id := defender.traps[lane]
	if id == "":
		return false
	var attacker := players[active].lanes[lane]
	var card := Cards.find(id)
	# It protects a creature, so it waits until there is one.
	if card.effect == CardData.Effect.WALL and defender.lanes[lane] == null:
		return false
	defender.traps[lane] = ""
	defender.discard.append(id)
	events.append({type = "trap", side = 1 - active, lane = lane, card = id})
	_say("%s: %s caught %s!" % [defender.name, card.name, attacker.card.name])
	match card.effect:
		CardData.Effect.BURN:
			_burn(attacker, 3, 0)
		CardData.Effect.WALL:
			defender.lanes[lane].shield += 4
		CardData.Effect.LEECH:
			if players[active].ebbed < 2:
				players[active].ebbed = 2
				events.append({type = "ebb", side = active, amount = 2})
		CardData.Effect.MIRROR:
			_hurt(active, lane, ceili(amount / 2.0), "trap")
			return players[active].lanes[lane] == null or winner != -1
		CardData.Effect.TRIP:
			# Roots clear at the end of the owner's turn, so this one is held over to the next.
			attacker.rooted = true
			attacker.rooted_until = turn + 2
			return true
		CardData.Effect.STOP:
			return true
		CardData.Effect.SPIKES:
			_hurt(active, lane, 3, "trap")
			return players[active].lanes[lane] == null or winner != -1
	return false


## Sets a creature alight, unless it's already burning as much. `by` is the attacker's uid, or 0.
func _burn(on: Kith, amount: int, by: int) -> void:
	if amount > on.burn:
		on.burn = amount
		events.append({type = "burn", uid = on.uid, by = by})


## `cause` is "attack", "burn", "trap", "thorns" or "charm".
func _hurt(side: int, lane: int, amount: int, cause := "attack") -> void:
	var p := players[side]
	var k := p.lanes[lane]
	if k == null or amount <= 0:
		return
	var blocked := mini(k.shield, amount)
	k.shield -= blocked
	k.damage += amount - blocked
	events.append({type = "hit", side = side, lane = lane, uid = k.uid, cause = cause, amount = amount - blocked, blocked = blocked})
	if k.health_left() > 0:
		return
	p.lanes[lane] = null
	p.discard.append_array(k.forms)
	events.append({type = "ko", side = side, lane = lane, uid = k.uid, cause = cause})
	if k.guarding:
		_say("%s: %s was knocked out while guarding." % [p.name, k.card.name])
	else:
		_say("%s: %s was knocked out, %d health lost." % [p.name, k.card.name, k.card.form])
		_lose_health(side, k.card.form)


## `direct` when an attack got through an empty lane.
func _lose_health(side: int, amount: int, direct := false) -> void:
	var p := players[side]
	p.health = maxi(0, p.health - amount)
	events.append({type = "health", side = side, amount = amount, direct = direct})
	if p.health == 0 and winner == -1:
		winner = 1 - side
		_say("%s won the match." % players[winner].name)


func _draw(side: int, count: int) -> void:
	var p := players[side]
	for i in count:
		if p.deck.is_empty():
			p.fatigue += 1
			_say("%s: no cards left to draw, %d health lost." % [p.name, p.fatigue])
			_lose_health(side, p.fatigue)
			continue
		var id: String = p.deck.pop_back()
		if p.hand.size() >= HAND_LIMIT:
			p.discard.append(id)
			_say("%s: hand full, %s was discarded." % [p.name, Cards.find(id).name])
		else:
			p.hand.append(id)


func _start_turn() -> void:
	turn += 1
	var p := players[active]
	p.spark_cap = mini(MAX_SPARK, p.spark_cap + 1)
	p.spark = maxi(0, p.spark_cap - p.ebbed)
	if p.ebbed:
		_say("%s: %d less spark this turn." % [p.name, p.ebbed])
		p.ebbed = 0
	p.shifted = false
	p.infused = false
	for lane in LANES:
		var k := p.lanes[lane]
		if k == null:
			continue
		k.guarding = false
		if k.power == CardData.Effect.REGROW and k.damage:
			events.append({type = "regrow", side = active, lane = lane, amount = mini(k.damage, REGROW_HEAL)})
			k.damage = maxi(0, k.damage - REGROW_HEAL)
	if turn > 1:
		_draw(active, 1)


func _end_turn() -> void:
	var me := players[active]
	for lane in LANES:
		var k := me.lanes[lane]
		if k == null:
			continue
		if k.rooted_until <= turn:
			k.rooted = false
		if k.burn > 0:
			var amount := k.burn
			k.burn -= 1
			_hurt(active, lane, amount, "burn")
	if winner == -1:
		active = 1 - active
		_start_turn()


func _say(text: String) -> void:
	history.append({turn = turn, side = active, text = text})


func _shuffle(list: Array[String]) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := int(_random() * (i + 1))
		var held := list[i]
		list[i] = list[j]
		list[j] = held


## Small seeded generator (mulberry32), so a match can be replayed from its seed.
func _random() -> float:
	_rng = (_rng + 0x6d2b79f5) & 0xffffffff
	var t := _mul32(_rng ^ (_rng >> 15), 1 | _rng)
	t = ((t + _mul32(t ^ (t >> 7), 61 | t)) & 0xffffffff) ^ t
	return ((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0


static func _mul32(a: int, b: int) -> int:
	return (((a & 0xffff) * b) + ((((a >> 16) * b) & 0xffff) << 16)) & 0xffffffff
