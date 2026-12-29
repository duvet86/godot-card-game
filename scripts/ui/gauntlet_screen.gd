class_name GauntletScreen
extends Control
## Between the matches of a gauntlet: who's next, and the reward for winning.

## The run changed and should be saved.
signal changed
signal fight_requested
## The run is over and the player has finished with it.
signal closed

const CARD_VIEW := preload("res://scenes/ui/card_view.tscn")

var _run: Gauntlet
var _added := ""
var _removed := ""


func _ready() -> void:
	%Keep.pressed.connect(func() -> void:
		_run.keep_deck()
		changed.emit()
		fight_requested.emit())
	%Next.pressed.connect(_next)
	%SaveDeck.pressed.connect(_save_deck)


func show_run(run: Gauntlet) -> void:
	_run = run
	_added = ""
	_removed = ""
	var stage := run.stage()
	var number := run.wins + 1
	match stage:
		Gauntlet.Stage.FIGHT:
			%Title.text = "Match %d of %d" % [number, Gauntlet.LENGTH]
			%About.text = "Next up: %s, playing %s." % [run.rival_deck().name, Rival.LEVEL_NAMES[run.level()]]
		Gauntlet.Stage.REWARD:
			%Title.text = "Match %d won!" % run.wins
			%About.text = "Choose a card for your deck, then the card it replaces."
		Gauntlet.Stage.WON:
			%Title.text = "Gauntlet won!"
			%About.text = "You beat all five decks. Save your final deck to use it in other battles."
		Gauntlet.Stage.LOST:
			%Title.text = "The run ends here"
			%About.text = "You won %d of %d matches." % [run.wins, Gauntlet.LENGTH]
	%Retries.text = "Retries left: %d" % maxi(0, run.retries)
	%Retries.visible = stage in [Gauntlet.Stage.FIGHT, Gauntlet.Stage.REWARD]
	%Reward.visible = stage == Gauntlet.Stage.REWARD
	%Keep.visible = stage == Gauntlet.Stage.REWARD
	%SaveDeck.visible = stage == Gauntlet.Stage.WON
	%SaveDeck.disabled = false
	%SaveDeck.text = "Save this deck"
	_show_rivals()
	_show_creatures()
	_show_offer()
	_show_deck()
	_update_next()


func _show_rivals() -> void:
	_empty(%Rivals)
	for i in Gauntlet.LENGTH:
		var label := Label.new()
		label.text = "%s\n%s" % [Cards.starters[_run.rivals[i]].name, "Beaten" if i < _run.wins else Rival.LEVEL_NAMES[Gauntlet.LEVELS[i]]]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 140
		var next := i == _run.wins and _run.stage() != Gauntlet.Stage.LOST
		label.theme_type_variation = &"TargetLabel" if next else &"Tag"
		label.modulate.a = 0.55 if i < _run.wins else 1.0
		%Rivals.add_child(label)


## Says so when starting the next match would put an end to an ordinary one.
func warn_about_battle(unfinished: bool) -> void:
	%Warning.visible = unfinished and _run.stage() in [Gauntlet.Stage.FIGHT, Gauntlet.Stage.REWARD]


## The next rival's fully evolved creatures, with the biggest in the middle.
func _show_creatures() -> void:
	var stage := _run.stage()
	%Middle.visible = stage in [Gauntlet.Stage.FIGHT, Gauntlet.Stage.REWARD]
	if not %Middle.visible:
		%Showcase.show_cards([] as Array[String])
		return
	var rival := _run.rival_deck()
	# Beside the cards on offer there's less room, so say whose creatures these are.
	%CreaturesTitle.text = "Next rival: %s, playing %s" % [rival.name, Rival.LEVEL_NAMES[_run.level()]]
	%CreaturesTitle.visible = stage == Gauntlet.Stage.REWARD
	%Showcase.custom_minimum_size.y = 170 if stage == Gauntlet.Stage.REWARD else 400
	var line: Array[String] = []
	var small: Array[String] = []
	for id in rival.final_forms():
		(line if Cards.find(id).form == 3 else small).append(id)
	if small:
		line.push_front(small.pop_front())
	line.append_array(small)
	%Showcase.show_cards(line)


func _show_offer() -> void:
	_empty(%Offer)
	%Offer.visible = not _run.offer.is_empty()
	for id in _run.offer:
		var view: CardView = CARD_VIEW.instantiate()
		%Offer.add_child(view)
		view.show_card(Cards.find(id))
		view.pressed.connect(func() -> void:
			Sound.play("pick")
			_added = id
			if not _run.can_swap(id, _removed):
				_removed = ""
			for each: CardView in %Offer.get_children():
				each.set_state(true, each.card.id == id)
			_show_deck()
			_update_next())


## The cards you could give up. Greyed out until one is allowed to make way.
func _show_deck() -> void:
	_empty(%Deck)
	var group := ButtonGroup.new()
	for card in Cards.sorted():
		if not _run.cards.has(card.id):
			continue
		var button := Button.new()
		button.text = "%s x%d" % [card.name, _run.cards[card.id]]
		button.tooltip_text = _describe(card)
		button.toggle_mode = true
		button.button_group = group
		button.disabled = not _run.can_swap(_added, card.id) if _added else true
		button.set_pressed_no_signal(card.id == _removed)
		button.pressed.connect(func() -> void:
			_removed = card.id
			_update_next())
		%Deck.add_child(button)


func _describe(card: CardData) -> String:
	if not card.is_creature():
		return "Costs %d. %s" % [card.cost, card.text]
	var lines: PackedStringArray = ["%s, costs %d, %d HP" % [card.element_name(), card.cost, card.health]]
	if card.evolves_from:
		lines.append("Evolves from " + Cards.find(card.evolves_from).name)
	for move in card.moves:
		lines.append(("%s (%d spark): %d damage. %s" % [move.name, move.cost, move.damage, move.summary()]).strip_edges())
	return "\n".join(lines)


func _update_next() -> void:
	match _run.stage():
		Gauntlet.Stage.FIGHT: %Next.text = "Start match"
		Gauntlet.Stage.REWARD: %Next.text = "Swap and play next match"
		_: %Next.text = "Done"
	%Next.disabled = _run.stage() == Gauntlet.Stage.REWARD and (_added == "" or _removed == "")
	%DeckTitle.text = "Swap it for one of your cards" if _added else "Your deck"


func _next() -> void:
	match _run.stage():
		Gauntlet.Stage.REWARD:
			if _run.swap(_added, _removed):
				changed.emit()
				fight_requested.emit()
		Gauntlet.Stage.FIGHT: fight_requested.emit()
		_: closed.emit()


func _save_deck() -> void:
	var deck := _run.deck()
	deck.id = "deck-%d" % int(Time.get_unix_time_from_system())
	deck.name = "%s champion" % deck.name
	deck.about = "Won the gauntlet"
	Save.store_deck(deck)
	%SaveDeck.disabled = true
	%SaveDeck.text = "Saved"


func _empty(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
