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
	expect(m.players[1].lanes[0].damage, 4, "Cinder hits Bloom for 2 extra")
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


func test_guarding() -> void:
	var m := board([creature("burrlo")], [creature("waymarker", {damage = 10, guarding = true})])
	expect(MatchState.attack_damage(m.players[0].lanes[0], 1, m.players[1].lanes[0]), 3, "damage is halved")
	m.apply({type = "attack", lane = 0, move = 0})
	expect(m.players[1].health, MatchState.START_HEALTH, "no health lost")


func test_undo() -> void:
	var m := board([], [], ["grittle"])
	var before := m.copy()
	m.apply({type = "play", hand = 0, lane = 1})
	m.restore(before)
	expect([m.players[0].lanes[1], m.players[0].hand.size()], [null, 1], "undo puts the card back")


func test_whole_matches() -> void:
	var decks: Array = Cards.starters.values()
	for i in 40:
		var m := MatchState.create([decks[i % 5], decks[(i * 3 + 1) % 5]], i, i % 2)
		var steps := 0
		while m.winner == -1 and steps < 2000:
			m.apply(Rival.choose(m))
			steps += 1
		expect(m.winner != -1, true, "match %d finishes" % i)
		for p in m.players:
			var count := p.deck.size() + p.hand.size() + p.discard.size()
			for lane in 3:
				count += p.lanes[lane].forms.size() if p.lanes[lane] else 0
				count += 0 if p.traps[lane] == "" else 1
			expect(count, DeckData.SIZE, "no cards lost in match %d" % i)
