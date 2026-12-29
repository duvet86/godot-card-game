class_name Gauntlet
extends RefCounted
## A run against every starter deck in turn, getting harder. Winning a match lets you swap a
## card in your deck for one of three on offer. Like the match rules, this uses no nodes.

enum Stage { FIGHT, REWARD, WON, LOST }

const LEVELS: Array[Rival.Level] = [
	Rival.Level.RELAXED, Rival.Level.RELAXED, Rival.Level.SHARP, Rival.Level.SHARP, Rival.Level.HARD,
]
const LENGTH := 5
const RETRIES := 1
const OFFERED := 3

var deck_name := ""
## The run's own copy of the deck: card id to number of copies.
var cards: Dictionary = {}
## Starter deck ids, in the order you meet them.
var rivals: Array[String] = []
var wins := 0
## Losses still allowed. -1 means the run is over.
var retries := RETRIES
## Ids of the cards to choose from, or empty when there is nothing to choose.
var offer: Array[String] = []


static func create(deck: DeckData, random_seed: int) -> Gauntlet:
	var run := Gauntlet.new()
	run.deck_name = deck.name
	run.cards = deck.cards.duplicate()
	run.rivals = _pick(Cards.starters.keys(), LENGTH, random_seed)
	return run


func stage() -> Stage:
	if retries < 0:
		return Stage.LOST
	if wins >= LENGTH:
		return Stage.WON
	return Stage.REWARD if offer else Stage.FIGHT


func deck() -> DeckData:
	var out := DeckData.new()
	out.name = deck_name
	out.cards = cards.duplicate()
	return out


func rival_deck() -> DeckData:
	return Cards.starters[rivals[wins]]


func level() -> Rival.Level:
	return LEVELS[wins]


## Records how the current match went.
func report(won: bool, random_seed: int) -> void:
	if stage() != Stage.FIGHT:
		return
	if not won:
		retries -= 1
		return
	wins += 1
	if wins < LENGTH:
		offer = _pick(Cards.all.keys().filter(_useful), OFFERED, random_seed)


## Whether the deck has room for this card, and the form it evolves from.
func _useful(id: String) -> bool:
	var from := Cards.find(id).evolves_from
	return cards.get(id, 0) < DeckData.MAX_COPIES and (from == "" or cards.has(from))


func can_swap(added: String, removed: String) -> bool:
	if added == removed or not cards.has(removed):
		return false
	var after := _swapped(added, removed)
	var from := Cards.find(added).evolves_from
	return after.problems().is_empty() and (from == "" or after.cards.has(from))


## Takes a card from the offer in place of one in the deck. Returns false if that isn't allowed.
func swap(added: String, removed: String) -> bool:
	if added not in offer or not can_swap(added, removed):
		return false
	cards = _swapped(added, removed).cards
	offer.clear()
	return true


func keep_deck() -> void:
	offer.clear()


func _swapped(added: String, removed: String) -> DeckData:
	var out := deck()
	out.cards[removed] -= 1
	if out.cards[removed] == 0:
		out.cards.erase(removed)
	out.cards[added] = out.cards.get(added, 0) + 1
	return out


func to_save() -> Dictionary:
	return {deck_name = deck_name, cards = cards.duplicate(), rivals = Array(rivals), wins = wins,
			retries = retries, offer = Array(offer)}


## The saved run, or null if there isn't one or its cards or decks no longer exist.
static func from_save(saved: Dictionary) -> Gauntlet:
	if not saved.has_all(["deck_name", "cards", "rivals", "wins", "retries", "offer"]):
		return null
	var run := Gauntlet.new()
	run.deck_name = saved.deck_name
	run.cards = saved.cards.duplicate()
	run.rivals.assign(saved.rivals)
	run.wins = saved.wins
	run.retries = saved.retries
	run.offer.assign(saved.offer)
	if run.rivals.size() != LENGTH or not Cards.starters.has_all(run.rivals) \
			or not Cards.all.has_all(run.offer) or run.deck().problems():
		return null
	return run


static func _pick(from: Array, count: int, random_seed: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var left := from.duplicate()
	var out: Array[String] = []
	while left and out.size() < count:
		out.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return out
