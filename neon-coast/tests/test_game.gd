extends SceneTree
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
    career.avatar = "f08"
    check(career.save_game(),"MIA protagonist choice is saved")
    var restored=Career.new(path); restored.load_game()
    check(restored.selected==1 and restored.level(1)==1 and restored.stars()==3 and restored.avatar=="f08","save round trip preserves career and protagonist")
    var file:=FileAccess.open(path,FileAccess.WRITE); file.store_string("corrupted"); file.close()
    restored=Career.new(path); restored.load_game()
    check(restored.selected==1,"corrupted primary save falls back to backup")
    check(career.award(99,1).is_empty(),"invalid event cannot award rewards")
    root.size=Vector2i(1280,720)
    var main=load("res://scenes/main.tscn").instantiate()
    root.add_child(main); current_scene=main
    main.career=Career.new(path)
    await process_frame
    check(main.on_foot.avatar_id=="m02" and main.on_foot.body_root.avatar=="m02","NEITH loads the integrated male rig")
    var neith_anim: AnimationPlayer=main.on_foot.body_root.animation
    for clip in ["idle","walk","run","crouch"]:
        check(neith_anim.get_animation(clip).get_track_count()>0,"NEITH has valid " + clip + " animation tracks")
    main.on_action("character",1)
    check(main.on_foot.avatar_id=="f08" and main.on_foot.body_root.avatar=="f08","MIA switches to the integrated female rig")
    var mia_anim: AnimationPlayer=main.on_foot.body_root.animation
    for clip in ["idle","walk","run","crouch"]:
        check(mia_anim.get_animation(clip).get_track_count()>0,"MIA has valid " + clip + " animation tracks")
    var mia_saved=Career.new(path); mia_saved.load_game()
    check(mia_saved.avatar=="f08","MIA selection persists after saving")
    main.on_action("character",0)
    var neith_saved=Career.new(path); neith_saved.load_game()
    check(neith_saved.avatar=="m02","NEITH selection persists after switching back")
    var menu_rect: Rect2=main.hud.overlay.get_child(1).get_global_rect()
    check(menu_rect.position.x>=0 and menu_rect.position.y>=0 and menu_rect.end.x<=1281 and menu_rect.end.y<=721,"menu fits the viewport")
    check(main.city.modules.size()==36 and main.traffic.size()>8,"modular city and traffic spawn")
    check(main.city.club.crowd.size()>20 and main.city.club.speakers.size()==2,"nightclub spawns with crowd and audio")
    main.on_action("resume",-1)
    check(not main.in_vehicle and main.on_foot.enabled,"game starts on foot")
    main.on_foot.global_position=main.player.global_position+Vector3(3,0,0); main.toggle_vehicle_mode()
    check(main.in_vehicle and main.player.enabled and not main.on_foot.visible,"character gets into the car")
    main.player.respawn(Vector3(-160,0,0),Vector3.FORWARD); await frames(5)
    var start_z: float=main.player.position.z
    Input.action_press("accelerate"); await frames(100)
    check(main.player.speed>8 and main.player.position.z<start_z-5,"player accelerates and drives in the world")
    Input.action_release("accelerate"); Input.action_press("brake"); await frames(35)
    check(main.player.speed<10,"braking reduces road speed")
    Input.action_release("brake"); main.player.respawn(Vector3(0,0,0),Vector3.FORWARD)
    Input.action_press("accelerate"); await frames(45)
    Input.action_press("right"); await frames(30)
    check(absf(main.player.rotation.y)>0.1,"steering rotates the moving vehicle")
    Input.action_release("accelerate"); Input.action_release("right")
    main.player.respawn(Vector3(272,0,0),Vector3.RIGHT)
    Input.action_press("accelerate"); await frames(150); Input.action_release("accelerate")
    check(main.player.position.x<282,"world barrier prevents escape")
    var traffic_progress: int=0
    await frames(450)
    for driver in main.traffic_ai: traffic_progress+=driver.passed
    check(traffic_progress>4,"waypoint traffic traverses road intersections")
    # Ambient traffic has been validated; remove its AI from the long race simulation.
    # This keeps the race test focused on the three competitors instead of 14 background drivers.
    for car in main.traffic: car.enabled=false
    main.traffic_ai.clear()
    main.camera_mode=1 # Avoid camera collision queries in this headless gameplay test.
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
    main.hud.mobile=true; main.set_vehicle_mode(true); main.hud.touch.active=true; main.hud.touch.layout()
    var touch=main.hud.touch
    for entry in [[0,touch.zones["accelerate"].get_center()],[1,Vector2(150,touch.get_viewport_rect().size.y-160)],[2,touch.zones["handbrake"].get_center()]]:
        send(touch,entry[0],entry[1],true)
    drag(touch,1,Vector2(90,touch.get_viewport_rect().size.y-160))
    check(Input.is_action_pressed("accelerate") and Input.is_action_pressed("left") and Input.is_action_pressed("handbrake"),"multi-touch supports pedal, stick and handbrake")
    touch.clear()
    check(not Input.is_action_pressed("accelerate") and not Input.is_action_pressed("left"),"opening menu clears held touches")
    main.set_vehicle_mode(false); touch.active=true; touch.set_context(false,false); touch.layout()
    check(not touch.zones.has("aim") and not touch.zones.has("hand") and not touch.zones.has("car"),"contextual buttons hide without an action")
    touch.set_context(true,true); touch.layout()
    check(touch.zones.has("hand") and touch.zones.has("car") and touch.zones.has("run"),"contextual buttons appear with an action")
    var thrown: Array=[]
    touch.punch_thrown.connect(func(direction: Vector2): thrown.append(direction))
    var fist: Vector2=touch.zones["punch"].get_center()
    send(touch,3,fist,true); drag(touch,3,fist+Vector2(60,0)); send(touch,3,fist,false)
    check(thrown.size()==1 and thrown[0].x>0.9,"dragging the fist aims the punch")
    send(touch,4,touch.zones["run"].get_center(),true); send(touch,4,touch.zones["run"].get_center(),false)
    check(Input.is_action_pressed("run"),"run button toggles on")
    touch.clear()
    check(not Input.is_action_pressed("run"),"clearing releases run")
    main.queue_free(); await process_frame
    for suffix in ["",".bak",".tmp"]:
        if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
    print("TEST RESULT: ",failures," failure(s)")
    quit(1 if failures else 0)

func send(touch: Control, index: int, at: Vector2, pressed: bool) -> void:
    var event:=InputEventScreenTouch.new(); event.index=index; event.pressed=pressed; event.position=at; touch._input(event)

func drag(touch: Control, index: int, at: Vector2) -> void:
    var event:=InputEventScreenDrag.new(); event.index=index; event.position=at; touch._input(event)
