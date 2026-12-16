extends SceneTree

func _initialize() -> void:
    call_deferred("_run_smoke_test")

func _run_smoke_test() -> void:
    var packed := load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        push_error("Main scene could not be loaded")
        quit(1)
        return
    var city := packed.instantiate()
    root.add_child(city)
    await process_frame

    var player := city.get_node_or_null("Player") as CharacterBody3D
    if player == null or city.get_node_or_null("PlayerCar") == null:
        push_error("Player or drivable car is missing")
        quit(1)
        return

    var buildings := city.find_children("Building_*", "MeshInstance3D", true, false)
    var pedestrians := city.find_children("Pedestrian_*", "CharacterBody3D", true, false)
    var traffic := city.find_children("TrafficCar_*", "Node3D", true, false)
    if buildings.size() < 16 or pedestrians.size() < 10 or traffic.size() < 5:
        push_error("City population is incomplete: buildings=%d pedestrians=%d traffic=%d" % [buildings.size(), pedestrians.size(), traffic.size()])
        quit(1)
        return

    await create_timer(1.5).timeout
    # The player root is positioned at foot level, so a value near zero means grounded.
    if player.global_position.y < -0.1 or player.global_position.y > 0.5:
        push_error("Player is not standing on the ground: y=%.2f" % player.global_position.y)
        quit(1)
        return
    print("PEKO_SMOKE_OK buildings=%d pedestrians=%d traffic=%d player_y=%.2f" % [buildings.size(), pedestrians.size(), traffic.size(), player.global_position.y])
    quit(0)
