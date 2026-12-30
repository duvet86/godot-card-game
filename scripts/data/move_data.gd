class_name MoveData
extends Resource
## One of a creature's two attacks.

## What the words that also appear on charms, traps and creatures' tags mean.
const TERMS := {
	Burn = "Burn hurts at the end of its owner's turn, then fades by 1.",
	Root = "A rooted creature can't attack or move on its next turn.",
	Shield = "Shield soaks up damage before health does.",
	Power = "A creature keeps its power until it's knocked out, even when it evolves. A new power replaces the old one.",
}

@export var name := ""
@export_range(0, 8) var cost := 0
@export_range(0, 20) var damage := 1

@export_group("Extra effects")
@export_range(0, 10) var burn := 0
@export var root := false
@export_range(0, 10) var splash := 0
@export_range(0, 10) var shield := 0
@export_range(0, 10) var heal := 0
@export_range(0, 5) var draw := 0

@export_group("One element only")
## Cinder: extra damage to a creature that is already burning.
@export_range(0, 10) var stoke := 0
## Bloom: heals every creature on the attacker's side.
@export_range(0, 10) var tend := 0
## Stone: adds the attacker's own Shield to the damage.
@export var ram := false
## Gale: lets the attacker's side change lanes once more this turn.
@export var drift := false
## Tide: spark the other side goes without next turn.
@export_range(0, 5) var ebb := 0


## Short list for a card or button, such as "Burn 2, Splash 1".
func summary() -> String:
	var parts: PackedStringArray = []
	if burn: parts.append("Burn %d" % burn)
	if root: parts.append("Root")
	if splash: parts.append("Splash %d" % splash)
	if shield: parts.append("Shield %d" % shield)
	if heal: parts.append("Heal %d" % heal)
	if draw: parts.append("Draw %d" % draw)
	if stoke: parts.append("Stoke %d" % stoke)
	if tend: parts.append("Tend %d" % tend)
	if ram: parts.append("Ram")
	if drift: parts.append("Drift")
	if ebb: parts.append("Ebb %d" % ebb)
	return ", ".join(parts)


## Full sentences, for the hint bar and for tooltips.
func explanation(between := " ") -> String:
	var parts: PackedStringArray = []
	if burn: parts.append(TERMS.Burn)
	if root: parts.append(TERMS.Root)
	if splash: parts.append("Splash also hits creatures in the lanes beside it.")
	if shield: parts.append(TERMS.Shield)
	if heal: parts.append("Healing goes to the attacker.")
	if draw: parts.append("You also draw a card.")
	if stoke: parts.append("Stoke does %d more damage to a burning creature." % stoke)
	if tend: parts.append("Tend heals all your creatures by %d." % tend)
	if ram: parts.append("Ram adds the attacker's own Shield to the damage.")
	if drift: parts.append("Drift lets you change lanes once more this turn.")
	if ebb: parts.append("Ebb leaves the other side %d less spark next turn." % ebb)
	return between.join(parts)
