extends CharacterBody3D

const SPEED := 6.0
const JUMP_VELOCITY := 5.0
var gravity := 18.0
var camera: Camera3D

func _ready() -> void:
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.7
    var body_mesh := MeshInstance3D.new()
    body_mesh.mesh = capsule
    body_mesh.position.y = 0.85
    body_mesh.material_override = StandardMaterial3D.new()
    body_mesh.material_override.albedo_color = Color(0.18, 0.62, 0.92)
    add_child(body_mesh)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.7
    collision.shape = shape
    collision.position.y = 0.85
    add_child(collision)

    camera = Camera3D.new()
    camera.position = Vector3(0, 5.0, 8.5)
    camera.current = true
    add_child(camera)
    camera.look_at(global_position + Vector3(0, 1, 0), Vector3.UP)

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = JUMP_VELOCITY

    var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := Vector3(input_vector.x, 0, input_vector.y)
    if direction.length() > 0.05:
        direction = direction.normalized()
        velocity.x = direction.x * SPEED
        velocity.z = direction.z * SPEED
    else:
        velocity.x = move_toward(velocity.x, 0.0, SPEED * 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, SPEED * 5.0 * delta)
    move_and_slide()
    if camera:
        camera.global_position = global_position + Vector3(0, 5.0, 8.5)
        camera.look_at(global_position + Vector3(0, 1.0, 0), Vector3.UP)
