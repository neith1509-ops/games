extends SceneTree
## Visual review shots: godot -s tests/shots.gd -- --test-mode <output-dir>
func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var out: String = OS.get_cmdline_user_args()[-1]
    var game = load("res://scenes/main.tscn").instantiate(); root.add_child(game)
    game.on_action("resume", -1)
    game.hud.visible = false
    game.set_process(false)
    game.toggle_vehicle_mode()
    game.on_foot.global_position = Vector3(-150, 0.5, 9); game.on_foot.rotation.y = 0
    var views := {
        "character_front": [Vector3(-151, 1.4, 6.3), Vector3(-150, 0.95, 9)],
        "character_back": [Vector3(-149, 2.0, 12.5), Vector3(-150, 1.1, 6)],
        "car": [Vector3(-165, 1.9, 19.5), Vector3(-160, 0.6, 25)],
        "street": [Vector3(83, 4, 36), Vector3(78, 6, -60)],
        "old_quarter": [Vector3(-156, 5, -52), Vector3(-116, 5, -40)],
        "club_front": [Vector3(26, 6, 6), Vector3(41, 3.5, 34)],
        "club_floor": [Vector3(34, 3.6, 34), Vector3(42, 1.0, 58)],
        "club_vip": [Vector3(47, 3.4, 46), Vector3(61, 1.2, 39)],
        "club_room": [Vector3(56.5, 2.3, 47.4), Vector3(64, 1.0, 51)],
    }
    for name in views:
        game.camera.position = views[name][0]; game.camera.look_at(views[name][1])
        for i in 20: await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out + "/" + name + ".png")
        print("saved ", name)
    quit()
