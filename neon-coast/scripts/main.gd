extends Node3D
const Catalog = preload("res://scripts/catalog.gd")
const Models = preload("res://scripts/models.gd")
const Career = preload("res://scripts/career.gd")
const City = preload("res://scripts/city.gd")
const Vehicle = preload("res://scripts/vehicle.gd")
const OnFoot = preload("res://scripts/on_foot.gd")
const Driver = preload("res://scripts/ai_driver.gd")
const HUD = preload("res://scripts/hud.gd")
const EngineAudio = preload("res://scripts/engine_audio.gd")
var career = Career.new()
var city: Node3D
var player: CharacterBody3D
var on_foot
var active_interior: Node3D
var outside_position: Vector3 = Vector3.ZERO
var in_vehicle: bool = true
var traffic: Array = []
var traffic_ai: Array = []
var racers: Array = []
var hud: CanvasLayer
var camera: Camera3D
var cockpit_hands: Node3D
var sunlight: DirectionalLight3D
var world_environment: Environment
var world_sky_material: ProceduralSkyMaterial
var engine_audio: AudioStreamPlayer3D
var world_audio: Node
var menu_music: AudioStreamPlayer
var ambient_audio_timer: float = 0.0
var streaming_timer: float = 0.0
var lighting_timer: float = 0.0
var hud_refresh_timer: float = 0.0
var marker: Node3D
var marker_ring: MeshInstance3D
var active_event: int = -1
var route: Array = []
var next_gate: int = 1
var passed: int = 0
var race_time: float = 0
var countdown_time: float = 0
var camera_mode: int = 0
var camera_orbit_yaw: float = 0.0
var camera_orbit_pitch: float = 0.06
var selected_avatar: String = "m02"
var recovering: float = 0
var finish_result: Dictionary = {}
var test_mode: bool = false
var vip_access_granted: bool = false
var vip_rooms_unlocked: Dictionary = {}
var keypad_active: bool = false
var keypad_target: String = ""
var keypad_focus_position: Vector3 = Vector3.ZERO
var keypad_camera_position: Vector3 = Vector3.ZERO
var keypad_previous_enabled: bool = true
var door_transitioning: bool = false
var citizen_dialog: AcceptDialog
const VIP_ACCESS_CODE: String = "6742"

func start_lan_host() -> void:
    var peer := ENetMultiplayerPeer.new()
    var error: Error = peer.create_server(2456, 8)
    if error == OK:
        multiplayer.multiplayer_peer = peer
        hud.show_lan_status("ROOM OPEN ON PORT 2456. SHARE YOUR LOCAL IP.")
    else:
        hud.show_lan_status("COULD NOT HOST  /  ERROR %s" % error)

func join_lan(address: String) -> void:
    if address.strip_edges().is_empty():
        hud.show_lan_status("ENTER THE HOST DEVICE IP ADDRESS")
        return
    var peer := ENetMultiplayerPeer.new()
    var error: Error = peer.create_client(address.strip_edges(), 2456)
    if error == OK:
        multiplayer.multiplayer_peer = peer
        hud.show_lan_status("CONNECTING TO %s" % address)
    else:
        hud.show_lan_status("CONNECTION ERROR %s" % error)

func _ready() -> void:
    test_mode = "--test-mode" in OS.get_cmdline_user_args()
    configure_input()
    multiplayer.connected_to_server.connect(func(): hud.show_lan_status("CONNECTED. GAMEPLAY SYNC IS STILL IN DEVELOPMENT."))
    multiplayer.connection_failed.connect(func(): hud.show_lan_status("CONNECTION FAILED. CHECK IP AND WI-FI."))
    multiplayer.server_disconnected.connect(func(): hud.show_lan_status("DISCONNECTED FROM HOST."))
    if not test_mode: career.load_game()
    selected_avatar = career.avatar
    make_environment()
    city=City.new(); add_child(city)
    # Hidden house interiors must not leave invisible collision walls in the city.
    for room in city.interior_rooms:
        _set_home_interior_active(room, false)
    player=Vehicle.new(); player.is_player=true; add_child(player)
    player.configure(career.selected,career.level(career.selected)); player.respawn(Vector3(-120,0,63),Vector3.FORWARD)
    player.visible=false; player.enabled=false
    on_foot=OnFoot.new(); add_child(on_foot); on_foot.set_avatar(selected_avatar)
    # Start outside at the player's home/garage, never inside a resident's private interior.
    active_interior=null
    outside_position=Vector3(-124.0,0.2,63.0)
    on_foot.global_position=outside_position; on_foot.visible=true; on_foot.enabled=true
    in_vehicle=false
    camera=Camera3D.new(); add_child(camera); camera.current=true; camera.fov=68; camera.far=700
    build_cockpit_hands()
    camera.position=player.position+Vector3(0,5,10); camera.look_at(player.position+Vector3(0,1,0))
    for i in mini(city.traffic_routes.size(),14):
        var car=Vehicle.new(); add_child(car); car.configure(i%3,0,Color.from_hsv(fmod(i*0.173,1),0.25,0.65))
        var points: Array=city.traffic_routes[i]
        car.respawn(points[0],(points[1]-points[0]).normalized())
        traffic.append(car); traffic_ai.append(Driver.new(car,points,12.0+(i%4)*1.5))
    make_marker()
    hud=HUD.new(); add_child(hud); hud.selected_avatar=selected_avatar; hud.action_requested.connect(on_action)
    on_foot.crouch_changed.connect(_on_crouch_changed)
    _on_crouch_changed(on_foot.crouched)
    hud.menu_visibility_changed.connect(set_menu_music)
    menu_music = AudioStreamPlayer.new()
    menu_music.name = "MenuMusic"
    menu_music.process_mode = Node.PROCESS_MODE_ALWAYS
    menu_music.volume_db = -18.0
    var menu_stream := load("res://assets/audio/menu-loop.ogg") as AudioStreamOggVorbis
    if menu_stream != null:
        menu_stream.loop = true
        menu_music.stream = menu_stream
    add_child(menu_music)
    hud.keypad_submitted.connect(_on_keypad_submitted)
    hud.keypad_cancelled.connect(_close_access_panel)
    hud.punch_thrown.connect(_on_punch_thrown)
    _setup_vip_access()
    _setup_citizen_dialog()
    hud.map.player=player; hud.map.traffic=traffic
    hud.map.landmarks = [{"name":"VELVET TIDE CLUB","position":Vector3(40,0,40),"color":Color("ff55ad")},{"name":"MERCADINHO","position":Vector3(-40,0,-48),"color":Color("f3c66e")}]
    engine_audio=EngineAudio.new(); engine_audio.car=player; add_child(engine_audio)
    world_audio=load("res://scripts/world_audio.gd").new()
    add_child(world_audio)
    on_foot.footstep.connect(func():
        var surface: String = "wood" if active_interior != null else "concrete"
        world_audio.play_event("step", surface, on_foot.global_position + Vector3.UP * 0.12)
    )
    on_foot.jumped.connect(func():
        world_audio.play_event("jump", "concrete", on_foot.global_position + Vector3.UP * 0.12)
    )
    apply_settings()
    hud.set_vehicle_mode(false)
    hud.show_home(career); get_tree().paused=true

func build_cockpit_hands() -> void:
    cockpit_hands=Node3D.new(); cockpit_hands.name="CockpitHands"; camera.add_child(cockpit_hands)
    # Keep the procedural forearms centred on the steering-wheel grip, not fixed to screen corners.
    cockpit_hands.position=Vector3(0.0,-0.32,-0.82)
    var skin:=StandardMaterial3D.new(); skin.albedo_color=Color("b77f60"); skin.roughness=0.82
    var sleeve:=StandardMaterial3D.new(); sleeve.albedo_color=Color("263b42"); sleeve.roughness=0.9
    for side in [-1.0,1.0]:
        var arm:=MeshInstance3D.new(); var arm_mesh:=CapsuleMesh.new(); arm_mesh.radius=0.065; arm_mesh.height=0.52; arm.mesh=arm_mesh; arm.material_override=sleeve
        cockpit_hands.add_child(arm); arm.position=Vector3(side*0.25,0.0,0.20); arm.rotation.z=side*0.48
        var hand:=MeshInstance3D.new(); var hand_mesh:=SphereMesh.new(); hand_mesh.radius=0.085; hand_mesh.height=0.13; hand.mesh=hand_mesh; hand.material_override=skin
        cockpit_hands.add_child(hand); hand.position=Vector3(side*0.20,0.03,-0.06)
    cockpit_hands.visible=false

func configure_input() -> void:
    var keys: Dictionary={"accelerate":[KEY_W,KEY_UP],"brake":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"handbrake":[KEY_SPACE],"run":[KEY_SHIFT,KEY_ALT],"camera":[KEY_C],"reset":[KEY_R],"pause":[KEY_ESCAPE],"career":[KEY_E],"vehicle_toggle":[KEY_F],"jump":[KEY_Q],"interact":[KEY_G],"punch":[KEY_H],"slow":[KEY_CTRL]}
    for action in keys:
        if not InputMap.has_action(action): InputMap.add_action(action)
        for key in keys[action]:
            var event:=InputEventKey.new(); event.physical_keycode=key; InputMap.action_add_event(action,event)
    for entry in [["left",JOY_AXIS_LEFT_X,-1.0],["right",JOY_AXIS_LEFT_X,1.0],["accelerate",JOY_AXIS_TRIGGER_RIGHT,1.0],["brake",JOY_AXIS_TRIGGER_LEFT,1.0]]:
        var motion:=InputEventJoypadMotion.new(); motion.axis=entry[1]; motion.axis_value=entry[2]; InputMap.action_add_event(entry[0],motion)
    for entry in [["handbrake",JOY_BUTTON_A],["camera",JOY_BUTTON_Y],["reset",JOY_BUTTON_X],["pause",JOY_BUTTON_START]]:
        var button:=InputEventJoypadButton.new(); button.button_index=entry[1]; InputMap.action_add_event(entry[0],button)

func make_environment() -> void:
    var environment_node:=WorldEnvironment.new(); world_environment=Environment.new()
    world_sky_material=ProceduralSkyMaterial.new()
    world_sky_material.sky_top_color=Color("3f6f9e"); world_sky_material.sky_horizon_color=Color("e9b992")
    world_sky_material.ground_bottom_color=Color("4a4844"); world_sky_material.ground_horizon_color=Color("d3aa8b")
    world_sky_material.sun_angle_max=12.0
    var sky:=Sky.new(); sky.sky_material=world_sky_material; sky.radiance_size=Sky.RADIANCE_SIZE_256
    world_environment.sky=sky; world_environment.background_mode=Environment.BG_SKY
    world_environment.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; world_environment.ambient_light_energy=0.8
    world_environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    world_environment.tonemap_mode=Environment.TONE_MAPPER_ACES; world_environment.tonemap_white=6.0
    world_environment.glow_enabled=true; world_environment.glow_intensity=0.35; world_environment.glow_bloom=0.04
    world_environment.fog_enabled=true; world_environment.fog_light_color=Color("c9a58c"); world_environment.fog_density=0.0016; world_environment.fog_sky_affect=0.0
    # Screen-space effects apply on the Forward+ (desktop) renderer only.
    world_environment.ssao_enabled=true; world_environment.ssao_radius=1.6; world_environment.ssao_intensity=2.2
    world_environment.ssil_enabled=true; world_environment.ssr_enabled=true; world_environment.ssr_max_steps=48
    environment_node.environment=world_environment; add_child(environment_node)
    sunlight=DirectionalLight3D.new(); sunlight.rotation_degrees=Vector3(-34,-32,0)
    sunlight.light_color=Color("ffd6a3"); sunlight.light_energy=1.35; sunlight.shadow_enabled=true
    sunlight.shadow_blur=1.3; sunlight.directional_shadow_blend_splits=true
    sunlight.directional_shadow_max_distance=160; add_child(sunlight)

func update_day_lighting() -> void:
    if not is_instance_valid(city) or not is_instance_valid(sunlight) or world_sky_material == null:
        return
    var day_minutes: float = city.world_minutes
    var solar_angle: float = day_minutes / 1440.0 * TAU - PI / 2.0
    var daylight: float = clampf((sin(solar_angle) + 0.10) * 1.25, 0.0, 1.0)
    var twilight: float = clampf(1.0 - absf(daylight - 0.42) / 0.42, 0.0, 1.0)
    var night_top := Color("101b35")
    var day_top := Color("3f78ad")
    var night_horizon := Color("26334a")
    var day_horizon := Color("d7c5a6")
    var dawn_horizon := Color("e99a69")
    world_sky_material.sky_top_color = night_top.lerp(day_top, daylight)
    world_sky_material.sky_horizon_color = night_horizon.lerp(day_horizon, daylight).lerp(dawn_horizon, twilight * 0.48)
    world_sky_material.ground_bottom_color = Color("101722").lerp(Color("4a4844"), daylight)
    world_sky_material.ground_horizon_color = Color("202b3b").lerp(Color("d3aa8b"), daylight).lerp(dawn_horizon, twilight * 0.35)
    world_environment.ambient_light_energy = lerpf(0.16, 0.8, daylight)
    world_environment.fog_light_color = Color("18243a").lerp(Color("c9a58c"), daylight).lerp(dawn_horizon, twilight * 0.3)
    sunlight.light_energy = lerpf(0.02, 1.35, daylight)
    sunlight.light_color = Color("7892c5").lerp(Color("fff0d5"), daylight).lerp(Color("ffad78"), twilight * 0.55)
    sunlight.rotation_degrees.x = lerpf(18.0, -162.0, day_minutes / 1440.0)
    if Models.materials.has("lamp"):
        var lamp: StandardMaterial3D = Models.materials["lamp"]
        lamp.emission_energy_multiplier = lerpf(3.0, 0.0, daylight)

func make_marker() -> void:
    marker=Node3D.new(); add_child(marker)
    marker_ring=MeshInstance3D.new(); marker.add_child(marker_ring)
    var torus:=TorusMesh.new(); torus.inner_radius=5.4; torus.outer_radius=5.8; torus.rings=32; torus.ring_segments=8
    marker_ring.mesh=torus; marker_ring.rotation.x=PI/2; marker_ring.position.y=4.5
    var mat:=StandardMaterial3D.new(); mat.albedo_color=Color("ffd08c"); mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    marker_ring.material_override=mat; marker.hide()

func _unhandled_input(event: InputEvent) -> void:
    if keypad_active:
        if event is InputEventKey and event.pressed and not event.echo:
            if event.keycode == KEY_ESCAPE:
                _close_access_panel()
            elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
                hud.submit_keypad()
            elif event.keycode == KEY_BACKSPACE:
                hud.keypad_backspace()
            elif event.unicode >= 48 and event.unicode <= 57:
                hud.keypad_press_digit(String.chr(event.unicode))
            get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("pause"):
        on_action("pause",-1)
    elif event.is_action_pressed("camera") and in_vehicle: camera_mode=1-camera_mode
    elif event.is_action_pressed("reset"): recover_player()
    elif event.is_action_pressed("vehicle_toggle"): interact_world()
    elif event.is_action_pressed("interact"): interact_world()
    elif event.is_action_pressed("punch") and not in_vehicle: on_foot.play_punch()
    elif event is InputEventScreenDrag and hud.mobile and event.position.x > get_viewport().get_visible_rect().size.x * 0.55 and event.position.y < get_viewport().get_visible_rect().size.y * 0.68:
        camera_orbit_yaw = wrapf(camera_orbit_yaw - event.relative.x * 0.006, -PI, PI)
        camera_orbit_pitch = clampf(camera_orbit_pitch - event.relative.y * 0.003, -0.20, 0.34)
    elif event.is_action_pressed("career"):
        get_tree().paused=true; hud.show_career(career)

func _notification(what: int) -> void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(hud) and not test_mode:
        get_tree().paused=true; hud.show_home(career,active_event>=0)
        for action in ["accelerate","brake","left","right","handbrake"]: Input.action_release(action)

func on_action(action: String, index: int) -> void:
    match action:
        "car":
            _use_car()
        "crouch":
            if not in_vehicle and is_instance_valid(on_foot):
                on_foot.toggle_crouch()
        "punch":
            if not in_vehicle and is_instance_valid(on_foot):
                on_foot.play_punch()
        "resume":
            hud.hide_menu(); get_tree().paused=false
        "free":
            clear_race(); hud.hide_menu(); get_tree().paused=false
        "pause","home":
            get_tree().paused=true; hud.show_home(career,active_event>=0)
        "career":
            get_tree().paused=true; hud.show_career(career)
        "vehicles":
            get_tree().paused=true; hud.show_garage(career)
        "garage":
            get_tree().paused=true; hud.show_garage(career)
        "race":
            start_race(index)
        "buy":
            if career.buy(index): player.configure(career.selected,career.level(career.selected))
            hud.show_garage(career)
        "upgrade":
            if career.upgrade(): player.configure(career.selected,career.level(career.selected))
            hud.show_garage(career)
        "settings":
            get_tree().paused=true; hud.show_settings(career)
        "hud":
            hud.set_hud_visible(not hud.hud_visible); hud.show_settings(career)
        "sound":
            career.sound=not career.sound; career.save_game(); apply_settings(); hud.show_settings(career)
        "touch":
            hud.mobile=not hud.mobile; hud.show_settings(career)
        "camera":
            if in_vehicle: camera_mode=1-camera_mode
        "map":
            hud.hide_menu(); get_tree().paused=false; hud.map.call("set_expanded",true)
        "single":
            hud.selected_avatar = selected_avatar
            hud.show_character_select(false)
        "character":
            selected_avatar = "m02" if index == 0 else "f08"
            career.avatar = selected_avatar
            career.save_game()
            on_foot.set_avatar(selected_avatar)
            hud.selected_avatar = selected_avatar
            hud.show_character_select(hud.multiplayer_mode)
        "first_person":
            camera_mode = 1
        "multiplayer":
            hud.show_lan_menu()
        "lan_menu":
            hud.show_lan_menu()
        "host_lan":
            if hud.menu_page != "lan": hud.show_lan_menu()
            start_lan_host()
        "join_lan":
            join_lan(hud.get_lan_address())
        "reset": recover_player()
        "vehicle_toggle": interact_world()
        "interact": interact_world()
        "quit": get_tree().quit()

## Drag direction on the fist button aims the punch relative to the camera.
func _on_punch_thrown(direction: Vector2) -> void:
    if in_vehicle or not on_foot.enabled: return
    # A swipe aims the strike. With a simple tap, use the active movement stick.
    var aim_input: Vector2 = direction
    if aim_input.length() <= 0.35 and is_instance_valid(hud.touch):
        var stick: Vector2 = hud.touch.joystick_value
        if stick.length() > 0.20:
            aim_input = stick
    var aim: Vector3 = camera_forward_for_punch(aim_input)
    on_foot.rotation.y = atan2(-aim.x, -aim.z)
    on_foot.facing_lock_timer = 0.48
    # An airborne punch redirects momentum toward the chosen attack direction.
    if not on_foot.is_on_floor():
        var air_speed: float = maxf(Vector2(on_foot.velocity.x, on_foot.velocity.z).length(), on_foot.run_speed * 0.72)
        on_foot.velocity.x = aim.x * air_speed
        on_foot.velocity.z = aim.z * air_speed
    on_foot.play_punch(Vector2(aim_input.x, 0.0))

func _on_crouch_changed(is_crouched: bool) -> void:
    if is_instance_valid(hud) and is_instance_valid(hud.touch):
        hud.touch.sneak_toggle = is_crouched
        hud.touch.queue_redraw()

func camera_forward_for_punch(direction: Vector2) -> Vector3:
    if direction.length() <= 0.35:
        return Vector3(-sin(camera_orbit_yaw), 0.0, -cos(camera_orbit_yaw))
    return Vector3(direction.x, 0.0, direction.y).normalized().rotated(Vector3.UP, camera_orbit_yaw)

func _use_car() -> void:
    if active_event >= 0: return
    toggle_vehicle_mode()
    if is_instance_valid(world_audio): world_audio.play_event("door")

## True when the hand button has something to act on.
func can_interact() -> bool:
    if in_vehicle or keypad_active: return false
    if active_interior != null: return true
    var here: Vector3 = on_foot.global_position
    if here.distance_to(Vector3(9.6, 1.45, 34.8)) <= 3.0 or here.distance_to(Vector3(53.3, -6.1, 39.5)) <= 3.2: return true
    for index in 3:
        if here.distance_to(Vector3(54.2, -6.05, 50.0 + index * 6.6)) <= 3.0: return true
    for citizen in city.citizens:
        if is_instance_valid(citizen) and citizen.visible and here.distance_to(citizen.global_position) < 3.6: return true
    for room in city.interior_rooms:
        if here.distance_to(room.get_meta("entrance_position")) <= 5.0: return true
    return false

func can_use_car() -> bool:
    if active_event >= 0: return false
    return in_vehicle or on_foot.global_position.distance_to(player.global_position) <= 5.5

func _setup_vip_access() -> void:
    # Access is handled by the physical keypad panels and the HUD's custom numeric pad.
    vip_access_granted = false

func _open_access_panel(target: String, focus_position: Vector3) -> void:
    if keypad_active or in_vehicle:
        return
    keypad_active = true
    keypad_previous_enabled = on_foot.enabled
    on_foot.enabled = false
    keypad_target = target
    keypad_focus_position = focus_position
    keypad_camera_position = focus_position + Vector3(-2.25, 0.55, 0.0)
    hud.show_keypad(target)

func _close_access_panel() -> void:
    if not keypad_active:
        return
    keypad_active = false
    keypad_target = ""
    if is_instance_valid(on_foot) and not in_vehicle and active_interior == null:
        on_foot.enabled = keypad_previous_enabled
    hud.close_keypad()
    camera.fov = 66.0

func _request_vip_access(target: String = "vip", focus_position: Vector3 = Vector3(51.8, -6.05, 39.5)) -> void:
    if target == "vip" and vip_access_granted:
        hud.hint.text = "VIP ACCESS ALREADY GRANTED"
        return
    if target.begins_with("vip_room_") and vip_rooms_unlocked.get(target, false):
        hud.hint.text = "PRIVATE LOUNGE ALREADY UNLOCKED"
        return
    _open_access_panel(target, focus_position)

func _on_keypad_submitted(code: String, target: String) -> void:
    if code == VIP_ACCESS_CODE:
        if target == "club":
            city.club.set_access_open("club", true)
            on_foot.global_position = Vector3(16.0, -6.8, 48.0)
            hud.hint.text = "VELVET TIDE  /  WELCOME INSIDE"
        elif target == "vip":
            vip_access_granted = true
            city.club.set_access_open("vip", true)
            on_foot.global_position = Vector3(59.0, -6.8, 39.5)
            hud.hint.text = "VIP ACCESS GRANTED  /  VELVET TIDE"
        elif target.begins_with("vip_room_"):
            vip_rooms_unlocked[target] = true
            city.club.set_access_open(target, true)
            hud.hint.text = "PRIVATE LOUNGE UNLOCKED"
    else:
        hud.hint.text = "ACCESS DENIED  /  INCORRECT CODE"
    _close_access_panel()


func _setup_citizen_dialog() -> void:
    citizen_dialog = AcceptDialog.new()
    citizen_dialog.title = "CITY RESIDENT"
    citizen_dialog.dialog_text = ""
    add_child(citizen_dialog)

func _talk_to_nearest_citizen() -> bool:
    var nearest: Node3D = null
    var nearest_distance: float = 3.6
    for citizen in city.citizens:
        if not is_instance_valid(citizen) or not citizen.visible:
            continue
        var distance: float = on_foot.global_position.distance_to(citizen.global_position)
        if distance < nearest_distance:
            nearest = citizen
            nearest_distance = distance
    if nearest == null:
        return false
    citizen_dialog.title = nearest.resident_name.to_upper()
    citizen_dialog.dialog_text = nearest.get_dialogue(city.world_hour)
    citizen_dialog.popup_centered(Vector2i(420, 190))
    return true

func _inside_vip_zone(pos: Vector3) -> bool:
    # Club block origin is (40, 0, 40); VIP deck occupies local x 12.5..25.5 and z -6.5..5.5.
    var local := pos - Vector3(40, 0, 40)
    return local.x > 12.5 and local.x < 26.0 and local.z > -6.5 and local.z < 5.5

func _set_home_interior_collision(node: Node, enabled: bool) -> void:
    if node is StaticBody3D:
        node.collision_layer = 1 if enabled else 0
        node.collision_mask = 0
    elif node is CollisionShape3D:
        node.disabled = not enabled
    elif node is CollisionPolygon3D:
        node.disabled = not enabled
    for child in node.get_children():
        _set_home_interior_collision(child, enabled)

func _set_home_interior_active(room: Node3D, enabled: bool) -> void:
    if not is_instance_valid(room):
        return
    room.visible = enabled
    _set_home_interior_collision(room, enabled)

func animate_room_door(room: Node3D, open: bool) -> Tween:
    if not is_instance_valid(room): return null
    var hinge := room.get_meta("door_hinge") as Node3D
    if not is_instance_valid(hinge): return null
    if bool(room.get_meta("door_open", false)) == open: return null
    room.set_meta("door_open", open)
    var tween := create_tween()
    var target_angle: float = -PI * 0.43 if open else 0.0
    tween.tween_property(hinge, "rotation:y", target_angle, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN_OUT)
    return tween

func finish_enter_room(room: Node3D) -> void:
    if not is_instance_valid(room):
        door_transitioning = false
        return
    active_interior = room
    _set_home_interior_active(room, true)
    on_foot.global_position = room.global_position + Vector3(1.55, 0, 0.2)
    on_foot.velocity = Vector3.ZERO
    door_transitioning = false

func finish_exit_room(room: Node3D) -> void:
    if is_instance_valid(room):
        var tween := animate_room_door(room, false)
        if tween != null:
            tween.finished.connect(func(): door_transitioning = false)
            return
    door_transitioning = false

func interact_world() -> void:
    if door_transitioning: return
    if not in_vehicle and active_interior == null:
        var club_panel := Vector3(9.6, 1.45, 34.8)
        if on_foot.global_position.distance_to(club_panel) <= 3.0:
            _open_access_panel("club", club_panel)
            return
        var vip_entry := Vector3(53.3, -6.1, 39.5)
        if on_foot.global_position.distance_to(vip_entry) <= 3.2:
            _request_vip_access("vip", Vector3(51.8, -6.05, 39.5))
            return
        for room_index in 3:
            var room_panel := Vector3(54.2, -6.05, 50.0 + room_index * 6.6)
            if on_foot.global_position.distance_to(room_panel) <= 3.0:
                _request_vip_access("vip_room_%s" % room_index, room_panel)
                return
    if not in_vehicle and active_interior == null and _talk_to_nearest_citizen():
        return
    if in_vehicle:
        toggle_vehicle_mode()
        if is_instance_valid(world_audio): world_audio.play_event("door_open", "concrete", on_foot.global_position)
        return
    if active_interior != null:
        for item in city.interactables:
            if item.room == active_interior and on_foot.global_position.distance_to(active_interior.to_global(item.position)) <= 2.7:
                on_foot.set_interaction(item.action)
                return
        var leaving_room := active_interior
        _set_home_interior_active(leaving_room, false)
        if is_instance_valid(world_audio): world_audio.play_event("door_close", "concrete", on_foot.global_position)
        on_foot.set_interaction("")
        on_foot.global_position = outside_position
        on_foot.velocity = Vector3.ZERO
        active_interior = null
        door_transitioning = true
        finish_exit_room(leaving_room)
        return
    for room in city.interior_rooms:
        var entrance: Vector3 = room.get_meta("entrance_position")
        if on_foot.global_position.distance_to(entrance) <= 5.0:
            if bool(room.get_meta("locked", false)):
                hud.hint.text = "HOME LOCKED  /  THIS RESIDENT IS NOT RECEIVING VISITORS"
                return
            outside_position = entrance + Vector3(0,0,2.0)
            door_transitioning = true
            var door_tween := animate_room_door(room, true)
            if door_tween != null:
                door_tween.finished.connect(func(): finish_enter_room(room))
            else:
                finish_enter_room(room)
            if is_instance_valid(world_audio): world_audio.play_event("door_open", "concrete", entrance)
            return
    toggle_vehicle_mode()

func toggle_vehicle_mode() -> void:
    if active_event >= 0 or not is_instance_valid(on_foot): return
    if not in_vehicle and on_foot.crouched:
        on_foot.toggle_crouch()
    if in_vehicle:
        on_foot.global_position=player.global_position+player.global_transform.basis.x*2.4
        on_foot.rotation.y=player.rotation.y
        on_foot.visible=true; on_foot.enabled=true
        player.enabled=false; player.visible=false
        in_vehicle=false
    else:
        if on_foot.global_position.distance_to(player.global_position)>5.5: return
        player.visible=true; player.enabled=true
        player.velocity=Vector3.ZERO; player.speed=0; player.throttle=0; player.steering=0
        on_foot.global_position=player.global_position+Vector3(0,0.48,0.15)
        on_foot.rotation.y=player.rotation.y
        on_foot.enabled=false; on_foot.visible=false
        in_vehicle=true
    hud.map.player=player if in_vehicle else on_foot
    hud.set_vehicle_mode(in_vehicle)
    camera_mode=0

func set_vehicle_mode(value: bool) -> void:
    if value and is_instance_valid(on_foot) and on_foot.crouched:
        on_foot.toggle_crouch()
    in_vehicle=value
    player.visible=value; player.enabled=value
    if value:
        on_foot.global_position=player.global_position+Vector3(0,0.48,0.15)
        on_foot.rotation.y=player.rotation.y
    on_foot.visible=true
    on_foot.enabled=not value and active_event<0
    hud.map.player=player if value else on_foot
    hud.set_vehicle_mode(value)
    camera_mode=0

func _update_npc_ambient_audio(delta: float, listener_position: Vector3) -> void:
    if not career.sound or not is_instance_valid(world_audio) or get_tree().paused:
        return
    ambient_audio_timer += delta
    if ambient_audio_timer < 10.0:
        return
    ambient_audio_timer = 0.0
    var candidates: Array = []
    for resident in city.citizens:
        if not is_instance_valid(resident) or not resident.active or resident.inside_home:
            continue
        if resident.global_position.distance_to(listener_position) > 32.0:
            continue
        if resident.routine_phase == "work" and (resident.occupation.to_lower().contains("cook") or resident.occupation.to_lower().contains("kitchen")):
            candidates.append({"event":"cook", "position":resident.global_position})
        elif resident.routine_phase == "home":
            candidates.append({"event":"dish", "position":resident.global_position})
    if not candidates.is_empty():
        var chosen: Dictionary = candidates[randi() % candidates.size()]
        world_audio.play_event_at(str(chosen.event), chosen.position)

func set_menu_music(enabled: bool) -> void:
    if not is_instance_valid(menu_music): return
    if enabled and career.sound and menu_music.stream != null:
        if not menu_music.playing: menu_music.play()
        menu_music.volume_db = -18.0
    else:
        menu_music.stop()

func apply_settings() -> void:
    var mobile_device: bool = OS.has_feature("mobile")
    # Keep real-time shadows on mobile; use moderate MSAA instead of removing image quality.
    sunlight.shadow_enabled=true
    get_viewport().msaa_3d=Viewport.MSAA_2X if mobile_device else Viewport.MSAA_4X
    var world := get_node_or_null("WorldEnvironment") as WorldEnvironment
    if world != null and world.environment != null:
        world.environment.ssao_enabled=not mobile_device
        world.environment.ssil_enabled=not mobile_device
        world.environment.ssr_enabled=not mobile_device
        world.environment.glow_enabled=true
    engine_audio.volume_db=-22 if career.sound and engine_audio.playing else -80
    city.club.set_sound(career.sound)
    set_menu_music(is_instance_valid(hud) and hud.overlay.visible)

func clear_race() -> void:
    for driver in racers:
        driver.car.queue_free()
    racers.clear(); active_event=-1; route.clear(); marker.hide(); hud.map.route=[]; hud.map.racers=[]
    set_vehicle_mode(true); countdown_time=0; hud.countdown.text=""

func start_race(index: int) -> void:
    if not career.unlocked(index): return
    clear_race(); set_vehicle_mode(true); active_event=index
    var event: Dictionary=Catalog.EVENTS[index]
    route=event.route.duplicate(); next_gate=1; passed=0; race_time=0; countdown_time=3.2; finish_result={}
    var forward: Vector3=(route[1]-route[0]).normalized(); var right: Vector3=forward.cross(Vector3.UP)
    player.respawn(route[0]+right*3,forward); player.enabled=false
    for i in range(3):
        var car=Vehicle.new(); add_child(car); car.configure(mini(2,index/2),0,Color.from_hsv(0.02+i*0.25,0.65,0.9))
        var stagger: Vector3=right*(-3 if i%2==0 else 3)-forward*(5+floori(i/2.0)*6)
        car.respawn(route[0]+stagger,forward); car.enabled=false
        var driver=Driver.new(car,route,event.pace+i*1.1,true); driver.total_gates=route.size()*event.laps
        racers.append(driver)
    # Clear traffic off the starting grid without removing city traffic.
    for driver in traffic_ai:
        if driver.car.position.distance_to(route[0])<24:
            driver.car.respawn(driver.route[2],(driver.route[3]-driver.route[2]).normalized()); driver.target=3
    update_marker(); hud.map.route=route; hud.map.racers=racers; hud.hide_menu(); get_tree().paused=false
    camera.position=player.position-forward*10+Vector3.UP*5

func update_marker() -> void:
    marker.show(); marker.position=route[next_gate]
    var previous: Vector3=route[(next_gate-1+route.size())%route.size()]
    var direction: Vector3=(route[next_gate]-previous).normalized()
    marker.rotation.y=atan2(direction.x,direction.z)
    hud.map.next_gate=next_gate

func player_score() -> float:
    if route.is_empty(): return 0
    var previous: Vector3=route[(next_gate-1+route.size())%route.size()]
    var segment: Vector3=route[next_gate]-previous
    return passed+clampf((player.position-previous).dot(segment)/maxf(segment.length_squared(),1),0,0.999)

func place() -> int:
    var result: int=1
    for driver in racers:
        if driver.finish_time>=0 or driver.score()>player_score(): result+=1
    return result

func check_checkpoint() -> void:
    if active_event<0: return
    var offset: Vector3=player.position-route[next_gate]; offset.y=0
    if offset.length()>13: return
    passed+=1; next_gate=(next_gate+1)%route.size()
    if passed>=route.size()*Catalog.EVENTS[active_event].laps:
        finish_race(false)
    else: update_marker()

func finish_race(timed_out: bool) -> void:
    var event_name: String=Catalog.EVENTS[active_event].name
    var rank: int=4 if timed_out else place()
    # Successful completion is the only place that awards money/stars.
    finish_result=career.award(active_event,rank) if not timed_out else {"credits":0,"stars":0,"place":4}
    var elapsed: float=race_time
    clear_race(); get_tree().paused=true; hud.show_result(event_name,finish_result,elapsed,timed_out)

func recover_player() -> void:
    if recovering>0: return
    if active_event>=0:
        var previous: Vector3=route[(next_gate-1+route.size())%route.size()]
        player.respawn(previous,(route[next_gate]-previous).normalized()); race_time+=3
    else:
        var pos: Vector3=player.position
        if absf(pos.x-roundf(pos.x/80)*80)<absf(pos.z-roundf(pos.z/80)*80):
            pos.x=clampf(roundf(pos.x/80)*80,-240,240); pos.z=clampf(pos.z,-250,250)
        else:
            pos.z=clampf(roundf(pos.z/80)*80,-240,240); pos.x=clampf(pos.x,-250,250)
        pos.y=0; player.respawn(pos,Vector3.FORWARD)
    recovering=2

func _physics_process(delta: float) -> void:
    if not is_instance_valid(hud): return
    recovering=maxf(0,recovering-delta)
    if in_vehicle:
        player.throttle=Input.get_action_strength("accelerate")-Input.get_action_strength("brake")
        player.steering=Input.get_axis("left","right"); player.handbrake=Input.is_action_pressed("handbrake") or Input.is_action_pressed("slow")
    else:
        player.throttle=0; player.steering=0; player.handbrake=false
    var focus_position: Vector3 = player.global_position if in_vehicle else on_foot.global_position
    if not in_vehicle and not vip_access_granted and active_interior == null and _inside_vip_zone(on_foot.global_position):
        on_foot.global_position = Vector3(51.3, 0.6, 39.5)
        on_foot.velocity = Vector3.ZERO
        hud.hint.text = "VIP AREA  /  PRESS USE AND ENTER THE ACCESS CODE"
    for driver in traffic_ai:
        var nearby: bool = driver.car.global_position.distance_to(focus_position) < 190.0
        if driver.car.visible != nearby: driver.car.visible = nearby
        driver.car.enabled = nearby
        if nearby: driver.step(delta)
    if active_event>=0:
        if countdown_time>0:
            countdown_time=maxf(0,countdown_time-delta); hud.countdown.text=str(ceili(countdown_time))
            if countdown_time<=0:
                player.enabled=true
                for driver in racers: driver.car.enabled=true
        else:
            hud.countdown.text="GO" if race_time<0.65 else ""
            race_time+=delta
            for driver in racers: driver.step(delta,race_time)
            check_checkpoint()
            if active_event>=0 and race_time>480: finish_race(true)
    hud_refresh_timer += delta
    if hud_refresh_timer >= 0.10:
        hud.touch.set_context(can_interact(), can_use_car())
    if hud_refresh_timer >= 0.10:
        hud_refresh_timer = 0.0
        update_hud()

func update_hud() -> void:
    hud.speed_label.text="%03d" % int(absf(player.speed)*3.6) if in_vehicle else ""
    hud.stats.text="%s
$%s  /  %s STARS" % [City.district(player.position),career.credits,career.stars()]
    if active_event>=0:
        var lap: int=mini(Catalog.EVENTS[active_event].laps,passed/route.size()+1)
        hud.race_label.text="POSITION %s / 4    LAP %s / %s
%02d:%05.2f  •  CHECKPOINT %s / %s" % [place(),lap,Catalog.EVENTS[active_event].laps,int(race_time/60),fmod(race_time,60),passed+1,route.size()*Catalog.EVENTS[active_event].laps]
        hud.hint.text="FOLLOW THE GOLD RINGS  /  R: recover (+3 seconds)"
    else:
        hud.race_label.text="CITY LIFE / MERIDIAN"
        if in_vehicle:
            hud.hint.text="CAM: SWITCH VIEW    /    F: EXIT VEHICLE"
        elif active_interior != null:
            hud.hint.text=("RESTING: %s  /  TAP USE TO STAND" % on_foot.interaction_state.to_upper()) if on_foot.interaction_state != "" else "TAP USE NEAR SOFA, BED OR BATHROOM  /  EXIT HOME"
        else:
            var near_door: bool = false
            var locked_door: bool = false
            for room in city.interior_rooms:
                var entrance: Vector3 = room.get_meta("entrance_position")
                if on_foot.global_position.distance_to(entrance) <= 5.0:
                    near_door = true
                    locked_door = bool(room.get_meta("locked", false))
                    break
            if near_door and locked_door:
                hud.hint.text = "HOME LOCKED  /  FIND AN OPEN RESIDENCE"
            else:
                hud.hint.text = "TAP USE TO ENTER BUILDING" if near_door else "EXPLORE THE CITY  /  TAP USE AT HOME OR CAR"
    hud.map.queue_redraw()

func _process(delta: float) -> void:
    lighting_timer += delta
    if lighting_timer >= 0.10:
        lighting_timer = 0.0
        update_day_lighting()
    if not is_instance_valid(player) or not is_instance_valid(camera): return
    var actor: Node3D=player if in_vehicle else on_foot
    var forward: Vector3=-actor.global_transform.basis.z
    var actor_speed: float=absf(player.speed) if in_vehicle else 0.0
    var look: Vector3=actor.global_position+Vector3.UP*(1.48 if in_vehicle else 1.42)
    var distance: float = (4.15 + actor_speed * 0.009) if in_vehicle else 2.85
    var height: float = 2.15 if in_vehicle else 1.98
    var orbit_offset: Vector3 = Vector3(sin(camera_orbit_yaw) * distance, height + camera_orbit_pitch * 4.0, cos(camera_orbit_yaw) * distance)
    # Fixed shoulder offset keeps the on-foot camera in mandatory Shift Lock.
    var shoulder_offset: Vector3 = Vector3(cos(camera_orbit_yaw), 0.0, -sin(camera_orbit_yaw)) * (0.34 if not in_vehicle else 0.0)
    var target: Vector3 = actor.position + orbit_offset + shoulder_offset
    if camera_mode==1:
        target=actor.global_position+Vector3.UP*(1.28 if in_vehicle else 1.52)+actor.global_transform.basis.x*(-0.34 if in_vehicle else 0.0)+forward*(0.18 if in_vehicle else 0.08)
        var first_person_forward: Vector3 = forward.rotated(Vector3.UP,camera_orbit_yaw)
        look=target+first_person_forward*40+Vector3.UP*camera_orbit_pitch*22
        camera.fov=lerpf(camera.fov,74.0,delta*8)
        # Keep the car mesh visible so the dashboard, cockpit and steering wheel remain visible.
    else:
        if is_instance_valid(on_foot.body_root): on_foot.body_root.visible = not in_vehicle or camera_mode==0
        if is_instance_valid(player.model): player.model.visible=true
    if is_instance_valid(on_foot.body_root): on_foot.body_root.visible = not in_vehicle or camera_mode==0
    if is_instance_valid(cockpit_hands):
        cockpit_hands.visible = camera_mode==1 and in_vehicle
        # Hands follow the steering wheel rotation while maintaining their grip.
        cockpit_hands.rotation.z = -player.steering_visual * 0.34 if in_vehicle else 0.0
    if camera_mode==2 and in_vehicle:
        target=actor.position-forward*4+Vector3.UP*20; look=actor.position+forward*1.4
    elif not in_vehicle:
        camera_mode=0
    if camera_mode==0:
        var query:=PhysicsRayQueryParameters3D.create(actor.position+Vector3.UP*1.5,target,1)
        var hit: Dictionary=get_world_3d().direct_space_state.intersect_ray(query)
        if not hit.is_empty(): target=hit.position+hit.normal*0.4
    camera.position=target if camera_mode==1 else camera.position.lerp(target,1-exp(-delta*7))
    camera.look_at(look)
    streaming_timer += delta
    if streaming_timer >= 0.20:
        streaming_timer = 0.0
        city.update_streaming(actor.global_position)
    if camera_mode != 1: camera.fov=lerpf(camera.fov,66.0,delta*3)
    if keypad_active:
        camera.global_position = keypad_camera_position
        camera.look_at(keypad_focus_position, Vector3.UP)
        camera.fov = 38.0
    if marker.visible: marker_ring.rotate_y(delta*0.3)
    _update_npc_ambient_audio(delta, actor.global_position)
