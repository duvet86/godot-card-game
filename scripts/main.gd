extends Node
## Switches between screens and owns the bar along the top.

@onready var _screens: Dictionary[String, Control] = {
	home = %Home, battle = %Battle, decks = %Decks, rules = %Rules,
}
@onready var _tabs: Dictionary[String, Button] = {
	home = %HomeTab, battle = %BattleTab, decks = %DecksTab, rules = %RulesTab,
}


func _ready() -> void:
	%Battle.arena = %Arena
	for id in _tabs:
		_tabs[id].pressed.connect(show_screen.bind(id))
	%Home.start_requested.connect(func(decks: Array[DeckData], level: Rival.Level) -> void:
		show_screen("battle")
		%Battle.start(decks, level)
		%BattleTab.show())
	%Battle.change_decks.connect(show_screen.bind("home"))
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
		%Home.refresh()
	elif id == "decks":
		%Decks.open_chosen()
