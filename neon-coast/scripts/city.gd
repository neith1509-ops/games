extends Node3D
const Models = preload("res://scripts/models.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Club = preload("res://scripts/club.gd")
const Citizen = preload("res://scripts/npc_citizen.gd")
var club: Node3D
const SPACING: float = 80.0
const LIMIT: float = 280.0
var traffic_routes: Array = []
var modules: Array[Node3D] = []
var interior_entries: Array[Vector3] = []
var interior_rooms: Array[Node3D] = []
var interactables: Array[Dictionary] = []
var stream_elapsed: float = 0.0
var citizens: Array[Node3D] = []
const DAY_LENGTH_SECONDS: float = 900.0 # 15 real minutes for one 24-hour game day.
const GAME_MINUTES_PER_REAL_SECOND: float = 1440.0 / DAY_LENGTH_SECONDS
var world_minutes: float = 9.0 * 60.0
var world_hour: int = 9

func _ready() -> void:
    build()

func build() -> void:
    var rng := RandomNumberGenerator.new(); rng.seed = 2049
    # Leave a 64 m service void around the underground club instead of placing a solid ground slab over it.
    var grass := Models.pbr("grass",7.0)
    Models.solid(self,Vector3(-151,-0.5,0),Vector3(318,1,620),grass,true)
    Models.solid(self,Vector3(191,-0.5,0),Vector3(238,1,620),grass,true)
    Models.solid(self,Vector3(40,-0.5,-151),Vector3(64,1,318),grass,true)
    Models.solid(self,Vector3(40,-0.5,191),Vector3(64,1,238),grass,true)
    Models.solid(self,Vector3(-400,-1.2,0),Vector3(200,1,1000),water())
    Models.solid(self,Vector3(-292,-0.05,0),Vector3(36,0.12,580),Models.pbr("sand",5.0))
    # Roads are shared seams. Blocks are independent reusable modules.
    for i in range(-3,4):
        var p: float = i*SPACING
        Models.solid(self,Vector3(p,-0.04,0),Vector3(17,0.12,560),Models.pbr("asphalt",6.0))
        Models.solid(self,Vector3(0,-0.03,p),Vector3(560,0.12,17),Models.pbr("asphalt",6.0))
        # Zebra crossings at every junction.
        for j in range(-3,4):
            for stripe in range(-6,7,2):
                for side in [-11,11]:
                    Models.box(self,Vector3(p+stripe,0.032,j*SPACING+side),Vector3(0.7,0.012,3.2),Color("c9c8c0"))
                    Models.box(self,Vector3(j*SPACING+side,0.042,p+stripe),Vector3(3.2,0.012,0.7),Color("c9c8c0"))
        for mark in range(-27,28):
            var d: float = mark*10
            if fposmod(d+8,80)<16: continue
            Models.box(self,Vector3(p,0.04,d),Vector3(0.13,0.025,3.6),Color("d7c58b"))
            Models.box(self,Vector3(d,0.05,p),Vector3(3.6,0.025,0.13),Color("d7c58b"))
    for ix in range(-3,3):
        for iz in range(-3,3):
            var block := Node3D.new(); block.name = "Block_%s_%s" % [ix+3,iz+3]
            add_child(block); block.position = Vector3(ix*80+40,0,iz*80+40); modules.append(block)
            var has_club: bool = ix==0 and iz==0
            if not has_club:
                Models.solid(block,Vector3(0,0.12,0),Vector3(62,0.35,62),Models.pbr("sidewalk",4.0),true)
            if not has_club: furnish(block)
            var district: int = 0 if ix<0 else (2 if iz>0 else 1)
            if has_club:
                club = Club.new(); block.add_child(club)
            elif ix==-1 and iz==0:
                park(block)
            elif ix==-1 and iz==-1:
                market(block)
            elif ix==0 and iz==-1:
                business_site(block,"MERIDIAN EXECUTIVE","executive")
            elif ix==1 and iz==-1:
                business_site(block,"HAMBURGUERIA","burger")
            elif ix==-2 and iz==1:
                business_site(block,"SORVETERIA","icecream")
            elif ix==2 and iz==1:
                business_site(block,"FARMACIA","pharmacy")
            elif district==2:
                Models.building(block,Vector3(0,0.3,3),Vector3(40,9,35),Color("9c9180"),2)
                for c in range(4):
                    Models.solid(block,Vector3(-21+c*13,1.8,-23),Vector3(10,3,4),Models.pbr("metal",2.5,Color("6fa0ac") if c%2 else Color("d08466"),0.4),true)
            else:
                for x in [-16,16]:
                    for z in [-16,16]:
                        var h: float = rng.randf_range(6,12) if district==0 else rng.randf_range(18,47)
                        var color := Color("d0b498") if district==0 else Color("7f98a2")
                        color = color.darkened(rng.randf_range(0,0.2))
                        Models.building(block,Vector3(x,0.3,z),Vector3(rng.randf_range(16,24),h,rng.randf_range(16,24)),color,district)
            for edge in ([] if has_club else [-1,1]):
                Models.palm(block,Vector3(edge*27,0.3,-25),rng.randf_range(6,9))
            # Batch repeated windows/scenery and cull distant block visuals.
            Models.batch_static(block,250)
            if (ix+iz)%2==0: traffic_routes.append(Catalog.grid_route(ix*80,iz*80))
    for i in range(-12,13):
        Models.palm(self,Vector3(-264,0,i*21),8)
        Models.solid(self,Vector3(-275,0.5,i*21),Vector3(0.25,1,14),Models.pbr("plaster",3.0),true)
    # Collision boundaries keep the full drivable world above the ground plane.
    for x in [-282,282]: Models.box(self,Vector3(x,0.8,0),Vector3(1,1.6,564),Color("c4bca7"),true).material_override=Models.pbr("plaster",3.0,Color("c4bca7"))
    for z in [-282,282]: Models.box(self,Vector3(0,0.8,z),Vector3(564,1.6,1),Color("c4bca7"),true).material_override=Models.pbr("plaster",3.0,Color("c4bca7"))
    for i in range(12):
        var hill := Models.cylinder(self,Vector3(380+i*35,15,-370+i*52),90,100,Color("718b87"),0)
        hill.material_override=Models.pbr("grass",30.0,Color("8fa08a"))
        hill.rotation.z = 0.1
    make_sign(Vector3(-255,7,-80),"NEON COAST",Color("f8d39c"))
    make_sign(Vector3(105,12,-110),"MERIDIAN",Color("3dd3c6"))
    make_sign(Vector3(110,11,130),"PORT / 04",Color("f8d39c"))
     # Private parking shelter beside the first home. The vehicle is optional, not the starting state.
    Models.solid(self,Vector3(-120,0.12,63),Vector3(8.5,0.24,12.5),Models.pbr("asphalt",3.0),true)
    Models.solid(self,Vector3(-120,3.35,63),Vector3(8.8,0.3,12.8),Models.pbr("roof",3.0),true)
    for x in [-4.0,4.0]:
        for z in [57.0,69.0]: Models.solid(self,Vector3(-120+x,1.65,z),Vector3(0.3,3.3,0.3),Models.material(Color("353b3d"),0.55),true)
    Models.solid(self,Vector3(-120,1.65,69.0),Vector3(8.2,3.3,0.25),Models.pbr("facade_plaster",2.0,Color("b6aa95")),true)
    Models.batch_static(self)
    build_interiors()
    build_citizens()

func business_site(block: Node3D, title: String, style: String) -> void:
    var executive: bool = style == "executive"
    var height: float = 18.0 if executive else 7.2
    var width: float = 22.0 if executive else 19.0
    var depth: float = 18.0 if executive else 16.0
    var wall_color: Color = Color("7d8588") if executive else (Color("c58a54") if style == "burger" else (Color("9bc8d0") if style == "icecream" else Color("d9e0d8")))
    var wall := Models.pbr("facade_plaster",2.0,wall_color)
    var trim := Models.material(Color("29343a"),0.35)
    var glass := Models.material(Color("75a9b5"),0.12)
    Models.solid(block,Vector3(0,0.18,0),Vector3(width+2,0.3,depth+2),Models.pbr("sidewalk",2.0),true)
    Models.solid(block,Vector3(-width/2+0.35,height/2,0),Vector3(0.7,height,depth),wall,true)
    Models.solid(block,Vector3(width/2-0.35,height/2,0),Vector3(0.7,height,depth),wall,true)
    Models.solid(block,Vector3(0,height/2,depth/2-0.35),Vector3(width,height,0.7),wall,true)
    Models.solid(block,Vector3(-width*0.29,height/2,-depth/2+0.35),Vector3(width*0.42,height,0.7),wall,true)
    Models.solid(block,Vector3(width*0.29,height/2,-depth/2+0.35),Vector3(width*0.42,height,0.7),wall,true)
    Models.solid(block,Vector3(0,height-0.65,-depth/2+0.35),Vector3(width*0.16,1.3,0.7),wall,true)
    Models.solid(block,Vector3(0,height+0.18,0),Vector3(width+1,0.36,depth+1),Models.pbr("roof",2.0,Color("343a40")),true)
    for x in [-width*0.29,width*0.29]:
        Models.solid(block,Vector3(x,2.7,-depth/2-0.04),Vector3(width*0.36,2.7,0.08),glass)
        Models.solid(block,Vector3(x,4.08,-depth/2-0.09),Vector3(width*0.36,0.12,0.12),trim)
    Models.solid(block,Vector3(0,2.1,-depth/2-0.1),Vector3(3.2,4.2,0.16),trim)
    Models.solid(block,Vector3(0,2.0,-depth/2-0.2),Vector3(2.65,3.8,0.06),glass)
    var counter_color: Color = Color("5b4030") if style == "burger" else (Color("d5d2c8") if style == "pharmacy" else Color("76513e"))
    Models.solid(block,Vector3(0,0.72,-1.0),Vector3(7.0,1.1,1.1),Models.material(counter_color),true)
    if executive:
        for floor in range(1,4):
            for x in [-6.5,0.0,6.5]:
                Models.solid(block,Vector3(x,2.8+floor*3.7,-depth/2-0.06),Vector3(3.7,1.8,0.08),glass)
        Models.solid(block,Vector3(0,1.2,-depth/2-0.2),Vector3(14.0,0.3,0.35),trim)
    else:
        var awning_color: Color = Color("b7462e") if style == "burger" else (Color("e4a7c7") if style == "icecream" else Color("2b8b72"))
        Models.solid(block,Vector3(0,5.1,-depth/2-1.0),Vector3(width-1,0.45,2.0),Models.material(awning_color))
        for x in range(-8,9,2):
            Models.solid(block,Vector3(float(x),5.12,-depth/2-1.0),Vector3(0.12,0.48,2.02),Models.material(Color("f2e7d5")))
    var sign := Label3D.new()
    block.add_child(sign)
    sign.position=Vector3(0,height+1.15,-depth/2-0.6)
    sign.text=title
    sign.font_size=72 if executive else 62
    sign.pixel_size=0.018
    sign.modulate=Color("f5d9a2") if executive else Color("fff0d0")
    sign.outline_size=12
    sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    sign.visibility_range_end=220
    if executive:
        var club_hint := Label3D.new()
        block.add_child(club_hint)
        club_hint.position=Vector3(0,3.1,-depth/2-0.75)
        club_hint.text="PRIVATE CLUB ACCESS  •  80m SOUTH"
        club_hint.font_size=27
        club_hint.pixel_size=0.012
        club_hint.modulate=Color("e8c77f")
        club_hint.outline_size=8
        club_hint.billboard=BaseMaterial3D.BILLBOARD_ENABLED
        club_hint.visibility_range_end=180


    register_business_interior(block, title, style, width, depth)

func register_business_interior(block: Node3D, title: String, style: String, width: float, depth: float) -> void:
    # Commercial interiors are separate room nodes, activated only while the player is inside.
    var entrance: Vector3 = block.to_global(Vector3(0, 0, -depth * 0.5 - 0.2))
    var room := Node3D.new()
    room.name = "Interior_Business_" + title.to_lower().replace(" ", "_")
    add_child(room)
    room.global_position = block.to_global(Vector3(0, 0, -depth * 0.5 - 8.0))
    room.visible = false
    room.set_meta("interior_room", true)
    room.set_meta("entrance_position", entrance)
    room.set_meta("district_name", district(entrance))
    room.set_meta("business_name", title)
    room.set_meta("room_type", style)
    room.set_meta("locked", false)
    interior_entries.append(entrance)
    interior_rooms.append(room)

    var wall := Models.pbr("facade_plaster", 2.5, Color("c7c2b6"))
    var floor := Models.pbr("sidewalk", 3.0, Color("8b8174"))
    var trim := Models.material(Color("343a3c"), 0.45)
    var wood := Models.pbr("bark", 1.0, Color("8c6347"))
    Models.solid(room, Vector3(0, -0.12, 0), Vector3(14, 0.24, 16), floor, true)
    Models.solid(room, Vector3(-7, 1.9, 0), Vector3(0.22, 3.8, 16), wall, true)
    Models.solid(room, Vector3(7, 1.9, 0), Vector3(0.22, 3.8, 16), wall, true)
    Models.solid(room, Vector3(0, 1.9, -8), Vector3(14, 3.8, 0.22), wall, true)
    Models.solid(room, Vector3(-5.0, 1.9, 8), Vector3(4.0, 3.8, 0.22), wall, true)
    Models.solid(room, Vector3(5.0, 1.9, 8), Vector3(4.0, 3.8, 0.22), wall, true)
    Models.solid(room, Vector3(0, 3.8, 8), Vector3(6.0, 0.2, 0.22), wall, true)
    Models.solid(room, Vector3(0, 3.85, 0), Vector3(14, 0.2, 16), wall)

    # A real hinged entrance door, matching the opening in the room shell.
    var hinge := Node3D.new()
    hinge.name = "BusinessDoorHinge_" + title.to_lower().replace(" ", "_")
    add_child(hinge)
    hinge.global_position = entrance + Vector3(-0.625, 0, -0.02)
    var door := MeshInstance3D.new()
    var door_mesh := BoxMesh.new()
    door_mesh.size = Vector3(1.25, 2.12, 0.12)
    door.mesh = door_mesh
    door.material_override = trim
    door.position = Vector3(0.625, 1.12, 0)
    hinge.add_child(door)
    var door_body := StaticBody3D.new()
    var door_collision := CollisionShape3D.new()
    var door_shape := BoxShape3D.new()
    door_shape.size = door_mesh.size
    door_collision.shape = door_shape
    door_collision.position = door.position
    door_body.add_child(door_collision)
    hinge.add_child(door_body)
    room.set_meta("door_hinge", hinge)
    room.set_meta("door_open", false)

    # Interior furniture varies by business type rather than repeating a residential layout.
    Models.solid(room, Vector3(0, 0.72, -4.8), Vector3(8.0, 1.15, 1.0), wood, true)
    Models.solid(room, Vector3(0, 1.38, -4.8), Vector3(8.0, 0.12, 1.05), trim)
    for x in [-5.5, 5.5]:
        for z in [-5.5, -2.5, 1.0]:
            Models.solid(room, Vector3(x, 1.25, z), Vector3(1.0, 2.5, 0.55), wall, true)
            Models.solid(room, Vector3(x, 2.58, z), Vector3(1.08, 0.12, 0.62), wood)
    if style == "market":
        # Grocery aisles with walkable gaps, checkout and refrigerated display cases.
        for x in [-3.9, 0.0, 3.9]:
            Models.solid(room, Vector3(x, 1.05, -0.6), Vector3(0.48, 2.1, 5.4), wood, true)
            for y in [0.55, 1.15, 1.75]:
                Models.solid(room, Vector3(x, y, -0.6), Vector3(1.05, 0.08, 5.5), trim)
        for x in [-5.4, 5.4]:
            Models.solid(room, Vector3(x, 1.45, -3.0), Vector3(1.5, 2.9, 4.6), Models.material(Color("9cb8b5"), 0.18), true)
        Models.solid(room, Vector3(0, 0.8, 4.1), Vector3(5.8, 1.2, 0.9), Models.material(Color("5b4030")), true)
        Models.solid(room, Vector3(0, 1.45, 4.1), Vector3(5.9, 0.12, 0.95), trim)
    elif style == "executive":
        for x in [-3.8, 3.8]:
            Models.solid(room, Vector3(x, 0.82, 1.8), Vector3(2.4, 0.12, 1.4), wood, true)
            Models.solid(room, Vector3(x, 1.55, 1.8), Vector3(0.12, 1.35, 0.12), trim)
        Models.solid(room, Vector3(0, 2.0, -7.75), Vector3(13.2, 1.4, 0.08), Models.material(Color("45636a"), 0.25))
    elif style == "burger":
        for x in [-3.2, 0, 3.2]:
            Models.solid(room, Vector3(x, 0.48, 1.7), Vector3(1.25, 0.12, 1.25), wood, true)
            Models.solid(room, Vector3(x, 0.88, 1.05), Vector3(0.12, 0.8, 0.12), trim)
            Models.solid(room, Vector3(x, 0.88, 2.35), Vector3(0.12, 0.8, 0.12), trim)
    elif style == "icecream":
        Models.solid(room, Vector3(0, 1.45, -6.7), Vector3(4.8, 1.5, 0.55), Models.material(Color("d7a5c2")), true)
        for x in [-4.0, 4.0]:
            Models.cylinder(room, Vector3(x, 1.05, 2.0), 0.65, 1.8, Color("e9d8c9"), 0.08)
    elif style == "pharmacy":
        for x in [-3.8, 3.8]:
            for y in [1.0, 2.0, 3.0]:
                Models.solid(room, Vector3(x, y, -1.8), Vector3(1.4, 0.08, 5.0), wood)
        Models.solid(room, Vector3(0, 1.0, 0.8), Vector3(3.0, 1.5, 1.0), Models.material(Color("e5e8e2")), true)

    var sign := Label3D.new()
    add_child(sign)
    sign.position = entrance + Vector3(0, 2.65, -0.15)
    sign.text = title + "  /  OPEN"
    sign.font_size = 34
    sign.pixel_size = 0.012
    sign.modulate = Color("f1d5a8")
    sign.outline_size = 7

func market(block: Node3D) -> void:
    var wall := Models.pbr("facade_plaster",2.0,Color("d7c5a7"))
    var trim := Models.material(Color("342c2a"),0.65)
    var glass := Models.material(Color("6c9aa3"),0.18)
    Models.solid(block,Vector3(0,4.2,0),Vector3(18,8.4,15),wall,true)
    Models.solid(block,Vector3(0,8.5,0),Vector3(19,0.35,16),Models.pbr("roof",2.0,Color("3a2d3e")),true)
    # Split the front wall around a real doorway instead of sealing the entrance.
    for x in [-5.3,5.3]:
        Models.solid(block,Vector3(x,2.1,-7.65),Vector3(7.4,4.2,0.25),trim,true)
        Models.solid(block,Vector3(x,3.2,-7.82),Vector3(4.2,2.4,0.08),glass)
        Models.solid(block,Vector3(x,4.45,-7.9),Vector3(4.35,0.12,0.12),trim)
    Models.solid(block,Vector3(0,6.35,-7.65),Vector3(3.2,4.1,0.25),trim,true)
    Models.solid(block,Vector3(-1.25,2.1,-7.9),Vector3(0.12,4.2,0.18),trim)
    Models.solid(block,Vector3(1.25,2.1,-7.9),Vector3(0.12,4.2,0.18),trim)
    Models.solid(block,Vector3(0,5.0,-8.2),Vector3(17.5,0.35,1.4),Models.material(Color("8e365c")))
    var sign := Label3D.new(); block.add_child(sign); sign.position=Vector3(0,6.3,-8.3); sign.text="MERCADINHO"; sign.font_size=74; sign.pixel_size=0.02; sign.modulate=Color("ffe3a6"); sign.outline_size=12; sign.visibility_range_end=190
    Models.solid(block,Vector3(0,0.18,-11.0),Vector3(8,0.3,5),Models.pbr("sidewalk",2.0),true)
    register_business_interior(block,"MERCADINHO","market",18.0,15.0)

func furnish(block: Node3D) -> void:
    var iron := Models.material(Color("272d30"),0.7)
    var wood := Models.pbr("bark",1.0,Color("c79a6a"))
    var kerb := Models.pbr("sidewalk",2.0,Color("d8d5cc"))
    for side in [-1,1]:
        Models.solid(block,Vector3(0,0.2,side*31.1),Vector3(62.4,0.24,0.25),kerb)
        Models.solid(block,Vector3(side*31.1,0.2,0),Vector3(0.25,0.24,62.4),kerb)
        for x in [-18,0,18]:
            Models.streetlight(block,Vector3(x,0.3,side*30.0),0.0 if side>0 else PI)
            Models.streetlight(block,Vector3(side*30.0,0.3,x),side*PI/2)
        for x in [-9,9]:
            Models.tree(block,Vector3(x,0.3,side*28.5),5.2)
            Models.tree(block,Vector3(side*28.5,0.3,x),5.2)
            # Benches, bins and hydrants along the pavement.
            Models.solid(block,Vector3(x*1.5,0.78,side*28.8),Vector3(2.0,0.09,0.55),wood)
            Models.solid(block,Vector3(x*1.5,1.15,side*28.5),Vector3(2.0,0.45,0.07),wood)
            for leg in [-0.8,0.8]: Models.solid(block,Vector3(x*1.5+leg,0.52,side*28.8),Vector3(0.09,0.45,0.5),iron)
            Models.cylinder(block,Vector3(side*29.4,0.8,x*2.4),0.32,1.0,Color.WHITE,0.36).material_override=iron
            Models.cylinder(block,Vector3(x*2.4,0.65,side*29.6),0.19,0.7,Color("a23b2c"),0.14)

static func water() -> StandardMaterial3D:
    var mat := Models.pbr("sand",12.0,Color.WHITE).duplicate() as StandardMaterial3D
    mat.albedo_texture = null; mat.roughness_texture = null
    mat.albedo_color = Color("153f4a"); mat.roughness = 0.06; mat.metallic = 0.5
    mat.normal_scale = 0.5
    return mat

func park(block: Node3D) -> void:
    Models.box(block,Vector3(0,0.34,0),Vector3(54,0.15,54),Color("6b936f")).material_override=Models.pbr("grass",3.5)
    Models.cylinder(block,Vector3(0,0.7,0),7,0.8,Color("c5b9a3"))
    Models.cylinder(block,Vector3(0,1.15,0),6,0.12,Color("428f9b"))
    for x in [-20,20]:
        for z in [-20,20]: Models.palm(block,Vector3(x,0.4,z),9)
    for i in range(10):
        Models.tree(block,Vector3(cos(i*TAU/10)*16,0.35,sin(i*TAU/10)*16),5.5+(i%3))

func make_sign(pos: Vector3, text: String, color: Color) -> void:
    var label := Label3D.new(); add_child(label); label.position = pos
    label.text = text; label.font_size = 80; label.pixel_size = 0.016
    label.modulate = color; label.outline_size = 12; label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.visibility_range_end = 190

static func district(pos: Vector3) -> String:
    if pos.x < -195: return "SUNSET BEACH"
    if pos.x < 0: return "OLD QUARTER"
    if pos.z > 70: return "PORT MERIDIAN"
    return "DOWNTOWN"

static func on_road(pos: Vector3) -> bool:
    return absf(pos.x-roundf(pos.x/80)*80)<9 or absf(pos.z-roundf(pos.z/80)*80)<9

func build_interiors() -> void:
    var home_entries: Array[Dictionary] = [
        {"name":"Maya","occupation":"Shop assistant","workplace_name":"MARKET","workplace":Vector3(-40,0.2,-42.5),"district":"OLD QUARTER","position":Vector3(-52.0,0.0,-52.0),"locked":false},
        {"name":"Daniel","occupation":"Cashier","workplace_name":"MARKET","workplace":Vector3(-40,0.2,-42.5),"district":"OLD QUARTER","position":Vector3(-28.0,0.0,-50.0),"locked":true},
        {"name":"Lia","occupation":"Ice cream server","workplace_name":"ICECREAM","workplace":Vector3(-120,0.2,117.5),"district":"SUNSET BEACH","position":Vector3(-55.0,0.0,30.0),"locked":false},
        {"name":"Ravi","occupation":"Kitchen worker","workplace_name":"BURGER","workplace":Vector3(120,0.2,-42.5),"district":"SUNSET BEACH","position":Vector3(-28.0,0.0,30.0),"locked":true},
        {"name":"Noah","occupation":"Executive assistant","workplace_name":"EXECUTIVE","workplace":Vector3(40,0.2,-42.5),"district":"DOWNTOWN","position":Vector3(75.0,0.0,-48.0),"locked":false},
        {"name":"Asha","occupation":"Pharmacy assistant","workplace_name":"PHARMACY","workplace":Vector3(200,0.2,117.5),"district":"DOWNTOWN","position":Vector3(110.0,0.0,35.0),"locked":true},
        {"name":"Imran","occupation":"Market stock clerk","workplace_name":"MARKET","workplace":Vector3(-40,0.2,-42.5),"district":"PORT MERIDIAN","position":Vector3(125.0,0.0,105.0),"locked":false},
        {"name":"Sara","occupation":"Pharmacy technician","workplace_name":"PHARMACY","workplace":Vector3(200,0.2,117.5),"district":"PORT MERIDIAN","position":Vector3(175.0,0.0,55.0),"locked":true},
        {"name":"Elena","occupation":"Market cashier","workplace_name":"MARKET","workplace":Vector3(-40,0.2,-42.5),"district":"OLD QUARTER","position":Vector3(-52.0,0.0,12.0),"locked":false},
        {"name":"Mateo","occupation":"Restaurant cook","workplace_name":"BURGER","workplace":Vector3(120,0.2,-42.5),"district":"OLD QUARTER","position":Vector3(-18.0,0.0,12.0),"locked":true},
        {"name":"Priya","occupation":"Ice cream server","workplace_name":"ICECREAM","workplace":Vector3(-120,0.2,117.5),"district":"SUNSET BEACH","position":Vector3(-220.0,0.0,-52.0),"locked":false},
        {"name":"Lucas","occupation":"Restaurant server","workplace_name":"BURGER","workplace":Vector3(120,0.2,-42.5),"district":"SUNSET BEACH","position":Vector3(-180.0,0.0,35.0),"locked":true},
        {"name":"Amara","occupation":"Office administrator","workplace_name":"EXECUTIVE","workplace":Vector3(40,0.2,-42.5),"district":"DOWNTOWN","position":Vector3(28.0,0.0,-55.0),"locked":false},
        {"name":"Ethan","occupation":"Burger cook","workplace_name":"BURGER","workplace":Vector3(120,0.2,-42.5),"district":"DOWNTOWN","position":Vector3(105.0,0.0,-55.0),"locked":true},
        {"name":"Nora","occupation":"Pharmacy clerk","workplace_name":"PHARMACY","workplace":Vector3(200,0.2,117.5),"district":"PORT MERIDIAN","position":Vector3(205.0,0.0,105.0),"locked":false},
        {"name":"Andre","occupation":"Office security","workplace_name":"EXECUTIVE","workplace":Vector3(40,0.2,-42.5),"district":"PORT MERIDIAN","position":Vector3(150.0,0.0,175.0),"locked":true}
    ]
    for home_data in home_entries:
        var entry: Vector3 = home_data.position
        interior_entries.append(entry)
        var room := Node3D.new()
        room.name = "Interior_" + str(interior_entries.size())
        room.position = entry + Vector3(0, 0, -14)
        add_child(room)
        room.visible = false
        room.set_meta("interior_room", true)
        room.set_meta("entrance_position", entry)
        room.set_meta("district_name", home_data.district)
        room.set_meta("resident_name", home_data.name)
        room.set_meta("household_id", "HOME_" + str(home_data.name).to_upper())
        room.set_meta("locked", bool(home_data.locked))
        interior_rooms.append(room)
        # Visible front door and frame at each house entrance. The on-screen USE action opens it.
        var frame_mat := Models.material(Color("3c3028"), 0.1)
        var door_mat := Models.material(Color("76503a"), 0.05)
        Models.solid(self, entry + Vector3(-0.72,1.15,0), Vector3(0.14,2.3,0.28), frame_mat)
        Models.solid(self, entry + Vector3(0.72,1.15,0), Vector3(0.14,2.3,0.28), frame_mat)
        Models.solid(self, entry + Vector3(0,2.28,0), Vector3(1.55,0.14,0.28), frame_mat)
        # Hinged door with its own rotating collision body. The pivot sits at the left jamb.
        var door_hinge := Node3D.new()
        door_hinge.name = "DoorHinge_" + str(interior_rooms.size())
        add_child(door_hinge)
        door_hinge.position = entry + Vector3(-0.625, 0.0, -0.02)
        var door_mesh := MeshInstance3D.new()
        var door_box := BoxMesh.new(); door_box.size = Vector3(1.25, 2.12, 0.12)
        door_mesh.mesh = door_box; door_mesh.material_override = door_mat
        door_mesh.position = Vector3(0.625, 1.12, 0.0)
        door_hinge.add_child(door_mesh)
        var door_body := StaticBody3D.new(); door_body.collision_layer = 1; door_body.collision_mask = 0
        var door_collision := CollisionShape3D.new(); var door_shape := BoxShape3D.new()
        door_shape.size = Vector3(1.25, 2.12, 0.12); door_collision.shape = door_shape
        door_collision.position = Vector3(0.625, 1.12, 0.0)
        door_body.add_child(door_collision); door_hinge.add_child(door_body)
        room.set_meta("door_hinge", door_hinge)
        room.set_meta("door_open", false)
        var door_sign := Label3D.new(); add_child(door_sign)
        door_sign.position = entry + Vector3(0,2.75,0)
        door_sign.text = "HOME  /  LOCKED" if bool(home_data.locked) else "HOME  /  OPEN"; door_sign.font_size = 38; door_sign.pixel_size = 0.012
        door_sign.modulate = Color("f1d5a8"); door_sign.outline_size = 7
        var floor_mat := Models.pbr("bark", 2.5, Color("a7835f"))
        var wall_mat := Models.pbr("facade_plaster", 3.0, Color("d6c8b2"))
        var dark := Models.material(Color("343638"), 0.15)
        var iron := Models.material(Color("272d30"), 0.7)
        var wood := Models.pbr("bark", 1.0, Color("c79a6a"))
        Models.solid(room, Vector3(0,-0.12,0), Vector3(10,0.24,12), floor_mat, true)
        for x in [-5.0,5.0]:
            Models.solid(room, Vector3(x,1.55,0), Vector3(0.2,3.1,12), wall_mat, true)
        Models.solid(room, Vector3(0,1.55,-6), Vector3(10,3.1,0.2), wall_mat, true)
        Models.solid(room, Vector3(-2.9,1.55,6), Vector3(4.2,3.1,0.2), wall_mat, true)
        Models.solid(room, Vector3(3.9,1.55,6), Vector3(2.2,3.1,0.2), wall_mat, true)
        Models.solid(room, Vector3(0,3.15,0), Vector3(10,0.2,12), wall_mat)
        # Internal partition creates a separate bedroom with a walk-through opening.
        Models.solid(room, Vector3(0,1.55,-4.15), Vector3(0.16,3.1,3.7), wall_mat, true)
        Models.solid(room, Vector3(0,1.55,0.65), Vector3(0.16,3.1,2.3), wall_mat, true)
        Models.solid(room, Vector3(-2.7,0.55,-2.2), Vector3(3.6,0.7,1.1), Models.material(Color("52645d")), true)
        Models.solid(room, Vector3(-2.7,0.95,-2.65), Vector3(3.6,0.35,0.25), Models.material(Color("52645d")), true)
        Models.solid(room, Vector3(0.4,0.42,-0.2), Vector3(1.8,0.18,1.0), floor_mat)
        Models.solid(room, Vector3(3.8,1.15,-3.8), Vector3(0.12,1.4,2.2), dark)
        Models.solid(room, Vector3(3.65,1.1,-3.8), Vector3(0.08,0.85,1.5), Models.material(Color("18262b"),0.3))
        Models.solid(room, Vector3(-3.7,1.0,1.2), Vector3(1.3,1.8,0.7), Models.pbr("bark",1.0), true)
        Models.cylinder(room, Vector3(2.8,1.9,1.8), 0.08, 2.8, Color("6b6256"))
        Models.cylinder(room, Vector3(2.8,3.25,1.8), 0.42, 0.3, Color("e6c995"))
        # Living area: rug, media cabinet, TV, dining table and chairs.
        Models.solid(room, Vector3(-0.2,0.025,1.1), Vector3(4.8,0.04,3.4), Models.material(Color("7c5b49")))
        Models.solid(room, Vector3(-4.05,0.48,-1.0), Vector3(1.0,0.8,2.6), Models.pbr("bark",1.0,Color("76513a")))
        Models.solid(room, Vector3(-4.05,1.12,-1.0), Vector3(0.12,0.55,1.8), dark)
        Models.solid(room, Vector3(1.2,0.85,3.1), Vector3(2.2,0.12,1.1), wood, true)
        for x in [0.35,2.05]:
            for z in [2.55,3.65]: Models.solid(room, Vector3(x,0.42,z), Vector3(0.12,0.8,0.12), iron)
        for x in [-1.1,3.4]:
            Models.solid(room, Vector3(x,0.55,3.0), Vector3(0.48,0.1,0.48), wood)
            Models.solid(room, Vector3(x,0.9,3.22), Vector3(0.45,0.65,0.08), wood)
        # Bedroom: bed frame, mattress, pillows and bedside cabinet.
        Models.solid(room, Vector3(3.45,0.35,-1.5), Vector3(2.5,0.35,3.6), iron, true)
        Models.solid(room, Vector3(3.45,0.62,-1.5), Vector3(2.55,0.25,3.65), Models.material(Color("d7d0c0")), true)
        Models.solid(room, Vector3(3.45,0.79,-2.85), Vector3(2.2,0.16,0.55), Models.material(Color("eee7d8")))
        Models.solid(room, Vector3(1.8,0.45,-3.7), Vector3(0.8,0.9,0.8), wood)
        Models.solid(room, Vector3(1.8,0.95,-3.7), Vector3(0.55,0.08,0.55), Models.material(Color("9d7654")))
        # Kitchen counters and overhead cabinets.
        Models.solid(room, Vector3(-2.6,0.72,4.7), Vector3(3.6,1.2,0.75), Models.material(Color("8b8a80")), true)
        Models.solid(room, Vector3(-2.6,1.65,4.65), Vector3(3.6,0.65,0.5), Models.material(Color("b7a48a")), true)
        Models.solid(room, Vector3(-3.2,1.35,4.25), Vector3(0.75,0.08,0.65), dark)
        # Compact bathroom corner with toilet, cistern, sink and mirror.
        Models.solid(room, Vector3(-3.55,0.28,-4.75), Vector3(0.9,0.28,1.15), Models.material(Color("e4e1d8")), true)
        Models.solid(room, Vector3(-3.55,0.72,-5.05), Vector3(0.82,0.62,0.78), Models.material(Color("f0eee7")))
        Models.solid(room, Vector3(-4.35,0.88,-3.85), Vector3(0.95,0.12,0.62), Models.material(Color("d9dedb"),0.15))
        Models.solid(room, Vector3(-4.35,1.45,-4.05), Vector3(0.72,0.9,0.08), Models.material(Color("78969a"),0.45))
        interactables.append({"room":room,"position":Vector3(-4.05,0.0,-0.9),"action":"sofa"})
        interactables.append({"room":room,"position":Vector3(3.45,0.0,-1.5),"action":"bed"})
        interactables.append({"room":room,"position":Vector3(-3.55,0.0,-4.45),"action":"bathroom"})


func build_citizens() -> void:
    var residents: Array[Dictionary] = [
        {"name":"Maya","avatar":"f01","district":"OLD QUARTER","occupation":"Shop assistant","workplace_name":"MARKET","workplace":Vector3(-40,0.2,-42.5),"route":[Vector3(-52,0.2,-52),Vector3(-40,0.2,-52),Vector3(-40,0.2,-46),Vector3(-52,0.2,-46)]},
        {"name":"Daniel","avatar":"m01","district":"OLD QUARTER","occupation":"Cashier","workplace_name":"MARKET","workplace":Vector3(-40,0.2,-42.5),"route":[Vector3(-28,0.2,-50),Vector3(-40,0.2,-50),Vector3(-40,0.2,-46),Vector3(-28,0.2,-46)]},
        {"name":"Lia","avatar":"f03","district":"SUNSET BEACH","occupation":"Ice cream server","workplace_name":"ICECREAM","workplace":Vector3(-120,0.2,117.5),"route":[Vector3(-55,0.2,30),Vector3(-40,0.2,30),Vector3(-40,0.2,40),Vector3(-55,0.2,40)]},
        {"name":"Ravi","avatar":"m02","district":"SUNSET BEACH","occupation":"Kitchen worker","workplace_name":"BURGER","workplace":Vector3(120,0.2,-42.5),"route":[Vector3(-28,0.2,30),Vector3(-40,0.2,30),Vector3(-40,0.2,40),Vector3(-28,0.2,40)]},
        {"name":"Noah","avatar":"m01","district":"DOWNTOWN","occupation":"Executive assistant","workplace_name":"EXECUTIVE","workplace":Vector3(40,0.2,-42.5),"route":[Vector3(75,0.2,-48),Vector3(84,0.2,-48),Vector3(84,0.2,-38),Vector3(75,0.2,-38)]},
        {"name":"Asha","avatar":"f01","district":"DOWNTOWN","occupation":"Pharmacy assistant","workplace_name":"PHARMACY","workplace":Vector3(200,0.2,117.5),"route":[Vector3(110,0.2,35),Vector3(120,0.2,35),Vector3(120,0.2,45),Vector3(110,0.2,45)]},
        {"name":"Imran","avatar":"m02","district":"PORT MERIDIAN","occupation":"Market stock clerk","workplace_name":"MARKET","workplace":Vector3(-40,0.2,-42.5),"route":[Vector3(125,0.2,105),Vector3(135,0.2,105),Vector3(135,0.2,115),Vector3(125,0.2,115)]},
        {"name":"Sara","avatar":"f03","district":"PORT MERIDIAN","occupation":"Pharmacy technician","workplace_name":"PHARMACY","workplace":Vector3(200,0.2,117.5),"route":[Vector3(175,0.2,55),Vector3(185,0.2,55),Vector3(185,0.2,65),Vector3(175,0.2,65)]},
        {"name":"Elena","avatar":"f01","district":"OLD QUARTER","speed":1.15,"dialogue":["I know most shopkeepers around here.","The bakery opens early. I stop there on my way to work.","This street is quieter in the afternoon."],"occupation":"Market cashier","workplace_name":"MARKET","workplace":Vector3(-40,0.2,-42.5),"route":[Vector3(-52,0.2,12),Vector3(-38,0.2,12),Vector3(-38,0.2,22),Vector3(-52,0.2,22)]},
        {"name":"Mateo","avatar":"m02","district":"OLD QUARTER","speed":1.55,"dialogue":["I take the long route when the weather is good.","Have you noticed the old buildings around the square?","I'm meeting a friend nearby."],"occupation":"Restaurant cook","workplace_name":"BURGER","workplace":Vector3(120,0.2,-42.5),"route":[Vector3(-18,0.2,12),Vector3(-8,0.2,12),Vector3(-8,0.2,22),Vector3(-18,0.2,22)]},
        {"name":"Priya","avatar":"f03","district":"SUNSET BEACH","speed":1.25,"dialogue":["The waterfront is my favourite place to unwind.","I usually come out for a walk before sunset.","The breeze is lovely today."],"occupation":"Ice cream server","workplace_name":"ICECREAM","workplace":Vector3(-120,0.2,117.5),"route":[Vector3(-220,0.2,-52),Vector3(-205,0.2,-52),Vector3(-205,0.2,-40),Vector3(-220,0.2,-40)]},
        {"name":"Lucas","avatar":"m01","district":"SUNSET BEACH","speed":1.7,"dialogue":["I jog around these blocks most mornings.","The beach road gets busy later in the day.","I'm just getting some fresh air."],"occupation":"Restaurant server","workplace_name":"BURGER","workplace":Vector3(120,0.2,-42.5),"route":[Vector3(-180,0.2,35),Vector3(-165,0.2,35),Vector3(-165,0.2,48),Vector3(-180,0.2,48)]},
        {"name":"Amara","avatar":"f01","district":"DOWNTOWN","speed":1.2,"dialogue":["I work nearby, so I know this area well.","There are always new faces downtown.","I'm on my lunch break."],"occupation":"Office administrator","workplace_name":"EXECUTIVE","workplace":Vector3(40,0.2,-42.5),"route":[Vector3(28,0.2,-55),Vector3(42,0.2,-55),Vector3(42,0.2,-43),Vector3(28,0.2,-43)]},
        {"name":"Ethan","avatar":"m02","district":"DOWNTOWN","speed":1.6,"dialogue":["Traffic is getting heavier around here.","I like walking instead of driving when I can.","The shops stay busy well into the evening."],"occupation":"Burger cook","workplace_name":"BURGER","workplace":Vector3(120,0.2,-42.5),"route":[Vector3(105,0.2,-55),Vector3(120,0.2,-55),Vector3(120,0.2,-43),Vector3(105,0.2,-43)]},
        {"name":"Nora","avatar":"f03","district":"PORT MERIDIAN","speed":1.3,"dialogue":["The port has a different rhythm every day.","I come here to watch the boats come in.","Deliveries have kept everyone busy today."],"occupation":"Pharmacy clerk","workplace_name":"PHARMACY","workplace":Vector3(200,0.2,117.5),"route":[Vector3(205,0.2,105),Vector3(218,0.2,105),Vector3(218,0.2,118),Vector3(205,0.2,118)]},
        {"name":"Andre","avatar":"m01","district":"PORT MERIDIAN","speed":1.75,"dialogue":["I start work early near the docks.","The port road is quieter before noon.","I'm heading back toward the warehouses."],"occupation":"Office security","workplace_name":"EXECUTIVE","workplace":Vector3(40,0.2,-42.5),"route":[Vector3(150,0.2,175),Vector3(165,0.2,175),Vector3(165,0.2,188),Vector3(150,0.2,188)]}
    ]
    for data in residents:
        var citizen = Citizen.new()
        citizen.resident_name = data.name
        citizen.avatar_id = data.avatar
        citizen.district_name = data.district
        citizen.route.assign(data.route)
        citizen.household_id = "HOME_" + str(data.name).to_upper()
        citizen.home_room = null
        for room in interior_rooms:
            if room.get_meta("household_id", "") == citizen.household_id:
                citizen.home_room = room
                citizen.home_entry_position = room.get_meta("entrance_position") + Vector3(0, 0, 2.0)
                citizen.home_position = room.global_position + Vector3(3.45, 0.2, -1.5)
                break
        if citizen.home_room == null:
            citizen.home_position = data.route[0]
            citizen.home_entry_position = data.route[0]
        citizen.occupation = str(data.get("occupation", "Shop worker" if data.district == "OLD QUARTER" else ("Dock worker" if data.district == "PORT MERIDIAN" else ("Service worker" if data.district == "DOWNTOWN" else "Local resident"))))
        citizen.workplace_position = data.get("workplace", Vector3.ZERO)
        citizen.workplace_name = str(data.get("workplace_name", ""))
        var resident_index: int = citizens.size()
        citizen.sleep_start_hour = 21 if resident_index % 3 == 0 else (23 if resident_index % 3 == 1 else 22)
        citizen.wake_hour = 5 if resident_index % 3 == 0 else (7 if resident_index % 3 == 1 else 6)
        if data.has("speed"):
            citizen.walk_speed = data.speed
        if data.has("dialogue"):
            citizen.conversation.assign(data.dialogue)
        add_child(citizen)
        citizen.global_position = data.route[0]
        citizen.set_world_hour(world_hour)
        citizens.append(citizen)

func _process(delta: float) -> void:
    # One authoritative city clock: 24 in-game hours pass in exactly 15 real minutes.
    world_minutes = fposmod(world_minutes + delta * GAME_MINUTES_PER_REAL_SECOND, 1440.0)
    var updated_hour: int = floori(world_minutes / 60.0)
    if updated_hour != world_hour:
        world_hour = updated_hour
        for citizen in citizens:
            if is_instance_valid(citizen):
                citizen.set_world_hour(world_hour)
    # Nearby residents occasionally pause to acknowledge one another.
    if Engine.get_process_frames() % 90 == 0:
        for i in citizens.size():
            var resident = citizens[i]
            if not is_instance_valid(resident) or not resident.active:
                continue
            for j in range(i + 1, citizens.size()):
                var other = citizens[j]
                if is_instance_valid(other) and other.active and resident.try_socialize(other):
                    break

func update_streaming(center: Vector3) -> void:
    stream_elapsed += get_process_delta_time()
    var mobile_device: bool = OS.has_feature("mobile")
    if stream_elapsed < (0.6 if mobile_device else 0.35):
        return
    stream_elapsed = 0.0
    for block in modules:
        var distance: float = Vector2(block.global_position.x-center.x, block.global_position.z-center.z).length()
        block.visible = distance < (165.0 if mobile_device else 235.0)
    for citizen in citizens:
        if not is_instance_valid(citizen):
            continue
        var resident_distance: float = Vector2(citizen.global_position.x-center.x, citizen.global_position.z-center.z).length()
        # Hysteresis prevents residents flickering at the streaming boundary.
        var enter_radius: float = 115.0 if mobile_device else 165.0
        var exit_radius: float = 135.0 if mobile_device else 190.0
        var should_be_active: bool = resident_distance < (exit_radius if citizen.active else enter_radius)
        citizen.set_active(should_be_active)
