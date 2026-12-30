extends Node
## Loads every card and starter deck. Use Cards.find("grittle") from anywhere.

const CARD_FOLDER := "res://data/cards"
const DECK_FOLDER := "res://data/decks"

var all: Dictionary[String, CardData] = {}
var starters: Dictionary[String, DeckData] = {}


func _init() -> void:
	for file in ResourceLoader.list_directory(CARD_FOLDER):
		var card := load(CARD_FOLDER.path_join(file)) as CardData
		card.id = file.get_basename()
		all[card.id] = card
	for file in ResourceLoader.list_directory(DECK_FOLDER):
		var deck := load(DECK_FOLDER.path_join(file)) as DeckData
		deck.id = file.get_basename()
		starters[deck.id] = deck


func find(id: String) -> CardData:
	return all.get(id)


## The charm that gives this power.
func with_power(power: CardData.Effect) -> CardData:
	for card: CardData in all.values():
		if card.effect == power:
			return card
	return null


## Every line of creatures that evolve into each other, as ids from first form to last.
func evolution_lines() -> Array[Array]:
	var evolving := {}
	for card: CardData in all.values():
		evolving[card.evolves_from] = true
	var out: Array[Array] = []
	for card: CardData in all.values():
		if not card.is_creature() or evolving.has(card.id):
			continue
		var line := [card.id]
		while find(line[0]).evolves_from:
			line.push_front(find(line[0]).evolves_from)
		out.append(line)
	return out


## All cards, grouped by kind and element, first forms before later ones.
func sorted() -> Array[CardData]:
	var out: Array[CardData] = []
	out.assign(all.values())
	out.sort_custom(func(a: CardData, b: CardData) -> bool:
		if a.kind != b.kind: return a.kind < b.kind
		if a.element != b.element: return a.element < b.element
		if a.form != b.form: return a.form < b.form
		return a.name < b.name)
	return out
