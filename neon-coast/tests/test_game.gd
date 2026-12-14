extends SceneTree
const SriLankaRoute=preload("res://scripts/sri_lanka_route.gd")
const Career=preload("res://scripts/career.gd")
const Catalog=preload("res://scripts/catalog.gd")
var failures: int=0

func _initialize() -> void:
    call_deferred("run")

func check(condition: bool, message: String) -> void:
    if not condition:
        failures+=1; printerr("TEST FAIL: ",message)
    else: print("PASS: ",message)

func frames(count: int) -> void:
    for i in count: await physics_frame

func run() -> void:
    var path: String="res://tests/.career-test.json"
    for suffix in ["",".bak",".tmp"]:
        if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
    var career=Career.new(path)
    check(career.unlocked(0) and not career.unlocked(1),"career locks later events")
    check(not career.buy(2) and not career.upgrade(),"unaffordable purchases are rejected")
    var prize: Dictionary=career.award(0,1)
    check(prize.stars==3 and career.credits==950 and career.unlocked(2),"podium awards credits and unlocks events")
    career.award(0,3)
    check(career.stars()==3,"replays cannot duplicate earned stars")
    career.credits=5000
    check(career.buy(1) and career.selected==1,"eligible car purchase and selection")
    check(career.upgrade() and career.level(1)==1,"performance upgrade purchase")
    var restored=Career.new(path); restored.load_game()
    check(restored.selected==1 and restored.level(1)==1 and restored.stars()==3,"save round trip preserves career")
    var file:=FileAccess.open(path,FileAccess.WRITE); file.store_string("corrupted"); file.close()
    restored=Career.new(path); restored.load_game()
    check(restored.selected==1,"corrupted primary save falls back to backup")
    check(career.award(99,1).is_empty(),"invalid event cannot award rewards")
    var main=load("res://scenes/main.tscn").instantiate()
    root.add_child(main); current_scene=main
    main.career=Career.new(path)
    await process_frame
    var menu_rect: Rect2=main.hud.overlay.get_child(1).get_global_rect()
    check(menu_rect.position.x>=0 and menu_rect.position.y>=0 and menu_rect.end.x<=1281 and menu_rect.end.y<=721,"menu fits the viewport")
    check(main.city.modules.size()==36 and main.traffic.size()>8,"modular city and traffic spawn")
    check(main.city.club.crowd.size()>20 and main.city.club.speakers.size()==2,"nightclub spawns with crowd and audio")
    main.on_action("resume",-1)
    main.toggle_vehicle_mode(); await frames(5)
    check(not main.in_vehicle and main.on_foot.visible,"city driver can leave the car")
    main.toggle_vehicle_mode()
    check(main.in_vehicle and main.player.visible,"city driver can get back in")
    Input.action_press("accelerate"); await frames(100)
    check(main.player.speed>14 and main.player.position.z<15,"player accelerates and drives in the world")
    Input.action_release("accelerate"); Input.action_press("brake"); await frames(35)
    check(main.player.speed<10,"braking reduces road speed")
    await frames(100)
    check(main.player.speed < -3 and main.player.reversing, "holding brake after stopping engages reverse")
    Input.action_release("brake"); main.player.respawn(Vector3(0,0,0),Vector3.FORWARD)
    Input.action_press("accelerate"); Input.action_press("boost"); await frames(45)
    check(main.player.nitro<0.95,"nitro consumes a bounded reserve")
    Input.action_release("boost"); Input.action_press("right"); await frames(30)
    check(absf(main.player.rotation.y)>0.1,"steering rotates the moving vehicle")
    Input.action_release("accelerate"); Input.action_release("right")
    main.player.respawn(Vector3(272,0,0),Vector3.RIGHT)
    Input.action_press("accelerate"); await frames(150); Input.action_release("accelerate")
    check(main.player.position.x<282,"world barrier prevents escape")
    var traffic_progress: int=0
    await frames(450)
    for driver in main.traffic_ai: traffic_progress+=driver.passed
    check(traffic_progress>4,"waypoint traffic traverses road intersections")
    main.start_race(0)
    check(main.racers.size()==3 and not main.player.enabled,"race grid and countdown initialize")
    await frames(205)
    check(main.player.enabled,"countdown releases race cars")
    main.player.position=main.route[2]; main.check_checkpoint()
    check(main.passed==0,"out-of-order checkpoint is rejected")
    # Park player out of AI paths while opponents complete a whole race.
    main.player.position=Vector3(-270,0,270)
    await frames(4200)
    var finished: int=0
    for driver in main.racers:
        print("AI progress: ",driver.passed," target ",driver.target," at ",driver.car.position)
        if driver.finish_time>=0: finished+=1
    check(finished>=2,"AI racers can finish a complete event autonomously")
    for i in range(4):
        main.player.position=main.route[main.next_gate]; main.check_checkpoint()
    check(main.active_event==-1 and not main.finish_result.is_empty(),"ordered checkpoints complete race and produce results")
    check(main.career.credits>0,"race completion updates career")
    main.on_action("free",-1); main.on_action("pause",-1)
    check(paused and main.hud.overlay.visible,"pause menu stops simulation")
    main.on_action("resume",-1)
    check(not paused,"resume continues simulation")
    main.hud.touch.active=true; main.hud.touch.layout()
    for entry in [[0,"accelerate"],[1,"left"],[2,"boost"]]:
        var event:=InputEventScreenTouch.new(); event.index=entry[0]; event.pressed=true; event.position=main.hud.touch.zones[entry[1]].get_center(); main.hud.touch._input(event)
    check(Input.is_action_pressed("accelerate") and Input.is_action_pressed("left") and Input.is_action_pressed("boost"),"multi-touch supports three simultaneous controls")
    main.hud.touch.clear()
    check(not Input.is_action_pressed("accelerate") and not Input.is_action_pressed("left"),"opening menu clears held touches")
    var original_position: Vector3 = main.player.position
    var original_money: int = main.career.credits
    main.on_action("sri_lanka", -1)
    await frames(3)
    check(main.sri_lanka != null and main.player.model.is_visible_in_tree()
        and main.player.wheels.size() == 6, "Sri Lanka menu loads a visible truck")
    check(main.player.bounds.size.z > 6 and main.player.is_on_floor(), "truck has matching collision and rests on the corridor")
    check(main.sri_lanka.stop_index == 1 and main.marker.visible, "courier starts with the next stop marked")
    main.sri_lanka.check_delivery(SriLankaRoute.STOPS[-1][1])
    check(main.sri_lanka.stop_index == 1, "courier prevents out-of-order delivery")
    var intact_samples := 0
    for i in range(1, main.sri_lanka.corridor.size()):
        var first: Vector3 = main.sri_lanka.corridor[i - 1]
        var last: Vector3 = main.sri_lanka.corridor[i]
        for sample in range(11):
            var road := first.lerp(last, sample / 10.0)
            var ray := PhysicsRayQueryParameters3D.create(road + Vector3.UP, road - Vector3.UP, 1)
            if not main.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() and main.sri_lanka.on_road(road):
                intact_samples += 1
    check(intact_samples == 99, "all 99 sampled corridor points have ground and road grip")
    Input.action_press("accelerate")
    await frames(90)
    Input.action_release("accelerate")
    check(main.player.position.z < SriLankaRoute.STOPS[0][1].z - 2, "truck accelerates on corridor")
    main.on_action("interact", -1)
    await frames(2)
    check(main.courier == null, "moving truck cannot be exited")
    main.player.respawn(SriLankaRoute.STOPS[0][1], Vector3.FORWARD)
    await frames(15)
    main.on_action("interact", -1)
    await frames(12)
    var courier = main.courier
    check(courier != null and courier.is_on_floor() and not main.player.enabled, "exit parks truck and spawns grounded courier")
    if courier != null:
        check(courier.animations.is_playing() and courier.current_clip == &"idle"
            and main.hud.map.player == courier and main.hud.touch.on_foot, "rigged idle, camera HUD and touch mode switch to courier")
        var start: Vector3 = courier.position
        Input.action_press("walk")
        Input.action_press("accelerate")
        await frames(40)
        check(courier.position.distance_to(start) > 0.8 and courier.current_clip == &"walk", "courier walks using the baked walking clip")
        Input.action_release("walk")
        Input.action_press("boost")
        await frames(30)
        check(courier.velocity.length() > 5.0 and courier.current_clip == &"run", "courier sprints using the running clip")
        Input.action_release("boost")
        Input.action_release("accelerate")
        await frames(12)
        main.on_action("interact", -1)
        await frames(2)
        check(main.courier == courier, "courier cannot enter the truck at a distance")
        var ground_y: float = courier.position.y
        Input.action_press("handbrake")
        await frames(12)
        Input.action_release("handbrake")
        check(courier.position.y > ground_y + 0.25, "courier jumps and rises above ground")
        await frames(42)
        Input.action_press("crouch")
        await frames(18)
        check(courier.crouching and courier.capsule.height < 1.45 and courier.crouch_pose.amount > 0.9, "crouch uses a shorter collider and blends the rig pose")
        Input.action_release("crouch")
        await frames(5)
        check(not courier.crouching and courier.is_on_floor(), "courier stands again and keeps floor contact")
        var truck_position: Vector3 = main.player.position
        courier.position = main.truck_door()
        main.on_action("interact", -1)
        await frames(3)
        check(main.courier == null and main.player.enabled and main.player.position.distance_to(truck_position) < 0.1
            and main.hud.map.player == main.player and not main.hud.touch.on_foot, "truck re-entry restores parked position, HUD and controls")
    for i in range(1, SriLankaRoute.STOPS.size()):
        main.player.position = SriLankaRoute.STOPS[i][1]
        main.update_delivery()
    main.update_delivery()
    check(main.sri_lanka.delivery_finished and not main.marker.visible
        and main.career.credits == original_money + SriLankaRoute.DELIVERY_REWARD, "ordered delivery pays exactly once")
    main.on_action("pause", -1)
    main.on_action("meridian", -1)
    check(main.sri_lanka == null and main.player.position.is_equal_approx(original_position)
        and main.player.wheels.size() == 4 and main.player.model.is_visible_in_tree(), "return restores original car and position")
    main.queue_free(); await process_frame
    for suffix in ["",".bak",".tmp"]:
        if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
    print("TEST RESULT: ",failures," failure(s)")
    quit(1 if failures else 0)
