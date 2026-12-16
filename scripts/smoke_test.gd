extends SceneTree

func _initialize() -> void:
    call_deferred("_run_smoke_test")

func _run_smoke_test() -> void:
    var packed := load("res://scenes/main.tscn") as PackedScene
    assert(packed != null, "Main scene could not be loaded")
    var city := packed.instantiate()
    root.add_child(city)
    await process_frame

    var player := city.get_node_or_null("Player") as CharacterBody3D
    assert(player != null, "Player node is missing")
    assert(city.get_node_or_null("PlayerCar") != null, "Drivable car is missing")

    var buildings := city.find_children("Building_*", "MeshInstance3D", true, false)
    var pedestrians := city.find_children("Pedestrian_*", "CharacterBody3D", true, false)
    var traffic := city.find_children("TrafficCar_*", "Node3D", true, false)
    assert(buildings.size() >= 16, "Expected at least 16 city buildings")
    assert(pedestrians.size() >= 10, "Expected at least 10 pedestrians")
    assert(traffic.size() >= 5, "Expected at least 5 traffic cars")

    await create_timer(1.5).timeout
    assert(player.global_position.y > 0.4, "Player fell through the ground; ground collision is missing")
    print("PEKO_SMOKE_OK buildings=%d pedestrians=%d traffic=%d player_y=%.2f" % [buildings.size(), pedestrians.size(), traffic.size(), player.global_position.y])
    quit()
