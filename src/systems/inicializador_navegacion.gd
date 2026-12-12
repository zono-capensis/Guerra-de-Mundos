class_name InicializadorNavegacion
extends NavigationRegion3D

## Garantiza que el NavigationMesh tenga polígonos horneados al iniciar la escena.


func _ready() -> void:
	if navigation_mesh == null:
		navigation_mesh = NavigationMesh.new()
		navigation_mesh.geometry_parsed_geometry_type = (
			NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
		)
	if navigation_mesh.get_polygon_count() == 0:
		bake_navigation_mesh(false)
