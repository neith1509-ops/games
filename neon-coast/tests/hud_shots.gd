extends SceneTree
## Touch HUD review: godot -s tests/hud_shots.gd -- --test-mode <output-dir>
func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var out: String = OS.get_cmdline_user_args()[-1]
    var game = load("res://scenes/main.tscn").instantiate(); root.add_child(game); current_scene = game
    game.hud.mobile = true
    game.on_action("resume", -1)
    for state in ["foot", "car"]:
        if state == "car": game.toggle_vehicle_mode()
        else: game.on_foot.global_position = game.player.global_position + Vector3(3, 0, 0)
        for i in 30: await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out + "/hud_" + state + ".png")
        print("saved ", state)
    quit()
