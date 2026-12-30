class_name EvolutionLine
extends Button
## Creatures that evolve into each other, first form to last, on the home screen.

const MISSING := Color(1, 1, 1, 0.35)

## The creatures in this line that the deck has.
var owned: Array[String] = []


## `deck_cards` is DeckData.cards. Creatures it doesn't have are greyed out.
func show_line(ids: Array, deck_cards: Dictionary) -> void:
	for i in ids.size():
		if i > 0:
			var arrow := Label.new()
			arrow.text = ">"
			arrow.theme_type_variation = &"Soft"
			%Forms.add_child(arrow)
		var card := Cards.find(ids[i])
		var has_it := deck_cards.has(card.id)
		if has_it:
			owned.append(card.id)
		_add_form(card, has_it)
	_tint(Cards.find(ids[0]).color())


func _add_form(card: CardData, has_it: bool) -> void:
	var form: Control = %Form.duplicate()
	form.get_node("Picture").texture = card.picture
	form.get_node("Name").text = card.name
	form.get_node("Picture/Missing").visible = not has_it
	form.get_node("Picture").self_modulate = Color.WHITE if has_it else MISSING
	form.get_node("Name").self_modulate = Color.WHITE if has_it else MISSING
	form.set_meta("card", card)
	form.show()
	%Forms.add_child(form)


func _tint(color: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var style: StyleBoxFlat = get_theme_stylebox(state).duplicate()
		style.bg_color = style.bg_color.lerp(color, 0.25)
		add_theme_stylebox_override(state, style)


## The facts about whichever creature the mouse is over.
func _get_tooltip(at_position: Vector2) -> String:
	for form: Control in %Forms.get_children():
		if form.has_meta("card") and form.get_global_rect().has_point(get_global_transform() * at_position):
			var card: CardData = form.get_meta("card")
			return "%s\n%s" % [card.name, card.facts(true)]
	return ""


## The usual tooltip can't show the element in its colour.
func _make_custom_tooltip(for_text: String) -> Object:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.add_theme_font_size_override("normal_font_size", 15)
	label.text = for_text
	return label
