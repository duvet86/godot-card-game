class_name DeckButton
extends Button
## A deck to choose on the home screen.


func show_deck(deck: DeckData, legal: bool) -> void:
	disabled = not legal
	%Name.text = deck.name
	%About.text = deck.about if legal else "Unfinished"
	var lead: CardData = null
	var elements := {}
	for id in deck.card_list():
		var card := Cards.find(id)
		if card and card.is_creature():
			elements[card.element] = true
			if lead == null or card.form > lead.form:
				lead = card
	if lead:
		%Picture.texture = lead.picture
	for element: CardData.Element in elements:
		var chip := Label.new()
		chip.text = CardData.ELEMENT_NAMES[element]
		chip.theme_type_variation = &"Chip"
		var style: StyleBoxFlat = chip.get_theme_stylebox("normal", &"Chip").duplicate()
		style.bg_color = CardData.ELEMENT_COLORS[element]
		chip.add_theme_stylebox_override("normal", style)
		%Elements.add_child(chip)
	_show_record(Save.record(deck.id))


## "Won 7 of 10" at the end of the bottom row, with each rival level in the tooltip.
func _show_record(record: Dictionary) -> void:
	if record.is_empty():
		return
	var won := 0
	var played := 0
	var lines: PackedStringArray = []
	for level: Rival.Level in Rival.Level.values():
		if record.has(level):
			won += record[level][0]
			played += record[level][1]
			lines.append("Against %s: won %d of %d" % [Rival.LEVEL_NAMES[level], record[level][0], record[level][1]])
	var label := Label.new()
	label.text = "Won %d of %d" % [won, played]
	label.theme_type_variation = &"Soft"
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	%Elements.add_child(label)
	tooltip_text = "\n".join(lines)
