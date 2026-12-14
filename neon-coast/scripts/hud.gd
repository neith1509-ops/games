extends CanvasLayer
signal action_requested(action: String, index: int)
signal keypad_submitted(code: String, target: String)
signal keypad_cancelled
signal punch_thrown(direction: Vector2)
signal menu_visibility_changed(visible: bool)
var brand: Label
const Catalog = preload("res://scripts/catalog.gd")
const Minimap = preload("res://scripts/minimap.gd")
const Touch = preload("res://scripts/touch_controls.gd")
var root: Control
var overlay: Control
var menu_box: VBoxContainer
var dashboard: Control
var stats: Label
var speed_label: Label
var vehicle_button: Button
var toggle_button: Button
var lower: VBoxContainer
var race_label: Label
var hint: Label
var countdown: Label
var map: Control
var touch: Control
var menu_page: String = "home"
var selected_avatar: String = "m02"
var multiplayer_mode: bool = false
var lan_address: LineEdit
var lan_status: Label
var camera_button: Button
var controls_row: HBoxContainer
var reset_button: Button
var menu_button: Button
var hud_visible: bool = true
var vehicle_mode: bool = false
var version_label: Label
var mobile: bool = OS.has_feature("mobile")
var keypad_layer: Control
var keypad_display: Label
var keypad_target: String = ""
var keypad_value: String = ""

func _ready() -> void:
    process_mode=Node.PROCESS_MODE_ALWAYS
    root=Control.new(); add_child(root); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var theme := Theme.new(); theme.default_font_size=18
    theme.set_color("font_color","Label",Color("e7eeeb"))
    theme.set_color("font_color","Button",Color("e7eeeb"))
    for type in ["normal","hover","pressed","focus","disabled"]:
        var style := StyleBoxFlat.new(); style.set_corner_radius_all(8); style.content_margin_left=18; style.content_margin_right=18; style.content_margin_top=10; style.content_margin_bottom=10
        style.bg_color=Color("24464c") if type in ["hover","focus","pressed"] else Color("172e3c")
        if type=="disabled": style.bg_color=Color("18242c")
        style.border_color=Color("4bbaac") if type=="focus" else Color("305160"); style.set_border_width_all(1)
        theme.set_stylebox(type,"Button",style)
    root.theme=theme
    dashboard=Control.new(); root.add_child(dashboard); dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dashboard.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var left := VBoxContainer.new(); dashboard.add_child(left); left.position=Vector2(26,20)
    brand = label(left,"LEROY",24); var title := brand; title.modulate=Color("6ee3cb")
    stats=label(left,"",17)
    race_label=label(left,"",18)
    map=Minimap.new(); dashboard.add_child(map); map.position=Vector2(26,180); map.custom_minimum_size=Vector2(210,210); map.size=Vector2(210,210); map.mouse_filter=Control.MOUSE_FILTER_STOP
    controls_row = HBoxContainer.new(); dashboard.add_child(controls_row); controls_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); controls_row.offset_left=-330; controls_row.offset_top=22; controls_row.offset_right=-20; controls_row.offset_bottom=68; controls_row.grow_horizontal=Control.GROW_DIRECTION_BEGIN
    camera_button = button(controls_row,"CAM","camera"); toggle_button = button(controls_row,"ENTER / EXIT  [F]","interact"); reset_button = button(controls_row,"RESET","reset"); menu_button = button(controls_row,"MENU","pause")
    vehicle_button = button(dashboard, "EXIT TRUCK", "interact")
    vehicle_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    vehicle_button.offset_left = -210
    vehicle_button.offset_right = -24
    vehicle_button.offset_top = 76
    vehicle_button.offset_bottom = 120
    vehicle_button.focus_mode = Control.FOCUS_NONE
    vehicle_button.hide()
    lower = VBoxContainer.new(); dashboard.add_child(lower); lower.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); lower.offset_left=-260; lower.offset_top=-176 if not mobile else -370; lower.offset_right=-34; lower.offset_bottom=-36 if not mobile else -230; lower.custom_minimum_size=Vector2(226,140)
    speed_label=label(lower,"000",58)
    hint=Label.new(); dashboard.add_child(hint); hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); hint.offset_left=-460; hint.offset_top=-45; hint.offset_right=460; hint.offset_bottom=-15; hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; hint.add_theme_font_size_override("font_size",14)
    countdown=Label.new(); dashboard.add_child(countdown); countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER); countdown.offset_left=-200; countdown.offset_top=-120; countdown.offset_right=200; countdown.offset_bottom=40; countdown.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; countdown.add_theme_font_size_override("font_size",70); countdown.modulate=Color("ffce90")
    touch=Touch.new(); root.add_child(touch); touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); touch.action_tapped.connect(func(action: String): action_requested.emit(action,-1))
    touch.punch_thrown.connect(func(direction: Vector2): punch_thrown.emit(direction))
    overlay=Control.new(); root.add_child(overlay); overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var shade := ColorRect.new(); overlay.add_child(shade); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shade.color=Color(0.015,0.035,0.055,0.84)
    var panel := PanelContainer.new(); overlay.add_child(panel); panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.offset_left=-450; panel.offset_top=-310; panel.offset_right=450; panel.offset_bottom=310
    var backdrop := StyleBoxFlat.new(); backdrop.bg_color=Color(0.035,0.08,0.12,0.96); backdrop.set_corner_radius_all(20); backdrop.set_border_width_all(1); backdrop.border_color=Color("34555e"); backdrop.content_margin_left=30; backdrop.content_margin_right=30; backdrop.content_margin_top=24; backdrop.content_margin_bottom=24
    panel.add_theme_stylebox_override("panel",backdrop)
    var scroll := ScrollContainer.new(); panel.add_child(scroll); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    menu_box=VBoxContainer.new(); scroll.add_child(menu_box); menu_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL; menu_box.add_theme_constant_override("separation",12)
    version_label=Label.new(); overlay.add_child(version_label); version_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); version_label.offset_left=-190; version_label.offset_top=-34; version_label.offset_right=-18; version_label.offset_bottom=-12; version_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; version_label.add_theme_font_size_override("font_size",12); version_label.modulate=Color("a8b0b2"); version_label.text="LEROY  v%s" % ProjectSettings.get_setting("application/config/version","1.0.0"); version_label.visible=false
    keypad_layer = Control.new()
    root.add_child(keypad_layer)
    keypad_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    keypad_layer.hide()

func show_keypad(target: String) -> void:
    keypad_target = target
    keypad_value = ""
    overlay.hide()
    dashboard.hide()
    touch.active = false
    touch.queue_redraw()
    for child in keypad_layer.get_children():
        keypad_layer.remove_child(child)
        child.queue_free()
    var shade := ColorRect.new()
    keypad_layer.add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.color = Color(0.01, 0.025, 0.035, 0.82)
    var panel := PanelContainer.new()
    keypad_layer.add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    panel.offset_left = -168
    panel.offset_top = -280
    panel.offset_right = 168
    panel.offset_bottom = 280
    var style := StyleBoxFlat.new()
    style.bg_color = Color("101c22")
    style.border_color = Color("4bbaac")
    style.set_border_width_all(2)
    style.set_corner_radius_all(16)
    style.content_margin_left = 22
    style.content_margin_right = 22
    style.content_margin_top = 18
    style.content_margin_bottom = 18
    panel.add_theme_stylebox_override("panel", style)
    var column := VBoxContainer.new()
    panel.add_child(column)
    column.add_theme_constant_override("separation", 10)
    var heading := Label.new()
    heading.text = "VELVET TIDE  /  " + ("VIP ACCESS" if target == "vip" else ("PRIVATE LOUNGE" if target.begins_with("vip_room_") else "HIDDEN ENTRANCE"))
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 18)
    column.add_child(heading)
    keypad_display = Label.new()
    keypad_display.text = "—  —  —  —"
    keypad_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    keypad_display.add_theme_font_size_override("font_size", 30)
    keypad_display.modulate = Color("76f5d1")
    column.add_child(keypad_display)
    var grid := GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    column.add_child(grid)
    for value in ["1","2","3","4","5","6","7","8","9","CLR","0","⌫"]:
        var key := Button.new()
        key.text = value
        key.custom_minimum_size = Vector2(82, 54)
        key.add_theme_font_size_override("font_size", 22)
        grid.add_child(key)
        key.pressed.connect(func(): _keypad_press(value))
    var actions := HBoxContainer.new()
    column.add_child(actions)
    var enter := Button.new()
    enter.text = "CONFIRM"
    enter.custom_minimum_size = Vector2(170, 48)
    actions.add_child(enter)
    enter.pressed.connect(_submit_keypad)
    var cancel := Button.new()
    cancel.text = "CANCEL"
    cancel.custom_minimum_size = Vector2(120, 48)
    actions.add_child(cancel)
    cancel.pressed.connect(func(): keypad_cancelled.emit())
    keypad_layer.show()

func _keypad_press(value: String) -> void:
    if value == "CLR":
        keypad_value = ""
    elif value == "⌫":
        keypad_value = keypad_value.left(maxi(0, keypad_value.length() - 1))
    elif keypad_value.length() < 4 and value.is_valid_int():
        keypad_value += value
    if is_instance_valid(keypad_display):
        var shown := ""
        for i in 4:
            shown += (keypad_value[i] if i < keypad_value.length() else "—") + "  "
        keypad_display.text = shown

func keypad_press_digit(value: String) -> void:
    _keypad_press(value)

func keypad_backspace() -> void:
    _keypad_press("⌫")

func keypad_clear() -> void:
    _keypad_press("CLR")

func submit_keypad() -> void:
    _submit_keypad()

func _submit_keypad() -> void:
    if keypad_value.length() == 4:
        keypad_submitted.emit(keypad_value, keypad_target)

func close_keypad() -> void:
    keypad_layer.hide()
    dashboard.show()
    touch.active = mobile
    touch.queue_redraw()
    keypad_target = ""
    keypad_value = ""

func label(parent: Node, text: String, font_size: int = 18) -> Label:
    var node := Label.new(); parent.add_child(node); node.text=text; node.add_theme_font_size_override("font_size",font_size)
    return node

func button(parent: Node, text: String, action: String, index: int = -1, disabled: bool = false) -> Button:
    var node := Button.new(); parent.add_child(node); node.text=text; node.disabled=disabled; node.custom_minimum_size.y=44
    node.pressed.connect(func(): action_requested.emit(action,index))
    return node

func begin_menu(title: String, subtitle: String) -> void:
    overlay.show(); dashboard.hide(); touch.active=false; touch.clear(); touch.queue_redraw()
    menu_visibility_changed.emit(true)
    if is_instance_valid(version_label): version_label.hide()
    for child in menu_box.get_children(): menu_box.remove_child(child); child.queue_free()
    label(menu_box,"L E R O Y",15).modulate=Color("60dac5")
    label(menu_box,title,36)
    label(menu_box,subtitle,17).modulate=Color("99b4bd")
    menu_box.add_child(HSeparator.new())

func show_home(career, in_race: bool = false) -> void:
    menu_page="home"
    begin_menu("LEROY","MERIDIAN  /  OPEN CITY")
    label(menu_box,"YOUR CITY. YOUR ROUTE.",15).modulate=Color("9fb8c1")
    var modes := VBoxContainer.new(); menu_box.add_child(modes)
    modes.add_theme_constant_override("separation",16)
    var single := button(modes,"SINGLEPLAYER  /  " + ("NEITH" if career.avatar == "m02" else "MIA"),"single")
    single.custom_minimum_size=Vector2(0,62)
    single.add_theme_font_size_override("font_size",22)
    button(modes,"CAREER / RACES","career")
    button(modes,"GARAGE","garage")
    label(menu_box,"EXPLORE MERIDIAN",13).modulate=Color("d4b98d")
    button(menu_box,"SETTINGS","settings")
    if is_instance_valid(version_label): version_label.show()
    focus_first()

func show_settings(career) -> void:
    menu_page = "settings"
    begin_menu("SETTINGS", "CUSTOMIZE YOUR CITY EXPERIENCE")
    button(menu_box, "SOUND: " + ("ON" if career.sound else "OFF"), "sound")
    button(menu_box, "HUD: " + ("VISIBLE" if hud_visible else "HIDDEN"), "hud")
    button(menu_box, "TOUCH CONTROLS: " + ("ON" if mobile else "OFF"), "touch")
    label(menu_box, "When the HUD is hidden, the MENU button stays available so you can restore it.", 15)
    button(menu_box, "UNSTUCK / RESET POSITION", "reset")
    button(menu_box, "BACK", "home")
    focus_first()

func set_hud_visible(value: bool) -> void:
    hud_visible = value
    if is_instance_valid(map): map.visible = value
    if is_instance_valid(lower): lower.visible = value
    if is_instance_valid(hint): hint.visible = value
    if is_instance_valid(countdown): countdown.visible = value
    if is_instance_valid(vehicle_button): vehicle_button.visible = value and vehicle_mode and not mobile
    if is_instance_valid(touch):
        touch.visible = value
        touch.active = value and mobile
    if is_instance_valid(controls_row):
        camera_button.visible = value and camera_button.visible
        toggle_button.visible = value and toggle_button.visible
        reset_button.visible = value
        menu_button.visible = true
    for node in dashboard.get_children():
        if node != controls_row:
            node.visible = value
    _apply_touch_layout()

## The touch HUD follows the drawing: minimap, gear, menu, stick and action buttons only.
func _apply_touch_layout() -> void:
    if not mobile: return
    controls_row.hide(); hint.hide(); vehicle_button.hide()
    if is_instance_valid(stats): stats.get_parent().hide()
    lower.visible = hud_visible and vehicle_mode
    # Speed sits at the bottom centre, away from the drawn buttons.
    lower.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    lower.offset_left = -55; lower.offset_right = 55; lower.offset_top = -92; lower.offset_bottom = -12
    touch.visible = true; touch.active = dashboard.visible and not overlay.visible
    map.position = Vector2(5, 4)
    map.set_compact(Vector2(202, 203))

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

func show_garage(career) -> void:
    menu_page="garage"; begin_menu("GARAGE / BUILD YOUR RIDE","$%s   •   %s stars   •   Upgrades improve speed, acceleration, and grip." % [career.credits,career.stars()])
    for i in Catalog.VEHICLES.size():
        var car: Dictionary=Catalog.VEHICLES[i]
        var text: String="%s     %s km/h     " % [car.name,int(car.speed*3.6)]
        text+="[SELECTED]" if career.selected==i else ("SELECT" if i in career.owned else "$%s / %s stars" % [car.price,car.stars])
        button(menu_box,text,"buy",i,i not in career.owned and (career.credits<car.price or career.stars()<car.stars))
    var level: int=career.level(career.selected)
    button(menu_box,"PERFORMANCE KIT  %s/3    /    %s" % [level,"MAXED" if level>=3 else "$%s" % Catalog.upgrade_cost(level)],"upgrade",-1,level>=3 or career.credits<Catalog.upgrade_cost(level))
    label(menu_box,"Your selected car and upgrades apply when you leave the garage.\nCredits are earned in career races; no purchases or online account needed.",16)
    button(menu_box,"BACK","home"); focus_first()

func show_result(event_name: String, result: Dictionary, elapsed: float, timed_out: bool) -> void:
    menu_page="results"; begin_menu("TIME LIMIT" if timed_out else "FINISH / P%s" % result.place,event_name)
    label(menu_box,"%02d:%05.2f     +$%s     +%s new stars" % [int(elapsed/60),fmod(elapsed,60),result.credits,result.stars],30)
    label(menu_box,"Keep racing to earn credits and improve your best star rating.",18)
    button(menu_box,"NEXT EVENT / CAREER","career"); button(menu_box,"GARAGE","garage"); button(menu_box,"FREE ROAM","free"); focus_first()

func focus_first() -> void:
    for node in menu_box.get_children():
        if node is Button and not node.disabled:
            node.grab_focus(); return

func hide_menu() -> void:
    # Keep the speedometer clear of the touch pedals, even after toggling touch.
    lower.offset_top=-176 if not mobile else -430; lower.offset_bottom=-36 if not mobile else -290
    overlay.hide(); dashboard.show(); set_hud_visible(hud_visible); touch.queue_redraw()
    menu_visibility_changed.emit(false)

func _unhandled_input(event: InputEvent) -> void:
    if overlay.visible and event.is_action_pressed("pause"):
        action_requested.emit("resume" if menu_page=="home" else "home",-1)
        get_viewport().set_input_as_handled()


func show_character_select(is_multiplayer: bool) -> void:
    multiplayer_mode = is_multiplayer
    menu_page = "select"
    begin_menu("CHOOSE YOUR PROTAGONIST","LEROY  /  " + ("LOCAL WI-FI SESSION" if is_multiplayer else "SINGLEPLAYER"))
    label(menu_box,"CHOOSE WHO WILL EXPLORE MERIDIAN.",16).modulate=Color("d5b5ed")
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    menu_box.add_child(row)
    var male_selected: bool = selected_avatar.begins_with("m")
    var male := button(row,("✓  MALE" if male_selected else "MALE") + "   /   [M]","character",0)
    male.custom_minimum_size=Vector2(0,76)
    male.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    male.add_theme_font_size_override("font_size",20)
    var female := button(row,("✓  FEMALE" if not male_selected else "FEMALE") + "   /   [F]","character",1)
    female.custom_minimum_size=Vector2(0,76)
    female.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    female.add_theme_font_size_override("font_size",20)
    for entry in [[male,male_selected],[female,not male_selected]]:
        var style := StyleBoxFlat.new()
        style.bg_color=Color("245d58") if entry[1] else Color("172e3c")
        style.border_color=Color("73e2c5") if entry[1] else Color("38515e")
        style.set_border_width_all(2 if entry[1] else 1)
        style.set_corner_radius_all(12)
        style.content_margin_left=16
        style.content_margin_right=16
        entry[0].add_theme_stylebox_override("normal",style)
        var hover := style.duplicate()
        hover.bg_color=Color("2c7068") if entry[1] else Color("24464c")
        entry[0].add_theme_stylebox_override("hover",hover)
    label(menu_box,"CURRENT MODEL: " + ("NEITH  /  M02" if male_selected else "MIA  /  F08"),20).modulate=Color("f1c5e5")
    label(menu_box,"The female model uses adjusted natural proportions and the same realistic character rig.",14).modulate=Color("99b4bd")
    if is_multiplayer:
        button(menu_box,"WI-FI HOST / CREATE ROOM","host_lan")
        button(menu_box,"JOIN ROOM BY IP","lan_menu")
    var enter := button(menu_box,"ENTER CITY","resume")
    enter.custom_minimum_size.y=58
    enter.add_theme_font_size_override("font_size",20)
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

func set_vehicle_mode(value: bool) -> void:
    vehicle_mode = value
    if is_instance_valid(camera_button): camera_button.visible = value and hud_visible
    if is_instance_valid(toggle_button): toggle_button.visible = not value and hud_visible
    # Desktop gets one clear exit control; mobile uses the touch EXIT button instead.
    if is_instance_valid(vehicle_button): vehicle_button.visible = value and not mobile and hud_visible
    if is_instance_valid(touch): touch.set_vehicle_mode(value)
    if is_instance_valid(dashboard) and dashboard.visible: _apply_touch_layout()
    if is_instance_valid(touch): touch.visible = hud_visible