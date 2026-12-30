class_name OrderRow
extends Button
## Something a creature can do besides attacking (Guard or Move), and what it costs.

@export var icon_picture: Texture2D
@export var title := ""


func _ready() -> void:
	%Icon.texture = icon_picture
	%Title.text = title


## `note` is what it costs, or why it can't be used.
func show_order(usable: bool, note: String) -> void:
	disabled = not usable
	focus_mode = FOCUS_ALL if usable else FOCUS_NONE
	%Title.text = title
	%Note.text = note
	$Row.modulate.a = 1.0 if usable else 0.55


func show_cancel() -> void:
	%Title.text = "Cancel"
	%Note.text = "Or pick a lane"
