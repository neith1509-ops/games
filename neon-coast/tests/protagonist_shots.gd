extends SceneTree
## Front/back and action poses of both protagonists: -s tests/protagonist_shots.gd -- --test-mode <dir>
const C = preload("res://scripts/character.gd")
var people: Array = []

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var out: String = OS.get_cmdline_user_args()[-1]
    root.size = Vector2i(1280, 720)
    var env := WorldEnvironment.new(); var e := Environment.new()
    e.background_mode = Environment.BG_COLOR; e.background_color = Color("8a8690")
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.7
    env.environment = e; root.add_child(env)
    var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.6, 0.5, 0); root.add_child(sun)
    var cam := Camera3D.new(); root.add_child(cam); cam.position = Vector3(0, 0.95, 3.4); cam.fov = 38
    var turns: Array = [PI, 0.0, PI * 0.5, PI]
    for i in 4:
        var person = C.new()
        var female: bool = i >= 2
        person.avatar = "f08" if female else "m02"
        person.outfit = "leroy_f" if female else "leroy_m"
        person.curvy = female; person.athletic = not female
        person.position.x = (i - 1.5) * 0.85; person.rotation.y = turns[i] if i < 2 else turns[i - 2]
        root.add_child(person); people.append(person)
    for state in ["stand", "walk", "run", "crouch", "punch", "jump"]:
        for person in people:
            if state != "stand": person.rotation.y = -PI * 0.5 - 0.5 if state != "crouch" else -PI * 0.5
            person.set_crouch(1.0 if state == "crouch" else 0.0)
            person.set_airborne(state == "jump")
            person.move({"walk": 1.3, "run": 8.0}.get(state, 0.0))
        for i in 40: await process_frame
        if state == "punch":
            for person in people: person.play_punch()
            await create_timer(0.16).timeout
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out + "/p_" + state + ".png")
        print("saved ", state)
    quit()
