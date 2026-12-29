class_name StatusBar
extends HBoxContainer
## A player's name, health and spark.


func show_player(p: PlayerState, show_hand: bool, playing: bool) -> void:
	# Faded rather than hidden, so the rest of the row stays put.
	%Playing.modulate.a = 1.0 if playing else 0.0
	%Name.text = p.name
	%Health.text = str(p.health)
	%HealthBar.max_value = MatchState.START_HEALTH
	create_tween().tween_property(%HealthBar, "value", p.health, 0.4)
	%Pips.show_spark(p.spark, p.spark_cap)
	%Spark.text = str(p.spark)
	%Counts.text = ("Hand %d   Deck %d" % [p.hand.size(), p.deck.size()]) if show_hand else "Deck %d" % p.deck.size()
