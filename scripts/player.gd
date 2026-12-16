extends CharacterBody3D
const SPEED := 6.0
const JUMP_VELOCITY := 5.0
var gravity := 18.0
var camera: Camera3D
var body_mesh: MeshInstance3D
var collision: CollisionShape3D
var nearby_vehicle: CharacterBody3D
var driven_vehicle: CharacterBody3D

func _ready() -> void:
    body_mesh = MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.7
    body_mesh.mesh = capsule
    body_mesh.position.y = 0.85
    var body_material := StandardMaterial3D.new()
    body_material.albedo_color = Color(0.18, 0.62, 0.92)
    body_mesh.material_override = body_material
    add_child(body_mesh)
    collision = CollisionShape3D.new()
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
    _find_nearby_vehicle()
    if Input.is_action_just_pressed("interact"):
        if driven_vehicle:
            _exit_vehicle()
        elif nearby_vehicle:
            _enter_vehicle()
    if driven_vehicle:
        global_position = driven_vehicle.global_position + Vector3(0, -20, 0)
        return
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
    _update_camera()

func _find_nearby_vehicle() -> void:
    nearby_vehicle = null
    if driven_vehicle:
        return
    var best_distance := 4.0
    for candidate in get_tree().get_nodes_in_group("drivable_vehicles"):
        if not is_instance_valid(candidate):
            continue
        var distance := global_position.distance_to(candidate.global_position)
        if distance < best_distance:
            best_distance = distance
            nearby_vehicle = candidate

func _enter_vehicle() -> void:
    driven_vehicle = nearby_vehicle
    driven_vehicle.set("is_occupied", true)
    body_mesh.visible = false
    collision.disabled = true
    camera.current = false
    driven_vehicle.call("activate_camera")

func _exit_vehicle() -> void:
    if not is_instance_valid(driven_vehicle):
        driven_vehicle = null
        return
    var car := driven_vehicle
    car.set("is_occupied", false)
    global_position = car.global_position + car.global_transform.basis.x * 2.0 + Vector3(0, 0.2, 0)
    velocity = Vector3.ZERO
    driven_vehicle = null
    body_mesh.visible = true
    collision.disabled = false
    camera.current = true
    _update_camera()

func _update_camera() -> void:
    if camera:
        camera.global_position = global_position + Vector3(0, 5.0, 8.5)
        camera.look_at(global_position + Vector3(0, 1.0, 0), Vector3.UP)
