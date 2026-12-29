extends Node
## Switches between screens, and owns the bar along the top and the gauntlet being played.

## Null when there isn't one.
var _run: Gauntlet

@onready var _screens: Dictionary[String, Control] = {
	home = %Home, battle = %Battle, decks = %Decks, rules = %Rules, gauntlet = %Gauntlet,
}
@onready var _tabs: Dictionary[String, Button] = {
	home = %HomeTab, battle = %BattleTab, decks = %DecksTab, rules = %RulesTab,
}


func _ready() -> void:
	%Battle.arena = %Arena
	for id in _tabs:
		_tabs[id].pressed.connect(show_screen.bind(id))
	%Home.start_requested.connect(func(decks: Array[DeckData], level: Rival.Level) -> void:
		%Battle.run = null
		show_screen("battle")
		%Battle.start(decks, level)
		%BattleTab.show())
	%Battle.change_decks.connect(show_screen.bind("home"))
	_set_run(Gauntlet.from_save(Save.setting("gauntlet", {})))
	%Battle.resume(_run)
	%Home.battle_continued.connect(show_screen.bind("battle"))
	%Home.gauntlet_requested.connect(_open_gauntlet)
	%Home.gauntlet_abandoned.connect(_end_run)
	%Battle.finished_match.connect(_gauntlet_match_over)
	%Battle.gauntlet_continued.connect(show_screen.bind("gauntlet"))
	%Gauntlet.changed.connect(_save_run)
	%Gauntlet.fight_requested.connect(_gauntlet_fight)
	%Gauntlet.closed.connect(_end_run)
	%LogTab.pressed.connect(%Battle.toggle_log)
	%SoundTab.pressed.connect(func() -> void: %SoundPanel.visible = not %SoundPanel.visible)
	%Music.value = Sound.volume("Music")
	%Effects.value = Sound.volume("Effects")
	%Mute.button_pressed = Sound.is_muted()
	%Music.value_changed.connect(func(v: float) -> void: Sound.set_volume("Music", v))
	%Effects.value_changed.connect(func(v: float) -> void: Sound.set_volume("Effects", v))
	%Effects.drag_ended.connect(func(_changed: bool) -> void: Sound.play("hit_light"))
	%Mute.toggled.connect(Sound.set_muted)
	show_screen("home")


func show_screen(id: String) -> void:
	for each in _screens:
		_screens[each].visible = each == id
		if _tabs.has(each):
			_tabs[each].set_pressed_no_signal(each == id)
	var fighting := id == "battle"
	%Arena.visible = fighting
	%Backdrop.visible = not fighting
	%Title.visible = not fighting
	%LogTab.visible = fighting
	%SoundPanel.hide()
	%BattleTab.visible = %Battle.in_progress() or fighting
	%Battle.set_paused(not fighting)
	if not fighting:
		Sound.set_music("calm")
	if id == "home":
		%Home.unfinished = %Battle.in_progress()
		%Home.unfinished_gauntlet = %Battle.run != null
		%Home.refresh()
	elif id == "decks":
		%Decks.open_chosen()
	elif id == "gauntlet":
		%Gauntlet.show_run(_run)
		%Gauntlet.warn_about_battle(%Battle.in_progress())


# ---------- Gauntlet ----------

func _set_run(run: Gauntlet) -> void:
	_run = run
	%Home.run = run


func _save_run() -> void:
	Save.set_setting("gauntlet", _run.to_save() if _run else {})


## Goes back to a match in progress, or to the screen between matches.
func _open_gauntlet(deck: DeckData) -> void:
	if _run == null:
		_set_run(Gauntlet.create(deck, randi()))
		_save_run()
	var playing: bool = %Battle.run == _run and %Battle.in_progress()
	show_screen("battle" if playing else "gauntlet")


func _gauntlet_fight() -> void:
	%Battle.run = _run
	show_screen("battle")
	%Battle.start([_run.deck(), _run.rival_deck()] as Array[DeckData], _run.level())
	%BattleTab.show()


## Saved straight away, so closing the game can't undo a loss.
func _gauntlet_match_over(won: bool) -> void:
	if _run == null or %Battle.run != _run:
		return
	_run.report(won, randi())
	if _run.stage() == Gauntlet.Stage.WON:
		Save.set_setting("gauntlets_won", Save.setting("gauntlets_won", 0) + 1)
	_save_run()


## Forgets the run. A match being played carries on as an ordinary one.
func _end_run() -> void:
	%Battle.run = null
	_set_run(null)
	_save_run()
	show_screen("home")
