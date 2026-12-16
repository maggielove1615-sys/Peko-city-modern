extends Node3D

@export var speed := 4.0
@export var lane_z := 0.0
@export var start_x := -48.0
@export var end_x := 48.0
var direction := 1.0

func _ready() -> void:
    position = Vector3(start_x, 0.0, lane_z)
    var paint_colors := [Color(0.78, 0.12, 0.10), Color(0.12, 0.34, 0.72), Color(0.82, 0.72, 0.18), Color(0.78, 0.80, 0.82), Color(0.12, 0.48, 0.34)]
    var paint := _mat(paint_colors[randi() % paint_colors.size()], 0.35, 0.25)
    var glass := _mat(Color(0.08, 0.20, 0.28), 0.18, 0.35)
    var rubber := _mat(Color(0.025, 0.03, 0.035))
    var body := _box(Vector3(3.8, 0.78, 1.8), Vector3(0, 0.75, 0), paint)
    var cabin := _box(Vector3(1.9, 0.82, 1.48), Vector3(-0.1, 1.48, 0), glass)
    _box(Vector3(1.15, 0.12, 1.5), Vector3(-0.1, 1.92, 0), paint)
    for side in [-1.0, 1.0]:
        for axle in [-1.25, 1.25]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.38
            wheel_mesh.bottom_radius = 0.38
            wheel_mesh.height = 0.22
            wheel.mesh = wheel_mesh
            wheel.rotation_degrees.x = 90
            wheel.position = Vector3(axle, 0.4, side * 0.93)
            wheel.material_override = rubber
            add_child(wheel)
        _box(Vector3(0.16, 0.22, 0.08), Vector3(1.94, 0.85, side * 0.53), _mat(Color(1.0, 0.86, 0.52), 0.25, 0.0, Color(0.9, 0.68, 0.22)))
        _box(Vector3(0.16, 0.22, 0.08), Vector3(-1.94, 0.85, side * 0.53), _mat(Color(0.92, 0.035, 0.025), 0.25, 0.0, Color(0.8, 0.02, 0.01)))

func _mat(color: Color, roughness := 0.7, metallic := 0.0, emission := Color.BLACK) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    if emission != Color.BLACK:
        material.emission_enabled = true
        material.emission = emission
    return material

func _box(size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.position = pos
    instance.material_override = material
    add_child(instance)
    return instance

func _process(delta: float) -> void:
    var controller := get_tree().current_scene
    if controller and controller.has_method("is_traffic_green") and not controller.call("is_traffic_green"):
        if (direction > 0.0 and position.x >= -13.0 and position.x < 0.0) or (direction < 0.0 and position.x <= 13.0 and position.x > 0.0):
            return
    position.x += speed * direction * delta
    if position.x > end_x:
        direction = -1.0
        rotation.y = PI
    elif position.x < start_x:
        direction = 1.0
        rotation.y = 0.0
