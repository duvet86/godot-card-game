extends Control
## Build a deck from every card in the game.

const PICK := preload("res://scenes/ui/deck_pick.tscn")

var _draft: DeckData
var _picks: Array[DeckPick] = []


func _ready() -> void:
	var group := ""
	for card in Cards.sorted():
		var title := card.element_name() if card.is_creature() else ("Charms" if card.kind == CardData.Kind.CHARM else "Traps")
		if title != group:
			group = title
			var heading := Label.new()
			heading.theme_type_variation = &"Heading"
			heading.text = title
			if card.is_creature():
				heading.text += "   (strong against %s)" % CardData.ELEMENT_NAMES[CardData.BEATS[card.element]]
				heading.add_theme_color_override("font_color", card.color())
			%Groups.add_child(heading)
			%Groups.add_child(HFlowContainer.new())
			%Groups.get_child(-1).add_theme_constant_override("h_separation", 12)
			%Groups.get_child(-1).add_theme_constant_override("v_separation", 12)
		var pick: DeckPick = PICK.instantiate()
		%Groups.get_child(-1).add_child(pick)
		pick.show_card(card)
		pick.changed.connect(_change)
		pick.looked_at.connect(_look_at)
		_picks.append(pick)
	%Open.item_selected.connect(func(i: int) -> void: _open(%Open.get_item_metadata(i)))
	%DeckName.text_changed.connect(func(text: String) -> void: _draft.name = text)
	%SaveDeck.pressed.connect(_save)
	%Clear.pressed.connect(func() -> void:
		_draft.cards = {}
		_refresh())
	%Delete.pressed.connect(func() -> void:
		Save.delete_deck(_draft.id)
		_open("mossfire")
		%Problems.text = "Deck deleted.")
	_look_at(Cards.find("eldergrove"))


func open_chosen() -> void:
	_open(Save.setting("deck", "mossfire"))


## Starter decks open as a copy; your own open for editing.
func _open(id: String) -> void:
	_draft = DeckData.new()
	_draft.name = "New deck"
	for deck in Save.all_decks():
		if deck.id == id:
			_draft.cards = deck.cards.duplicate()
			_draft.name = deck.name if Save.decks.has(id) else deck.name + " remix"
			_draft.id = id if Save.decks.has(id) else ""
	%DeckName.text = _draft.name
	_refresh()


func _look_at(card: CardData) -> void:
	%Viewer.show_cards([card.id] as Array[String])
	%ViewerName.text = card.name


func _change(card: CardData, by: int) -> void:
	var count: int = _draft.cards.get(card.id, 0) + by
	if count > 0:
		_draft.cards[card.id] = count
	else:
		_draft.cards.erase(card.id)
	_refresh()


func _refresh() -> void:
	var full := _draft.total() >= DeckData.SIZE
	for pick in _picks:
		pick.show_count(_draft.cards.get(pick.card.id, 0), full)
	%Total.text = "%d of %d cards" % [_draft.total(), DeckData.SIZE]
	var problems := _draft.problems()
	%Problems.text = " ".join(problems) if problems else "Ready to play."
	%Delete.visible = _draft.id != ""
	var lines: PackedStringArray = []
	for id: String in _draft.cards:
		lines.append("%d  %s" % [_draft.cards[id], Cards.find(id).name])
	%List.text = "\n".join(lines)
	%Open.clear()
	%Open.add_item("Blank deck")
	%Open.set_item_metadata(0, "")
	for deck in Save.all_decks():
		%Open.add_item(deck.name)
		%Open.set_item_metadata(-1, deck.id)
		if deck.id == _draft.id:
			%Open.select(%Open.item_count - 1)
	if _draft.id == "":
		%Open.selected = -1
		%Open.text = "Choose a deck"


func _save() -> void:
	if _draft.id == "":
		_draft.id = "deck-%d" % int(Time.get_unix_time_from_system())
	_draft.name = _draft.name.strip_edges() if _draft.name.strip_edges() else "Untitled deck"
	_draft.about = "Your own deck"
	Save.store_deck(_draft)
	var legal := _draft.problems().is_empty()
	if legal:
		Save.set_setting("deck", _draft.id)
	_open(_draft.id)
	%Problems.text = "Saved and chosen for your next battle." if legal else "Saved. Finish it before you take it into battle."
