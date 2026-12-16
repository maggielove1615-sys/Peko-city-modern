extends Node3D

@export var speed := 4.0
@export var lane_z := 0.0
@export var start_x := -48.0
@export var end_x := 48.0
var direction := 1.0

func _ready() -> void:
    position = Vector3(start_x, 0.45, lane_z)
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.2, 0.8, 1.15)
    body.mesh = mesh
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.8, 0.18, 0.12)
    body.material_override = paint
    add_child(body)
    var roof := MeshInstance3D.new()
    var roof_mesh := BoxMesh.new()
    roof_mesh.size = Vector3(1.0, 0.48, 0.95)
    roof.mesh = roof_mesh
    roof.position.y = 0.58
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.12, 0.25, 0.32)
    roof.material_override = glass
    add_child(roof)

func _process(delta: float) -> void:
    position.x += speed * direction * delta
    if position.x > end_x:
        direction = -1.0
        rotation.y = PI
    elif position.x < start_x:
        direction = 1.0
        rotation.y = 0.0
