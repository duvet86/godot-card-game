extends Control
## Pick a deck, a rival and start.

signal start_requested(decks: Array[DeckData], level: Rival.Level)
signal battle_continued
signal gauntlet_requested(deck: DeckData)
signal gauntlet_abandoned

const DECK_BUTTON := preload("res://scenes/ui/deck_button.tscn")
const EVOLUTION_LINE := preload("res://scenes/ui/evolution_line.tscn")

## The gauntlet being played, or null.
var run: Gauntlet

## Whether an ordinary match is waiting to be continued. A gauntlet match has its own button.
var unfinished := false

var _chosen := ""
var _sure := false
var _sure_to_replace := false


func _ready() -> void:
	%Start.pressed.connect(_start)
	%Continue.pressed.connect(func() -> void: battle_continued.emit())
	%StartGauntlet.pressed.connect(func() -> void: gauntlet_requested.emit(_find_deck(_chosen)))
	%Abandon.pressed.connect(_abandon)
	%Tips.toggled.connect(Tips.set_enabled)
	for speed: String in Battle.SPEEDS:
		%Speed.add_item(speed)
		if speed == Save.setting("rival_speed", "Normal"):
			%Speed.select(%Speed.item_count - 1)
	%Speed.item_selected.connect(func(i: int) -> void: Save.set_setting("rival_speed", %Speed.get_item_text(i)))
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
			Save.set_setting("deck", deck.id)
			_show_evolutions(deck))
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
	_show_evolutions(_find_deck(_chosen))
	_sure_to_replace = false
	%Start.text = "Start battle"
	%Continue.visible = unfinished
	%Start.theme_type_variation = &"" if %Continue.visible else &"Primary"
	_show_gauntlet()


## The deck's evolution lines, with the first one in the 3D scene.
func _show_evolutions(deck: DeckData) -> void:
	%LinesTitle.text = "%s's evolutions" % deck.name
	for child in %Lines.get_children():
		%Lines.remove_child(child)
		child.queue_free()
	var group := ButtonGroup.new()
	for line in deck.evolution_lines():
		var button: EvolutionLine = EVOLUTION_LINE.instantiate()
		%Lines.add_child(button)
		button.show_line(line, deck.cards)
		button.button_group = group
		button.pressed.connect(func() -> void: %Showcase.show_cards(button.owned))
		if button.get_index() == 0:
			button.button_pressed = true
			%Showcase.show_cards(button.owned)


func _show_gauntlet() -> void:
	_sure = false
	%Abandon.text = "Abandon run"
	%Abandon.visible = run != null
	var won: int = Save.setting("gauntlets_won", 0)
	var record := "   Gauntlets won: %d" % won if won else ""
	if run == null:
		%StartGauntlet.text = "Start gauntlet"
		%GauntletAbout.text = "Take the deck chosen above against all five starter decks, and improve it as you go." + record
	elif run.stage() in [Gauntlet.Stage.WON, Gauntlet.Stage.LOST]:
		%StartGauntlet.text = "See how it went"
		%GauntletAbout.text = "Your run with %s is over." % run.deck_name + record
		%Abandon.hide()
	else:
		%StartGauntlet.text = "Continue gauntlet"
		%GauntletAbout.text = "Playing %s: match %d of %d." % [run.deck_name, run.wins + 1, Gauntlet.LENGTH] + record


## Asks for a second press, because a run can't be brought back.
func _abandon() -> void:
	if _sure:
		gauntlet_abandoned.emit()
		return
	_sure = true
	%Abandon.text = "Really abandon it?"


## A legal deck by id, or any at all if there's none with that id.
func _find_deck(id: String) -> DeckData:
	var legal := Save.all_decks().filter(func(d: DeckData) -> bool: return d.problems().is_empty())
	for deck: DeckData in legal:
		if deck.id == id:
			return deck
	return legal.pick_random()


## Asks for a second press if there's an unfinished match, because only one is kept.
func _start() -> void:
	if unfinished and not _sure_to_replace:
		_sure_to_replace = true
		%Start.text = "Replace old match?"
		return
	var decks: Array[DeckData] = [_find_deck(_chosen), _find_deck(%RivalDeck.get_selected_metadata())]
	start_requested.emit(decks, %Skill.selected as Rival.Level)
