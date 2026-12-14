extends SceneTree
## HUD review: godot -s tests/hud_shots.gd -- --test-mode <output-dir>
var out: String

func _initialize() -> void:
    call_deferred("run")

func shot(name: String) -> void:
    for i in 12: await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out + "/hud_" + name + ".png")
    print("saved ", name)

func run() -> void:
    out = OS.get_cmdline_user_args()[-1]
    var game = load("res://scenes/main.tscn").instantiate(); root.add_child(game); current_scene = game
    for mobile in [false, true]:
        var tag: String = "touch" if mobile else "desk"
        game.hud.mobile = mobile; game.hud.touch.active = mobile
        game.on_action("resume", -1); game.hud.touch.layout()
        await shot(tag + "_car")
        game.toggle_vehicle_mode(); await shot(tag + "_foot"); game.toggle_vehicle_mode()
        game.enter_sri_lanka(); await shot(tag + "_truck")
        game.vehicle_action_pending = true; await shot(tag + "_courier")
        game.leave_sri_lanka()
    quit()
