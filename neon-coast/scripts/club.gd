extends Node3D
## VELVET TIDE: a fictional adult nightclub. Local origin is the block centre; the entrance faces -Z.
const Models = preload("res://scripts/models.gd")
const Character = preload("res://scripts/character.gd")
const Music = preload("res://scripts/club_audio.gd")
const FLOOR: float = 0.3
var tiles: Array = []
var beams: Array = []
var crowd: Array = []
var people: Node3D
var speakers: Array = []
var clock: float = 0.0
var entry_door: MeshInstance3D
var surface_door: MeshInstance3D
var vip_door: MeshInstance3D
var vip_room_doors: Array[MeshInstance3D] = []
var access_doors_root: Node3D

func _ready() -> void:
    access_doors_root = Node3D.new()
    access_doors_root.name = "AnimatedAccessDoors"
    add_child(access_doors_root)
    _shell()
    _outside()
    _dance_floor()
    _bar_and_tables()
    _vip()
    _private_rooms()
    _sound()
    position.y = -7.5
    _hidden_entrance()
    Models.batch_static(self, 260)

func _glow(color: Color, energy: float = 2.5) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color; mat.emission_enabled = true
    mat.emission = color; mat.emission_energy_multiplier = energy
    return mat

func _block(pos: Vector3, size: Vector3, mat: Material, collision: bool = false) -> MeshInstance3D:
    return Models.solid(self, pos + Vector3(0, FLOOR, 0), size, mat, collision)

func _light(pos: Vector3, color: Color, reach: float, energy: float) -> void:
    var lamp := OmniLight3D.new(); add_child(lamp)
    lamp.position = pos; lamp.light_color = color; lamp.omni_range = reach * 1.25; lamp.light_energy = energy * 2.4; lamp.omni_attenuation = 0.7
    lamp.distance_fade_enabled = true; lamp.distance_fade_begin = 70.0

func _npc(avatar: String, pos: Vector3, turn: float, routine: String, outfit: String = "") -> void:
    var npc := Character.new()
    npc.avatar = avatar; npc.routine = routine; npc.outfit = outfit
    npc.curvy = avatar == "female" or avatar.begins_with("f")
    people.add_child(npc)
    npc.position = pos + Vector3(0, FLOOR, 0); npc.rotation.y = turn
    crowd.append(npc)

func _sign(pos: Vector3, text: String, color: Color, size: int) -> void:
    var label := Label3D.new(); add_child(label)
    label.position = pos; label.rotation.y = PI; label.text = text
    label.font_size = size; label.pixel_size = 0.02; label.outline_size = 18
    label.modulate = color; label.outline_modulate = color.darkened(0.65)
    label.shaded = false; label.double_sided = false; label.visibility_range_end = 220

func _shell() -> void:
    people = Node3D.new(); add_child(people)
    var wall := Models.pbr("plaster", 4.0, Color("3a2b45"))
    var inner := Models.pbr("brick", 3.0, Color("6a4660"))
    _block(Vector3(0, 0.02, 11), Vector3(54, 0.04, 38), Models.pbr("roof", 3.0, Color("2c2430"), 0.3))
    _block(Vector3(0, 3.5, 30), Vector3(54, 7, 0.5), wall, true)
    for side in [-1, 1]:
        if side < 0:
            # West wall has a narrow service opening connected to the hidden stairwell.
            _block(Vector3(side * 27, 3.5, -4.5), Vector3(0.5, 7, 7), wall, true)
            _block(Vector3(side * 27, 3.5, 19), Vector3(0.5, 7, 22), wall, true)
        else:
            _block(Vector3(side * 27, 3.5, 11), Vector3(0.5, 7, 38), wall, true)
        # The former street-facing doorway is closed. Access is through the concealed alley stair.
        _block(Vector3(side * 15, 3.5, -8), Vector3(24, 7, 0.5), wall, true)
        _block(Vector3(side * 26.6, 3.5, 11), Vector3(0.1, 6.8, 37), inner)
    _block(Vector3(0, 5.6, -8), Vector3(6, 2.8, 0.5), wall, true)
    _block(Vector3(0, 3.5, 29.65), Vector3(53, 6.8, 0.1), inner)
    _block(Vector3(0, 7.15, 11), Vector3(54.6, 0.3, 38.6), Models.pbr("roof", 6.0), true)

func _outside() -> void:
    var pink := _glow(Color("ff2f92"), 3.0)
    var cyan := _glow(Color("21e6ff"), 3.0)
    var metal := Models.material(Color("15131a"), 0.85)
    var velvet := Models.material(Color("7a0f2b"))
    var brass := Models.material(Color("c79b4a"), 0.9)
    for x in range(-24, 25, 6):
        if absi(x) > 3:
            _block(Vector3(x, 3.6, -8.35), Vector3(0.14, 6.4, 0.14), pink if x % 12 == 0 else cyan)
    _block(Vector3(0, 6.8, -8.4), Vector3(54, 0.14, 0.14), pink)
    _sign(Vector3(0, 6.1, -8.7), "VELVET TIDE", Color("ff4aa8"), 150)
    _sign(Vector3(0, 4.75, -8.7), "CLUB  •  LOUNGE  •  18+", Color("4ef0ff"), 52)
    # Entrance canopy, carpet and velvet ropes.
    _block(Vector3(0, 4.05, -10.6), Vector3(9, 0.25, 4.6), metal)
    _block(Vector3(0, 3.9, -12.9), Vector3(9, 0.08, 0.08), cyan)
    for x in [-4.2, 4.2]:
        _block(Vector3(x, 2.0, -12.7), Vector3(0.18, 4.0, 0.18), brass, true)
    _block(Vector3(0, 0.03, -12.5), Vector3(4.4, 0.03, 9), velvet)
    for side in [-1, 1]:
        for i in 4:
            _block(Vector3(side * 2.5, 0.55, -16 + i * 2.4), Vector3(0.1, 1.1, 0.1), brass)
            if i < 3:
                _block(Vector3(side * 2.5, 0.9, -14.8 + i * 2.4), Vector3(0.07, 0.07, 2.3), velvet)
    _npc("m01", Vector3(-3.6, 0, -9.6), 0.0, "m_idle_neutral_01")
    _npc("m02", Vector3(3.6, 0, -9.6), 0.0, "m_idle_neutral_01")
    _npc("f01", Vector3(-4.6, 0, -15.5), -1.3, "f_gestic_talk_relaxed_01")
    _npc("female", Vector3(-6.0, 0, -15.1), 1.6, "f_gestic_talk_relaxed_01", "black")
    _light(Vector3(0, 4.0, -12), Color("ff5aa6"), 14.0, 2.0)
    # Parking with bays, parked cars and a drive-in ramp over the kerb.
    _block(Vector3(0, 0.006, -20.5), Vector3(61, 0.012, 21), Models.pbr("asphalt", 6.0))
    for x in range(-28, 29, 4):
        if absi(x) > 5:
            _block(Vector3(x, 0.02, -22), Vector3(0.12, 0.012, 7), Models.material(Color("d8d6cc")))
    var paints: Array = [Color("a30f2d"), Color("101218"), Color("d9d9dc"), Color("17406e"), Color("8a6a2a")]
    var slots: Array = [-26, -18, -10, 14, 22]
    for i in slots.size():
        var spot := Node3D.new(); add_child(spot)
        spot.position = Vector3(slots[i], FLOOR, -22); spot.rotation.y = PI if i % 2 else 0.0
        Models.car(spot, paints[i], i % 3)
        var body := StaticBody3D.new(); spot.add_child(body)
        var shape := CollisionShape3D.new(); var bounds := BoxShape3D.new()
        bounds.size = Vector3(2.0, 1.4, 4.2); shape.shape = bounds; shape.position.y = 0.7
        body.add_child(shape)
    var angle: float = atan(0.3 / 2.0)
    for data in [[Vector3(0, -0.14, -32), Vector3(62, 0.3, 2.05), -angle], [Vector3(0, -0.14, 32), Vector3(62, 0.3, 2.05), angle]]:
        var ramp := Models.solid(self, data[0] + Vector3(0, FLOOR, 0), data[1], Models.pbr("sidewalk", 4.0), true)
        ramp.rotation.x = data[2]
        remove_child(ramp); people.add_child(ramp)

func _dance_floor() -> void:
    # Warm and cool ceiling strips keep the hall readable.
    for x in [-14.0, 14.0]:
        _block(Vector3(x, 6.9, 11), Vector3(0.12, 0.08, 36), _glow(Color("ff5aa6") if x < 0 else Color("5ac8ff"), 2.0))
        for z in [0.0, 18.0]:
            _light(Vector3(x, 5.2, z), Color("e7a0ff"), 15.0, 0.8)
    var colors: Array = [Color("ff2f92"), Color("7b35ff"), Color("21c8ff"), Color("ffb02e")]
    for color in colors:
        tiles.append(_glow(color, 1.0))
    for x in 8:
        for z in 7:
            _block(Vector3(-8.4 + x * 2.4, 0.06, 1.0 + z * 2.4), Vector3(2.25, 0.04, 2.25), tiles[(x + z * 3) % 4])
    # Stage, DJ booth, speaker stacks and truss.
    var dark := Models.material(Color("0e0d12"), 0.6)
    _block(Vector3(0, 0.3, 25), Vector3(20, 0.6, 9), dark, true)
    _block(Vector3(0, 0.62, 20.55), Vector3(20, 0.08, 0.08), _glow(Color("21e6ff"), 3.0))
    _block(Vector3(0, 1.15, 25), Vector3(4.2, 1.1, 1.2), Models.material(Color("1c1a24"), 0.8))
    _block(Vector3(0, 1.0, 24.35), Vector3(3.8, 0.12, 0.05), _glow(Color("ff2f92"), 3.0))
    for x in [-1.2, 0.0, 1.2]:
        _block(Vector3(x, 1.74, 25), Vector3(0.9, 0.08, 0.7), Models.material(Color("44454e"), 0.9))
    for side in [-1, 1]:
        for level in 3:
            _block(Vector3(side * 8.6, 1.2 + level * 1.15, 27.5), Vector3(1.8, 1.1, 1.3), dark)
            Models.cylinder(self, Vector3(side * 8.6, FLOOR + 1.2 + level * 1.15, 26.82), 0.42, 0.06, Color("2b2b33")).rotation.x = PI / 2
    _block(Vector3(0, 6.2, 8), Vector3(20, 0.18, 0.18), Models.material(Color("80848c"), 0.9))
    _sign(Vector3(0, 4.6, 29.4), "VELVET TIDE", Color("7d5cff"), 110)
    _npc("m01", Vector3(0, 0.6, 26.2), 0.0, "m_dancing_cool")
    _npc("female", Vector3(-6, 0.6, 23), 0.2, "f_dancing_cool", "red")
    _npc("female", Vector3(6, 0.6, 23), -0.2, "f_dancing_cool", "emerald")
    var floor_crowd: Array = [
        ["female", -6, 3, "f_dancing_neutral", "red"], ["f03", -3, 5, "f_dancing_cool", "emerald"],
        ["m02", -1.4, 5.6, "m_dancing_neutral", ""], ["f01", 3, 3.5, "f_dancing_cool", "black"],
        ["m01", 4.4, 4.6, "m_dancing_cool", ""], ["female", 6, 10, "f_dancing_neutral", "black"],
        ["f08", -5, 12, "f_dancing_neutral", "red"], ["f03", 1, 14, "f_cheer_01", "emerald"]]
    for i in floor_crowd.size():
        var d: Array = floor_crowd[i]
        _npc(d[0], Vector3(d[1], 0.08, d[2]), i * 2.2, d[3], d[4])
    for x in [-7.0, 0.0, 7.0]:
        var spot := SpotLight3D.new(); add_child(spot)
        spot.position = Vector3(x, 6.6, 8); spot.spot_range = 13.0; spot.spot_angle = 24.0
        spot.light_energy = 6.0; spot.light_color = colors[beams.size()]
        spot.rotation.x = -PI / 2
        beams.append(spot)
    _light(Vector3(0, 5, 22), Color("7b4dff"), 14.0, 1.8)
    _light(Vector3(0, 5, 3), Color("ff4aa8"), 14.0, 1.4)

func _bar_and_tables() -> void:
    var wood := Models.pbr("bark", 1.0, Color("7a4a30"))
    var marble := Models.pbr("plaster", 1.5, Color("ece7de"), 0.35)
    var brass := Models.material(Color("c79b4a"), 0.9)
    _block(Vector3(-20, 0.55, 8), Vector3(1.2, 1.1, 14), wood, true)
    _block(Vector3(-20, 1.14, 8), Vector3(1.6, 0.08, 14.4), marble)
    _block(Vector3(-19.35, 0.2, 8), Vector3(0.08, 0.08, 14), brass)
    _block(Vector3(-19.38, 0.95, 8), Vector3(0.05, 0.05, 14), _glow(Color("ffb02e"), 3.0))
    var glass: Array = [Color("2f8f5b"), Color("b4531f"), Color("2b5ea8"), Color("d8c58a"), Color("8a1f4d")]
    for shelf in 3:
        _block(Vector3(-25.9, 1.3 + shelf * 0.75, 8), Vector3(0.7, 0.07, 13), wood)
        for i in 30:
            Models.cylinder(self, Vector3(-25.8, FLOOR + 1.6 + shelf * 0.75, 2 + i * 0.41), 0.09, 0.5, glass[(i * 3 + shelf) % 5], 0.035).material_override = Models.material(glass[(i * 3 + shelf) % 5], 0.7)
    _block(Vector3(-26.2, 2.4, 8), Vector3(0.05, 2.6, 13), _glow(Color("7b35ff"), 0.6))
    for i in 7:
        var z: float = 2.5 + i * 1.8
        Models.cylinder(self, Vector3(-18.6, FLOOR + 0.4, z), 0.06, 0.8, Color("888888")).material_override = brass
        Models.cylinder(self, Vector3(-18.6, FLOOR + 0.83, z), 0.28, 0.1, Color("5b0d24"))
    _npc("m02", Vector3(-22.3, 0, 5), -PI / 2, "m_idle_neutral_01")
    _npc("f08", Vector3(-22.3, 0, 11), -PI / 2, "f_gestic_talk_relaxed_01", "black")
    _npc("female", Vector3(-18.4, 0, 6), PI / 2, "f_drink_drinking", "black")
    _npc("m01", Vector3(-18.4, 0, 12), PI / 2, "m_drink_drinking")
    for data in [Vector2(-18, -2), Vector2(-12, -3), Vector2(-20, 20), Vector2(-14, 24), Vector2(-13, 17)]:
        Models.cylinder(self, Vector3(data.x, FLOOR + 0.55, data.y), 0.07, 1.1, Color("888888")).material_override = brass
        Models.cylinder(self, Vector3(data.x, FLOOR + 1.12, data.y), 0.6, 0.05, Color.WHITE).material_override = marble
        Models.cylinder(self, Vector3(data.x, FLOOR + 1.25, data.y), 0.05, 0.22, Color.WHITE, 0.08).material_override = _glow(Color("ffd593"), 1.5)
    _npc("f01", Vector3(-12, 0, -2), 0.0, "f_drink_drinking", "red")
    _npc("m02", Vector3(-12, 0, -4.1), PI, "m_gestic_talk_relaxed_01")
    _npc("f03", Vector3(-13, 0, 18.1), 0.0, "f_gestic_talk_relaxed_01")
    _light(Vector3(-21, 3.4, 8), Color("ffb45a"), 12.0, 1.6)

func _sofa(pos: Vector3, turn: float, mat: Material) -> void:
    var root := Node3D.new(); add_child(root); root.position = pos + Vector3(0, FLOOR, 0); root.rotation.y = turn
    for part in [[Vector3(0, 0.28, 0), Vector3(3.4, 0.4, 1.1)], [Vector3(0, 0.75, 0.45), Vector3(3.4, 0.8, 0.25)], [Vector3(-1.75, 0.5, 0), Vector3(0.25, 0.75, 1.15)], [Vector3(1.75, 0.5, 0), Vector3(0.25, 0.75, 1.15)]]:
        var node := Models.solid(root, part[0], part[1], mat)
        root.remove_child(node); add_child(node); node.transform = root.transform * node.transform
    root.queue_free()

func _vip() -> void:
    # Raised VIP boxes on the right, reached by a ramp.
    var deck := Models.pbr("bark", 1.4, Color("5a3426"))
    var velvet := Models.material(Color("6d1030"))
    var gold := _glow(Color("ffb84a"), 2.0)
    _block(Vector3(19, 0.3, -0.5), Vector3(13, 0.6, 12), deck, true)
    var ramp := _block(Vector3(11.3, 0.21, -0.5), Vector3(2.5, 0.2, 4), deck, true)
    ramp.rotation.z = atan(0.6 / 2.4)
    remove_child(ramp); people.add_child(ramp)
    for z in [-4.5, 3.5]:
        _block(Vector3(12.55, 1.55, z), Vector3(0.08, 0.08, 4), gold)
        _block(Vector3(12.55, 1.1, z), Vector3(0.08, 0.95, 0.08), gold)
    vip_door = Models.solid(access_doors_root, Vector3(13.3, 1.4, -0.5), Vector3(0.18, 2.2, 2.8), Models.material(Color("17131b"), 0.8), true)
    _make_access_panel(self, Vector3(11.8, 1.45, -0.5), "VIP ACCESS")
    _sofa(Vector3(20, 0.6, 3.8), 0.0, velvet)
    _sofa(Vector3(20, 0.6, -4.8), PI, velvet)
    _sofa(Vector3(24.6, 0.6, -0.5), PI / 2, velvet)
    _block(Vector3(20, 1.0, -0.5), Vector3(2.0, 0.1, 1.2), Models.material(Color("111015"), 0.9))
    _sign(Vector3(19, 4.2, 5.4), "V I P", Color("ffcf6a"), 80)
    # Local VIP checkpoint staff and reserved guests.
    _npc("m02", Vector3(10.8, 0.6, -3.2), PI / 2, "m_idle_neutral_01", "black")
    _npc("m01", Vector3(16.2, 0.6, -1.0), PI / 2, "m_gestic_talk_relaxed_01", "black")
    _npc("f03", Vector3(22.0, 0.6, 1.0), -PI / 2, "f_gestic_talk_relaxed_01", "red")
    _npc("m02", Vector3(23.2, 0.6, -2.8), PI, "m_drink_drinking", "black")
    _npc("female", Vector3(17, 0.6, 1.5), 2.0, "f_dancing_cool", "red")
    _npc("m01", Vector3(19.5, 0.6, 2), 0.6, "m_drink_drinking")
    _npc("f01", Vector3(22, 0.6, -2), -1.2, "f_gestic_talk_relaxed_01")
    _light(Vector3(19, 3.8, -0.5), Color("ffa64a"), 10.0, 1.5)

func _private_rooms() -> void:
    var wall := Models.pbr("plaster", 3.0, Color("4a1f3c"))
    var velvet := Models.material(Color("3d0f4f"))
    var neon: Array = [Color("ff2f92"), Color("b13bff"), Color("21c8ff")]
    # Three lounges along the back-right wall, each with an open doorway facing the floor.
    for i in 3:
        var z: float = 10.0 + i * 6.6
        _block(Vector3(21, 1.75, z - 3.3), Vector3(12, 3.5, 0.2), wall, true)
        for side in [-1, 1]:
            _block(Vector3(15, 1.75, z + side * 2.2), Vector3(0.2, 3.5, 2.2), wall, true)
        _block(Vector3(15, 3.25, z), Vector3(0.2, 0.5, 2.2), wall)
        _block(Vector3(14.86, 2.95, z), Vector3(0.06, 0.06, 2.2), _glow(neon[i], 3.5))
        _block(Vector3(26.4, 2.6, z), Vector3(0.08, 0.1, 5.4), _glow(neon[i], 3.0))
        _sofa(Vector3(24.8, 0, z), PI / 2, velvet)
        var room_door := Models.solid(access_doors_root, Vector3(15.2, 1.4, z), Vector3(0.16, 2.2, 2.0), Models.material(Color("17131b"), 0.8), true)
        vip_room_doors.append(room_door)
        _make_access_panel(self, Vector3(14.2, 1.45, z), "PRIVATE LOUNGE")
        Models.cylinder(self, Vector3(21.4, FLOOR + 0.45, z + 1.7), 0.45, 0.06, Color("c79b4a"))
        _light(Vector3(20.5, 3.0, z), neon[i], 7.0, 1.6)
    _block(Vector3(21, 1.75, 26.5), Vector3(12, 3.5, 0.2), wall, true)
    _npc("female", Vector3(19.5, 0, 9.5), PI / 2, "f_dancing_cool", "black")
    _npc("m02", Vector3(23.2, 0, 11), PI / 2, "m_drink_drinking")
    _npc("f03", Vector3(20.5, 0, 15.8), 0.0, "f_gestic_talk_relaxed_01", "red")
    _npc("m01", Vector3(20.5, 0, 14.4), PI, "m_gestic_talk_relaxed_01")
    _npc("female", Vector3(19.5, 0, 23.2), PI / 2, "f_dancing_cool", "emerald")
    _npc("f08", Vector3(22.5, 0, 24.6), PI / 2, "f_cheer_01", "black")

func _hidden_entrance() -> void:
    # Street-level alley hardware is lifted back above the underground club shell.
    var street := Node3D.new()
    street.name = "HiddenAlleyEntrance"
    add_child(street)
    street.position.y = 7.5
    var concrete := Models.pbr("sidewalk", 2.0, Color("35383a"))
    var dark := Models.material(Color("17191d"), 0.8)
    var metal := Models.material(Color("292d31"), 0.55)
    Models.solid(street, Vector3(-30.2, 0.05, -5.2), Vector3(4.4, 0.18, 4.4), concrete, true)
    # Narrow stairwell descends from the camouflaged alley door to the club's west service opening.
    for i in 16:
        var step_y: float = -0.22 - i * 0.45
        var step_z: float = -4.35 + i * 0.82
        Models.solid(street, Vector3(-28.5, step_y, step_z), Vector3(3.0, 0.24, 0.88), concrete, true)
    Models.solid(street, Vector3(-30.15, -3.55, 1.9), Vector3(0.16, 7.2, 14.0), dark, true)
    Models.solid(street, Vector3(-26.85, -3.55, -0.5), Vector3(0.16, 7.2, 10.0), dark, true)
    Models.solid(street, Vector3(-28.5, -7.12, 8.0), Vector3(3.0, 0.18, 1.8), concrete, true)
    # Camouflaged surface door and a physical illuminated keypad.
    surface_door = Models.solid(street, Vector3(-28.5, 1.2, -5.2), Vector3(3.0, 2.35, 0.16), dark, true)
    surface_door.name = "DisguisedAlleyDoor"
    _make_access_panel(street, Vector3(-30.4, 1.45, -5.2), "SERVICE ACCESS")
    # The stairwell terminates at the club interior. The door is visual and is hidden on successful entry.
    entry_door = Models.solid(access_doors_root, Vector3(-26.72, 1.4, 3.4), Vector3(0.16, 2.2, 2.8), metal, true)
    entry_door.name = "UndergroundEntryDoor"

func _make_access_panel(parent: Node3D, pos: Vector3, caption: String) -> void:
    var panel := Node3D.new()
    parent.add_child(panel)
    panel.position = pos
    panel.rotation.y = PI / 2.0
    var casing := MeshInstance3D.new()
    var casing_mesh := BoxMesh.new()
    casing_mesh.size = Vector3(1.0, 1.45, 0.12)
    casing.mesh = casing_mesh
    casing.material_override = Models.material(Color("10161a"), 0.35)
    panel.add_child(casing)
    var screen := Label3D.new()
    panel.add_child(screen)
    screen.position = Vector3(0, 0.48, -0.075)
    screen.text = caption + "  /  ••••"
    screen.font_size = 24
    screen.pixel_size = 0.004
    screen.modulate = Color("76f5d1")
    screen.outline_size = 5
    screen.shaded = false
    for row in 3:
        for col in 3:
            var key := MeshInstance3D.new()
            var key_mesh := BoxMesh.new()
            key_mesh.size = Vector3(0.22, 0.18, 0.07)
            key.mesh = key_mesh
            key.position = Vector3(-0.29 + col * 0.29, 0.08 - row * 0.25, -0.105)
            key.material_override = Models.material(Color("33434a"), 0.3)
            panel.add_child(key)
            var digit := Label3D.new()
            digit.text = str(row * 3 + col + 1)
            digit.position = key.position + Vector3(0, 0, -0.045)
            digit.font_size = 26
            digit.pixel_size = 0.003
            digit.modulate = Color("8fffe0")
            digit.outline_size = 4
            digit.shaded = false
            panel.add_child(digit)
    var enter_key := MeshInstance3D.new()
    var enter_mesh := BoxMesh.new()
    enter_mesh.size = Vector3(0.58, 0.15, 0.07)
    enter_key.mesh = enter_mesh
    enter_key.position = Vector3(0, -0.62, -0.105)
    enter_key.material_override = Models.material(Color("4a8e75"), 0.25)
    panel.add_child(enter_key)
    var zero_label := Label3D.new()
    zero_label.text = "0 / ENTER"
    zero_label.position = Vector3(0, -0.62, -0.15)
    zero_label.font_size = 20
    zero_label.pixel_size = 0.003
    zero_label.modulate = Color("8fffe0")
    zero_label.shaded = false
    panel.add_child(zero_label)

func _toggle_access_door(door: MeshInstance3D, opened: bool) -> void:
    if not is_instance_valid(door):
        return
    door.visible = not opened
    for child in door.get_children():
        if child is StaticBody3D:
            child.collision_layer = 0 if opened else 1

func set_access_open(target: String, opened: bool) -> void:
    if target == "club":
        _toggle_access_door(entry_door, opened)
        _toggle_access_door(surface_door, opened)
    elif target == "vip":
        _toggle_access_door(vip_door, opened)
    elif target.begins_with("vip_room_"):
        var room_index: int = target.get_slice("_", 2).to_int()
        if room_index >= 0 and room_index < vip_room_doors.size():
            _toggle_access_door(vip_room_doors[room_index], opened)


func _sound() -> void:
    for data in [[Music.music(), Vector3(0, 3, 22), 70.0], [Music.ambience(), Vector3(-10, 2, 8), 40.0]]:
        if data[0] == null:
            continue
        var player := AudioStreamPlayer3D.new(); add_child(player)
        player.stream = data[0]; player.position = data[1]; player.max_distance = data[2]
        player.unit_size = 9.0; player.volume_db = -14.0
        speakers.append(player)
        player.play()

func set_sound(on: bool) -> void:
    for player in speakers:
        player.volume_db = -6.0 if on else -80.0

func _process(delta: float) -> void:
    var view := get_viewport().get_camera_3d()
    if view == null:
        return
    # Freeze the crowd and lights when the club is far away.
    var near: bool = view.global_position.distance_to(global_position) < 110.0
    for npc in crowd:
        npc.visible = near
        npc.animation.active = near
    if not near:
        return
    clock += delta
    var beat: float = fmod(clock * 124.0 / 60.0, 1.0)
    for i in tiles.size():
        var on: bool = int(clock * 124.0 / 60.0) % 4 == i
        tiles[i].emission_energy_multiplier = (1.8 - beat) if on else 0.35
    for i in beams.size():
        beams[i].rotation = Vector3(-PI / 2 + sin(clock * 1.3 + i * 2.1) * 0.55, 0, sin(clock * 0.9 + i) * 0.6)
        beams[i].light_color = Color.from_hsv(fmod(0.83 + i * 0.13 + floor(clock / 1.94) * 0.17, 1.0), 0.85, 1.0)
