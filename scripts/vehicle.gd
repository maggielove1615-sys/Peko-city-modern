extends CharacterBody3D
var is_occupied := false
var drive_speed := 0.0
var max_speed := 18.0
var acceleration := 12.0
var camera: Camera3D
var brake_lights: Array[OmniLight3D] = []

func _ready() -> void:
    add_to_group("drivable_vehicles")
    var body_material := StandardMaterial3D.new()
    body_material.albedo_color = Color(0.82, 0.16, 0.12)
    body_material.metallic = 0.25
    var body := MeshInstance3D.new()
    var body_mesh := BoxMesh.new()
    body_mesh.size = Vector3(2.0, 0.75, 3.8)
    body.mesh = body_mesh
    body.position.y = 0.72
    body.material_override = body_material
    add_child(body)
    var cabin := MeshInstance3D.new()
    var cabin_mesh := BoxMesh.new()
    cabin_mesh.size = Vector3(1.65, 0.7, 1.8)
    cabin.mesh = cabin_mesh
    cabin.position = Vector3(0, 1.38, -0.15)
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.12, 0.24, 0.32)
    glass.metallic = 0.35
    cabin.material_override = glass
    add_child(cabin)
    var wheel_material := StandardMaterial3D.new()
    wheel_material.albedo_color = Color(0.035, 0.035, 0.04)
    for side in [-1.0, 1.0]:
        for front in [-1.0, 1.0]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.38
            wheel_mesh.bottom_radius = 0.38
            wheel_mesh.height = 0.22
            wheel.mesh = wheel_mesh
            wheel.rotation_degrees.z = 90
            wheel.position = Vector3(side * 1.0, 0.38, front * 1.2)
            wheel.material_override = wheel_material
            add_child(wheel)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.0, 1.5, 3.8)
    collision.shape = shape
    collision.position.y = 0.75
    add_child(collision)
    for side in [-1.0, 1.0]:
        var brake_lamp := OmniLight3D.new()
        brake_lamp.position = Vector3(side * 0.65, 0.8, 1.95)
        brake_lamp.light_color = Color(1.0, 0.02, 0.01)
        brake_lamp.omni_range = 3.0
        brake_lamp.light_energy = 0.15
        add_child(brake_lamp)
        brake_lights.append(brake_lamp)
    camera = Camera3D.new()
    camera.position = Vector3(0, 4.8, 8.5)
    camera.current = false
    add_child(camera)

func activate_camera() -> void:
    camera.current = true
    camera.global_position = global_position + Vector3(0, 4.8, 8.5)
    camera.look_at(global_position + Vector3(0, 0.8, 0), Vector3.UP)

func _physics_process(delta: float) -> void:
    if not is_occupied:
        return
    var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
    var steering := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    var braking := Input.get_action_strength("jump") > 0.1
    if braking:
        drive_speed = move_toward(drive_speed, 0.0, acceleration * 2.5 * delta)
    elif abs(throttle) > 0.05:
        drive_speed = move_toward(drive_speed, throttle * max_speed, acceleration * delta)
    else:
        drive_speed = move_toward(drive_speed, 0.0, acceleration * 0.7 * delta)
    for lamp in brake_lights:
        lamp.light_energy = 2.0 if braking else 0.15
    if abs(drive_speed) > 0.15:
        rotation.y -= steering * 1.45 * delta * sign(drive_speed)
    var forward := -global_transform.basis.z
    velocity.x = forward.x * drive_speed
    velocity.z = forward.z * drive_speed
    velocity.y -= 18.0 * delta
    move_and_slide()
    camera.global_position = global_position + Vector3(0, 4.8, 8.5).rotated(Vector3.UP, rotation.y)
    camera.look_at(global_position + Vector3(0, 0.8, 0), Vector3.UP)
