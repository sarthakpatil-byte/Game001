class_name HouseNavigationRegion
extends NavigationRegion3D
## Runtime navigation mesh configurator and baker for TestHouse indoor rooms.
## Restricts baking height via filter_baking_aabb so the roof is excluded and
## waits for CSGBox3D static colliders before baking navigation paths.

signal navigation_ready()

var is_baked: bool = false


func _ready() -> void:
	_configure_navigation_mesh()
	call_deferred("_bake_after_csg_sync")


func _configure_navigation_mesh() -> void:
	var nav := navigation_mesh
	if nav == null:
		nav = NavigationMesh.new()
		navigation_mesh = nav

	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav.cell_size = 0.12
	nav.cell_height = 0.1
	nav.agent_height = 1.8
	nav.agent_radius = 0.30
	nav.agent_max_climb = 0.25
	nav.agent_max_slope = 45.0
	nav.region_min_size = 1.0
	nav.filter_baking_aabb = AABB(Vector3(-6.4, -0.5, -6.4), Vector3(12.8, 2.6, 12.8))


func _bake_after_csg_sync() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	bake_navigation_mesh(false)
	is_baked = true
	navigation_ready.emit()
