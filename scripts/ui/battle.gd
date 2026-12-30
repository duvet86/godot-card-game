class_name Battle
extends Control
## The battle screen: turns clicks and drags into actions, runs the rival's turns,
## and keeps the arena and panels up to date.

## Sent as soon as the match is decided, before the result is shown.
signal finished_match(won: bool)
signal gauntlet_continued
signal change_decks

const YOU := 0
const RIVAL := 1
const CARD_VIEW := preload("res://scenes/ui/card_view.tscn")
const CARD_WIDTH := 164.0
## Names of the rival's speeds, and the seconds it waits before each action.
const SPEEDS := {Slow = 2.2, Normal = 1.3, Fast = 0.65}
## Extra seconds to read a card that has just been held up.
const READING := 1.0
const UNDOABLE := ["play", "evolve", "shift", "set", "guard", "infuse"]

var arena: Arena
var state: MatchState
## The gauntlet this match belongs to, or null.
var run: Gauntlet:
	set(value):
		run = value
		if is_node_ready():
			%Again.text = "Continue" if run else "Play again"
			%ChangeDecks.visible = run == null

var _decks: Array[DeckData] = []
var _level := Rival.Level.RELAXED
var _log: MatchLog
var _selected := -1
## Lane of the creature you are choosing a new lane for, or -1.
var _moving := -1
var _notice := ""
var _undo: MatchState
var _announced_turn := 0
var _shown_hand: Array[String] = []
var _banner: Tween

@onready var _zones: Array[Node] = %Zones.get_children()


func _ready() -> void:
	for zone: Zone in _zones:
		zone.find_action = _dropped_action
		zone.action_chosen.connect(act)
		zone.move_pointed.connect(_preview)
		zone.move_left.connect(_end_preview)
		zone.asked_about.connect(_describe_creature)
		zone.move_pressed.connect(func(lane: int) -> void: _start_moving(-1 if _moving == lane else lane))
		zone.move_dragged.connect(func(lane: int) -> void: _start_moving.call_deferred(lane))
	%DropArea.set_drag_forwarding(Callable(), _can_drop_anywhere, _drop_anywhere)
	%EndTurn.pressed.connect(func() -> void: act({type = "end"}))
	%Undo.pressed.connect(_take_back)
	%UseCard.pressed.connect(func() -> void: act(_free_action(_selected)))
	%Again.pressed.connect(func() -> void:
		if run:
			gauntlet_continued.emit()
		else:
			start(_decks, _level))
	%ChangeDecks.pressed.connect(func() -> void: change_decks.emit())
	%RivalTimer.timeout.connect(_rival_move)
	resized.connect(_place_zones.call_deferred)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and is_node_ready() and state and not is_drag_successful():
		_select(-1)


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel") and (_selected != -1 or _moving != -1):
		_select(-1)
		get_viewport().set_input_as_handled()


func in_progress() -> bool:
	return state != null and state.winner == -1


func start(decks: Array[DeckData], level: Rival.Level, random_seed := randi(), first := randi() % 2) -> void:
	_open(MatchLog.create(decks, level, random_seed, first))
	_save()


## Opens the unfinished match of a gauntlet, or the ordinary one if `of` is null, unless it's
## open already. Returns false if there isn't one.
func resume(of: Gauntlet) -> bool:
	if in_progress() and run == of:
		return true
	var log := _saved_match(of)
	if log == null:
		return false
	run = of
	_open(log)
	return true


func has_unfinished(of: Gauntlet) -> bool:
	return _saved_match(of) != null


func _saved_match(of: Gauntlet) -> MatchLog:
	var log := MatchLog.from_save(Save.setting(_slot(of), {}))
	return log if log and log.state.winner == -1 else null


## A gauntlet match is saved apart from an ordinary one, so neither can replace the other.
func _slot(of: Gauntlet) -> String:
	return "gauntlet_match" if of else "match"


## Leaves the gauntlet and forgets its match.
func drop_gauntlet() -> void:
	Save.set_setting("gauntlet_match", {})
	if run:
		run = null
		_log = null
		state = null
		%RivalTimer.stop()
		%Result.hide()


func _open(log: MatchLog) -> void:
	_log = log
	_decks = log.decks
	_level = log.level
	state = log.state
	_selected = -1
	_moving = -1
	_notice = ""
	_undo = null
	_announced_turn = 0
	_shown_hand = ["?"]
	arena.clear()
	%Result.hide()
	%Reveal.hide()
	refresh()
	_queue_rival()


## Kept after every action, so closing the game never loses a match.
func _save() -> void:
	if state == null:
		return
	Save.set_setting(_slot(run), _log.to_save() if in_progress() else {})


## Called when the player leaves or comes back to this screen part-way through a match.
func set_paused(paused: bool) -> void:
	%RivalTimer.paused = paused
	if not paused and state:
		_play_music()


# ---------- Actions ----------

func act(action: Dictionary) -> void:
	if state.active != YOU or action.is_empty():
		return
	_selected = -1
	_moving = -1
	_notice = ""
	Tips.learn(action.type)
	if action.type == "attack":
		Tips.learn_attack(state, action)
	# Anything that deals damage or shows you new cards can't be taken back.
	_undo = state.copy() if action.type in UNDOABLE else null
	_perform(action)


func _perform(action: Dictionary) -> void:
	_log.perform(action)
	_save()
	if action.type in ["play", "set", "guard", "shift"]:
		Sound.play(action.type)
	if state.winner != -1:
		Sound.finish(state.winner == YOU)
		# A gauntlet deck changes as it goes, so it has no id and nothing is recorded for it.
		Save.add_result(_decks[YOU].id, _level, state.winner == YOU)
		finished_match.emit(state.winner == YOU)
	elif action.type == "end" and state.active == YOU:
		Sound.play("turn", 0.1)
	elif action.type == "end":
		Sound.play("turn", 0.0, 0.7, 0.5)
	refresh()
	_queue_rival()


func _queue_rival() -> void:
	if in_progress() and state.active == RIVAL:
		var wait: float = SPEEDS.get(Save.setting("rival_speed", "Normal"), SPEEDS.Normal)
		%RivalTimer.start(wait + (READING if %Reveal.visible else 0.0))


func _rival_move() -> void:
	if in_progress() and state.active == RIVAL:
		_perform(Rival.choose(state, _level))


func _take_back() -> void:
	_log.take_back(_undo)
	_save()
	_undo = null
	_select(-1)


# ---------- Choosing cards and lanes ----------

func _select(index: int) -> void:
	_selected = index
	_moving = -1
	_notice = ""
	refresh()


## Lights up the lanes this creature could move to. -1 cancels.
func _start_moving(lane: int) -> void:
	_selected = -1
	_moving = lane
	_notice = ""
	refresh()


## Moving the creature in lane `from` to this zone, or {}.
func _move_action(side: int, lane: int, from: int) -> Dictionary:
	var action := {type = "shift", lane = from, to = lane}
	return action if side == YOU and _your_actions().has(action) else {}


## What letting go of a dragged card or creature on this zone would do, or {}.
func _dropped_action(side: int, lane: int, data: Dictionary) -> Dictionary:
	if data.has("from_lane"):
		return _move_action(side, lane, data.from_lane)
	return _action_for(side, lane, data.get("hand", -1))


## What playing hand card `index` onto this zone would do, or {}.
func _action_for(side: int, lane: int, index: int) -> Dictionary:
	if index < 0 or index >= state.players[YOU].hand.size() or state.active != YOU:
		return {}
	var card := Cards.find(state.players[YOU].hand[index])
	if side != (RIVAL if card.target == CardData.Target.ENEMY else YOU):
		return {}
	# Evolving comes before infusing in this list, so the right creature evolves.
	for action in state.legal_actions():
		if action.get("hand", -1) == index and action.get("lane", -1) == lane:
			return action
	return {}


## Whether giving this card up is the only thing it can be used for.
func _only_infuses(index: int, actions: Array[Dictionary]) -> bool:
	var uses := actions.filter(func(a: Dictionary) -> bool: return a.get("hand", -1) == index)
	return not uses.is_empty() and uses.all(func(a: Dictionary) -> bool: return a.type == "infuse")


## The action for a charm that needs no target, or {}.
func _free_action(index: int) -> Dictionary:
	var action := {type = "charm", hand = index}
	return action if index >= 0 and state.active == YOU and state.legal_actions().has(action) else {}


func _can_drop_anywhere(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("hand") and not _free_action(data.hand).is_empty()


func _drop_anywhere(_at: Vector2, data: Variant) -> void:
	act(_free_action(data.hand))


## Why a card can't be used now: [badge, full sentence].
func _blocked_by(card: CardData) -> PackedStringArray:
	var me := state.players[YOU]
	if card.evolves_from:
		var base := Cards.find(card.evolves_from).name
		var waiting := me.lanes.filter(func(k: Kith) -> bool: return k != null and k.card.id == card.evolves_from)
		if waiting.is_empty():
			return ["Needs " + base, "%s evolves from %s, so get a %s into a lane first." % [card.name, base, base]]
		if waiting.all(func(k: Kith) -> bool: return k.played_turn == state.turn or k.evolved_turn == state.turn):
			return ["Next turn", "Your %s can evolve from next turn." % base]
	if card.cost > me.spark:
		return ["Costs %d" % card.cost, "%s costs %d spark and you have %d. Spark refills every turn." % [card.name, card.cost, me.spark]]
	if card.kind == CardData.Kind.TRAP:
		return ["Lanes set", "Each lane can hold one trap, and yours are all set."]
	if card.form == 1:
		return ["Lanes full", "Your three lanes are full."]
	return ["No use yet", "Nothing for %s to do right now. %s" % [card.name, card.text]]


# ---------- Hints and previews ----------

func _hint(actions: Array[Dictionary], tip: Dictionary) -> String:
	if state.active == RIVAL:
		var last: Dictionary = state.history.back() if state.history else {}
		return last.text if last and last.side == RIVAL else "Your rival is thinking."
	if _notice:
		return _notice
	if _moving != -1:
		return "Choose a glowing lane for %s. A creature already there swaps places." % state.players[YOU].lanes[_moving].card.name
	if _selected == -1:
		if tip:
			return tip.text
		return "Play a bright card or choose an attack." if actions.size() > 1 else "Nothing left to do this turn."
	var card := Cards.find(state.players[YOU].hand[_selected])
	if not actions.any(func(a: Dictionary) -> bool: return a.get("hand", -1) == _selected):
		return _blocked_by(card)[1]
	if _only_infuses(_selected, actions):
		return "%s Or infuse a glowing creature for %d spark: you give up this card, and its next attack does %d more damage." % [
				_blocked_by(card)[1], MatchState.INFUSE_COST, MatchState.INFUSE_DAMAGE]
	match card.kind:
		CardData.Kind.TRAP:
			return "Choose a lane to hide %s in. When your rival attacks there: %s" % [card.name, card.text]
		CardData.Kind.CHARM:
			return "%s: %s%s" % [card.name, card.text, "" if card.target == CardData.Target.NONE else " Choose a glowing lane."]
	var where := "Choose the glowing %s to evolve." % Cards.find(card.evolves_from).name if card.evolves_from else "Choose a glowing lane."
	if actions.any(func(a: Dictionary) -> bool: return a.type == "infuse" and a.hand == _selected):
		where += " On another creature, it's given up to infuse it."
	return "%s %s" % [where, card.moves[1].explanation()]


func _preview(lane: int, index: int) -> void:
	if state.active != YOU or get_viewport().gui_is_dragging():
		return
	var kith := state.players[YOU].lanes[lane]
	var foe := state.players[RIVAL].lanes[lane]
	if kith == null:
		return
	var move := kith.card.moves[index]
	var damage := MatchState.attack_damage(kith, index, foe)
	var risk := " Careful: a face-down trap is waiting here." if state.players[RIVAL].traps[lane] else ""
	if foe == null:
		_zone(RIVAL, lane).show_aim("-%d health" % damage)
		%Hint.text = "%s: nobody is in the way, so your rival loses %d health. %s%s" % [move.name, damage, move.explanation(), risk]
		return
	var lost := maxi(0, damage - foe.shield)
	var knockout := lost >= foe.health_left()
	var why := ""
	if foe.guarding:
		why = " (halved, it's guarding)"
	elif damage > move.damage:
		var reasons: PackedStringArray = []
		if CardData.BEATS[kith.card.element] == foe.card.element:
			reasons.append("%s beats %s" % [kith.card.element_name(), foe.card.element_name()])
		if move.stoke and foe.burn:
			reasons.append("it's burning")
		if move.ram and kith.shield:
			reasons.append("it adds its Shield")
		if kith.boost:
			reasons.append("it's infused")
		if kith.power == CardData.Effect.FANGS:
			reasons.append("it has %s" % Cards.with_power(kith.power).name)
		why = " (+%d because %s)" % [damage - move.damage, " and ".join(reasons)]
	var ending := ""
	if knockout:
		ending = " Knocks it out%s." % ("" if foe.guarding else ", and your rival loses %d health" % foe.card.form)
	_zone(RIVAL, lane).show_aim("Knocks out" if knockout else "-%d" % lost)
	%Hint.text = "%s: %d damage to %s%s.%s %s%s" % [move.name, damage, foe.card.name, why, ending, move.explanation(), risk]


func _end_preview() -> void:
	for zone: Zone in _zones:
		zone.show_aim("")
	if state:
		var actions := _your_actions()
		%Hint.text = _hint(actions, _current_tip(actions))


func _describe_creature(side: int, lane: int) -> void:
	var kith := state.players[side].lanes[lane]
	if kith == null or state.active != YOU:
		return
	var element := kith.card.element
	var weak: CardData.Element = CardData.BEATS.find_key(element)
	_notice = "%s is %s: strong against %s, weak to %s." % [kith.card.name, kith.card.element_name(),
			CardData.ELEMENT_NAMES[CardData.BEATS[element]], CardData.ELEMENT_NAMES[weak]]
	refresh()


# ---------- Drawing the screen ----------

func _zone(side: int, lane: int) -> Zone:
	return _zones[side * 3 + lane]


func _your_actions() -> Array[Dictionary]:
	if state.active == YOU:
		return state.legal_actions()
	return []


func _current_tip(actions: Array[Dictionary]) -> Dictionary:
	return Tips.suggest(state, actions) if state.active == YOU and _selected == -1 and _moving == -1 and in_progress() else {}


func refresh() -> void:
	var actions := _your_actions()
	var yours := state.active == YOU and in_progress()
	var tip := _current_tip(actions)

	_show_events()
	arena.sync(state)
	state.events.clear()
	var targets: Array[Vector2i] = []
	for zone: Zone in _zones:
		zone.refresh(state, actions)
		var action := _action_for(zone.side, zone.lane, _selected) if _moving == -1 \
				else _move_action(zone.side, zone.lane, _moving)
		zone.show_moving(zone.side == YOU and zone.lane == _moving)
		zone.show_target(action)
		if action:
			targets.append(Vector2i(zone.side, zone.lane))
	arena.highlight(targets)

	%RivalBar.show_player(state.players[RIVAL], true, in_progress() and not yours)
	%YourBar.show_player(state.players[YOU], false, yours)
	_show_hand(actions, yours)
	%Hint.text = _hint(actions, tip)
	%HintBox.theme_type_variation = &"HintTip" if tip and _notice == "" else &"Hint"
	%Hint.theme_type_variation = &"TipText" if tip and _notice == "" else &"HintText"
	%UseCard.visible = not _free_action(_selected).is_empty()
	%Undo.visible = _undo != null and yours

	var attackers := {}
	for action in actions:
		if action.type == "attack":
			attackers[action.lane] = true
	var busy := actions.any(func(a: Dictionary) -> bool: return a.type in ["attack", "play", "evolve"])
	%EndTurn.disabled = not yours
	%EndTurn.theme_type_variation = &"" if busy or not yours else &"Primary"
	if in_progress() and not yours:
		%EndTurn.text = "Rival's turn"
	else:
		%EndTurn.text = "End turn" if attackers.is_empty() else "End turn\n%d can still attack" % attackers.size()

	_show_log()
	_play_music()
	_place_zones()
	if state.winner != -1 and not %Result.visible:
		_show_result()
	elif in_progress() and _announced_turn != state.turn:
		_announced_turn = state.turn
		_announce(yours)


func _show_hand(actions: Array[Dictionary], yours: bool) -> void:
	var hand := state.players[YOU].hand
	if hand != _shown_hand:
		_shown_hand = hand.duplicate()
		for child in %Hand.get_children():
			%Hand.remove_child(child)
			child.queue_free()
		for i in hand.size():
			var view: CardView = CARD_VIEW.instantiate()
			%Hand.add_child(view)
			view.show_card(Cards.find(hand[i]))
			view.hand_index = i
			view.pressed.connect(func() -> void:
				Sound.play("pick")
				_select(-1 if _selected == i else i))
			view.drag_started.connect(func() -> void: _select.call_deferred(i))
	for view: CardView in %Hand.get_children():
		var ready := actions.any(func(a: Dictionary) -> bool: return a.get("hand", -1) == view.hand_index)
		var badge := ""
		if yours and not ready:
			badge = _blocked_by(view.card)[0]
		elif _only_infuses(view.hand_index, actions):
			badge = "Infuse"
		view.set_state(ready, view.hand_index == _selected, badge)
	_fit_hand()


## Overlaps the cards when there are too many to sit side by side.
func _fit_hand() -> void:
	var count := %Hand.get_child_count()
	if count > 1:
		var room: float = size.x - 40.0
		%Hand.add_theme_constant_override("separation", int(minf(8.0, (room - CARD_WIDTH * count) / (count - 1))))


## Lines the panels up with the lanes, wherever the camera puts them.
func _place_zones() -> void:
	if arena == null or not arena.is_inside_tree():
		return
	_fit_hand()
	var middle := arena.screen_position(YOU, 1).x
	# Your row is nearer the camera, so its spacing is the wider one. Meet in between.
	var gap := (arena.screen_position(YOU, 2).x + arena.screen_position(RIVAL, 2).x) / 2.0 - middle
	var bottom: float = %Prompt.position.y - 6.0
	var top := 52.0
	var split := (top + bottom) / 2.0
	for zone: Zone in _zones:
		zone.size = Vector2(minf(gap - 10.0, 330.0), split - top)
		zone.position = Vector2(middle + (zone.lane - 1) * gap - zone.size.x / 2.0, top if zone.side == RIVAL else split)


func _show_log() -> void:
	var lines: PackedStringArray = []
	for i in range(state.history.size() - 1, maxi(-1, state.history.size() - 41), -1):
		var entry := state.history[i]
		lines.append("[color=%s]%s[/color]" % ["f2f0e4" if entry.side == YOU else "9fc0b6", entry.text])
	%Log.text = "\n".join(lines)


func toggle_log() -> void:
	%LogPanel.visible = not %LogPanel.visible


func _play_music() -> void:
	if in_progress():
		Sound.set_music("battle", state.players.any(func(p: PlayerState) -> bool: return p.health <= 6))


func _show_events() -> void:
	var attacked := state.events.any(func(e: Dictionary) -> bool: return e.type == "attack")
	var impact := Arena.IMPACT if attacked else 0.0
	Sound.play_events(state.events, impact)
	var shown := false
	for e in state.events:
		match e.type:
			"trap":
				%Reveal.present(Cards.find(e.card), "%s trap springs!" % ("Your" if e.side == YOU else "Rival's"))
				shown = true
			"charm":
				if e.side == RIVAL and not shown:
					%Reveal.present(Cards.find(e.card), "Rival's charm")
			"evolve":
				if Cards.find(e.card).form == 3 and not shown:
					%Reveal.present(Cards.find(e.card), "%s final form" % ("Your" if e.side == YOU else "Rival's"))
			"hit":
				_float("-%d" % e.amount if e.amount else "Blocked", _middle(e), impact)
			"ebb":
				var bar: Control = %YourBar if e.side == YOU else %RivalBar
				_float("-%d spark next turn" % e.amount, bar.global_position + Vector2(330, 20 if e.side == YOU else 75), impact, "ebb")
			"stoke", "ram", "drift":
				# Above the number for the damage, which is in the middle.
				var delay := impact + (Arena.RETURN if e.type == "drift" else 0.0)
				_float(e.type.capitalize() + "!", _middle(e) + Vector2(0, -38), delay, e.type)
			"infuse":
				_float("Infused", _middle(e), 0.0, "infuse")
			"regrow":
				_float("+%d" % e.amount, _middle(e), 0.15, "regrow")
			"tend":
				_float("+%d" % e.amount, _middle(e), impact + 0.15, "tend")
			"health":
				var bar: Control = %YourBar if e.side == YOU else %RivalBar
				_float("-%d" % e.amount, bar.global_position + Vector2(190, 20), impact)


## Where an event's creature stands on the screen.
func _middle(e: Dictionary) -> Vector2:
	return _zone(e.side, e.lane).get_global_rect().get_center()


## A number or word that rises and fades. `effect` gives it the colour of an element effect.
func _float(text: String, at: Vector2, delay: float, effect := "") -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"Float"
	if effect:
		label.theme_type_variation = &"FloatEffect"
		label.add_theme_color_override("font_color", Arena.EFFECT_COLORS[effect])
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.modulate.a = 0.0
	%Floats.add_child(label)
	label.global_position = at - label.get_combined_minimum_size() / 2.0
	var tween := label.create_tween()
	tween.tween_interval(maxf(delay, 0.001))
	tween.tween_property(label, "modulate:a", 1.0, 0.08)
	tween.tween_property(label, "position:y", label.position.y - 30.0, 0.8)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.45)
	tween.tween_callback(label.queue_free)


## A strip across the arena: gold for your turn, slate for the rival's.
func _announce(yours: bool) -> void:
	if _banner:
		_banner.kill()
	%Banner.text = "Your turn" if yours else "Rival's turn"
	%Banner.theme_type_variation = &"Banner" if yours else &"BannerRival"
	%Banner.show()
	%Banner.modulate.a = 0.0
	_banner = create_tween()
	_banner.tween_property(%Banner, "modulate:a", 1.0, 0.18)
	_banner.tween_interval(0.9)
	_banner.tween_property(%Banner, "modulate:a", 0.0, 0.3)
	_banner.tween_callback(%Banner.hide)


func _show_result() -> void:
	await get_tree().create_timer(1.0).timeout
	if state == null or in_progress():
		return
	%ResultTitle.text = "You won!" if state.winner == YOU else "Your rival won"
	%ResultText.text = "The match lasted %d turns." % state.turn
	_show_summary()
	%Result.show()
	%Again.grab_focus()


func _show_summary() -> void:
	for side in 2:
		var column := "Your" if side == YOU else "Rival"
		get_node("%" + column + "Damage").text = str(_log.summary.damage[side])
		get_node("%" + column + "Knockouts").text = str(_log.summary.knockouts[side])
		get_node("%" + column + "Traps").text = str(_log.summary.traps[side])
	var best := _log.summary.best(YOU)
	%Best.visible = not best.is_empty()
	if best:
		var card := Cards.find(best.card)
		%BestPicture.texture = card.picture
		%BestName.text = "Best creature: %s" % card.name
		%BestText.text = "%d damage, %d knockout%s" % [best.damage, best.knockouts, "" if best.knockouts == 1 else "s"]
	var turning := _log.summary.turning
	%TurningTitle.text = "Turning point, turn %d" % turning.turn
	%TurningText.text = "%s\n%s took the lead for good, %d health to %d." % [turning.text,
			"You" if turning.side == YOU else "Your rival", turning.health[turning.side], turning.health[1 - turning.side]]
