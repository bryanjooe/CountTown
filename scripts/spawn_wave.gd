class_name SpawnStep
extends Resource

@export_enum("Digital Clock", "Scene 1", "Scene 2", "Scene 3", "Scene 4") var scene_index: int = 0

@export_group("Burst / Repeat Settings")
@export_range(1, 50, 1) var count: int = 1
@export_range(0.1, 10.0, 0.1) var spawn_interval: float = 0.5

@export_group("Sequence Flow")
@export_range(0.1, 10.0, 0.1) var delay_after: float = 1.0
