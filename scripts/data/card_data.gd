class_name CardData
extends Resource
## One card. Every .tres file in res://data/cards is loaded when the game starts.
## The file name (without .tres) is the card's id, which decks and evolutions refer to.

enum Kind { CREATURE, CHARM, TRAP }
enum Element { NONE, CINDER, BLOOM, STONE, GALE, TIDE }
enum Target { NONE, ALLY, ENEMY }
enum Effect {
	NONE,
	HEAL, SHIELD, REFRESH, FETCH, ROOT, ZAP, DRAW, # charms
	SPIKES, STOP, BURN, TRIP, # traps
	FANGS, THORNS, BRAND, REGROW, # powers: charms that last
	WALL, MIRROR, LEECH, # more traps
}

## Effects that stay on a creature until it's knocked out or gets another one.
const POWERS: Array[Effect] = [Effect.FANGS, Effect.THORNS, Effect.BRAND, Effect.REGROW]

## Each element is strong against the one it maps to.
const BEATS := {
	Element.CINDER: Element.BLOOM,
	Element.BLOOM: Element.STONE,
	Element.STONE: Element.GALE,
	Element.GALE: Element.TIDE,
	Element.TIDE: Element.CINDER,
}
const ELEMENT_NAMES := ["", "Cinder", "Bloom", "Stone", "Gale", "Tide"]
const ELEMENT_COLORS: Array[Color] = [
	Color("ecd8a6"), Color("f0a24e"), Color("a9c763"), Color("cdb99e"), Color("c5c0f0"), Color("7cc6d2"),
]

@export var name := ""
@export var kind := Kind.CREATURE
@export_range(0, 8) var cost := 1
@export var model: PackedScene
@export var picture: Texture2D

@export_group("Creature")
@export var element := Element.NONE
## 1 is a first form, which can be played straight into a lane.
@export_range(0, 3) var form := 0
## Id of the card this evolves from. Leave empty for first forms.
@export var evolves_from := ""
@export_range(0, 40) var health := 0
@export var moves: Array[MoveData] = []

@export_group("Charm or trap")
@export var effect := Effect.NONE
@export var target := Target.NONE
@export_multiline var text := ""

## Filled in from the file name when the card is loaded.
var id := ""


func is_creature() -> bool:
	return kind == Kind.CREATURE


func is_power() -> bool:
	return effect in POWERS


func element_name() -> String:
	return ELEMENT_NAMES[element]


func color() -> Color:
	return Color("aebccb") if kind == Kind.TRAP else ELEMENT_COLORS[element]


## What the effects on this card do, for its tooltip. Empty if there's nothing to explain.
func explanation() -> String:
	var parts: PackedStringArray = []
	for move in moves:
		if move.summary():
			parts.append("%s\n%s" % [move.name, move.explanation("\n")])
	if parts:
		return "\n\n".join(parts)
	for word: String in MoveData.TERMS:
		if word in text:
			parts.append(MoveData.TERMS[word])
	return "\n".join(parts)


## Cost, health and moves, for tooltips where the card itself isn't shown.
func facts() -> String:
	if not is_creature():
		return "Costs %d. %s" % [cost, text]
	var lines: PackedStringArray = ["%s, costs %d, %d HP" % [element_name(), cost, health]]
	if evolves_from:
		lines.append("Evolves from " + Cards.find(evolves_from).name)
	for move in moves:
		lines.append(("%s (%d spark): %d damage. %s" % [move.name, move.cost, move.damage, move.summary()]).strip_edges())
	return "\n".join(lines)
