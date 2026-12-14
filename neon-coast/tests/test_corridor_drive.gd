extends SceneTree
const Route = preload("res://scripts/sri_lanka_route.gd")

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var main = load("res://scenes/main.tscn").instantiate()
    root.add_child(main)
    current_scene = main
    main.on_action("sri_lanka", -1)
    var targets: Array[Vector3] = []
    for i in range(1, Route.STOPS.size()):
        targets.append(Route.STOPS[i][1])
    for i in range(Route.STOPS.size() - 2, -1, -1):
        targets.append(Route.STOPS[i][1])
    var visited := 0
    var off_ground := 0
    for frame in 14000:
        await physics_frame
        var truck: CharacterBody3D = main.player
        if truck.position.y < -0.1:
            off_ground += 1
        var offset: Vector3 = targets[visited] - truck.position
        offset.y = 0
        if offset.length() < 9:
            visited += 1
            if visited == targets.size():
                break
            offset = targets[visited] - truck.position
            offset.y = 0
        var relative := truck.global_basis.inverse() * offset.normalized()
        var heading := atan2(relative.x, -relative.z)
        var steer := clampf(heading * 2.5, -1, 1)
        Input.action_press("right", maxf(0.0, steer))
        Input.action_press("left", maxf(0.0, -steer))
        var target_speed := 24.0 if absf(heading) < 0.25 else 7.0
        var speed: float = main.player.speed
        Input.action_press("accelerate", clampf((target_speed - speed) / 4.0, 0, 1))
        Input.action_press("brake", clampf((speed - target_speed) / 5.0, 0, 1))
    for key in ["accelerate", "brake", "left", "right"]:
        Input.action_release(key)
    var finished: bool = main.sri_lanka.delivery_finished
    print("CORRIDOR: visited ", visited, "/", targets.size(), ", below ground frames ", off_ground, ", delivery finished ", finished)
    quit(0 if visited == targets.size() and off_ground == 0 and finished else 1)
