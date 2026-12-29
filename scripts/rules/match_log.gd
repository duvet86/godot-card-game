class_name MatchLog
extends RefCounted
## A match together with everything needed to play it again: the decks, the seed and each
## action. That's all that gets saved. Loading replays the actions, which rebuilds the rest.

var decks: Array[DeckData] = []
var level := Rival.Level.RELAXED
var state: MatchState
var summary := MatchSummary.new()

var _seed := 0
var _first := 0
var _actions: Array[Dictionary] = []


static func create(with: Array[DeckData], rival: Rival.Level, random_seed: int, first: int) -> MatchLog:
	var out := MatchLog.new()
	out.decks = with
	out.level = rival
	out._seed = random_seed
	out._first = first
	out.state = MatchState.create(with, random_seed, first)
	return out


## Afterwards, state.events holds what this action caused.
func perform(action: Dictionary) -> void:
	state.events.clear()
	var said := state.history.size()
	if state.apply(action):
		_actions.append(action)
		summary.note(state, said)


## Undoes the last action, given a copy of the match from before it.
func take_back(before: MatchState) -> void:
	_actions.pop_back()
	state.restore(before)


func to_save() -> Dictionary:
	var saved_decks := []
	for deck in decks:
		# Pairs, because the order of the cards affects how they are shuffled.
		var cards := []
		for id: String in deck.cards:
			cards.append([id, deck.cards[id]])
		saved_decks.append({id = deck.id, name = deck.name, cards = cards})
	return {decks = saved_decks, level = level, seed = _seed, first = _first,
			actions = Array(_actions.duplicate(true)), fingerprint = state.fingerprint()}


## The saved match, or null if there isn't one, or if cards or rules have changed so much that
## it no longer plays out the same way.
static func from_save(saved: Dictionary) -> MatchLog:
	if not saved.has_all(["decks", "level", "seed", "first", "actions", "fingerprint"]):
		return null
	var with: Array[DeckData] = []
	for each: Dictionary in saved.decks:
		var deck := DeckData.new()
		deck.id = each.id
		deck.name = each.name
		for pair: Array in each.cards:
			deck.cards[pair[0]] = pair[1]
		if deck.problems():
			return null
		with.append(deck)
	var out := create(with, saved.level, saved.seed, saved.first)
	for action: Dictionary in saved.actions:
		if not out.state.legal_actions().has(action):
			return null
		out.perform(action)
	out.state.events.clear()
	return out if out.state.fingerprint() == saved.fingerprint else null
