extends RefCounted
## Modular geometry with PBR materials; vehicle model: assets/vehicle (see THIRD_PARTY_NOTICES).
const CAR_SCENE = preload("res://assets/vehicle/car_concept.glb")
static var materials: Dictionary = {}

static func material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
    var key: String = color.to_html() + str(metallic)
    if materials.has(key):
        return materials[key]
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color; mat.metallic = metallic
    mat.roughness = 0.3 if metallic > 0 else 0.85
    materials[key] = mat
    return mat

static func pbr(name: String, tile: float, tint: Color = Color.WHITE, metallic: float = 0.0) -> StandardMaterial3D:
    var key: String = "pbr:%s:%s:%s" % [name, tile, tint.to_html()]
    if materials.has(key):
        return materials[key]
    var base: String = "res://assets/textures/" + name
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint; mat.albedo_texture = load(base + "_albedo.jpg")
    mat.normal_enabled = true; mat.normal_texture = load(base + "_normal.png")
    mat.roughness_texture = load(base + "_rough.jpg"); mat.metallic = metallic
    mat.uv1_triplanar = true; mat.uv1_world_triplanar = true
    mat.uv1_scale = Vector3.ONE / tile
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    materials[key] = mat
    return mat

static func foliage(name: String) -> StandardMaterial3D:
    if materials.has(name):
        return materials[name]
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = load("res://assets/textures/%s.png" % name)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
    mat.alpha_scissor_threshold = 0.4
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.roughness = 0.75
    mat.backlight_enabled = true; mat.backlight = Color(0.3, 0.38, 0.15)
    materials[name] = mat
    return mat

static func solid(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, collision: bool = false) -> MeshInstance3D:
    var node := box(parent, pos, size, Color.WHITE, collision)
    node.material_override = mat
    return node

static func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collision: bool = false, metallic: float = 0.0) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var shape := BoxMesh.new(); shape.size = size
    node.mesh = shape; node.material_override = material(color,metallic)
    parent.add_child(node); node.position = pos
    if collision:
        var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0
        var collider := CollisionShape3D.new(); var bounds := BoxShape3D.new(); bounds.size = size
        collider.shape = bounds; body.add_child(collider); node.add_child(body)
    return node

static func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, top: float = -1) -> MeshInstance3D:
    var node := MeshInstance3D.new(); var shape := CylinderMesh.new()
    shape.bottom_radius = radius; shape.top_radius = radius if top < 0 else top
    shape.height = height; shape.radial_segments = 24; shape.rings = 1
    node.mesh = shape; node.material_override = material(color)
    parent.add_child(node); node.position = pos
    return node

static func car(parent: Node3D, color: Color, variant: int = 0) -> Dictionary:
    var root := Node3D.new(); parent.add_child(root)
    var holder := Node3D.new(); root.add_child(holder)
    var body: Node3D = CAR_SCENE.instantiate(); holder.add_child(body)
    # Model nose points +Z once imported; the game drives toward -Z.
    holder.rotation.y = PI
    var proportions: Vector3 = [Vector3(0.93, 0.95, 0.93), Vector3(0.95, 0.95, 0.99), Vector3(0.95, 0.89, 0.95)][variant]
    holder.scale = proportions
    for mesh in body.find_children("*", "MeshInstance3D", true, false):
        for i in mesh.mesh.get_surface_count():
            var source: Material = mesh.get_active_material(i)
            if source != null:
                mesh.set_surface_override_material(i, car_material(source, color))
        if String(mesh.name).contains("Emblem"):
            mesh.visible = false
    # Centre the body on the physics box and put the tyres on the ground.
    var found: Array = []
    var wheel_bounds := AABB()
    var has_wheel_bounds := false
    for wheel_name in ["WheelFrontL", "WheelFrontR", "WheelRearL", "WheelRearR"]:
        var wheel: Node3D = body.find_child(wheel_name, true, false)
        found.append(wheel)
        if wheel == null:
            continue
        for part in wheel.find_children("*", "MeshInstance3D", true, false):
            if part.mesh == null:
                continue
            var part_transform: Transform3D = relative_transform(root, part)
            var bounds: AABB = part.get_aabb()
            for corner_index in 8:
                var corner := bounds.position
                corner.x += bounds.size.x if (corner_index & 1) != 0 else 0.0
                corner.y += bounds.size.y if (corner_index & 2) != 0 else 0.0
                corner.z += bounds.size.z if (corner_index & 4) != 0 else 0.0
                var point: Vector3 = part_transform * corner
                if not has_wheel_bounds:
                    wheel_bounds = AABB(point, Vector3.ZERO)
                    has_wheel_bounds = true
                else:
                    wheel_bounds = wheel_bounds.expand(point)
    # Align the lowest tyre point with the chassis origin instead of using a guessed offset.
    if has_wheel_bounds:
        var wheel_centre: Vector3 = wheel_bounds.get_center()
        holder.position = Vector3(-wheel_centre.x, -wheel_bounds.position.y + 0.015, -wheel_centre.z)
    var wheels: Array = []
    for wheel in found:
        if wheel == null:
            continue
        var placed: Transform3D = relative_transform(root, wheel)
        # Imported wheel pivots are not guaranteed to sit at tyre centre.
        # Calculate the combined mesh bounds so the pivot spins around the tyre itself.
        var wheel_local_bounds := AABB()
        var has_bounds := false
        for part in wheel.find_children("*", "MeshInstance3D", true, false):
            if part.mesh == null: continue
            var part_transform: Transform3D = relative_transform(wheel, part)
            var bounds: AABB = part.get_aabb()
            for corner_index in 8:
                var corner := bounds.position
                corner.x += bounds.size.x if (corner_index & 1) != 0 else 0.0
                corner.y += bounds.size.y if (corner_index & 2) != 0 else 0.0
                corner.z += bounds.size.z if (corner_index & 4) != 0 else 0.0
                var point: Vector3 = part_transform * corner
                if not has_bounds:
                    wheel_local_bounds = AABB(point, Vector3.ZERO)
                    has_bounds = true
                else:
                    wheel_local_bounds = wheel_local_bounds.expand(point)
        var local_center: Vector3 = wheel_local_bounds.get_center() if has_bounds else Vector3.ZERO
        var pivot := Node3D.new(); root.add_child(pivot); pivot.position = placed * local_center
        var spin := Node3D.new(); pivot.add_child(spin)
        wheel.get_parent().remove_child(wheel); wheel.owner = null; spin.add_child(wheel)
        wheel.transform = Transform3D(placed.basis, -local_center)
        for pad in wheel.find_children("*BrakePad", "MeshInstance3D", true, false):
            var fixed: Transform3D = wheel.transform * pad.transform
            pad.get_parent().remove_child(pad); pad.owner = null; pivot.add_child(pad)
            pad.transform = fixed; pad.set_meta("fixed", true)
        wheels.append(pivot)
    return {"root":root,"wheels":wheels}

static func relative_transform(ancestor: Node3D, node: Node3D) -> Transform3D:
    var result: Transform3D = node.transform
    var current: Node = node.get_parent()
    while current != ancestor:
        result = current.transform * result
        current = current.get_parent()
    return result

static func car_material(source: Material, color: Color) -> Material:
    var label: String = source.resource_name
    var paint: bool = label.begins_with("Paint")
    var key: String = "car:%s:%s" % [source.get_instance_id(), color.to_html() if paint else ""]
    if materials.has(key):
        return materials[key]
    var mat := source.duplicate() as StandardMaterial3D
    if paint:
        mat.albedo_color = color if label.begins_with("Paint 1") else color.darkened(0.75)
        mat.metallic = 0.65; mat.roughness = 0.28
        mat.clearcoat_enabled = true; mat.clearcoat = 1.0; mat.clearcoat_roughness = 0.04
    elif label == "Glass":
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color = Color(0.08, 0.12, 0.14, 0.38)
        mat.metallic = 0.4; mat.roughness = 0.02
    elif label == "License":
        mat.albedo_texture = null; mat.albedo_color = Color("d9d6cc")
    materials[key] = mat
    return mat

static func leaf_mesh(sections: Array) -> ArrayMesh:
    # sections: [left, right, v] rows forming a textured, curved ribbon.
    var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in sections.size() - 1:
        var a: Array = sections[i]; var b: Array = sections[i + 1]
        for v in [[a[0],Vector2(0,a[2])],[b[0],Vector2(0,b[2])],[b[1],Vector2(1,b[2])],[a[0],Vector2(0,a[2])],[b[1],Vector2(1,b[2])],[a[1],Vector2(1,a[2])]]:
            st.set_uv(v[1]); st.add_vertex(v[0])
    st.generate_normals(); st.generate_tangents()
    return st.commit()

static var shapes: Dictionary = {}

static func place(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, turn: float = 0.0, size: float = 1.0) -> MeshInstance3D:
    var node := MeshInstance3D.new(); node.mesh = mesh; node.material_override = mat
    parent.add_child(node)
    node.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), pos)
    return node

static func frond() -> ArrayMesh:
    if not shapes.has("frond"):
        var rows: Array = []
        for i in 9:
            var t: float = i / 8.0
            var z: float = t * 4.6
            var y: float = sin(t * 2.3) * 1.3 - t * t * 1.5
            rows.append([Vector3(-0.85, y - 0.25, z), Vector3(0.85, y - 0.25, z), 1.0 - t])
        shapes["frond"] = leaf_mesh(rows)
    return shapes["frond"]

static func palm(parent: Node3D, pos: Vector3, height: float) -> void:
    var bark := pbr("bark", 1.2)
    var lean: float = fmod(absf(pos.x * 0.37 + pos.z * 0.61), 1.0) - 0.5
    var tip := pos
    for i in 6:
        var t: float = (i + 1) / 6.0
        var next := pos + Vector3(lean * t * t * 1.4, height * t, 0)
        var segment := cylinder(parent, (tip + next) / 2, 0.29 - t * 0.1, height / 6.0 + 0.04, Color.WHITE, 0.3 - t * 0.12)
        segment.material_override = bark
        segment.rotation.z = -atan2(next.x - tip.x, next.y - tip.y)
        tip = next
    for i in 11:
        var leaf := place(parent, frond(), tip, foliage("frond"), i * TAU / 11.0 + lean)
        leaf.rotate_object_local(Vector3.RIGHT, -0.35 if i % 2 == 0 else 0.12)

static func tree(parent: Node3D, pos: Vector3, height: float) -> void:
    if not shapes.has("card"):
        shapes["card"] = leaf_mesh([[Vector3(-1.3,-1.3,0), Vector3(1.3,-1.3,0), 1.0], [Vector3(-1.3,1.3,0), Vector3(1.3,1.3,0), 0.0]])
    var trunk_position := pos + Vector3(0, height * 0.3, 0)
    var trunk := cylinder(parent, trunk_position, 0.26, height * 0.6, Color.WHITE, 0.14)
    trunk.material_override = pbr("bark", 1.2)
    # One stable trunk collider per tree. Leaf cards remain visual-only, so
    # branches cannot snag the player or create dozens of tiny physics contacts.
    var trunk_body := StaticBody3D.new()
    trunk_body.name = "TreeTrunkCollision"
    trunk_body.collision_layer = 1
    trunk_body.collision_mask = 0
    parent.add_child(trunk_body)
    trunk_body.position = trunk_position
    var trunk_shape := CollisionShape3D.new()
    var trunk_cylinder := CylinderShape3D.new()
    trunk_cylinder.radius = 0.24
    trunk_cylinder.height = height * 0.62
    trunk_shape.shape = trunk_cylinder
    trunk_body.add_child(trunk_shape)
    var rng := RandomNumberGenerator.new(); rng.seed = int(absf(pos.x * 73 + pos.z * 31)) + 7
    for i in 26:
        var offset := Vector3(rng.randf_range(-1,1), rng.randf_range(-0.7,0.9), rng.randf_range(-1,1)).limit_length(1.2)
        var card := place(parent, shapes["card"], pos + Vector3(0, height * 0.75, 0) + offset * height * 0.27, foliage("leaves"), rng.randf() * TAU)
        card.rotate_object_local(Vector3.RIGHT, rng.randf_range(-1.1, 1.1))

static func streetlight(parent: Node3D, pos: Vector3, turn: float) -> void:
    var iron := material(Color("2b3034"), 0.7)
    cylinder(parent, pos + Vector3(0, 3, 0), 0.13, 6, Color.WHITE, 0.08).material_override = iron
    var out := Vector3(sin(turn), 0, cos(turn))
    var arm := solid(parent, pos + Vector3(0, 6, 0) + out * 0.7, Vector3(0.1, 0.1, 1.5), iron)
    arm.rotation.y = turn
    solid(parent, pos + Vector3(0, 5.92, 0) + out * 1.45, Vector3(0.34, 0.14, 0.5), lamp_material())

static func lamp_material() -> StandardMaterial3D:
    if not materials.has("lamp"):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color("fff0c8"); mat.emission_enabled = true
        mat.emission = Color("ffd593"); mat.emission_energy_multiplier = 2.5
        materials["lamp"] = mat
    return materials["lamp"]

static func building(parent: Node3D, pos: Vector3, size: Vector3, color: Color, style: int) -> void:
    var variant: int = int(absf(size.x * 7 + size.z * 3 + size.y)) % 2
    var wall: StandardMaterial3D
    if style == 0:
        wall = pbr("facade_brick" if variant == 0 else "facade_plaster", 8.0, Color.WHITE if variant == 0 else color.lightened(0.25))
    elif style == 1:
        wall = pbr("facade_office" if variant == 0 else "facade_stone", 8.0, Color.WHITE, 0.25 if variant == 0 else 0.0)
    else:
        wall = pbr("metal", 6.0, color.lightened(0.3), 0.35)
    var stone := pbr("sidewalk", 3.0, Color("c9c0ae"))
    var dark := material(Color("30363a"), 0.6)
    var roof := pbr("roof", 6.0)
    var top: float = size.y
    solid(parent, pos + Vector3(0, top / 2, 0), size, wall, true)
    solid(parent, pos + Vector3(0, top + 0.06, 0), Vector3(size.x - 0.2, 0.12, size.z - 0.2), roof)
    # Parapet, cornice and plinth give the silhouette depth.
    for side in [-1, 1]:
        solid(parent, pos + Vector3(0, top + 0.45, side * size.z / 2), Vector3(size.x + 0.3, 0.9, 0.3), stone)
        solid(parent, pos + Vector3(side * size.x / 2, top + 0.45, 0), Vector3(0.3, 0.9, size.z + 0.3), stone)
        solid(parent, pos + Vector3(0, 3.7, side * (size.z / 2 + 0.12)), Vector3(size.x + 0.5, 0.4, 0.45), stone)
        solid(parent, pos + Vector3(side * (size.x / 2 + 0.12), 3.7, 0), Vector3(0.45, 0.4, size.z + 0.5), stone)
        solid(parent, pos + Vector3(0, 0.3, side * size.z / 2), Vector3(size.x + 0.25, 0.6, 0.3), stone)
    for x in [-1, 1]:
        for z in [-1, 1]:
            solid(parent, pos + Vector3(x * size.x / 2, top / 2, z * size.z / 2), Vector3(0.6, top, 0.6), stone)
    for i in 3:
        var unit := pos + Vector3((i - 1) * size.x * 0.24, top + 0.6, (i % 2) * 2.0 - 1.0)
        solid(parent, unit, Vector3(1.7, 1.0, 1.3), pbr("metal", 3.0, Color("d0d4d4"), 0.3))
        cylinder(parent, unit + Vector3(0, 0.55, 0), 0.45, 0.12, Color.WHITE).material_override = dark
    if style == 2:
        for x in [-1, 0, 1]:
            solid(parent, pos + Vector3(x * size.x * 0.3, 2.4, -size.z / 2 - 0.06), Vector3(5.5, 4.8, 0.1), pbr("metal", 2.0, Color("7d8f9a"), 0.5))
        return
    # Street level: glazed storefronts, awnings and doors on both street faces.
    var glass := material(Color("1b2a33"), 0.8)
    var awning := material([Color("8c2f2a"), Color("23584f"), Color("2e4670"), Color("a0702a")][int(absf(size.x * 11 + size.z)) % 4])
    for side in [-1, 1]:
        var face: float = side * (size.z / 2 + 0.05)
        var bays: int = int(size.x / 4.0)
        for i in bays:
            var x: float = (i - (bays - 1) / 2.0) * 4.0
            solid(parent, pos + Vector3(x, 1.85, face), Vector3(3.1, 2.5, 0.06), glass)
            solid(parent, pos + Vector3(x, 1.85, face + side * 0.04), Vector3(0.09, 2.5, 0.06), dark)
            solid(parent, pos + Vector3(x, 3.15, face + side * 0.04), Vector3(3.3, 0.16, 0.1), dark)
            var cloth := solid(parent, pos + Vector3(x, 3.3, face + side * 0.6), Vector3(3.4, 0.08, 1.2), awning)
            cloth.rotation.x = side * 0.32
        # Balconies on residential blocks.
        if style == 0:
            var level: float = 6.4
            while level < top - 1.0:
                for x in [-size.x / 4, size.x / 4]:
                    var front: float = side * (size.z / 2 + 0.55)
                    solid(parent, pos + Vector3(x, level - 1.55, front), Vector3(3.2, 0.14, 1.1), stone)
                    solid(parent, pos + Vector3(x, level - 0.55, front + side * 0.52), Vector3(3.2, 0.06, 0.06), dark)
                    for bar in 13:
                        solid(parent, pos + Vector3(x - 1.56 + bar * 0.26, level - 1.02, front + side * 0.52), Vector3(0.035, 0.95, 0.035), dark)
                level += 4.0

static func batch_static(parent: Node3D, distance: float = 0) -> void:
    # One draw per material per module, instead of one draw per window/road dash.
    # Physics bodies remain independent; only the static visual surfaces are merged.
    var groups: Dictionary={}
    for node in parent.get_children():
        if not node is MeshInstance3D: continue
        var mat: Material=node.material_override
        var key: int=mat.get_instance_id()
        if not groups.has(key):
            var builder:=SurfaceTool.new(); builder.begin(Mesh.PRIMITIVE_TRIANGLES)
            groups[key]={"builder":builder,"material":mat}
        groups[key].builder.append_from(node.mesh,0,node.transform)
        for child in node.get_children():
            if child is StaticBody3D:
                var body_transform: Transform3D=node.transform*child.transform
                node.remove_child(child); parent.add_child(child); child.transform=body_transform
        parent.remove_child(node); node.queue_free()
    for group in groups.values():
        var instance:=MeshInstance3D.new(); instance.mesh=group.builder.commit(); instance.material_override=group.material
        parent.add_child(instance)
        if distance>0:
            instance.visibility_range_end=distance; instance.visibility_range_end_margin=30
