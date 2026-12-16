extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const NPC_SCRIPT = preload("res://scripts/npc.gd")
const TRAFFIC_CAR_SCRIPT = preload("res://scripts/traffic_car.gd")
const DRIVABLE_VEHICLE_SCRIPT = preload("res://scripts/vehicle.gd")

var street_lights: Array[OmniLight3D] = []
var signal_lights: Array[OmniLight3D] = []
var lights_on := true
var is_night := false
var sun_light: DirectionalLight3D
var world_environment: WorldEnvironment
var signal_timer := 0.0
var signal_is_green := true
var power_on := true
var shop_light: OmniLight3D

func _ready() -> void:
    randomize()
    _make_environment()
    _make_city()
    _make_player()
    _make_pedestrians()
    _make_traffic()
    _make_traffic_signals()
    _make_drivable_vehicle()
    _make_mobile_controls()

func _material(color: Color, roughness := 0.85, metallic := 0.0, emission := Color.BLACK) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    if emission != Color.BLACK:
        material.emission_enabled = true
        material.emission = emission
        material.emission_energy_multiplier = 1.4
    return material

func _box(parent: Node3D, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.position = position
    instance.material_override = material
    parent.add_child(instance)
    return instance

func _solid_box(parent: Node3D, size: Vector3, position: Vector3, material: Material, collision_size := Vector3.ZERO) -> MeshInstance3D:
    var instance := _box(parent, size, position, material)
    var body := StaticBody3D.new()
    body.position = position
    var shape_node := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = collision_size if collision_size != Vector3.ZERO else size
    shape_node.shape = shape
    body.add_child(shape_node)
    parent.add_child(body)
    return instance

func _make_environment() -> void:
    world_environment = WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.10, 0.28, 0.48)
    sky_material.sky_horizon_color = Color(0.62, 0.76, 0.88)
    sky_material.ground_bottom_color = Color(0.12, 0.15, 0.18)
    sky_material.ground_horizon_color = Color(0.48, 0.56, 0.62)
    sky.sky_material = sky_material
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.58, 0.66, 0.78)
    environment.ambient_light_energy = 0.8
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_environment.environment = environment
    add_child(world_environment)

    sun_light = DirectionalLight3D.new()
    sun_light.rotation_degrees = Vector3(-48, -30, 0)
    sun_light.light_energy = 1.15
    sun_light.shadow_enabled = true
    add_child(sun_light)

func _make_city() -> void:
    var ground_mat := _material(Color(0.20, 0.24, 0.23))
    var road_mat := _material(Color(0.055, 0.065, 0.078))
    var sidewalk_mat := _material(Color(0.55, 0.57, 0.56))
    var curb_mat := _material(Color(0.72, 0.73, 0.70))
    var line_mat := _material(Color(0.96, 0.82, 0.36), 0.55, 0.0, Color(0.45, 0.30, 0.04))
    var white_mat := _material(Color(0.92, 0.93, 0.90))
    # Critical: the ground now has a real physics collider. The old build had only a visible mesh.
    _solid_box(self, Vector3(160, 1.0, 160), Vector3(0, -0.48, 0), ground_mat)

    # Main crossroad and sidewalks.
    _box(self, Vector3(18, 0.08, 160), Vector3(0, -0.015, 0), road_mat)
    _box(self, Vector3(160, 0.08, 18), Vector3(0, -0.005, 0), road_mat)
    _box(self, Vector3(0.18, 0.025, 160), Vector3(0, 0.04, 0), line_mat)
    _box(self, Vector3(160, 0.025, 0.18), Vector3(0, 0.05, 0), line_mat)
    for side in [-1.0, 1.0]:
        _box(self, Vector3(3.5, 0.28, 160), Vector3(side * 10.8, 0.12, 0), sidewalk_mat)
        _box(self, Vector3(160, 0.28, 3.5), Vector3(0, 0.12, side * 10.8), sidewalk_mat)
        _box(self, Vector3(0.28, 0.32, 160), Vector3(side * 9.0, 0.12, 0), curb_mat)
        _box(self, Vector3(160, 0.32, 0.28), Vector3(0, 0.12, side * 9.0), curb_mat)

    # Crosswalks at all four approaches.
    for side in [-1.0, 1.0]:
        for stripe in range(7):
            var offset := -4.5 + float(stripe) * 1.5
            _box(self, Vector3(0.85, 0.035, 5.0), Vector3(offset, 0.055, side * 11.8), white_mat)
            _box(self, Vector3(5.0, 0.035, 0.85), Vector3(side * 11.8, 0.06, offset), white_mat)

    # A larger, varied downtown block with solid buildings and detailed façades.
    var palette := [
        Color(0.22, 0.36, 0.48), Color(0.43, 0.48, 0.53),
        Color(0.58, 0.57, 0.51), Color(0.28, 0.43, 0.43),
        Color(0.48, 0.38, 0.34), Color(0.35, 0.39, 0.52)
    ]
    var positions := [-59.0, -39.0, 39.0, 59.0]
    var building_index := 0
    for x in positions:
        for z in positions:
            var width := 12.0 if int(building_index) % 3 == 0 else 13.5
            var depth := 12.0 if int(building_index) % 2 == 0 else 13.5
            var floors := 4 + (building_index * 3 % 7)
            var height := float(floors) * 3.4
            _make_building(Vector3(x, 0, z), Vector2(width, depth), height, palette[building_index % palette.size()], building_index)
            building_index += 1

    _make_enterable_shop()
    _make_park()
    _make_street_furniture()
    _make_lamp(Vector3(-15, 0, -15))
    _make_lamp(Vector3(15, 0, -15))
    _make_lamp(Vector3(-15, 0, 15))
    _make_lamp(Vector3(15, 0, 15))
    _make_power_grid()

func _make_building(center: Vector3, footprint: Vector2, height: float, wall_color: Color, index: int) -> void:
    var wall := _material(wall_color)
    var trim := _material(Color(0.075, 0.095, 0.12), 0.65, 0.25)
    var glass := _material(Color(0.10, 0.32, 0.43), 0.22, 0.35, Color(0.04, 0.13, 0.18))
    var lit_glass := _material(Color(0.95, 0.72, 0.34), 0.3, 0.05, Color(0.7, 0.38, 0.08))
    var door_mat := _material(Color(0.12, 0.18, 0.21), 0.35, 0.4)
    var body_size := Vector3(footprint.x, height, footprint.y)
    var building_mesh := _solid_box(self, body_size, center + Vector3(0, height * 0.5, 0), wall)
    building_mesh.name = "Building_%02d" % index
    _box(self, Vector3(footprint.x + 0.45, 0.35, footprint.y + 0.45), center + Vector3(0, height + 0.16, 0), trim)
    # Strong vertical corner trim gives the towers a finished silhouette.
    for sx in [-1.0, 1.0]:
        for sz in [-1.0, 1.0]:
            _box(self, Vector3(0.16, height, 0.16), center + Vector3(sx * (footprint.x * 0.5 - 0.1), height * 0.5, sz * (footprint.y * 0.5 - 0.1)), trim)

    var floors := int(height / 3.2)
    for floor_index in range(floors):
        var y := 1.9 + float(floor_index) * 3.2
        for column in range(3):
            var wx := -footprint.x * 0.31 + float(column) * footprint.x * 0.31
            var window_material: Material = lit_glass if (index + floor_index + column) % 4 == 0 else glass
            _box(self, Vector3(1.75, 1.45, 0.10), center + Vector3(wx, y, -footprint.y * 0.5 - 0.06), window_material)
            _box(self, Vector3(1.75, 1.45, 0.10), center + Vector3(wx, y, footprint.y * 0.5 + 0.06), window_material)
            _box(self, Vector3(0.10, 1.45, 1.75), center + Vector3(-footprint.x * 0.5 - 0.06, y, wx), window_material)
            _box(self, Vector3(0.10, 1.45, 1.75), center + Vector3(footprint.x * 0.5 + 0.06, y, wx), window_material)
        _box(self, Vector3(footprint.x, 0.12, 0.16), center + Vector3(0, y - 0.88, -footprint.y * 0.5 - 0.12), trim)

    # A visible entrance, canopy, and shopfront at street level.
    _box(self, Vector3(2.2, 2.55, 0.18), center + Vector3(0, 1.3, -footprint.y * 0.5 - 0.12), door_mat)
    _box(self, Vector3(4.8, 0.24, 1.15), center + Vector3(0, 3.0, -footprint.y * 0.5 - 0.58), trim)
    _box(self, Vector3(3.4, 0.32, 0.12), center + Vector3(0, 3.48, -footprint.y * 0.5 - 0.18), lit_glass)

    # Roof equipment and water tank.
    _box(self, Vector3(2.4, 1.0, 2.4), center + Vector3(footprint.x * 0.22, height + 0.78, footprint.y * 0.18), trim)
    _box(self, Vector3(1.5, 1.4, 1.5), center + Vector3(-footprint.x * 0.22, height + 1.0, -footprint.y * 0.18), _material(Color(0.32, 0.39, 0.43), 0.6, 0.25))

func _make_enterable_shop() -> void:
    # A first walk-in interior beside the north side of the main avenue.
    var center := Vector3(0, 0, -35)
    var wall := _material(Color(0.28, 0.34, 0.39))
    var floor_mat := _material(Color(0.56, 0.55, 0.49))
    var dark := _material(Color(0.07, 0.10, 0.13), 0.45, 0.35)
    var glass := _material(Color(0.12, 0.43, 0.55), 0.18, 0.35)
    var wood := _material(Color(0.42, 0.24, 0.13))
    var sign_mat := _material(Color(0.08, 0.32, 0.42), 0.4, 0.2, Color(0.02, 0.12, 0.18))

    _solid_box(self, Vector3(11.6, 0.24, 9.6), center + Vector3(0, 0.12, 0), floor_mat)
    # Side and rear walls, plus two front sections that leave a real doorway.
    _solid_box(self, Vector3(0.4, 3.35, 10.0), center + Vector3(-5.8, 1.68, 0), wall)
    _solid_box(self, Vector3(0.4, 3.35, 10.0), center + Vector3(5.8, 1.68, 0), wall)
    _solid_box(self, Vector3(12.0, 3.35, 0.4), center + Vector3(0, 1.68, 4.8), wall)
    _solid_box(self, Vector3(4.65, 3.35, 0.4), center + Vector3(-3.675, 1.68, -4.8), wall)
    _solid_box(self, Vector3(4.65, 3.35, 0.4), center + Vector3(3.675, 1.68, -4.8), wall)
    _solid_box(self, Vector3(12.0, 0.28, 10.0), center + Vector3(0, 3.48, 0), dark)
    _solid_box(self, Vector3(12.0, 5.0, 10.0), center + Vector3(0, 6.12, 0), wall)
    _box(self, Vector3(12.4, 0.3, 10.4), center + Vector3(0, 8.72, 0), dark)

    # Shopfront glazing, entrance frame and a partly open door.
    _box(self, Vector3(3.9, 2.3, 0.08), center + Vector3(-3.55, 1.75, -5.03), glass)
    _box(self, Vector3(3.9, 2.3, 0.08), center + Vector3(3.55, 1.75, -5.03), glass)
    _box(self, Vector3(0.18, 3.0, 0.2), center + Vector3(-1.35, 1.5, -4.9), dark)
    _box(self, Vector3(0.18, 3.0, 0.2), center + Vector3(1.35, 1.5, -4.9), dark)
    _box(self, Vector3(2.9, 0.22, 0.65), center + Vector3(0, 3.2, -5.1), sign_mat)
    _box(self, Vector3(1.05, 2.65, 0.12), center + Vector3(-0.78, 1.35, -4.58), wood)

    # Interior fixtures make the room readable and usable, not just an empty shell.
    _box(self, Vector3(3.8, 0.95, 0.85), center + Vector3(0, 0.62, -1.6), wood)
    _box(self, Vector3(4.2, 0.12, 1.0), center + Vector3(0, 1.15, -1.6), dark)
    for side in [-1.0, 1.0]:
        _box(self, Vector3(0.65, 2.0, 2.4), center + Vector3(side * 4.35, 1.15, 0.8), dark)
        for shelf in range(3):
            _box(self, Vector3(0.78, 0.12, 2.2), center + Vector3(side * 4.28, 0.65 + float(shelf) * 0.62, 0.8), wood)
    _box(self, Vector3(1.2, 2.1, 1.1), center + Vector3(3.9, 1.2, -3.1), glass)

    var interior_light := OmniLight3D.new()
    interior_light.position = center + Vector3(0, 2.75, 0.5)
    interior_light.omni_range = 13.0
    interior_light.light_energy = 1.7
    interior_light.light_color = Color(1.0, 0.82, 0.62)
    add_child(interior_light)
    shop_light = interior_light

func _make_park() -> void:
    var grass := _material(Color(0.12, 0.34, 0.20))
    var path := _material(Color(0.67, 0.64, 0.55))
    _box(self, Vector3(25, 0.12, 25), Vector3(24, 0.10, 24), grass)
    _box(self, Vector3(3.0, 0.16, 25), Vector3(24, 0.18, 24), path)
    _box(self, Vector3(25, 0.16, 3.0), Vector3(24, 0.19, 24), path)
    for p in [Vector3(16, 0, 16), Vector3(32, 0, 16), Vector3(16, 0, 32), Vector3(32, 0, 32)]:
        _make_tree(p)

func _make_tree(p: Vector3) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.22
    trunk_mesh.bottom_radius = 0.32
    trunk_mesh.height = 2.0
    trunk.mesh = trunk_mesh
    trunk.position = p + Vector3(0, 1.0, 0)
    trunk.material_override = _material(Color(0.28, 0.16, 0.09))
    add_child(trunk)
    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.45
    crown_mesh.height = 2.6
    crown.mesh = crown_mesh
    crown.position = p + Vector3(0, 2.7, 0)
    crown.material_override = _material(Color(0.12, 0.38, 0.20))
    add_child(crown)

func _make_street_furniture() -> void:
    var metal := _material(Color(0.10, 0.13, 0.16), 0.45, 0.55)
    var wood := _material(Color(0.40, 0.22, 0.12))
    for p in [Vector3(-13, 0, -4), Vector3(13, 0, 4), Vector3(-4, 0, 13), Vector3(4, 0, -13)]:
        _box(self, Vector3(2.2, 0.16, 0.65), p + Vector3(0, 0.65, 0), wood)
        for side in [-0.75, 0.75]:
            _box(self, Vector3(0.14, 0.65, 0.14), p + Vector3(side, 0.32, 0), metal)

func _make_lamp(p: Vector3) -> void:
    var pole_mat := _material(Color(0.10, 0.12, 0.14), 0.4, 0.65)
    _box(self, Vector3(0.18, 5.2, 0.18), p + Vector3(0, 2.6, 0), pole_mat)
    _box(self, Vector3(1.3, 0.16, 0.18), p + Vector3(0.55, 5.0, 0), pole_mat)
    var lamp := OmniLight3D.new()
    lamp.position = p + Vector3(1.05, 4.8, 0)
    lamp.omni_range = 15.0
    lamp.light_energy = 1.8
    lamp.light_color = Color(1.0, 0.78, 0.48)
    lamp.visible = false
    add_child(lamp)
    street_lights.append(lamp)
    var bulb := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.22
    sphere.height = 0.35
    bulb.mesh = sphere
    bulb.position = lamp.position
    bulb.material_override = _material(Color(1.0, 0.83, 0.55), 0.2, 0.0, Color(1.0, 0.58, 0.18))
    add_child(bulb)

func _make_player() -> void:
    var player := CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1.1, 13.5)
    player.set_script(PLAYER_SCRIPT)
    add_child(player)

func _make_drivable_vehicle() -> void:
    var car := CharacterBody3D.new()
    car.name = "PlayerCar"
    car.position = Vector3(0, 0.15, -5.5)
    car.set_script(DRIVABLE_VEHICLE_SCRIPT)
    add_child(car)

func _make_pedestrians() -> void:
    for i in range(10):
        var npc := CharacterBody3D.new()
        npc.name = "Pedestrian_%d" % i
        var side := -1.0 if i % 2 == 0 else 1.0
        npc.position = Vector3(-7.5 + float(i) * 1.6, 0.95, side * (12.5 + float(i % 3) * 2.0))
        npc.set_script(NPC_SCRIPT)
        add_child(npc)

func _make_traffic() -> void:
    for i in range(5):
        var car := Node3D.new()
        car.name = "TrafficCar_%d" % i
        car.set_script(TRAFFIC_CAR_SCRIPT)
        car.set("start_x", -72.0 - float(i) * 12.0)
        car.set("end_x", 72.0)
        car.set("lane_z", -3.0 if i % 2 == 0 else 3.0)
        car.set("speed", 5.0 + float(i % 3) * 1.2)
        add_child(car)

func _make_traffic_signals() -> void:
    for offset in [Vector3(9.0, 3.0, -9.0), Vector3(-9.0, 3.0, 9.0)]:
        _box(self, Vector3(0.18, 5.5, 0.18), offset + Vector3(0, -1.0, 0), _material(Color(0.10, 0.12, 0.14)))
        var housing := MeshInstance3D.new()
        var housing_mesh := BoxMesh.new()
        housing_mesh.size = Vector3(0.7, 1.8, 0.55)
        housing.mesh = housing_mesh
        housing.position = offset
        housing.material_override = _material(Color(0.035, 0.04, 0.045))
        add_child(housing)
        var signal_lamp := OmniLight3D.new()
        signal_lamp.position = offset + Vector3(0, 0.35, -0.35)
        signal_lamp.omni_range = 5.0
        signal_lamp.light_energy = 1.4
        signal_lamp.light_color = Color(0.1, 1.0, 0.15)
        add_child(signal_lamp)
        signal_lights.append(signal_lamp)

func _process(delta: float) -> void:
    signal_timer += delta
    if signal_timer >= 5.0:
        signal_timer = 0.0
        signal_is_green = not signal_is_green
        for lamp in signal_lights:
            lamp.light_color = Color(0.1, 1.0, 0.15) if signal_is_green else Color(1.0, 0.05, 0.03)
            lamp.light_energy = 1.4 if power_on else 0.0

func _toggle_day_night(button: Button) -> void:
    is_night = not is_night
    sun_light.light_energy = 0.10 if is_night else 1.15
    world_environment.environment.ambient_light_energy = 0.22 if is_night else 0.8
    world_environment.environment.ambient_light_color = Color(0.12, 0.16, 0.25) if is_night else Color(0.58, 0.66, 0.78)
    for lamp in street_lights:
        lamp.visible = power_on and lights_on and is_night
    button.text = "DÍA" if is_night else "NOCHE"

func _make_mobile_controls() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := HBoxContainer.new()
    panel.anchor_left = 0.02
    panel.anchor_top = 0.72
    panel.anchor_right = 0.48
    panel.anchor_bottom = 0.98
    panel.add_theme_constant_override("separation", 8)
    layer.add_child(panel)
    _add_action_button(panel, "◀", "move_left")
    _add_action_button(panel, "▲", "move_forward")
    _add_action_button(panel, "▼", "move_back")
    _add_action_button(panel, "▶", "move_right")
    var right_panel := VBoxContainer.new()
    right_panel.anchor_left = 0.76
    right_panel.anchor_top = 0.58
    right_panel.anchor_right = 0.99
    right_panel.anchor_bottom = 0.98
    right_panel.add_theme_constant_override("separation", 6)
    layer.add_child(right_panel)
    _add_action_button(right_panel, "SALTAR / FRENO", "jump")
    _add_action_button(right_panel, "ENTRAR / SALIR", "interact")
    var power_button := Button.new()
    power_button.text = "ENERGÍA: ON"
    power_button.custom_minimum_size = Vector2(145, 48)
    power_button.pressed.connect(_toggle_power.bind(power_button))
    right_panel.add_child(power_button)
    var light_button := Button.new()
    light_button.text = "LUCES: ON"
    light_button.custom_minimum_size = Vector2(145, 48)
    light_button.pressed.connect(_toggle_lights.bind(light_button))
    right_panel.add_child(light_button)
    var day_button := Button.new()
    day_button.text = "NOCHE"
    day_button.custom_minimum_size = Vector2(145, 48)
    day_button.pressed.connect(_toggle_day_night.bind(day_button))
    right_panel.add_child(day_button)

func _add_action_button(parent: Control, caption: String, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(62, 58)
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))
    parent.add_child(button)

func _toggle_lights(button: Button) -> void:
    lights_on = not lights_on
    for lamp in street_lights:
        lamp.visible = power_on and lights_on and is_night
    button.text = "LUCES: ON" if lights_on else "LUCES: OFF"

func _make_power_grid() -> void:
    var pole_mat := _material(Color(0.16, 0.19, 0.20), 0.5, 0.55)
    var wire_mat := _material(Color(0.045, 0.05, 0.055), 0.4, 0.45)
    var transformer_mat := _material(Color(0.55, 0.59, 0.57), 0.6, 0.2)
    var pole_points := [Vector3(-24, 0, -24), Vector3(24, 0, -24), Vector3(-24, 0, 24), Vector3(24, 0, 24)]
    for p in pole_points:
        var pole := MeshInstance3D.new()
        var pole_mesh := CylinderMesh.new()
        pole_mesh.top_radius = 0.12
        pole_mesh.bottom_radius = 0.22
        pole_mesh.height = 8.0
        pole.mesh = pole_mesh
        pole.position = p + Vector3(0, 4.0, 0)
        pole.material_override = pole_mat
        add_child(pole)
        _box(self, Vector3(2.4, 0.18, 0.22), p + Vector3(0, 7.3, 0), pole_mat)
        _box(self, Vector3(1.0, 1.15, 0.9), p + Vector3(0, 6.35, 0), transformer_mat)
        for side in [-1.0, 1.0]:
            var insulator := MeshInstance3D.new()
            var insulator_mesh := SphereMesh.new()
            insulator_mesh.radius = 0.18
            insulator_mesh.height = 0.3
            insulator.mesh = insulator_mesh
            insulator.position = p + Vector3(side * 0.85, 7.55, 0)
            insulator.material_override = _material(Color(0.18, 0.24, 0.28), 0.3, 0.25)
            add_child(insulator)
    _make_power_wire(Vector3(-24, 7.5, -24), Vector3(24, 7.5, -24), wire_mat)
    _make_power_wire(Vector3(-24, 7.5, 24), Vector3(24, 7.5, 24), wire_mat)
    _make_power_wire(Vector3(-24, 7.5, -24), Vector3(-24, 7.5, 24), wire_mat)
    _make_power_wire(Vector3(24, 7.5, -24), Vector3(24, 7.5, 24), wire_mat)
    # Small fenced substation at the edge of the playable district.
    _solid_box(self, Vector3(8.0, 2.8, 7.0), Vector3(0, 1.4, -66), _material(Color(0.25, 0.32, 0.35)))
    _box(self, Vector3(3.0, 1.8, 2.2), Vector3(-1.8, 3.7, -66), transformer_mat)
    _box(self, Vector3(2.2, 1.4, 2.0), Vector3(1.8, 3.5, -66), transformer_mat)

func _make_power_wire(a: Vector3, b: Vector3, material: Material) -> void:
    var wire := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.07, 0.07, a.distance_to(b))
    wire.mesh = mesh
    wire.position = (a + b) * 0.5
    wire.look_at(b, Vector3.UP)
    wire.material_override = material
    add_child(wire)

func is_traffic_green() -> bool:
    return power_on and signal_is_green

func _toggle_power(button: Button) -> void:
    power_on = not power_on
    for lamp in street_lights:
        lamp.visible = power_on and lights_on and is_night
    if shop_light:
        shop_light.visible = power_on
    for signal_lamp in signal_lights:
        signal_lamp.light_energy = 1.4 if power_on else 0.0
        signal_lamp.light_color = (Color(0.1, 1.0, 0.15) if signal_is_green else Color(1.0, 0.05, 0.03)) if power_on else Color(0.12, 0.12, 0.12)
    button.text = "ENERGÍA: ON" if power_on else "ENERGÍA: OFF"
