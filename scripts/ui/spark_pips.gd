extends Control
## A row of diamonds: filled for spark you have, hollow for spark you've used.

const COLOR := Color("ffcf4a")
const STEP := 13.0

var _have := 0
var _of := 0


func show_spark(have: int, of: int) -> void:
	_have = have
	_of = of
	custom_minimum_size.x = STEP * of + 2
	queue_redraw()


func _draw() -> void:
	for i in _of:
		var c := Vector2(STEP * i + 7, size.y / 2)
		var shape := PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 0), c + Vector2(0, 6), c + Vector2(-5, 0)])
		if i < _have:
			draw_colored_polygon(shape, COLOR)
		shape.append(shape[0])
		draw_polyline(shape, COLOR, 1.5, true)
