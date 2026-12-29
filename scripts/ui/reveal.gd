class_name Reveal
extends Control
## Holds a card up in the middle of the arena for a moment.

var _tween: Tween


func present(card: CardData, title: String) -> void:
	%Title.text = title
	%Card.show_card(card)
	show()
	modulate.a = 0.0
	%Holder.scale = Vector2(0.05, 1.0)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.15)
	_tween.parallel().tween_property(%Holder, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(1.3)
	_tween.tween_property(self, "modulate:a", 0.0, 0.25)
	_tween.tween_callback(hide)
