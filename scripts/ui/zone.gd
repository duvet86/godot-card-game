class_name Zone
extends Control
## The interface over one player's half of one lane: the creature's panel, its status tags,
## and the drop target for cards.

signal action_chosen(action: Dictionary)
signal move_pointed(lane: int, move: int)
signal move_left
## Pointing at Guard ("guard") or Move ("shift"), even when it can't be used.
signal order_pointed(lane: int, type: String)
signal asked_about(side: int, lane: int)
## The Move button was pressed, or the creature is being dragged.
signal move_pressed(lane: int)
signal move_dragged(lane: int)

@export_range(0, 1) var side := 0
@export_range(0, 2) var lane := 0

## Set by the battle screen: finds what dropping a card or creature here would do, or {}.
var find_action: Callable
var _target_action := {}
var _kith: Kith
var _can_move := false

@onready var _moves: Array[MoveRow] = [%Move1, %Move2]


func _ready() -> void:
	%Target.pressed.connect(func() -> void: action_chosen.emit(_target_action))
	%Target.set_drag_forwarding(Callable(), _can_drop_data, _drop_data)
	%Guard.pressed.connect(func() -> void: action_chosen.emit({type = "guard", lane = lane}))
	%Move.pressed.connect(func() -> void: move_pressed.emit(lane))
	for order: Array in [[%Guard, "guard"], [%Move, "shift"]]:
		order[0].mouse_entered.connect(func() -> void: order_pointed.emit(lane, order[1]))
		order[0].focus_entered.connect(func() -> void: order_pointed.emit(lane, order[1]))
		order[0].mouse_exited.connect(move_left.emit)
		order[0].focus_exited.connect(move_left.emit)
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


func _get_drag_data(_at: Vector2) -> Variant:
	if not _can_move:
		return null
	var picture := TextureRect.new()
	picture.texture = _kith.card.picture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size = Vector2(150, 90)
	# Above the pointer, so the label on the lane below stays readable.
	picture.position = Vector2(-picture.size.x / 2.0, -picture.size.y - 24.0)
	var holder := Control.new()
	holder.add_child(picture)
	set_drag_preview(holder)
	move_dragged.emit(lane)
	return {from_lane = lane}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and not (find_action.call(side, lane, data) as Dictionary).is_empty()


func _drop_data(_at: Vector2, data: Variant) -> void:
	action_chosen.emit(find_action.call(side, lane, data))


## `preview` only shows where an action could go: it can't be clicked.
func show_target(action: Dictionary, preview := false) -> void:
	_target_action = action
	%Target.mouse_filter = MOUSE_FILTER_IGNORE if preview else MOUSE_FILTER_STOP
	%Target.visible = not action.is_empty()
	if %Target.visible:
		%TargetLabel.text = {play = "Place here", set = "Set trap", evolve = "Evolve", charm = "Use here", infuse = "Infuse: +%d damage, draw 1" % MatchState.INFUSE_DAMAGE,
				shift = "Swap with %s" % _kith.card.name if _kith else "Move here"}[action.type]


## Whether this is one of the places to choose from right now.
func is_target() -> bool:
	return %Target.visible


func show_moving(moving: bool) -> void:
	if moving:
		%Move.show_cancel()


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
	_kith = kith
	_can_move = yours and actions.any(func(a: Dictionary) -> bool: return a.type == "shift" and a.lane == lane)
	%Panel.visible = kith != null
	if kith == null:
		return

	for state in Details.states(kith):
		_tag(state.get("label", state.name), state.tag)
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
	%Guarding.visible = kith.guarding
	%Orders.visible = yours
	if yours:
		%Guard.show_order(actions.has({type = "guard", lane = lane}), Tips.order_note(m, lane, "guard")[0])
		%Move.show_order(_can_move, Tips.order_note(m, lane, "shift")[0])
	for i in _moves.size():
		var move := kith.card.moves[i]
		var damage := MatchState.attack_damage(kith, i, foe)
		var allowed := yours and actions.has({type = "attack", lane = lane, move = i})
		var knockout := allowed and foe != null and damage - foe.shield >= foe.health_left()
		_moves[i].theme_type_variation = &"MoveButton" if yours else &"MovePlain"
		_moves[i].disabled = not allowed
		_moves[i].set_faded(yours and not allowed)
		_moves[i].mouse_filter = MOUSE_FILTER_STOP if yours else MOUSE_FILTER_IGNORE
		_moves[i].focus_mode = FOCUS_ALL if allowed else FOCUS_NONE
		_moves[i].show_move(move, damage, foe != null and damage > move.damage, knockout,
				yours and your_turn and move.cost > m.players[0].spark)
		_moves[i].tooltip_text = "" # The details panel says more.


func _clear_tags() -> void:
	for child in %Tags.get_children():
		child.queue_free()


func _tag(text: String, variation := &"Tag") -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.mouse_filter = MOUSE_FILTER_PASS
	%Tags.add_child(label)
