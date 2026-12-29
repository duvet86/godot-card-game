class_name MoveData
extends Resource
## One of a creature's two attacks.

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


## Short list for a card or button, such as "Burn 2, Splash 1".
func summary() -> String:
	var parts: PackedStringArray = []
	if burn: parts.append("Burn %d" % burn)
	if root: parts.append("Root")
	if splash: parts.append("Splash %d" % splash)
	if shield: parts.append("Shield %d" % shield)
	if heal: parts.append("Heal %d" % heal)
	if draw: parts.append("Draw %d" % draw)
	return ", ".join(parts)


## Full sentences for the hint bar.
func explanation() -> String:
	var parts: PackedStringArray = []
	if burn: parts.append("Burn hurts at the end of its owner's turn, then fades by 1.")
	if root: parts.append("A rooted creature can't attack or move on its next turn.")
	if splash: parts.append("Splash also hits creatures in the lanes beside it.")
	if shield: parts.append("Shield soaks up damage before health does.")
	if heal: parts.append("Healing goes to the attacker.")
	if draw: parts.append("You also draw a card.")
	return " ".join(parts)
