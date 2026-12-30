extends Node
## Music and sound effects. Every file is in res://assets/sounds and res://assets/music,
## so any of them can be swapped for a recording with the same name.

const VOICES := 12

var _music: Dictionary[String, AudioStreamPlayer] = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _scene := ""
var _fade: Tween


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for track: String in ["calm", "battle", "battle_tense"]:
		var stream: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % track)
		stream.loop = true
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = &"Music"
		player.volume_linear = 0.0
		add_child(player)
		_music[track] = player
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Effects"
		add_child(voice)
		_voices.append(voice)
	for bus: String in ["Music", "Effects"]:
		set_volume(bus, volume(bus))
	set_muted(is_muted())


func volume(bus: String) -> float:
	return Save.setting("volume_" + bus, 0.6 if bus == "Music" else 0.8)


func set_volume(bus: String, value: float) -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), value)
	Save.set_setting("volume_" + bus, value)


func is_muted() -> bool:
	return Save.setting("muted", false)


func set_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(0, muted)
	Save.set_setting("muted", muted)


func play(effect: String, delay := 0.0, pitch := 1.0, loudness := 1.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = load("res://assets/sounds/%s.wav" % effect)
	voice.pitch_scale = pitch
	voice.volume_linear = loudness
	voice.play()


## "calm" for menus, "battle" for matches. The tense version has more drums and runs in
## step with the normal one, so the two can fade into each other at any point.
func set_music(scene: String, tense := false) -> void:
	var track := "battle_tense" if scene == "battle" and tense else scene
	if track == _scene:
		return
	if scene == "battle" and not _scene.begins_with("battle"):
		_music.battle.play()
		_music.battle_tense.play()
	elif scene == "calm":
		_music.calm.play()
	_scene = track
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	for each in _music:
		_fade.tween_property(_music[each], "volume_linear", 1.0 if each == track else 0.0, 0.8)


## Win or lose: the music drops out for the closing phrase.
func finish(won: bool) -> void:
	_scene = ""
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	for each in _music:
		_fade.tween_property(_music[each], "volume_linear", 0.0, 0.3)
	play("won" if won else "lost", 0.5)


## Plays one action's events. `impact` is how long an attack takes to land.
func play_events(events: Array[Dictionary], impact: float) -> void:
	var hardest := 0
	var blocked := false
	var health := false
	var tended := false
	for e in events:
		match e.type:
			"attack":
				var element: String = CardData.ELEMENT_NAMES[e.element].to_lower()
				play("attack_%s%s" % [element, "_strong" if e.move == 1 else ""])
			"trap": play("trap", impact * 0.6)
			"charm": play("charm")
			"infuse": play("charm", 0.0, 1.35)
			"regrow": play("effect_tend", 0.15)
			"evolve": play("evolve_final" if Cards.find(e.card).form == 3 else "evolve")
			"ko": play("knockout", impact + 0.12)
			"hit":
				hardest = maxi(hardest, e.amount)
				blocked = blocked or e.blocked > 0
			"health": health = true
			"stoke", "ram", "ebb": play("effect_" + e.type, impact)
			"drift": play("effect_drift", impact + Arena.RETURN)
			"tend": tended = true
	if hardest > 0: play("hit_heavy" if hardest >= 5 else "hit_light", impact)
	if blocked: play("blocked", impact)
	if health: play("health", impact)
	if tended: play("effect_tend", impact + 0.15)
