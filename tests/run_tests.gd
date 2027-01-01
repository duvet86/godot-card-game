extends Node
## Rules tests. Run this scene in the editor (F6), or from a terminal:
##   godot --headless --path . res://tests/run_tests.tscn

var _failures := 0
var _checks := 0


func _ready() -> void:
	for method in get_method_list():
		if method.name.begins_with("test_"):
			call(method.name)
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func expect(actual: Variant, wanted: Variant, what: String) -> void:
	_checks += 1
	if actual != wanted:
		_failures += 1
		printerr("FAILED: %s. Wanted %s, got %s." % [what, wanted, actual])


func creature(id: String, changes := {}) -> Kith:
	var k := Kith.new()
	k.card = Cards.find(id)
	k.forms = [id]
	for key: String in changes:
		k.set(key, changes[key])
	return k


func board(mine: Array, theirs: Array = [], hand: Array[String] = []) -> MatchState:
	var m := MatchState.create([Cards.starters.mossfire, Cards.starters.seacliff], 7)
	for i in 3:
		m.players[0].lanes[i] = mine[i] if i < mine.size() else null
		m.players[1].lanes[i] = theirs[i] if i < theirs.size() else null
	m.players[0].hand = hand
	m.players[0].spark = 8
	return m


func test_cards_and_decks() -> void:
	for deck: DeckData in Cards.starters.values():
		expect(deck.problems().size(), 0, "%s is legal" % deck.name)
	for card: CardData in Cards.all.values():
		expect(card.model != null and card.picture != null, true, "%s has a model and picture" % card.id)
		if card.is_creature():
			expect(card.moves.size(), 2, "%s has two moves" % card.id)
		if card.evolves_from:
			expect(Cards.find(card.evolves_from).form, card.form - 1, "%s evolves from the form before" % card.id)
	var bad := DeckData.new()
	bad.cards = {"grittle": 4}
	expect(bad.problems().size() >= 2, true, "a bad deck is caught")


func test_damage() -> void:
	var m := board([creature("sootle")], [creature("stumplet")])
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.players[1].lanes[0].damage, 2, "Cinder hits Bloom for 1 extra")
	m = board([creature("sootle")])
	m.apply({type = "attack", lane = 0, move = 1})
	expect(m.players[1].health, MatchState.START_HEALTH - 2, "half damage gets through an empty lane")


func test_knockout() -> void:
	var m := board([creature("burrlo")], [creature("waymarker", {damage = 10})])
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.players[1].lanes[0], null, "the creature is gone")
	expect(m.players[1].health, MatchState.START_HEALTH - 2, "a second form costs 2 health")


func test_evolving() -> void:
	var m := board([creature("grittle", {damage = 2, burn = 1, rooted = true})], [], ["stokejaw", "forgemaw"])
	m.apply({type = "evolve", hand = 0, lane = 0})
	var k := m.players[0].lanes[0]
	expect([k.card.id, k.damage, k.burn, k.rooted], ["stokejaw", 2, 0, false], "keeps damage, loses effects")
	expect(m.legal_actions().has({type = "evolve", hand = 0, lane = 0}), false, "only once a turn")


func test_traps() -> void:
	var m := board([creature("burrlo"), creature("burrlo"), creature("burrlo")], [creature("dunkit")])
	m.players[1].traps = ["slamgate", "spikepit", "tripwire"]
	for lane in 3:
		m.apply({type = "attack", lane = lane, move = 0})
	expect(m.players[1].lanes[0].damage, 0, "the gate stops the attack")
	expect(m.players[0].lanes[1].damage, 3, "the pit hurts the attacker")
	expect(m.players[1].health, MatchState.START_HEALTH - 1, "only the pit lets the attack carry on")
	expect(m.players[1].traps, ["", "", ""] as Array[String], "traps are used up")
	for i in 2: m.apply({type = "end"})
	expect(m.legal_actions().has({type = "attack", lane = 2, move = 0}), false, "a tripped creature misses a turn")
	for i in 2: m.apply({type = "end"})
	expect(m.legal_actions().has({type = "attack", lane = 2, move = 0}), true, "then recovers")


func test_infuse() -> void:
	var m := board([creature("grittle"), creature("tempestral")], [creature("tempestral")], ["forgemaw", "burrlo", "broth"])
	var infuse := {type = "infuse", hand = 0, lane = 0}
	expect(m.legal_actions().has({type = "infuse", hand = 2, lane = 0}), false, "only creature cards can be given up")
	m.players[0].deck = ["ward", "kettle"]
	m.apply(infuse)
	expect([m.players[0].spark, m.players[0].hand, m.players[0].discard], [7, ["burrlo", "broth", "kettle"], ["forgemaw"]], "swaps a card for a new one, for 1 spark")
	expect(m.legal_actions().any(func(a: Dictionary) -> bool: return a.type == "infuse"), false, "once a turn")
	m.apply({type = "attack", lane = 0, move = 0})
	expect([m.players[1].lanes[0].damage, m.players[0].lanes[0].boost], [3, 0], "adds 2 to one attack")
	for i in 2: m.apply({type = "end"})
	expect(m.legal_actions().any(func(a: Dictionary) -> bool: return a.type == "infuse"), true, "and again next turn")
	m = board([creature("grittle")], [], ["forgemaw"])
	m.players[0].deck = []
	m.apply(infuse)
	expect([m.players[0].hand.size(), m.players[0].fatigue], [0, 0], "an empty deck costs no health")
	m = board([creature("grittle", {boost = 2})], [], ["forgemaw"])
	expect(m.legal_actions().has(infuse), false, "it doesn't add up")
	m = board([creature("grittle")], [], ["forgemaw"])
	m.players[0].spark = 0
	expect(m.legal_actions().has(infuse), false, "needs spark")


func test_powers() -> void:
	var power := CardData.Effect
	var m := board([creature("grittle")], [], ["fangs", "fangs", "thorncoat"])
	m.apply({type = "charm", hand = 0, lane = 0})
	expect(m.players[0].lanes[0].power, power.FANGS, "a charm gives its power")
	expect(m.legal_actions().has({type = "charm", hand = 0, lane = 0}), false, "the same one twice is no use")
	m.apply({type = "charm", hand = 1, lane = 0})
	expect(m.players[0].lanes[0].power, power.THORNS, "a new power replaces the old one")
	m = board([creature("grittle", {power = power.FANGS})], [creature("tempestral")], ["stokejaw"])
	m.apply({type = "evolve", hand = 0, lane = 0})
	expect(m.players[0].lanes[0].power, power.FANGS, "evolving keeps it")
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.players[1].lanes[0].damage, 3, "Sharp Fangs adds 1")
	m = board([creature("grittle", {power = power.BRAND})], [creature("tempestral")])
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.players[1].lanes[0].burn, 2, "Ember Brand burns")
	m = board([creature("grittle")], [creature("tempestral", {power = power.THORNS})])
	m.apply({type = "attack", lane = 0, move = 0})
	expect([m.players[0].lanes[0].damage, m.players[1].lanes[0].damage], [2, 1], "Thorn Coat hurts the attacker")
	m = board([creature("grittle", {damage = 5})], [creature("tempestral", {power = power.THORNS})])
	m.players[0].health = 1
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.winner, 1, "and can end the match")
	m = board([creature("tempestral", {power = power.REGROW, damage = 5})])
	m.apply({type = "end"})
	expect(m.players[0].lanes[0].damage, 5, "Deep Roots waits for its owner's turn")
	m.apply({type = "end"})
	expect(m.players[0].lanes[0].damage, 3, "then heals 2")


func test_newer_traps() -> void:
	var m := board([creature("burrlo"), creature("burrlo"), creature("burrlo")], [creature("tempestral"), creature("tempestral")])
	m.players[1].traps = ["bramblewall", "mirrorpool", "bramblewall"]
	m.apply({type = "attack", lane = 0, move = 0})
	expect([m.players[1].lanes[0].damage, m.players[1].lanes[0].shield], [0, 2], "Bramble Wall shields first")
	m.apply({type = "attack", lane = 1, move = 0})
	expect([m.players[0].lanes[1].damage, m.players[1].lanes[1].damage], [1, 2], "Mirror Pool sends half back")
	m.apply({type = "attack", lane = 2, move = 0})
	expect(m.players[1].traps[2], "bramblewall", "Bramble Wall waits for a creature to protect")
	m = board([creature("burrlo", {damage = 5})], [creature("tempestral")])
	m.players[1].traps[0] = "mirrorpool"
	m.apply({type = "attack", lane = 0, move = 0})
	expect([m.players[0].lanes[0], m.players[1].lanes[0].damage], [null, 0], "an attacker knocked out by it does nothing")
	m = board([creature("burrlo")])
	m.players[1].traps[0] = "sparkleech"
	m.apply({type = "attack", lane = 0, move = 0})
	for i in 2: m.apply({type = "end"})
	expect(m.players[0].spark, m.players[0].spark_cap - 2, "Spark Leech costs the attacker 2 spark")


func test_rival_infuses() -> void:
	for level: Rival.Level in [Rival.Level.SHARP, Rival.Level.HARD]:
		var m := board([creature("grittle")], [], ["geodrake", "stokejaw"])
		m.players[1].health = 2
		m.players[0].deck = ["burrlo", "burrlo"]
		m.players[0].spark = 1
		var action := Rival.choose(m, level)
		expect(action, {type = "infuse", hand = 0, lane = 0}, "%s gives up the card it can't use to win" % Rival.LEVEL_NAMES[level])


func test_guarding() -> void:
	var m := board([creature("burrlo")], [creature("waymarker", {damage = 10, guarding = true})])
	expect(MatchState.attack_damage(m.players[0].lanes[0], 1, m.players[1].lanes[0]), 2, "damage is halved")
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.players[1].health, MatchState.START_HEALTH, "no health lost")


func test_undo() -> void:
	var m := board([], [], ["grittle"])
	var before := m.copy()
	m.apply({type = "play", hand = 0, lane = 1})
	m.restore(before)
	expect([m.players[0].lanes[1], m.players[0].hand.size()], [null, 1], "undo puts the card back")


func test_whole_matches() -> void:
	for i in 40:
		check_match(i, Rival.Level.SHARP)
	for i in 5:
		check_match(i, Rival.Level.HARD)


## Plays a match to the end, and returns every action taken.
func check_match(number: int, level: Rival.Level) -> Array[Dictionary]:
	var decks: Array = Cards.starters.values()
	var m := MatchState.create([decks[number % 5], decks[(number * 3 + 1) % 5]], number, number % 2)
	var taken: Array[Dictionary] = []
	while m.winner == -1 and taken.size() < 2000:
		taken.append(Rival.choose(m, level))
		m.apply(taken.back())
	var what := "%s match %d" % [Rival.Level.keys()[level], number]
	expect(m.winner != -1, true, "%s finishes" % what)
	for p in m.players:
		var count := p.deck.size() + p.hand.size() + p.discard.size()
		for lane in 3:
			count += p.lanes[lane].forms.size() if p.lanes[lane] else 0
			count += 0 if p.traps[lane] == "" else 1
		expect(count, DeckData.SIZE, "no cards lost in %s" % what)
	return taken


## Changing cards, decks or rules changes this number too. If that's what you did, and not
## a change to the rival, put the new number here.
func test_sharp_rival_is_unchanged() -> void:
	var taken := []
	for i in 10:
		taken.append_array(check_match(i, Rival.Level.SHARP))
	expect(str(taken).hash(), 910352206, "Sharp plays as it always has")


## Lets the Hard rival play until its turn is over.
func play_turn(m: MatchState) -> void:
	var side := m.active
	while m.winner == -1 and m.active == side:
		m.apply(Rival.choose(m, Rival.Level.HARD))


func test_hard_rival_plans_ahead() -> void:
	var m := board([creature("burrlo")], [], ["secondwind"])
	m.players[1].health = 2
	play_turn(m)
	expect(m.winner, 0, "attacks, uses Second Wind and attacks again to win")
	m = board([creature("grittle")], [creature("dunkit")], ["kindred"])
	m.players[0].deck = ["sootle", "stokejaw", "burrlo"]
	play_turn(m)
	# It may change lanes afterwards, so look in all of them.
	var evolved := m.players[0].lanes.any(func(k: Kith) -> bool: return k != null and k.card.id == "stokejaw")
	expect(evolved, true, "fetches an evolution and plays it")


func test_hard_rival_plays_fair() -> void:
	var decks: Array = Cards.starters.values()
	var differences := 0
	for i in 3:
		var m := MatchState.create([decks[i], decks[i + 1]], i, i % 2)
		for step in 40:
			if m.winner != -1:
				break
			var other := m.copy()
			var me := other.players[m.active]
			var foe := other.players[1 - m.active]
			me.deck.reverse()
			other._rng += 1
			foe.deck.reverse()
			foe.hand.fill("forgemaw")
			for lane in 3:
				if foe.traps[lane]:
					foe.traps[lane] = "slamgate" if foe.traps[lane] != "slamgate" else "spikepit"
			var action := Rival.choose(m, Rival.Level.HARD)
			if Rival.choose(other, Rival.Level.HARD) != action:
				differences += 1
			m.apply(action)
	expect(differences, 0, "hidden cards never change its mind")


## Does some actions while keeping a summary of them.
func summarise(m: MatchState, actions: Array) -> MatchSummary:
	var summary := MatchSummary.new()
	for action: Dictionary in actions:
		var said := m.history.size()
		m.events.clear()
		m.apply(action)
		summary.note(m, said)
	return summary


func test_summary_counts_damage() -> void:
	var m := board([creature("forgemaw", {uid = 100})],
			[creature("fernarch", {uid = 101, damage = 9}), creature("stumplet", {uid = 102, shield = 1})])
	var hit := MatchState.attack_damage(m.players[0].lanes[0], 1, m.players[1].lanes[0])
	var s := summarise(m, [{type = "attack", lane = 0, move = 1}])
	expect(s.damage, [hit + 1, 0], "damage and splash count, what a shield stops doesn't")
	expect(s.knockouts, [1, 0], "knockouts count for the attacker's side")
	expect(s.best(0), {card = "forgemaw", damage = hit + 1, knockouts = 1}, "the attacker gets the credit")
	expect(s.best(1), {}, "nobody is best without doing damage")
	s = summarise(board([creature("sootle", {uid = 100})]), [{type = "attack", lane = 0, move = 1}])
	expect(s.damage, [2, 0], "damage straight to health counts")


func test_summary_credits_burn() -> void:
	var m := board([creature("grittle", {uid = 100})], [creature("monolode", {uid = 101})])
	var hit := MatchState.attack_damage(m.players[0].lanes[0], 1, m.players[1].lanes[0])
	var burn := m.players[0].lanes[0].card.moves[1].burn
	var s := summarise(m, [{type = "attack", lane = 0, move = 1}, {type = "end"}, {type = "end"}])
	expect(burn > 0, true, "Grittle's second move burns")
	expect(s.best(0).get("damage"), hit + burn, "burn counts for the creature that started it")


func test_summary_traps_and_evolving() -> void:
	var m := board([creature("grittle", {uid = 100})], [creature("monolode", {uid = 101})], ["stokejaw"])
	m.players[1].traps[0] = "spikepit"
	var s := summarise(m, [{type = "attack", lane = 0, move = 0}, {type = "evolve", hand = 0, lane = 0}])
	expect(s.traps, [0, 1], "a sprung trap counts for whoever set it")
	expect(s.damage[1], 3, "so does its damage")
	expect(s.best(1), {}, "but no creature gets the credit")
	expect(s.best(0).get("card"), "stokejaw", "a creature keeps its total when it evolves")


func test_summary_turning_point() -> void:
	var m := board([creature("sootle", {uid = 100})], [])
	m.players[0].health = 5
	m.players[1].health = 6
	var s := summarise(m, [{type = "attack", lane = 0, move = 1}, {type = "end"}])
	expect(s.turning.side, 0, "whoever goes ahead on health has turned the match")
	expect(s.turning.turn, 1, "on the turn it happened")
	expect(s.turning.health, [5, 4], "with the health at the time")
	expect("Sootle" in s.turning.text, true, "and what did it")
	m = board([creature("sootle", {uid = 100})], [])
	m.players[1].health = 1
	s = summarise(m, [{type = "attack", lane = 0, move = 1}])
	expect("won the match" in s.turning.text, false, "the text leaves out the result")


## Whole matches: the summary has to agree with the match itself.
func test_summary_of_whole_matches() -> void:
	for i in 6:
		var m := MatchState.create([Cards.starters.mossfire, Cards.starters.embergust], i)
		var s := MatchSummary.new()
		while m.winner == -1 and m.turn < 200:
			var said := m.history.size()
			m.apply(Rival.choose(m, Rival.Level.SHARP))
			s.note(m, said)
			m.events.clear()
		expect(s.turning.side, m.winner, "match %d: the winner took the lead for good" % i)
		var fallen := m.history.filter(func(h: Dictionary) -> bool: return "was knocked out" in h.text).size()
		expect(s.knockouts[0] + s.knockouts[1], fallen, "match %d: every knockout is counted" % i)
		for side in 2:
			expect(s.best(side).get("damage", 0) <= s.damage[side], true, "match %d: no creature beats its side's total" % i)


## Plays some of a match, saves it as the settings file would, and loads it again.
func test_match_resumes_anywhere() -> void:
	for i in 4:
		var log := MatchLog.create([Cards.starters.mossfire, Cards.starters.embergust], Rival.Level.SHARP, i, i % 2)
		for step in 25 * (i + 1):
			if log.state.winner == -1:
				log.perform(Rival.choose(log.state, Rival.Level.SHARP))
		if log.state.winner != -1:
			continue
		var back := MatchLog.from_save(str_to_var(var_to_str(log.to_save())))
		expect(back != null, true, "match %d loads" % i)
		if back == null:
			continue
		expect(back.state.fingerprint(), log.state.fingerprint(), "match %d has the same board" % i)
		expect(back.state.history, log.state.history, "match %d has the same log" % i)
		expect(back.summary.damage, log.summary.damage, "match %d has the same summary" % i)
		expect(back.state.events.size(), 0, "match %d doesn't replay its effects" % i)
		expect([back.level, back.decks[0].id], [log.level, "mossfire"], "match %d has the same rival and deck" % i)
		for each: MatchLog in [log, back]:
			while each.state.winner == -1 and each.state.turn < 200:
				each.perform(Rival.choose(each.state, Rival.Level.SHARP))
		expect(back.state.fingerprint(), log.state.fingerprint(), "match %d ends the same way" % i)


func test_match_resumes_after_undo() -> void:
	var log := MatchLog.create([Cards.starters.mossfire, Cards.starters.seacliff], Rival.Level.RELAXED, 5, 0)
	var start := log.state.fingerprint()
	var plays := log.state.legal_actions().filter(func(a: Dictionary) -> bool: return a.type == "play")
	var before := log.state.copy()
	log.perform(plays[0])
	log.take_back(before)
	expect(log.state.fingerprint(), start, "undo goes back")
	log.perform(plays[-1])
	var back := MatchLog.from_save(log.to_save())
	expect(back.state.fingerprint(), log.state.fingerprint(), "the action taken back isn't replayed")


func test_match_that_no_longer_fits_is_dropped() -> void:
	expect(MatchLog.from_save({}), null, "nothing saved")
	var log := MatchLog.create([Cards.starters.mossfire, Cards.starters.seacliff], Rival.Level.RELAXED, 5, 0)
	log.perform({type = "end"})
	var saved := log.to_save()
	saved.fingerprint += 1
	expect(MatchLog.from_save(saved), null, "a match that replays differently")
	saved = log.to_save()
	saved.actions = [{type = "attack", lane = 0, move = 0}]
	expect(MatchLog.from_save(saved), null, "an action that isn't allowed any more")
	saved = log.to_save()
	saved.decks[0].cards[0][0] = "nosuchcard"
	expect(MatchLog.from_save(saved), null, "a card that's gone")


## Every field of a creature or player has to show up in the fingerprint.
func test_fingerprint_covers_everything() -> void:
	var m := board([creature("sootle")])
	for thing: RefCounted in [m.players[0], m.players[0].lanes[0]]:
		for property in thing.get_property_list():
			if not property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or property.name in ["uid", "name"]:
				continue
			var was: Variant = thing.get(property.name)
			var changed: Variant = null
			match typeof(was):
				TYPE_INT: changed = was + 1
				TYPE_BOOL: changed = not was
				TYPE_ARRAY:
					changed = was.duplicate()
					if property.name == "lanes":
						changed.reverse()
					else:
						changed.append("x")
				TYPE_OBJECT: changed = Cards.find("grittle")
			var before := m.fingerprint()
			thing.set(property.name, changed)
			expect(m.fingerprint() != before, true, "%s is in the fingerprint" % property.name)
			thing.set(property.name, was)


## A creature whose first move has these extra effects and does 4 damage.
func creature_with(effects: Dictionary, changes := {}) -> Kith:
	var k := creature("burrlo", changes)
	k.card = k.card.duplicate()
	var move := MoveData.new()
	move.damage = 4
	for key: String in effects:
		move.set(key, effects[key])
	k.card.moves = [move, move] as Array[MoveData]
	return k


func test_stoke() -> void:
	var attack := {type = "attack", lane = 0, move = 0}
	var m := board([creature_with({stoke = 2, burn = 1})], [creature("tempestral")])
	m.apply(attack)
	expect(m.players[1].lanes[0].damage, 4, "Stoke does nothing extra to a creature that wasn't burning")
	m = board([creature_with({stoke = 2})], [creature("tempestral", {burn = 1})])
	m.apply(attack)
	expect(m.players[1].lanes[0].damage, 6, "Stoke hits a burning creature harder")
	m = board([creature_with({stoke = 2})], [creature("tempestral", {burn = 1, guarding = true})])
	m.apply(attack)
	expect(m.players[1].lanes[0].damage, 3, "guarding halves the extra too")


func test_tend() -> void:
	var m := board([creature_with({tend = 1}, {damage = 3}), creature("fernarch", {damage = 1}), creature("fernarch")])
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.players[0].lanes.map(func(k: Kith) -> int: return k.damage), [2, 0, 0], "Tend heals the whole side")


func test_ram() -> void:
	var m := board([creature_with({ram = true, shield = 1}, {shield = 3})], [creature("tempestral")])
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.players[1].lanes[0].damage, 7, "Ram adds the Shield it already had")
	expect(m.players[0].lanes[0].shield, 4, "and keeps it")
	m = board([creature_with({ram = true}, {shield = 2})])
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.players[1].health, MatchState.START_HEALTH - 3, "with nobody in the way it's halved as usual")


func test_drift() -> void:
	var m := board([creature_with({drift = true})])
	m.apply({type = "shift", lane = 0, to = 1})
	expect(m.legal_actions().has({type = "shift", lane = 1, to = 2}), false, "one move a turn")
	m.apply({type = "attack", lane = 1, move = 0})
	expect(m.legal_actions().has({type = "shift", lane = 1, to = 2}), true, "Drift allows another")


## The element effects an attack from lane 0 reports, for the arena and sounds to show.
func effects_shown(mine: Array, theirs: Array = [], trap := "") -> Array:
	var m := board(mine, theirs)
	m.players[1].traps[0] = trap
	m.apply({type = "attack", lane = 0, move = 0})
	return m.events.filter(func(e: Dictionary) -> bool: return Arena.EFFECT_COLORS.has(e.type))


func test_effects_are_shown_when_they_matter() -> void:
	var foe := func(burn: int) -> Array: return [creature("tempestral", {burn = burn})]
	expect(effects_shown([creature_with({stoke = 2, burn = 1})], foe.call(0)), [], "Stoke on a creature that wasn't burning")
	expect(effects_shown([creature_with({stoke = 2})], foe.call(1)), [{type = "stoke", side = 1, lane = 0}], "Stoke on a burning one")
	expect(effects_shown([creature_with({ram = true, shield = 1})]), [], "Ram without Shield")
	expect(effects_shown([creature_with({ram = true}, {shield = 2})]), [{type = "ram", side = 0, lane = 0}], "Ram with Shield")
	expect(effects_shown([creature_with({tend = 2}), creature("fernarch"), creature("fernarch", {damage = 1})]),
			[{type = "tend", side = 0, lane = 2, amount = 1}], "Tend only on the hurt, and what it really healed")
	expect(effects_shown([creature_with({drift = true})]), [{type = "drift", side = 0, lane = 0}], "Drift")
	expect(effects_shown([creature_with({ram = true, drift = true}, {shield = 2})], [], "slamgate"), [], "nothing if a trap stops the attack")


func test_ebb() -> void:
	var m := board([creature_with({ebb = 1}), creature_with({ebb = 1})])
	m.apply({type = "attack", lane = 0, move = 0})
	m.apply({type = "attack", lane = 1, move = 0})
	m.apply({type = "end"})
	expect(m.players[1].spark, m.players[1].spark_cap - 1, "Ebb costs the rival 1 spark, however many times it's used")
	m.apply({type = "end"})
	m.apply({type = "end"})
	expect(m.players[1].spark, m.players[1].spark_cap, "for one turn")


func test_every_element_has_its_own_effect() -> void:
	var own := {
		CardData.Element.CINDER: "stoke", CardData.Element.BLOOM: "tend", CardData.Element.STONE: "ram",
		CardData.Element.GALE: "drift", CardData.Element.TIDE: "ebb",
	}
	var found := {}
	for card: CardData in Cards.all.values():
		for move in card.moves:
			for element: CardData.Element in own:
				if move.get(own[element]):
					expect(card.element, element, "%s has its element's effect" % card.id)
					expect(move.summary() != "" and move.explanation() != "", true, "%s explains it" % card.id)
					found[element] = true
	expect(found.size(), own.size(), "every element uses its effect")


func test_cards_explain_their_effects() -> void:
	for card: CardData in Cards.all.values():
		var text := card.explanation()
		for move in card.moves:
			if move.summary():
				expect(move.name in text and move.explanation("\n") in text, true, "%s explains %s" % [card.id, move.name])
		for word: String in MoveData.TERMS:
			if not card.is_creature() and word in card.text:
				expect(MoveData.TERMS[word] in text, true, "%s explains %s" % [card.id, word])
	expect(Cards.find("kettle").explanation(), "", "nothing to explain on a plain card")


func test_details_describe_every_card() -> void:
	for card: CardData in Cards.all.values():
		var text := Details.card_text(card)
		if not card.is_creature():
			expect(card.text in text and (card.explanation() == "" or card.explanation() in text), true, "%s shows its text and terms" % card.id)
			continue
		expect("%d HP" % card.health in text and card.element_name() in text, true, "%s shows its facts" % card.id)
		for move in card.moves:
			expect(move.name in text and (move.summary() == "" or move.summary() in text), true, "%s shows %s" % [card.id, move.name])
			for sentence in move.explanation("\n").split("\n", false):
				expect(text.count(sentence), 1, "%s explains %s once" % [card.id, move.name])
		if card.evolves_from:
			expect(Cards.find(card.evolves_from).name + " > " in text, true, "%s shows what it evolves from" % card.id)


## WCAG contrast between two colours, from 1 to 21.
func contrast(a: Color, b: Color) -> float:
	var light := [a, b].map(func(c: Color) -> float:
		var l := c.srgb_to_linear()
		return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b + 0.05)
	return light.max() / light.min()


func test_element_colors() -> void:
	for element: CardData.Element in CardData.BEATS:
		var color := CardData.ELEMENT_COLORS[element]
		expect(contrast(color, Color("191a16")) >= 4.5, true, "dark text is readable on %s" % CardData.ELEMENT_NAMES[element])
		expect(contrast(color, Color("0f2523")) >= 4.5, true, "%s is readable on a dark panel" % CardData.ELEMENT_NAMES[element])
	var text := Details.card_text(Cards.find("sootle"))
	for element: CardData.Element in [CardData.Element.CINDER, CardData.Element.BLOOM, CardData.Element.TIDE]:
		expect(CardData.colored_element(element) in text, true, "the details colour %s" % CardData.ELEMENT_NAMES[element])


func test_details_of_a_creature() -> void:
	var kith := creature("sootle", {damage = 1, burn = 2, shield = 1, boost = 2, rooted = true, guarding = true, power = CardData.Effect.THORNS})
	expect(Details.states(kith).map(func(s: Dictionary) -> String: return s.name),
			["Guarding", "Thorn Coat", "Infused +2", "Shield 1", "Burn 2", "Rooted"], "every state is listed")
	var text := Details.creature_text(kith, creature("stumplet"))
	expect("%d of %d HP" % [kith.health_left(), kith.card.health] in text, true, "health left")
	var move := kith.card.moves[0]
	expect("%d damage now, usually %d" % [move.damage + 2 + MatchState.ELEMENT_BONUS, move.damage] in text, true, "damage against the creature it faces")


func test_order_notes_match_the_rules() -> void:
	var note := func(m: MatchState, type: String) -> String: return Tips.order_note(m, 0, type)[0]
	var usable := {guard = "Uses its attack", shift = "Free, once a turn"}
	for changes: Dictionary in [{}, {rooted = true}, {played_turn = 1}, {attacked_turn = 1}, {attacked_turn = 1, guarding = true}]:
		for shifted: bool in [false, true]:
			for beside: Kith in [null, creature("burrlo"), creature("burrlo", {rooted = true})]:
				var m := board([creature("sootle", changes), beside])
				m.players[0].shifted = shifted
				var actions := m.legal_actions()
				for type: String in usable:
					var legal := actions.any(func(a: Dictionary) -> bool: return a.type == type and a.lane == 0)
					expect(note.call(m, type) == usable[type], legal, "%s says it's usable only when it is, %s" % [type, changes])
	expect(note.call(board([creature("sootle", {attacked_turn = 1})]), "guard"), "Already attacked", "why it can't guard")
	var moved := board([creature("sootle"), creature("burrlo")])
	moved.apply({type = "shift", lane = 0, to = 1})
	expect(note.call(moved, "shift"), "Used this turn", "one move a turn")
	expect(moved.legal_actions().has({type = "attack", lane = 1, move = 0}), true, "a creature can attack after moving")


func test_tips_about_cards() -> void:
	var evolved := ""
	for card: CardData in Cards.all.values():
		if card.evolves_from == "sootle":
			evolved = card.id
	var m := board([creature("sootle")], [null, creature("stumplet")], [evolved, "tunnelgar", "fangs", "ward", "kettle", "spikepit", "sootle"])
	m.turn = 3
	expect("evolve it" in Tips.about_card(m, 0), true, "how to evolve")
	expect("evolve it into " + Cards.find(evolved).name in Tips.about_creature(m, 0, 0), true, "a creature says what it can evolve into")
	var stuck := Tips.about_card(m, 1)
	expect("evolves from" in stuck and "infuse" in stuck, true, "why it's stuck, and that it can infuse")
	expect("your creatures" in Tips.about_card(m, 2), true, "where a power goes")
	expect("rival's creatures" in Tips.about_card(m, 4), true, "where a charm for enemies goes")
	expect("facing " + Cards.find("stumplet").name in Tips.about_card(m, 6), true, "a lane where it's strong")
	m.players[0].spark = 0
	expect("spark" in Tips.about_card(m, 2), true, "too expensive")
	m.active = 1
	expect(Tips.about_card(m, 0), "", "nothing to do on the rival's turn")


## The effect the player would be told about, or "".
func effect_tip(m: MatchState, learned: Array = []) -> String:
	return Tips.effect_tip(m, m.legal_actions(), learned).get("id", "")


func test_effect_tips() -> void:
	var foe := creature("tempestral")
	expect(effect_tip(board([creature_with({stoke = 2})], [foe])), "", "no Stoke tip when nothing is burning")
	expect(effect_tip(board([creature_with({stoke = 2})], [creature("tempestral", {burn = 1})])), "stoke", "Stoke tip for a burning target")
	expect(effect_tip(board([creature_with({tend = 1})])), "", "no Tend tip when nobody is hurt")
	expect(effect_tip(board([creature_with({tend = 1}), creature("burrlo", {damage = 1})])), "tend", "Tend tip when somebody is")
	expect(effect_tip(board([creature_with({ram = true})])), "", "no Ram tip without Shield")
	expect(effect_tip(board([creature_with({ram = true}, {shield = 1})])), "ram", "Ram tip with Shield")
	expect(effect_tip(board([creature_with({drift = true})])), "drift", "Drift tip")
	expect(effect_tip(board([creature_with({ebb = 1})])), "ebb", "Ebb tip")
	expect(effect_tip(board([creature_with({ebb = 1})]), ["ebb"]), "", "each tip stops once learned")
	expect(effect_tip(board([creature_with({ebb = 1}, {attacked_turn = 1})])), "", "no tip for an attack you can't make")


## A browser takes about two seconds to prepare each kind of material on a first visit.
func test_materials_share_two_kinds() -> void:
	var paths: Array[String] = ["res://scenes/arena.tscn", "res://scenes/creature.tscn", "res://scenes/showcase.tscn"]
	for folder in ["res://assets/models", "res://assets/props"]:
		for file in ResourceLoader.list_directory(folder):
			if file.ends_with(".glb"):
				paths.append(folder.path_join(file))
	for path in paths:
		var scene: Node = load(path).instantiate()
		for node: GeometryInstance3D in scene.find_children("*", "GeometryInstance3D", true, false):
			var materials: Array[Material] = []
			if node.material_override:
				materials.append(node.material_override)
			elif node.get("mesh"):
				for i in node.mesh.get_surface_count():
					materials.append(node.mesh.surface_get_material(i))
			for material in materials:
				var m := material as StandardMaterial3D
				var shared := m != null and m.emission_enabled and m.cull_mode == BaseMaterial3D.CULL_DISABLED \
						and m.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and not m.vertex_color_use_as_albedo \
						and m.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED, BaseMaterial3D.TRANSPARENCY_ALPHA]
				if not shared:
					expect(false, true, "%s: %s uses one of the shared kinds of material" % [path, node.name])
		scene.free()
	expect(paths.size() > 40, true, "models were checked")


func test_deck_final_forms() -> void:
	expect(Cards.starters.mossfire.final_forms(), ["eldergrove", "briarmaw", "forgemaw", "ashmantle"],
			"the last form of each line, without charms and traps")
	var deck := DeckData.new()
	deck.cards = {grittle = 3, stokejaw = 2, burrlo = 1, broth = 1}
	expect(deck.final_forms(), ["stokejaw", "burrlo"], "a line stops at the last form in the deck")
	for id: String in Cards.starters:
		expect(Cards.starters[id].champions().size(), 4, "%s fills the showcase" % id)
	deck.cards = {grittle = 1, burrlo = 1, thistlemaw = 1, shardle = 1, druzejaw = 1, geodrake = 1, kitelet = 1, clingle = 1}
	expect(deck.champions(), ["geodrake", "thistlemaw", "grittle", "kitelet"], "the furthest evolved are shown, four at most")


func test_deck_evolution_lines() -> void:
	expect(Cards.starters.mossfire.evolution_lines(), [["stumplet", "fernarch", "eldergrove"],
			["burrlo", "thistlemaw", "briarmaw"], ["grittle", "stokejaw", "forgemaw"], ["sootle", "kilnmoth", "ashmantle"]],
			"lines run from first form to last, in the deck's order")
	for id in Cards.starters:
		expect(Cards.starters[id].evolution_lines().size(), 4, "%s has four lines" % id)
	var deck := DeckData.new()
	expect(deck.evolution_lines(), [], "an empty deck has no lines")
	deck.cards = {"broth": 1, "forgemaw": 1, "burrlo": 3, "grittle": 3}
	expect(deck.evolution_lines(), [["grittle", "stokejaw", "forgemaw"], ["burrlo", "thistlemaw", "briarmaw"]],
			"a line is whole, and listed once, even if the deck lacks some of it")


func test_evolution_line_button() -> void:
	var button: EvolutionLine = load("res://scenes/ui/evolution_line.tscn").instantiate()
	add_child(button)
	button.show_line(["grittle", "stokejaw", "forgemaw"], {"grittle": 3, "forgemaw": 1})
	expect(button.owned, ["grittle", "forgemaw"], "only creatures in the deck are shown in 3D")
	button.free()


func test_gauntlet_run() -> void:
	var run := Gauntlet.create(Cards.starters.mossfire, 3)
	var rivals := run.rivals.duplicate()
	rivals.sort()
	var starters := Cards.starters.keys()
	starters.sort()
	expect(rivals, starters, "every starter deck is faced once")
	var levels := []
	for i in Gauntlet.LENGTH:
		expect(run.stage(), Gauntlet.Stage.FIGHT, "match %d is ready" % (i + 1))
		levels.append(run.level())
		run.report(true, i)
		if i < Gauntlet.LENGTH - 1:
			expect(run.stage(), Gauntlet.Stage.REWARD, "a reward after match %d" % (i + 1))
			run.keep_deck()
	expect(levels, [Rival.Level.RELAXED, Rival.Level.RELAXED, Rival.Level.SHARP, Rival.Level.SHARP, Rival.Level.HARD], "it gets harder")
	expect(run.stage(), Gauntlet.Stage.WON, "five wins finish the run")


func test_gauntlet_retry() -> void:
	var run := Gauntlet.create(Cards.starters.mossfire, 3)
	var first := run.rival_deck()
	run.report(false, 1)
	expect([run.stage(), run.rival_deck(), run.retries], [Gauntlet.Stage.FIGHT, first, 0], "the first loss replays the match")
	run.report(false, 1)
	expect(run.stage(), Gauntlet.Stage.LOST, "the second ends the run")


func test_gauntlet_rewards() -> void:
	var bad_offers := 0
	var bad_decks := 0
	for i in 60:
		var starter: DeckData = Cards.starters.values()[i % 5]
		var before := starter.cards.duplicate()
		var run := Gauntlet.create(starter, i)
		for win in Gauntlet.LENGTH - 1:
			run.report(true, i * 10 + win)
			var offer := run.offer.duplicate()
			for id in offer:
				var from := Cards.find(id).evolves_from
				if offer.count(id) > 1 or run.cards.get(id, 0) >= DeckData.MAX_COPIES or (from and not run.cards.has(from)):
					bad_offers += 1
			if offer.size() != Gauntlet.OFFERED:
				bad_offers += 1
			for old: String in run.cards.keys():
				if run.can_swap(offer[win % 3], old):
					expect(run.swap(offer[win % 3], old), true, "an allowed swap works")
					break
			if run.deck().problems() or run.stage() != Gauntlet.Stage.FIGHT:
				bad_decks += 1
		if starter.cards != before:
			bad_decks += 1
	expect(bad_offers, 0, "only useful cards are offered")
	expect(bad_decks, 0, "swaps keep the deck legal and leave the original alone")
	var run := Gauntlet.create(Cards.starters.mossfire, 1)
	run.report(true, 1)
	expect(run.swap("not a card", "grittle"), false, "a card that wasn't offered is refused")
	run.cards = {"grittle": 1, "sootle": 1}
	expect(run.can_swap("stokejaw", "grittle"), false, "the last earlier form can't make way for its evolution")


func test_gauntlet_saving() -> void:
	var run := Gauntlet.create(Cards.starters.seacliff, 5)
	run.report(false, 1)
	run.report(true, 2)
	var again := Gauntlet.from_save(str_to_var(var_to_str(run.to_save())))
	expect(again.to_save(), run.to_save(), "a run survives saving")
	expect(again.stage(), Gauntlet.Stage.REWARD, "with its reward still to choose")
	expect(Gauntlet.from_save({}), null, "no saved run")
	var broken := run.to_save()
	broken.cards = {"gone": 30}
	expect(Gauntlet.from_save(broken), null, "a run with missing cards is dropped")
