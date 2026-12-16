extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const NPC_SCRIPT = preload("res://scripts/npc.gd")

var street_lights: Array[OmniLight3D] = []
var lights_on := true

func _ready() -> void:
    _make_environment()
    _make_city()
    _make_player()
    _make_pedestrians()
    _make_mobile_controls()

func _material(color: Color, roughness := 0.85) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    return material

func _box(parent: Node3D, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = position
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    return mesh_instance

func _make_environment() -> void:
    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.sky.sky_material = ProceduralSkyMaterial.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.55, 0.62, 0.75)
    environment.ambient_light_energy = 0.7
    world.environment = environment
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -30, 0)
    sun.light_energy = 1.1
    add_child(sun)

func _make_city() -> void:
    var ground_mat := _material(Color(0.16, 0.19, 0.20))
    var road_mat := _material(Color(0.075, 0.085, 0.095))
    var sidewalk_mat := _material(Color(0.48, 0.49, 0.48))
    var line_mat := _material(Color(0.95, 0.83, 0.36))
    _box(self, Vector3(100, 0.5, 100), Vector3(0, -0.35, 0), ground_mat)
    _box(self, Vector3(18, 0.12, 100), Vector3(0, -0.04, 0), road_mat)
    _box(self, Vector3(100, 0.12, 18), Vector3(0, -0.03, 0), road_mat)
    _box(self, Vector3(0.22, 0.02, 100), Vector3(0, 0.03, 0), line_mat)
    _box(self, Vector3(100, 0.02, 0.22), Vector3(0, 0.04, 0), line_mat)
    _box(self, Vector3(4, 0.25, 100), Vector3(-11, 0.02, 0), sidewalk_mat)
    _box(self, Vector3(4, 0.25, 100), Vector3(11, 0.02, 0), sidewalk_mat)
    _box(self, Vector3(100, 0.25, 4), Vector3(0, 0.02, -11), sidewalk_mat)
    _box(self, Vector3(100, 0.25, 4), Vector3(0, 0.02, 11), sidewalk_mat)

    var building_colors := [Color(0.36,0.48,0.58), Color(0.62,0.65,0.68), Color(0.45,0.53,0.58), Color(0.72,0.65,0.53)]
    var index := 0
    for x in [-28.0, -20.0, 20.0, 28.0]:
        for z in [-28.0, -20.0, 20.0, 28.0]:
            var height := 7.0 + float((index * 7) % 17)
            var building := _box(self, Vector3(6.0, height, 6.0), Vector3(x, height / 2.0, z), _material(building_colors[index % building_colors.size()]))
            building.name = "Building_%02d" % index
            _box(self, Vector3(6.15, 0.35, 6.15), Vector3(x, height + 0.15, z), _material(Color(0.12,0.16,0.2)))
            var windows_mat := _material(Color(0.25, 0.72, 0.88), 0.3)
            for floor_index in range(1, int(height / 2.5)):
                _box(self, Vector3(0.12, 0.85, 3.8), Vector3(x + 3.06, floor_index * 2.5, z), windows_mat)
            index += 1

    for x in [-15.0, 15.0]:
        for z in [-15.0, 15.0]:
            var lamp := OmniLight3D.new()
            lamp.position = Vector3(x, 4.2, z)
            lamp.omni_range = 12.0
            lamp.light_energy = 1.5
            lamp.light_color = Color(1.0, 0.82, 0.58)
            add_child(lamp)
            street_lights.append(lamp)
            _box(self, Vector3(0.18, 4.2, 0.18), Vector3(x, 2.1, z), _material(Color(0.12,0.13,0.15)))

func _make_player() -> void:
    var player := CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1.2, 5)
    player.set_script(PLAYER_SCRIPT)
    add_child(player)

func _make_pedestrians() -> void:
    for i in range(5):
        var npc := CharacterBody3D.new()
        npc.name = "Pedestrian_%d" % i
        npc.position = Vector3(-8.0 + i * 4.0, 0.9, -5.0 - (i % 2) * 3.0)
        npc.set_script(NPC_SCRIPT)
        add_child(npc)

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
    right_panel.anchor_left = 0.78
    right_panel.anchor_top = 0.76
    right_panel.anchor_right = 0.98
    right_panel.anchor_bottom = 0.98
    layer.add_child(right_panel)
    _add_action_button(right_panel, "SALTAR", "jump")
    var light_button := Button.new()
    light_button.text = "LUCES: ON"
    light_button.custom_minimum_size = Vector2(140, 52)
    light_button.pressed.connect(_toggle_lights.bind(light_button))
    right_panel.add_child(light_button)

func _add_action_button(parent: Control, caption: String, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(62, 62)
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))
    parent.add_child(button)

func _toggle_lights(button: Button) -> void:
    lights_on = not lights_on
    for lamp in street_lights:
        lamp.visible = lights_on
    button.text = "LUCES: ON" if lights_on else "LUCES: OFF"
