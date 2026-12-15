@tool
extends EditorScenePostImport

## Post-import script that swaps every surface material to the shared palette-atlas
## materials and remaps UVs to matching palette swatches.

const PaletteSwapper := preload("res://scripts/world/palette_swapper.gd")


func _post_import(scene: Node) -> Object:
	PaletteSwapper.apply_to_scene(scene)
	return scene
