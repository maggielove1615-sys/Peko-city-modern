extends CharacterBody3D

var direction := Vector3.ZERO
var change_timer := 0.0
var gravity := 18.0

func _ready() -> void:
    var mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.32
    capsule.height = 1.5
    mesh.mesh = capsule
    mesh.position.y = 0.75
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.9, 0.55, 0.28)
    mesh.material_override = material
    add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.32
    shape.height = 1.5
    collision.shape = shape
    collision.position.y = 0.75
    add_child(collision)
    _choose_direction()

func _physics_process(delta: float) -> void:
    change_timer -= delta
    if change_timer <= 0.0:
        _choose_direction()
    if not is_on_floor():
        velocity.y -= gravity * delta
    velocity.x = direction.x * 1.2
    velocity.z = direction.z * 1.2
    move_and_slide()

func _choose_direction() -> void:
    direction = Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)).normalized()
    change_timer = randf_range(2.0, 5.0)
