class_name MoveRow
extends Button
## One move: spark cost, name, effects and damage. A button on the board, plain text on cards.


func show_move(move: MoveData, damage: int, strong := false, knockout := false, too_dear := false) -> void:
	%Cost.text = str(move.cost)
	%Cost.theme_type_variation = &"CostShort" if too_dear else &"Cost"
	%Name.text = move.name
	%Effects.text = move.summary()
	%Effects.visible = %Effects.text != ""
	tooltip_text = move.explanation("\n")
	%Damage.text = str(damage)
	%Damage.theme_type_variation = &"DamageStrong" if strong else &"Damage"
	%Knockout.visible = knockout


## Fades the words and numbers of a move you can't use.
func set_faded(faded: bool) -> void:
	$Row.modulate.a = 0.5 if faded else 1.0
