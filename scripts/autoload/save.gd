extends Node
## Settings, the player's own decks, how each deck has done and which tips they have finished with.

const PATH := "user://kithwild.cfg"

var decks: Dictionary[String, DeckData] = {}
var _file := ConfigFile.new()


func _ready() -> void:
	_file.load(PATH)
	if not _file.has_section("decks"):
		return
	for id in _file.get_section_keys("decks"):
		var saved: Dictionary = _file.get_value("decks", id)
		var deck := DeckData.new()
		deck.id = id
		deck.name = saved.name
		deck.about = "Your own deck"
		deck.cards = saved.cards
		decks[id] = deck


func setting(key: String, default: Variant) -> Variant:
	return _file.get_value("settings", key, default)


func set_setting(key: String, value: Variant) -> void:
	_file.set_value("settings", key, value)
	_file.save(PATH)


func store_deck(deck: DeckData) -> void:
	decks[deck.id] = deck
	_file.set_value("decks", deck.id, {name = deck.name, cards = deck.cards})
	_file.save(PATH)


func delete_deck(id: String) -> void:
	decks.erase(id)
	_file.erase_section_key("decks", id)
	if _file.has_section_key("records", id):
		_file.erase_section_key("records", id)
	_file.save(PATH)


## Counts a finished match for a deck, unless the deck is no longer there.
func add_result(id: String, level: Rival.Level, won: bool) -> void:
	if not (Cards.starters.has(id) or decks.has(id)):
		return
	var results := record(id)
	var at_level: Array = results.get_or_add(level, [0, 0])
	at_level[0] += int(won)
	at_level[1] += 1
	_file.set_value("records", id, results)
	_file.save(PATH)


## How a deck has done against each rival level: Rival.Level to [won, played].
func record(id: String) -> Dictionary:
	return _file.get_value("records", id, {}).duplicate(true)


## Starter decks followed by the player's own.
func all_decks() -> Array[DeckData]:
	var out: Array[DeckData] = []
	out.assign(Cards.starters.values())
	out.append_array(decks.values())
	return out
