class_name Details
extends PanelContainer
## Everything about the card or creature under the mouse during a battle.
## It ignores the mouse itself, so it never blocks a click.

const TRAP_COLOR := Color("aebccb")
const FORMS := ["", "First form", "Second form", "Final form"]


func show_card(card: CardData, tip: String) -> void:
	_fill(card.name, card.cost, card_text(card), tip, card.color())


func show_creature(kith: Kith, foe: Kith, tip: String) -> void:
	_fill(kith.card.name, kith.card.cost, creature_text(kith, foe), tip, kith.card.color())


func show_secret_trap() -> void:
	_fill("Face-down trap", -1, "Your rival's secret. It's waiting for you to attack in this lane.", "", TRAP_COLOR)


## `color` is the card's own, on the name and the panel's edge.
func _fill(title: String, cost: int, body: String, tip: String, color: Color) -> void:
	%Title.text = title
	%Title.add_theme_color_override("font_color", color)
	var edge: StyleBoxFlat = get_theme_stylebox("panel", &"PopupBox").duplicate()
	edge.border_color = color
	edge.border_width_top = 5
	add_theme_stylebox_override("panel", edge)
	%Spark.text = "%d spark" % cost if cost >= 0 else ""
	%Body.text = body
	%Tip.text = tip
	%TipBox.visible = tip != ""


## Puts the panel next to `target`, inside `room`: above a card, or to one side of a lane.
func place(target: Rect2, room: Rect2, above: bool) -> void:
	reset_size()
	var at := Vector2(target.get_center().x - size.x / 2.0, room.end.y - size.y)
	if not above:
		at = Vector2(target.end.x + 8.0, target.position.y)
		if at.x + size.x > room.end.x:
			at.x = target.position.x - size.x - 8.0
	global_position = at.clamp(room.position, (room.end - size).max(room.position))


# ---------- What it says ----------

static func card_text(card: CardData) -> String:
	if card.is_creature():
		return "\n".join([_creature_facts(card, "%d HP" % card.health), "", _moves(card)])
	var kind := "Trap" if card.kind == CardData.Kind.TRAP else "Power charm" if card.is_power() else "Charm"
	var lines: PackedStringArray = [kind, "", card.text]
	if card.explanation():
		lines.append(_soft(card.explanation()))
	return "\n".join(lines)


static func creature_text(kith: Kith, foe: Kith) -> String:
	var lines: PackedStringArray = [_creature_facts(kith.card, "%d of %d HP" % [kith.health_left(), kith.card.health]), ""]
	for state in states(kith):
		lines.append("%s: %s" % [_bright(state.name), state.meaning])
	if lines.size() > 2:
		lines.append("")
	lines.append(_moves(kith.card, kith, foe))
	return "\n".join(lines)


## The temporary and lasting states a creature is in, as {name, tag, meaning}. `tag` is the theme type.
## A `label` replaces the name on the tag.
static func states(kith: Kith) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if kith.guarding:
		out.append({name = "Guarding", label = "Guarding: half damage", tag = &"TagBright", meaning = "Takes half damage, and costs no health if knocked out."})
	if kith.power:
		var card := Cards.with_power(kith.power)
		out.append({name = card.name, tag = &"TagBright", meaning = card.text})
	if kith.boost:
		out.append({name = "Infused +%d" % kith.boost, tag = &"TagHot", meaning = "Its next attack does %d more damage." % kith.boost})
	if kith.shield:
		out.append({name = "Shield %d" % kith.shield, tag = &"Tag", meaning = MoveData.TERMS.Shield})
	if kith.burn:
		out.append({name = "Burn %d" % kith.burn, tag = &"TagHot", meaning = MoveData.TERMS.Burn})
	if kith.rooted:
		out.append({name = "Rooted", tag = &"Tag", meaning = MoveData.TERMS.Root})
	return out


static func _creature_facts(card: CardData, health: String) -> String:
	var strong: CardData.Element = CardData.BEATS[card.element]
	var weak: CardData.Element = CardData.BEATS.find_key(card.element)
	var lines: PackedStringArray = [
		"%s, %s, %s" % [CardData.colored_element(card.element), FORMS[card.form].to_lower(), health],
		"Strong against %s, weak to %s" % [CardData.colored_element(strong), CardData.colored_element(weak)],
	]
	for line in Cards.evolution_lines():
		if card.id in line and line.size() > 1:
			lines.append(" > ".join(line.map(func(id: String) -> String:
				return _bright(card.name) if id == card.id else Cards.find(id).name)))
	return "\n".join(lines)


## Both moves. With a creature in a lane, the damage is what each would do right now,
## and words already explained by its states aren't explained again.
static func _moves(card: CardData, kith: Kith = null, foe: Kith = null) -> String:
	var lines: PackedStringArray = []
	var explained := {}
	for state in states(kith) if kith else []:
		explained[state.meaning] = true
	for i in card.moves.size():
		var move := card.moves[i]
		var damage := MatchState.attack_damage(kith, i, foe) if kith else move.damage
		var usual := "" if damage == move.damage else " now, usually %d" % move.damage
		var effects := ". " + move.summary() if move.summary() else ""
		lines.append("%s  %d spark, %d damage%s%s" % [_bright(move.name), move.cost, damage, usual, effects])
		for sentence in move.explanation("\n").split("\n", false):
			if not explained.has(sentence):
				explained[sentence] = true
				lines.append(_soft(sentence))
	return "\n".join(lines)


static func _bright(text: String) -> String:
	return "[color=ffcf4a]%s[/color]" % text


static func _soft(text: String) -> String:
	return "[color=b5cbc2]%s[/color]" % text
