extends Node3D
const Courier = preload("res://scripts/courier.gd")
const SriLankaRoute = preload("res://scripts/sri_lanka_route.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Career = preload("res://scripts/career.gd")
const City = preload("res://scripts/city.gd")
const Vehicle = preload("res://scripts/vehicle.gd")
const OnFoot = preload("res://scripts/on_foot.gd")
const Driver = preload("res://scripts/ai_driver.gd")
const HUD = preload("res://scripts/hud.gd")
const EngineAudio = preload("res://scripts/engine_audio.gd")
var career = Career.new()
var city: Node3D
var sri_lanka: Node3D
var courier: CharacterBody3D
var vehicle_action_pending := false
const TRUCK_DOOR_OFFSET := 1.75
var meridian_position: Vector3
var meridian_forward: Vector3
var player: CharacterBody3D
var on_foot
var in_vehicle: bool = true
var traffic: Array = []
var traffic_ai: Array = []
var racers: Array = []
var hud: CanvasLayer
var camera: Camera3D
var sunlight: DirectionalLight3D
var engine_audio: AudioStreamPlayer
var marker: Node3D
var marker_ring: MeshInstance3D
var active_event: int = -1
var route: Array = []
var next_gate: int = 1
var passed: int = 0
var race_time: float = 0
var countdown_time: float = 0
var camera_mode: int = 0
var recovering: float = 0
var finish_result: Dictionary = {}
var test_mode: bool = false

func _ready() -> void:
    test_mode = "--test-mode" in OS.get_cmdline_user_args()
    configure_input()
    if not test_mode: career.load_game()
    make_environment()
    city=City.new(); add_child(city)
    player=Vehicle.new(); player.is_player=true; player.driver_pedals=true; add_child(player)
    player.configure(career.selected,career.level(career.selected)); player.respawn(Vector3(-160,0,25),Vector3.FORWARD)
    on_foot=OnFoot.new(); add_child(on_foot); on_foot.global_position=Vector3(-156,0,25); on_foot.visible=false
    camera=Camera3D.new(); add_child(camera); camera.current=true; camera.fov=68; camera.far=700
    camera.position=player.position+Vector3(0,5,10); camera.look_at(player.position+Vector3(0,1,0))
    for i in mini(city.traffic_routes.size(),14):
        var car=Vehicle.new(); add_child(car); car.configure(i%3,0,Color.from_hsv(fmod(i*0.173,1),0.25,0.65))
        var points: Array=city.traffic_routes[i]
        car.respawn(points[0],(points[1]-points[0]).normalized())
        traffic.append(car); traffic_ai.append(Driver.new(car,points,12.0+(i%4)*1.5))
    make_marker()
    hud=HUD.new(); add_child(hud); hud.action_requested.connect(on_action)
    hud.map.player=player; hud.map.traffic=traffic
    engine_audio=EngineAudio.new(); engine_audio.car=player; add_child(engine_audio)
    apply_settings()
    hud.show_home(career); get_tree().paused=true

func configure_input() -> void:
    var keys: Dictionary={"accelerate":[KEY_W,KEY_UP],"brake":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"handbrake":[KEY_SPACE],"boost":[KEY_SHIFT],"camera":[KEY_C],"reset":[KEY_R],"pause":[KEY_ESCAPE],"career":[KEY_E],"interact":[KEY_F],"crouch":[KEY_CTRL],"walk":[KEY_ALT]}
    for action in keys:
        if not InputMap.has_action(action): InputMap.add_action(action)
        for key in keys[action]:
            var event:=InputEventKey.new(); event.physical_keycode=key; InputMap.action_add_event(action,event)
    for entry in [["left",JOY_AXIS_LEFT_X,-1.0],["right",JOY_AXIS_LEFT_X,1.0],["accelerate",JOY_AXIS_TRIGGER_RIGHT,1.0],["brake",JOY_AXIS_TRIGGER_LEFT,1.0]]:
        var motion:=InputEventJoypadMotion.new(); motion.axis=entry[1]; motion.axis_value=entry[2]; InputMap.action_add_event(entry[0],motion)
    for entry in [["handbrake",JOY_BUTTON_A],["boost",JOY_BUTTON_B],["camera",JOY_BUTTON_Y],["reset",JOY_BUTTON_X],["pause",JOY_BUTTON_START],["interact",JOY_BUTTON_LEFT_SHOULDER],["crouch",JOY_BUTTON_RIGHT_SHOULDER]]:
        var button:=InputEventJoypadButton.new(); button.button_index=entry[1]; InputMap.action_add_event(entry[0],button)

func make_environment() -> void:
    var environment:=WorldEnvironment.new(); var env:=Environment.new()
    var sky:=Sky.new(); var material:=ProceduralSkyMaterial.new()
    material.sky_top_color=Color("3f6f9e"); material.sky_horizon_color=Color("e9b992")
    material.ground_bottom_color=Color("4a4844"); material.ground_horizon_color=Color("d3aa8b")
    material.sun_angle_max=12.0
    sky.sky_material=material; sky.radiance_size=Sky.RADIANCE_SIZE_256
    env.sky=sky; env.background_mode=Environment.BG_SKY
    env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy=0.8
    env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode=Environment.TONE_MAPPER_ACES; env.tonemap_white=6.0
    env.glow_enabled=true; env.glow_intensity=0.35; env.glow_bloom=0.04
    env.fog_enabled=true; env.fog_light_color=Color("c9a58c"); env.fog_density=0.0016; env.fog_sky_affect=0.0
    # Screen-space effects apply on the Forward+ (desktop) renderer only.
    env.ssao_enabled=true; env.ssao_radius=1.6; env.ssao_intensity=2.2
    env.ssil_enabled=true; env.ssr_enabled=true; env.ssr_max_steps=48
    environment.environment=env; add_child(environment)
    sunlight=DirectionalLight3D.new(); sunlight.rotation_degrees=Vector3(-34,-32,0)
    sunlight.light_color=Color("ffd6a3"); sunlight.light_energy=1.35; sunlight.shadow_enabled=true
    sunlight.shadow_blur=1.3; sunlight.directional_shadow_blend_splits=true
    sunlight.directional_shadow_max_distance=160; add_child(sunlight)

func make_marker() -> void:
    marker=Node3D.new(); add_child(marker)
    marker_ring=MeshInstance3D.new(); marker.add_child(marker_ring)
    var torus:=TorusMesh.new(); torus.inner_radius=5.4; torus.outer_radius=5.8; torus.rings=32; torus.ring_segments=8
    marker_ring.mesh=torus; marker_ring.rotation.x=PI/2; marker_ring.position.y=4.5
    var mat:=StandardMaterial3D.new(); mat.albedo_color=Color("ffd08c"); mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    marker_ring.material_override=mat; marker.hide()

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("pause"):
        on_action("pause",-1)
    elif event.is_action_pressed("camera"): camera_mode=(camera_mode+1)%3
    elif event.is_action_pressed("reset"): recover_player()
    elif event.is_action_pressed("interact"): vehicle_action_pending = true
    elif event.is_action_pressed("career") and not is_instance_valid(sri_lanka):
        get_tree().paused=true; hud.show_career(career)

func _notification(what: int) -> void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(hud) and not test_mode:
        get_tree().paused=true; hud.show_home(career,active_event>=0,is_instance_valid(sri_lanka))
        for action in ["accelerate","brake","left","right","boost","handbrake"]: Input.action_release(action)

func on_action(action: String, index: int) -> void:
    match action:
        "resume":
            hud.hide_menu(); get_tree().paused=false
        "free":
            clear_race(); hud.hide_menu(); get_tree().paused=false
        "pause","home":
            get_tree().paused=true; hud.show_home(career,active_event>=0,is_instance_valid(sri_lanka))
        "sri_lanka":
            enter_sri_lanka()
        "meridian":
            leave_sri_lanka()
        "career":
            get_tree().paused=true; hud.show_career(career)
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
        "sound":
            career.sound=not career.sound; career.save_game(); apply_settings(); hud.show_home(career,active_event>=0,is_instance_valid(sri_lanka))
        "quality":
            career.low_quality=not career.low_quality; career.save_game(); apply_settings(); hud.show_home(career,active_event>=0,is_instance_valid(sri_lanka))
        "touch":
            hud.mobile=not hud.mobile; hud.show_home(career,active_event>=0,is_instance_valid(sri_lanka))
        "camera": camera_mode=(camera_mode+1)%3
        "reset": recover_player()
        "interact": vehicle_action_pending = true
        "vehicle_toggle": toggle_vehicle_mode()
        "quit": get_tree().quit()

func toggle_vehicle_mode() -> void:
    if active_event >= 0 or not is_instance_valid(on_foot): return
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
        on_foot.enabled=false; on_foot.visible=false
        in_vehicle=true
    hud.map.player=player if in_vehicle else on_foot
    set_walk_controls(not in_vehicle)

func set_walk_controls(walking: bool) -> void:
    hud.touch.city_walk=walking; hud.touch.set_on_foot(walking)

func set_vehicle_mode(value: bool) -> void:
    in_vehicle=value
    player.visible=value; player.enabled=value
    on_foot.visible=not value; on_foot.enabled=not value and active_event<0
    hud.map.player=player if value else on_foot
    set_walk_controls(not value)

func enter_sri_lanka() -> void:
    if is_instance_valid(sri_lanka) or active_event >= 0:
        return
    set_vehicle_mode(true)
    hud.toggle_button.hide()
    meridian_position = player.position
    meridian_forward = -player.global_transform.basis.z
    sri_lanka = SriLankaRoute.new()
    add_child(sri_lanka)
    player.configure_truck(Color("b94c46"))
    player.road_query = sri_lanka.on_road
    player.respawn(SriLankaRoute.STOPS[0][1], Vector3.FORWARD)
    camera.position = player.position + Vector3(0, 4, 10)
    for car in traffic:
        car.set_physics_process(false)
    hud.map.corridor = sri_lanka.corridor
    hud.vehicle_button.show()
    hud.hide_menu()
    get_tree().paused = false
    update_delivery()

func leave_sri_lanka() -> void:
    if not is_instance_valid(sri_lanka):
        return
    if is_instance_valid(courier):
        get_in_truck()
    vehicle_action_pending = false
    hud.vehicle_button.hide()
    hud.toggle_button.show()
    player.road_query = Callable()
    player.configure(career.selected, career.level(career.selected))
    player.respawn(meridian_position - Vector3.UP * 0.25, meridian_forward)
    camera.position = player.position - meridian_forward * 10 + Vector3.UP * 4
    sri_lanka.queue_free()
    sri_lanka = null
    for car in traffic:
        car.set_physics_process(true)
    hud.map.corridor = []
    marker.hide()
    hud.show_home(career)
    get_tree().paused = true

func change_vehicle_mode() -> void:
    if not is_instance_valid(sri_lanka):
        return
    if is_instance_valid(courier):
        if courier_can_reach_door():
            get_in_truck()
        return
    if absf(player.speed) > 0.8 or not player.is_on_floor():
        return
    for side in [1.0, -1.0]:
        var door := truck_door(side)
        var ground := PhysicsRayQueryParameters3D.create(door + Vector3.UP * 0.6, door - Vector3.UP * 1.4, 1)
        var hit := get_world_3d().direct_space_state.intersect_ray(ground)
        if hit.is_empty() or hit.normal.y < 0.65 or hit.position.y > player.position.y + 0.4:
            continue
        var clearance := CapsuleShape3D.new()
        clearance.radius = Courier.RADIUS
        clearance.height = Courier.STANDING_HEIGHT - 0.05
        var query := PhysicsShapeQueryParameters3D.new()
        query.shape = clearance
        query.transform.origin = hit.position + Vector3.UP * (Courier.STANDING_HEIGHT / 2.0 + 0.06)
        query.collision_mask = 3
        if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
            continue
        courier = Courier.new()
        courier.position = hit.position + Vector3.UP * 0.05
        courier.rotation.y = player.rotation.y
        courier.view_heading = player.rotation.y
        add_child(courier)
        player.enabled = false
        hud.map.player = courier
        hud.touch.city_walk=false
        hud.touch.set_on_foot(true)
        hud.vehicle_button.text = "ENTER TRUCK"
        engine_audio.stream_paused = true
        break

func truck_door(side: float = 1.0) -> Vector3:
    return player.to_global(Vector3(side * TRUCK_DOOR_OFFSET, 0, -1.75))

func courier_can_reach_door() -> bool:
    return minf(courier.position.distance_to(truck_door()), courier.position.distance_to(truck_door(-1.0))) < 2.2

func get_in_truck() -> void:
    courier.hide()
    courier.process_mode = Node.PROCESS_MODE_DISABLED
    courier.queue_free()
    courier = null
    player.enabled = true
    hud.map.player = player
    hud.touch.set_on_foot(false)
    hud.vehicle_button.text = "EXIT TRUCK"
    engine_audio.stream_paused = false

func update_delivery() -> void:
    if sri_lanka.check_delivery(player.position):
        career.credits += SriLankaRoute.DELIVERY_REWARD
        if not test_mode:
            career.save_game()
    if sri_lanka.delivery_finished:
        marker.hide()
    else:
        marker.show()
        marker.position = SriLankaRoute.STOPS[sri_lanka.stop_index][1]
        marker.rotation = Vector3.ZERO
    hud.map.delivery_target = marker.position if marker.visible else Vector3.INF

func apply_settings() -> void:
    sunlight.shadow_enabled=not career.low_quality
    get_viewport().msaa_3d=Viewport.MSAA_DISABLED if career.low_quality else Viewport.MSAA_4X
    engine_audio.volume_db=-23 if career.sound else -80
    city.club.set_sound(career.sound)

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
    player.respawn(route[0]+right*3,forward); player.nitro=1; player.enabled=false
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
    if is_instance_valid(sri_lanka):
        if is_instance_valid(courier):
            get_in_truck()
        var pose: Array = sri_lanka.recovery_pose(player.position)
        player.respawn(pose[0], pose[1])
    elif active_event>=0:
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
    if vehicle_action_pending:
        vehicle_action_pending = false
        if is_instance_valid(sri_lanka):
            change_vehicle_mode()
        else:
            toggle_vehicle_mode()
    if in_vehicle:
        player.accelerate_input=Input.get_action_strength("accelerate")
        player.brake_input=Input.get_action_strength("brake")
        player.steering=Input.get_axis("left","right"); player.handbrake=Input.is_action_pressed("handbrake"); player.boost=Input.is_action_pressed("boost")
    else:
        player.accelerate_input=0; player.brake_input=0; player.throttle=0; player.steering=0; player.handbrake=false; player.boost=false
    if is_instance_valid(sri_lanka):
        if not is_instance_valid(courier):
            update_delivery()
        elif courier.position.y < -5.0:
            recover_player()
    else:
        for driver in traffic_ai:
            driver.step(delta)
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
    update_hud()

func update_hud() -> void:
    hud.lower.visible=in_vehicle and not is_instance_valid(courier)
    hud.speed_label.text="%03d" % int(absf(player.speed)*3.6) if in_vehicle else "WALK"
    hud.nitro.value=player.nitro*100
    hud.stats.text="%s\n$%s  /  %s STARS" % [City.district(player.position),career.credits,career.stars()]
    if is_instance_valid(sri_lanka):
        hud.stats.text = "%s\nLKR %s" % [sri_lanka.closest_stop(player.position), career.credits]
        if sri_lanka.delivery_finished:
            hud.race_label.text = "DELIVERY COMPLETE  /  +LKR %s" % SriLankaRoute.DELIVERY_REWARD
        else:
            hud.race_label.text = "COURIER RUN  /  Next stop: %s" % SriLankaRoute.STOPS[sri_lanka.stop_index][0]
        if is_instance_valid(courier):
            hud.stats.text = "%s\nLKR %s" % [sri_lanka.closest_stop(courier.position), career.credits]
            hud.hint.text = "Walk to a cab door to enter" if hud.mobile else "F: enter truck    WASD: move    Alt: walk    Shift: sprint    Space: jump    Ctrl: crouch"
            hud.vehicle_button.disabled = not courier_can_reach_door()
        else:
            hud.hint.text = "Stop to exit the truck" if hud.mobile else "Follow the marked stops   •   F: exit truck when stopped"
            hud.vehicle_button.disabled = absf(player.speed) > 0.8
    elif active_event>=0:
        var lap: int=mini(Catalog.EVENTS[active_event].laps,passed/route.size()+1)
        hud.race_label.text="POSITION %s / 4    LAP %s / %s\n%02d:%05.2f  •  CHECKPOINT %s / %s" % [place(),lap,Catalog.EVENTS[active_event].laps,int(race_time/60),fmod(race_time,60),passed+1,route.size()*Catalog.EVENTS[active_event].laps]
        hud.hint.text="FOLLOW THE GOLD RINGS  /  R: recover (+3 seconds)"
    else:
        hud.race_label.text="FREE ROAM / MERIDIAN"
        if not in_vehicle:
            hud.hint.text="WASD: move    F: enter car (stand next to it)    C: camera" if not hud.mobile else "Walk back to your car and tap ENTER / EXIT"
        else:
            hud.hint.text="E: career    F: exit car    C: camera    Shift: nitro    Space: drift" if not hud.mobile else "MENU: career, garage & settings"
    hud.map.queue_redraw()

func _process(delta: float) -> void:
    if not is_instance_valid(player) or not is_instance_valid(camera): return
    if is_instance_valid(courier):
        var behind := Vector3.BACK.rotated(Vector3.UP, courier.view_heading)
        var focus: Vector3 = courier.position + Vector3.UP * 1.45
        var destination := focus + behind * 4.6 + Vector3.UP * 1.5
        var obstacle := PhysicsRayQueryParameters3D.create(focus, destination, 3, [courier.get_rid()])
        var hit := get_world_3d().direct_space_state.intersect_ray(obstacle)
        if not hit.is_empty():
            destination = hit.position + hit.normal * 0.24
        camera.position = camera.position.lerp(destination, 1.0 - exp(-delta * 10.0))
        camera.look_at(focus)
        camera.fov = lerpf(camera.fov, 65.0, delta * 4.0)
        return
    var actor: Node3D=player if in_vehicle else on_foot
    var forward: Vector3=-actor.global_transform.basis.z
    var actor_speed: float=absf(player.speed) if in_vehicle else 0.0
    var look: Vector3=actor.position+Vector3.UP*(1.3 if in_vehicle else 1.35)+forward*6
    var target: Vector3=actor.position-forward*(9+actor_speed*0.045 if in_vehicle else 3.6)+Vector3.UP*(3.2 if in_vehicle else 2.1)
    if camera_mode==1:
        target=actor.position+Vector3.UP*(1.62 if in_vehicle else 1.55)+forward*0.55
        if is_instance_valid(sri_lanka):
            target=player.position+Vector3.UP*2.3+forward*3.25
        look=target+forward*40
    elif camera_mode==2:
        target=actor.position-forward*4+Vector3.UP*20; look=actor.position+forward*7
    if camera_mode==0:
        var query:=PhysicsRayQueryParameters3D.create(actor.position+Vector3.UP*1.5,target,1)
        var hit: Dictionary=get_world_3d().direct_space_state.intersect_ray(query)
        if not hit.is_empty(): target=hit.position+hit.normal*0.4
    camera.position=target if camera_mode==1 else camera.position.lerp(target,1-exp(-delta*7))
    camera.look_at(look)
    camera.fov=lerpf(camera.fov,77.0 if in_vehicle and player.boost_active else 68.0,delta*3)
    if marker.visible: marker_ring.rotate_y(delta*0.3)
