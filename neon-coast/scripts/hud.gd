extends CanvasLayer
signal action_requested(action: String, index: int)
const Catalog = preload("res://scripts/catalog.gd")
const Minimap = preload("res://scripts/minimap.gd")
const Touch = preload("res://scripts/touch_controls.gd")
var root: Control
var overlay: Control
var menu_box: VBoxContainer
var dashboard: Control
var stats: Label
var speed_label: Label
var race_label: Label
var hint: Label
var countdown: Label
var map: Control
var touch: Control
var menu_page: String = "home"
var selected_avatar: String = "m01"
var mobile: bool = OS.has_feature("mobile")
var multiplayer_mode: bool = false
var lan_address: LineEdit
var lan_status: Label
var camera_button: Button

func _ready() -> void:
    process_mode=Node.PROCESS_MODE_ALWAYS
    root=Control.new(); add_child(root); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var theme := Theme.new(); theme.default_font_size=17
    theme.set_color("font_color","Label",Color("f1f0e8"))
    theme.set_color("font_color","Button",Color("e7eeeb"))
    for type in ["normal","hover","pressed","focus","disabled"]:
        var style := StyleBoxFlat.new(); style.set_corner_radius_all(18); style.content_margin_left=16; style.content_margin_right=16; style.content_margin_top=9; style.content_margin_bottom=9
        style.bg_color=Color("17666a") if type in ["hover","focus","pressed"] else Color(0.018,0.035,0.052,0.94)
        if type=="disabled": style.bg_color=Color("18241f")
        style.border_color=Color("e5b96b") if type=="focus" else Color("4d8585"); style.set_border_width_all(1.5)
        theme.set_stylebox(type,"Button",style)
    root.theme=theme
    dashboard=Control.new(); root.add_child(dashboard); dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dashboard.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var left := VBoxContainer.new(); dashboard.add_child(left); left.position=Vector2(26,20)
    var info_panel := Panel.new(); dashboard.add_child(info_panel)
    info_panel.position=Vector2(14,12); info_panel.size=Vector2(286,112); info_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var info_style := StyleBoxFlat.new(); info_style.bg_color=Color(0.015,0.035,0.055,0.82)
    info_style.border_color=Color(0.86,0.57,0.36,0.78); info_style.set_border_width_all(1)
    info_style.set_corner_radius_all(16); info_panel.add_theme_stylebox_override("panel",info_style)
    dashboard.move_child(info_panel,0)
    var speed_panel := Panel.new(); dashboard.add_child(speed_panel)
    speed_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    speed_panel.offset_left=-286; speed_panel.offset_top=-190; speed_panel.offset_right=-18; speed_panel.offset_bottom=-18
    speed_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var speed_style := StyleBoxFlat.new(); speed_style.bg_color=Color(0.015,0.035,0.055,0.84)
    speed_style.border_color=Color(0.35,0.78,0.72,0.78); speed_style.set_border_width_all(1)
    speed_style.set_corner_radius_all(18); speed_panel.add_theme_stylebox_override("panel",speed_style)
    dashboard.move_child(speed_panel,0)
    var title := label(left,"L E R O Y  /  MERIDIAN",22); title.modulate=Color("d9c6a2")
    stats=label(left,"",17)
    race_label=label(left,"",18)
    map=Minimap.new(); dashboard.add_child(map); map.position=Vector2(26,140); map.custom_minimum_size=Vector2(210,210); map.size=Vector2(210,210); map.mouse_filter=Control.MOUSE_FILTER_STOP
    var controls := HBoxContainer.new(); dashboard.add_child(controls); controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); controls.offset_left=-520; controls.offset_top=18; controls.offset_right=-16; controls.offset_bottom=66
    camera_button = button(controls,"CAM","camera"); button(controls,"ENTER / EXIT","vehicle_toggle"); button(controls,"RESET","reset"); button(controls,"MENU","pause")
    var lower := VBoxContainer.new(); dashboard.add_child(lower); lower.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); lower.offset_left=-260; lower.offset_top=-176 if not mobile else -370; lower.offset_right=-34; lower.offset_bottom=-36 if not mobile else -230; lower.custom_minimum_size=Vector2(226,140)
    speed_label=label(lower,"000",58)
    label(lower,"KM/H     //     SPEED",14).modulate=Color("82aaa9")
    hint=Label.new(); dashboard.add_child(hint); hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); hint.offset_left=-460; hint.offset_top=-45; hint.offset_right=460; hint.offset_bottom=-15; hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; hint.add_theme_font_size_override("font_size",14)
    countdown=Label.new(); dashboard.add_child(countdown); countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER); countdown.offset_left=-200; countdown.offset_top=-120; countdown.offset_right=200; countdown.offset_bottom=40; countdown.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; countdown.add_theme_font_size_override("font_size",70); countdown.modulate=Color("ffce90")
    touch=Touch.new(); root.add_child(touch); touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    touch.action_tapped.connect(func(action: String): action_requested.emit(action,-1))
    overlay=Control.new(); root.add_child(overlay); overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var blurred := ColorRect.new(); overlay.add_child(blurred); blurred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var blur_shader := Shader.new()
    blur_shader.code = "shader_type canvas_item; uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap; void fragment(){ vec4 scene = textureLod(screen_texture, SCREEN_UV, 2.7); COLOR = vec4(mix(scene.rgb, vec3(0.035,0.12,0.14), 0.38), 0.94); }"
    var blur_material := ShaderMaterial.new(); blur_material.shader = blur_shader; blurred.material = blur_material
    var ambient := ColorRect.new(); overlay.add_child(ambient); ambient.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ambient.color=Color(0.02,0.24,0.25,0.16)
    var shade := ColorRect.new(); overlay.add_child(shade); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shade.color=Color(0.015,0.02,0.045,0.78)
    var panel := PanelContainer.new(); overlay.add_child(panel); panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.offset_left=-450; panel.offset_top=-310; panel.offset_right=450; panel.offset_bottom=310
    var backdrop := StyleBoxFlat.new(); backdrop.bg_color=Color(0.025,0.035,0.045,0.97); backdrop.set_corner_radius_all(10); backdrop.set_border_width_all(1); backdrop.border_color=Color("92734e"); backdrop.content_margin_left=30; backdrop.content_margin_right=30; backdrop.content_margin_top=24; backdrop.content_margin_bottom=24
    panel.add_theme_stylebox_override("panel",backdrop)
    var scroll := ScrollContainer.new(); panel.add_child(scroll); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    menu_box=VBoxContainer.new(); scroll.add_child(menu_box); menu_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL; menu_box.add_theme_constant_override("separation",12)

func label(parent: Node, text: String, font_size: int = 18) -> Label:
    var node := Label.new(); parent.add_child(node); node.text=text; node.add_theme_font_size_override("font_size",font_size)
    return node

func button(parent: Node, text: String, action: String, index: int = -1, disabled: bool = false) -> Button:
    var node := Button.new(); parent.add_child(node); node.text=text; node.disabled=disabled; node.custom_minimum_size.y=44
    node.pressed.connect(func(): action_requested.emit(action,index))
    return node

func set_vehicle_mode(value: bool) -> void:
    if is_instance_valid(camera_button): camera_button.visible = value
    if is_instance_valid(touch): touch.set_vehicle_mode(value)

func begin_menu(title: String, subtitle: String) -> void:
    overlay.show(); dashboard.hide(); touch.active=false; touch.clear(); touch.queue_redraw()
    for child in menu_box.get_children(): menu_box.remove_child(child); child.queue_free()
    label(menu_box,"L E R O Y   /   OPEN CITY",15).modulate=Color("e5b66f")
    label(menu_box,title,36)
    label(menu_box,subtitle,17).modulate=Color("99b4bd")
    menu_box.add_child(HSeparator.new())

func show_home(career, in_race: bool = false) -> void:
    menu_page="home"
    begin_menu("LEROY","THE CITY IS YOURS. DRIVE, EXPLORE, MAKE YOUR NAME.")
    label(menu_box,"$%s     /     %s STARS     /     %s" % [career.credits,career.stars(),Catalog.VEHICLES[career.selected].name],18)
    var modes := HBoxContainer.new(); menu_box.add_child(modes)
    button(modes,"SINGLEPLAYER","single")
    button(modes,"MULTIPLAYER  /  WI-FI","multiplayer")
    label(menu_box,"CHARACTER SELECT  /  Choose who enters the city",18).modulate=Color("e5b66f")
    var character_row := HBoxContainer.new(); menu_box.add_child(character_row)
    button(character_row,"MALE  " + ("[SELECTED]" if selected_avatar.begins_with("m") else ""), "character",0)
    button(character_row,"FEMALE  " + ("[SELECTED]" if selected_avatar.begins_with("f") else ""), "character",1)
    button(menu_box,"PLAY  /  " + ("RESUME RACE" if in_race else "FREE ROAM"),"resume")
    button(menu_box,"CITY ACTIVITIES  /  Optional challenges","career")
    button(menu_box,"VEHICLES  /  Optional","vehicles")
    
    var row := HBoxContainer.new(); menu_box.add_child(row)
    button(row,"SOUND: ON" if career.sound else "SOUND: OFF","sound")
    button(row,"CITY MAP","map")
    button(row,"TOUCH: ON" if mobile else "TOUCH: OFF","touch")
    if not OS.has_feature("mobile"): button(row,"QUIT","quit")
    label(menu_box,"EXPLORE THE CITY  •  VISIT HOME  •  RELAX  •  DRIVE WHEN YOU WANT",15)
    label(menu_box,"TAP THE MINIMAP TO EXPAND THE CITY MAP",14).modulate=Color("99b4bd")
    focus_first()

func show_character_select(is_multiplayer: bool) -> void:
    multiplayer_mode = is_multiplayer
    menu_page = "select"
    begin_menu("CHOOSE YOUR PROTAGONIST","LEROY  /  " + ("LOCAL WI-FI SESSION" if is_multiplayer else "SINGLEPLAYER"))
    label(menu_box,"SELECT THE CHARACTER WHO WILL EXPLORE THE CITY.",16).modulate=Color("d5b5ed")
    var row := HBoxContainer.new(); menu_box.add_child(row)
    button(row,"MALE PROTAGONIST   /   [M]","character",0)
    button(row,"FEMALE PROTAGONIST   /   [F]","character",1)
    label(menu_box,"CURRENT: " + ("MALE" if selected_avatar.begins_with("m") else "FEMALE"),20).modulate=Color("f1c5e5")
    if is_multiplayer:
        button(menu_box,"WI-FI HOST / CREATE ROOM","host_lan")
        button(menu_box,"JOIN ROOM BY IP","lan_menu")
    button(menu_box,"ENTER CITY","resume")
    button(menu_box,"BACK TO MODES","home")
    focus_first()

func show_map_menu() -> void:
    menu_page="map"; begin_menu("CITY MAP","Tap the minimap in the world to expand and inspect nearby streets and landmarks.")
    button(menu_box,"BACK TO CITY","resume"); focus_first()

func show_lan_menu() -> void:
    multiplayer_mode = true
    menu_page = "lan"
    begin_menu("MULTIPLAYER  /  WI-FI","HOST A SESSION OR ENTER THE HOST DEVICE IP. BOTH DEVICES MUST USE THE SAME WI-FI.")
    button(menu_box,"CREATE WI-FI ROOM","host_lan")
    label(menu_box,"HOST IP ADDRESS",15).modulate=Color("d5b5ed")
    lan_address = LineEdit.new(); menu_box.add_child(lan_address); lan_address.placeholder_text="Example: 192.168.1.10"; lan_address.custom_minimum_size.y=46
    button(menu_box,"JOIN WI-FI ROOM","join_lan")
    lan_status = label(menu_box,"LAN STATUS: NOT CONNECTED",15)
    button(menu_box,"BACK","home")
    focus_first()

func get_lan_address() -> String:
    return lan_address.text if is_instance_valid(lan_address) else ""

func show_lan_status(message: String) -> void:
    if is_instance_valid(lan_status): lan_status.text = "LAN STATUS: " + message
    elif menu_page == "select":
        begin_menu("WI-FI SESSION",message)
        lan_status = label(menu_box,"LAN STATUS: " + message,16)
        button(menu_box,"BACK TO CHARACTER SELECT","single")

func show_career(career) -> void:
    menu_page="career"; begin_menu("CAREER / CITY SERIES","$%s  •  %s / 15 stars  •  Podium finishes unlock the next event." % [career.credits,career.stars()])
    for i in Catalog.EVENTS.size():
        var event: Dictionary=Catalog.EVENTS[i]; var earned: int=int(career.results.get(str(i),0))
        var text: String="%s    |    %s laps    |    $%s    |    %s/3 stars" % [event.name,event.laps,event.reward,earned]
        if not career.unlocked(i): text+="    [needs %s stars]" % event.stars
        button(menu_box,text,"race",i,not career.unlocked(i))
    label(menu_box,"1st = 3 stars  /  2nd = 2  /  3rd = 1. Replay events for credits.\nFollow the gold checkpoint rings in order. Leaving a race gives no reward.",16)
    if career.stars()>=8 and int(career.results.get("4",0))>0:
        label(menu_box,"COAST CHAMPION  /  Championship completed!",22).modulate=Color("f4c886")
    button(menu_box,"BACK","home"); focus_first()

func show_vehicles(career) -> void:
    menu_page="vehicles"; begin_menu("YOUR VEHICLES","$%s   •   %s stars   •   Upgrades improve speed, acceleration, and grip." % [career.credits,career.stars()])
    for i in Catalog.VEHICLES.size():
        var car: Dictionary=Catalog.VEHICLES[i]
        var text: String="%s     %s km/h     " % [car.name,int(minf(car.speed,33.0)*3.6)]
        text+="[SELECTED]" if career.selected==i else ("SELECT" if i in career.owned else "$%s / %s stars" % [car.price,car.stars])
        button(menu_box,text,"buy",i,i not in career.owned and (career.credits<car.price or career.stars()<car.stars))
    var level: int=career.level(career.selected)
    button(menu_box,"PERFORMANCE KIT  %s/3    /    %s" % [level,"MAXED" if level>=3 else "$%s" % Catalog.upgrade_cost(level)],"upgrade",-1,level>=3 or career.credits<Catalog.upgrade_cost(level))
    label(menu_box,"Vehicles are optional. Explore the city on foot or take a car from your home parking.\nCredits are earned through optional city activities.",16)
    button(menu_box,"BACK","home"); focus_first()

func show_result(event_name: String, result: Dictionary, elapsed: float, timed_out: bool) -> void:
    menu_page="results"; begin_menu("TIME LIMIT" if timed_out else "FINISH / P%s" % result.place,event_name)
    label(menu_box,"%02d:%05.2f     +$%s     +%s new stars" % [int(elapsed/60),fmod(elapsed,60),result.credits,result.stars],30)
    label(menu_box,"Keep racing to earn credits and improve your best star rating.",18)
    button(menu_box,"NEXT CITY ACTIVITY","career"); button(menu_box,"RETURN TO CITY","free"); focus_first()

func focus_first() -> void:
    for node in menu_box.get_children():
        if node is Button and not node.disabled:
            node.grab_focus(); return

func hide_menu() -> void:
    overlay.hide(); dashboard.show(); touch.active=mobile; touch.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
    if overlay.visible and event.is_action_pressed("pause"):
        action_requested.emit("resume" if menu_page=="home" else "home",-1)
        get_viewport().set_input_as_handled()
