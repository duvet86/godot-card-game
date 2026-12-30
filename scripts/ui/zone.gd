class_name Zone
extends Control
## The interface over one player's half of one lane: the creature's panel, its status tags,
## and the drop target for cards.

signal action_chosen(action: Dictionary)
signal move_pointed(lane: int, move: int)
signal move_left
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


func show_target(action: Dictionary) -> void:
	_target_action = action
	%Target.visible = not action.is_empty()
	if %Target.visible:
		%TargetLabel.text = {play = "Place here", set = "Set trap", evolve = "Evolve", charm = "Use here", infuse = "Infuse: +%d damage" % MatchState.INFUSE_DAMAGE,
				shift = "Swap with %s" % _kith.card.name if _kith else "Move here"}[action.type]


func show_moving(moving: bool) -> void:
	%Move.text = "Cancel" if moving else "Move"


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

	if kith.guarding: _tag("Guarding", &"TagBright", "Takes half damage, and costs no health if knocked out.")
	if kith.power:
		var card := Cards.with_power(kith.power)
		_tag(card.name, &"TagBright", card.text)
	if kith.boost: _tag("Infused +%d" % kith.boost, &"TagHot", "Its next attack does %d more damage." % kith.boost)
	if kith.shield: _tag("Shield %d" % kith.shield, &"Tag", MoveData.TERMS.Shield)
	if kith.burn: _tag("Burn %d" % kith.burn, &"TagHot", MoveData.TERMS.Burn)
	if kith.rooted: _tag("Rooted", &"Tag", MoveData.TERMS.Root)
	if yours and your_turn:
		if kith.played_turn == m.turn: _tag("Attacks next turn")
		elif kith.attacked_turn == m.turn and not kith.guarding: _tag("Attacked")
		elif not kith.rooted and not kith.guarding: _tag("Ready", &"TagBright")

	var paper: StyleBoxFlat = %Panel.get_theme_stylebox("panel").duplicate()
	paper.bg_color = kith.card.color()
	%Panel.add_theme_stylebox_override("panel", paper)
	%Name.text = kith.card.name
	%Panel.tooltip_text = kith.card.explanation()
	%HealthText.text = "%d/%d" % [kith.health_left(), kith.card.health]
	%Health.max_value = kith.card.health
	%Health.value = kith.health_left()
	%Guard.visible = actions.has({type = "guard", lane = lane}) and yours
	%Move.visible = _can_move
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


func _clear_tags() -> void:
	for child in %Tags.get_children():
		child.queue_free()


func _tag(text: String, variation := &"Tag", meaning := "") -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	if meaning:
		label.tooltip_text = meaning
		label.mouse_filter = MOUSE_FILTER_PASS
	%Tags.add_child(label)
