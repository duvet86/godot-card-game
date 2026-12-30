@tool
extends EditorScenePostImport
## Runs when a model is imported. A browser needs about two seconds to prepare each kind of
## material on a player's first visit, so all models share two kinds: solid and see-through.
## They look the same: a material that doesn't glow gets a black glow.


func _post_import(scene: Node) -> Object:
	_visit(scene)
	return scene


func _visit(node: Node) -> void:
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var material := node.mesh.surface_get_material(i) as BaseMaterial3D
			if material:
				if not material.emission_enabled:
					material.emission_enabled = true
					material.emission = Color.BLACK
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				if material.transparency:
					material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for child in node.get_children():
		_visit(child)
