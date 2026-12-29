class_name Zone
extends Control
## The interface over one player's half of one lane: the creature's panel, its status tags,
## and the drop target for cards.

signal action_chosen(action: Dictionary)
signal move_pointed(lane: int, move: int)
signal move_left
signal asked_about(side: int, lane: int)

@export_range(0, 1) var side := 0
@export_range(0, 2) var lane := 0

## Set by the battle screen: finds what dropping a hand card here would do, or {}.
var find_action: Callable
var _target_action := {}

@onready var _moves: Array[MoveRow] = [%Move1, %Move2]


func _ready() -> void:
	%Target.pressed.connect(func() -> void: action_chosen.emit(_target_action))
	%Target.set_drag_forwarding(Callable(), _can_drop_data, _drop_data)
	%Guard.pressed.connect(func() -> void: action_chosen.emit({type = "guard", lane = lane}))
	%Left.pressed.connect(func() -> void: action_chosen.emit({type = "shift", lane = lane, to = lane - 1}))
	%Right.pressed.connect(func() -> void: action_chosen.emit({type = "shift", lane = lane, to = lane + 1}))
	for i in _moves.size():
		_moves[i].pressed.connect(func() -> void: action_chosen.emit({type = "attack", lane = lane, move = i}))
		_moves[i].mouse_entered.connect(func() -> void: if not _moves[i].disabled: move_pointed.emit(lane, i))
		_moves[i].focus_entered.connect(func() -> void: if not _moves[i].disabled: move_pointed.emit(lane, i))
		_moves[i].mouse_exited.connect(move_left.emit)
		_moves[i].focus_exited.connect(move_left.emit)
	if side == 1:
		# The rival's panel sits at the top of its zone, with the tags underneath.
		%Stack.alignment = BoxContainer.ALIGNMENT_BEGIN
		%Stack.move_child(%Tags, -1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		asked_about.emit(side, lane)


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("hand") and not (find_action.call(side, lane, data.hand) as Dictionary).is_empty()


func _drop_data(_at: Vector2, data: Variant) -> void:
	action_chosen.emit(find_action.call(side, lane, data.hand))


func show_target(action: Dictionary) -> void:
	_target_action = action
	%Target.visible = not action.is_empty()
	if %Target.visible:
		%TargetLabel.text = {play = "Place here", set = "Set trap", evolve = "Evolve", charm = "Use here"}[action.type]


func show_aim(text: String) -> void:
	%Aim.visible = text != ""
	%Aim.text = text


func refresh(m: MatchState, actions: Array[Dictionary]) -> void:
	var kith := m.players[side].lanes[lane]
	var foe := m.players[1 - side].lanes[lane]
	var trap := m.players[side].traps[lane]
	var yours := side == 0
	var your_turn := m.active == 0 and m.winner == -1
	show_aim("")
	_clear_tags()
	if trap:
		_tag("Trap: " + Cards.find(trap).name if yours else "Face-down trap", &"TagTrap")
	%Panel.visible = kith != null
	if kith == null:
		return

	if kith.guarding: _tag("Guarding", &"TagBright")
	if kith.shield: _tag("Shield %d" % kith.shield)
	if kith.burn: _tag("Burn %d" % kith.burn, &"TagHot")
	if kith.rooted: _tag("Rooted")
	if yours and your_turn:
		if kith.played_turn == m.turn: _tag("Attacks next turn")
		elif kith.attacked_turn == m.turn and not kith.guarding: _tag("Attacked")
		elif not kith.rooted and not kith.guarding: _tag("Ready", &"TagBright")

	var paper: StyleBoxFlat = %Panel.get_theme_stylebox("panel").duplicate()
	paper.bg_color = kith.card.color()
	%Panel.add_theme_stylebox_override("panel", paper)
	%Name.text = kith.card.name
	%HealthText.text = "%d/%d" % [kith.health_left(), kith.card.health]
	%Health.max_value = kith.card.health
	%Health.value = kith.health_left()
	%Guard.visible = actions.has({type = "guard", lane = lane}) and yours
	%Left.visible = actions.has({type = "shift", lane = lane, to = lane - 1}) and yours
	%Right.visible = actions.has({type = "shift", lane = lane, to = lane + 1}) and yours
	for i in _moves.size():
		var move := kith.card.moves[i]
		var damage := MatchState.attack_damage(kith, i, foe)
		var allowed := yours and actions.has({type = "attack", lane = lane, move = i})
		var knockout := allowed and foe != null and damage - foe.shield >= foe.health_left()
		_moves[i].theme_type_variation = &"MoveButton" if yours else &"MovePlain"
		_moves[i].disabled = not allowed
		_moves[i].mouse_filter = MOUSE_FILTER_STOP if yours else MOUSE_FILTER_IGNORE
		_moves[i].focus_mode = FOCUS_ALL if allowed else FOCUS_NONE
		_moves[i].show_move(move, damage, foe != null and damage > move.damage, knockout,
				yours and your_turn and move.cost > m.players[0].spark)


func _clear_tags() -> void:
	for child in %Tags.get_children():
		child.queue_free()


func _tag(text: String, variation := &"Tag") -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	%Tags.add_child(label)
