class_name DeckData
extends Resource
## A ready-made deck. Every .tres file in res://data/decks is offered on the home screen.

const SIZE := 30
const MAX_COPIES := 3
const MIN_FIRST_FORMS := 8

@export var name := ""
@export var about := ""
## Card id to number of copies.
@export var cards: Dictionary = {}

var id := ""


func total() -> int:
	var n := 0
	for count: int in cards.values():
		n += count
	return n


func card_list() -> Array[String]:
	var out: Array[String] = []
	for card_id: String in cards:
		for i in int(cards[card_id]):
			out.append(card_id)
	return out


## The creatures here that nothing else in the deck evolves from: the end of each line.
func final_forms() -> Array[String]:
	var evolving := {}
	for card_id: String in cards:
		evolving[Cards.find(card_id).evolves_from] = true
	var out: Array[String] = []
	for card_id: String in cards:
		if Cards.find(card_id).is_creature() and not evolving.has(card_id):
			out.append(card_id)
	return out


## The whole evolution line of every creature here, including forms the deck doesn't have.
func evolution_lines() -> Array[Array]:
	var lines := Cards.evolution_lines()
	var out: Array[Array] = []
	for card_id: String in cards:
		for line in lines:
			if card_id in line and line not in out:
				out.append(line)
	return out


## Up to `count` creatures to show for this deck, furthest evolved first.
func champions(count := 4) -> Array[String]:
	var ids := final_forms()
	var out: Array[String] = []
	for form in [3, 2, 1]:
		out.append_array(ids.filter(func(card_id: String) -> bool: return Cards.find(card_id).form == form))
	return out.slice(0, count)


## Everything that stops this deck being played. Empty means it's legal.
func problems() -> PackedStringArray:
	var out: PackedStringArray = []
	if total() != SIZE:
		out.append("Needs %d cards, has %d." % [SIZE, total()])
	var first_forms := 0
	for card_id: String in cards:
		var card := Cards.find(card_id)
		if card == null:
			out.append("Unknown card: %s." % card_id)
			continue
		if cards[card_id] > MAX_COPIES:
			out.append("No more than %d copies of %s." % [MAX_COPIES, card.name])
		if card.form == 1:
			first_forms += cards[card_id]
	if first_forms < MIN_FIRST_FORMS:
		out.append("Needs at least %d first-form creatures, has %d." % [MIN_FIRST_FORMS, first_forms])
	return out
