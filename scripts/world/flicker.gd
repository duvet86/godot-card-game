extends Node3D
## Makes each child flame waver.


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in get_child_count():
		var flame: Node3D = get_child(i)
		flame.rotation.z = sin(t * 5 + i * 2) * 0.08
		flame.scale.y = flame.scale.x * (1 + sin(t * 13 + i * 2) * 0.12)
