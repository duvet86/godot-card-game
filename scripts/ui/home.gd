extends Control
## Pick a deck, a rival and start.

signal start_requested(decks: Array[DeckData], level: Rival.Level)

const DECK_BUTTON := preload("res://scenes/ui/deck_button.tscn")

var _chosen := ""


func _ready() -> void:
	%Start.pressed.connect(_start)
	%Tips.toggled.connect(Tips.set_enabled)
	refresh()


func refresh() -> void:
	%Tips.set_pressed_no_signal(Tips.enabled())
	_chosen = Save.setting("deck", "mossfire")
	var rival_was: String = %RivalDeck.get_selected_metadata() if %RivalDeck.item_count else ""
	%RivalDeck.clear()
	%RivalDeck.add_item("Surprise me")
	%RivalDeck.set_item_metadata(0, "")
	for child in %Decks.get_children():
		child.queue_free()
	var group := ButtonGroup.new()
	var known := false
	for deck in Save.all_decks():
		var legal := deck.problems().is_empty()
		var button: DeckButton = DECK_BUTTON.instantiate()
		%Decks.add_child(button)
		button.show_deck(deck, legal)
		button.button_group = group
		button.pressed.connect(func() -> void:
			_chosen = deck.id
			Save.set_setting("deck", deck.id))
		if deck.id == _chosen and legal:
			button.button_pressed = true
			known = true
		if legal:
			%RivalDeck.add_item(deck.name)
			%RivalDeck.set_item_metadata(-1, deck.id)
			if deck.id == rival_was:
				%RivalDeck.select(%RivalDeck.item_count - 1)
	if not known:
		_chosen = "mossfire"


func _start() -> void:
	var legal := Save.all_decks().filter(func(d: DeckData) -> bool: return d.problems().is_empty())
	var find := func(id: String) -> DeckData:
		for deck: DeckData in legal:
			if deck.id == id:
				return deck
		return legal.pick_random()
	start_requested.emit([find.call(_chosen), find.call(%RivalDeck.get_selected_metadata())] as Array[DeckData], %Skill.selected as Rival.Level)
