extends CharacterBody3D

var direction := Vector3.ZERO
var change_timer := 0.0
var gravity := 18.0

func _ready() -> void:
    var shirt_colors := [Color(0.86, 0.30, 0.18), Color(0.12, 0.42, 0.78), Color(0.18, 0.58, 0.38), Color(0.68, 0.34, 0.68), Color(0.88, 0.62, 0.16)]
    var shirt := _mat(shirt_colors[randi() % shirt_colors.size()])
    var skin := _mat(Color(0.72, 0.48, 0.32))
    var pants := _mat(Color(0.10, 0.14, 0.22))
    _capsule_part(Vector3(0, 1.05, 0), 0.30, 1.05, shirt)
    _sphere_part(Vector3(0, 1.82, 0), 0.27, skin)
    for side in [-1.0, 1.0]:
        var arm := _capsule_part(Vector3(side * 0.36, 1.12, 0), 0.105, 0.72, shirt)
        arm.rotation_degrees.z = 90
        var leg := _capsule_part(Vector3(side * 0.14, 0.38, 0), 0.12, 0.72, pants)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.30
    shape.height = 1.8
    collision.shape = shape
    collision.position.y = 0.9
    add_child(collision)
    _choose_direction()

func _mat(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.8
    return material

func _capsule_part(pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    part.mesh = mesh
    part.position = pos
    part.material_override = material
    add_child(part)
    return part

func _sphere_part(pos: Vector3, radius: float, material: Material) -> void:
    var part := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    part.mesh = mesh
    part.position = pos
    part.material_override = material
    add_child(part)

func _physics_process(delta: float) -> void:
    change_timer -= delta
    if change_timer <= 0.0:
        _choose_direction()
    if not is_on_floor():
        velocity.y -= gravity * delta
    velocity.x = direction.x * 1.2
    velocity.z = direction.z * 1.2
    if direction.length() > 0.1:
        rotation.y = atan2(direction.x, direction.z)
    move_and_slide()

func _choose_direction() -> void:
    direction = Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)).normalized()
    change_timer = randf_range(2.0, 5.0)
