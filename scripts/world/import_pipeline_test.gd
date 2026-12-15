extends Node3D

## Test scene demonstrating the shared-atlas import pipeline:
## 3 imported CC0 props + a MultiMeshInstance3D of 6 repeated crates.

const PropMultiMesh := preload("res://scripts/world/prop_multimesh.gd")

const CRATE_SCENE := preload("res://assets/models/prp_food_crate_tomatoes.gltf")
const LANTERN_SCENE := preload("res://assets/models/prp_street_lantern.glb")
const BENCH_SCENE := preload("res://assets/models/prp_street_bench.glb")


func _ready() -> void:
	_spawn_crate_multimesh()


func _spawn_crate_multimesh() -> void:
	var s := Vector3(0.45, 0.45, 0.45)
	var transforms: Array[Transform3D] = []
	for i in range(6):
		var col := i % 3
		var row := i / 3
		var pos := Vector3(-1.2 + float(col) * 1.2, 0.0, 1.8 + float(row) * 1.2)
		var rot := Basis(Vector3.UP, float(i) * 0.25).scaled(s)
		transforms.append(Transform3D(rot, pos))

	var mmi := PropMultiMesh.build_from_scene(CRATE_SCENE, transforms)
	if mmi != null:
		mmi.name = "CrateMultiMesh"
		add_child(mmi)
