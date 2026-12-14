extends SceneTree
## Paints the two protagonists' outfits (from the concept sheets) onto the Rocketbox body textures.
## Each texel gets its rest-pose 3D position and bone, so garments are cut in body space.
## godot --headless --path . -s tools/make_protagonists.gd

func _initialize() -> void:
    paint("m02", "leroy_m", false)
    paint("f08", "leroy_f", true)
    quit()

func paint(avatar: String, outfit: String, female: bool) -> void:
    var scene: Node = load("res://assets/character/%s.fbx" % avatar).instantiate()
    var instance: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
    var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
    var source := Image.load_from_file(ProjectSettings.globalize_path("res://assets/character/%s_body_color.jpg" % avatar))
    source.convert(Image.FORMAT_RGB8)
    var image: Image = source.duplicate()
    var size := Vector2(image.get_size())
    var names: Array = []
    for i in instance.skin.get_bind_count():
        var index: int = instance.skin.get_bind_bone(i)
        if index < 0: index = skeleton.find_bone(instance.skin.get_bind_name(i))
        names.append(skeleton.get_bone_name(index))
    var elbow: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 L Forearm")).origin
    var wrist: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 L Hand")).origin
    var skin := Color(0, 0, 0)
    for surface in instance.mesh.get_surface_count():
        if not instance.mesh.surface_get_material(surface).resource_name.ends_with("body"): continue
        var arrays: Array = instance.mesh.surface_get_arrays(surface)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
        var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
        var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        var per: int = joints.size() / vertices.size()
        var bone_of: Array = []
        for v in vertices.size():
            var best: int = 0
            for k in per:
                if weights[v * per + k] > weights[v * per + best]: best = k
            bone_of.append(names[joints[v * per + best]])
        # Average skin tone, sampled from the bare forearms.
        var count: int = 0
        var total := Vector3.ZERO
        for v in vertices.size():
            var p := Vector3(vertices[v].x, vertices[v].z, -vertices[v].y)
            if bone_of[v].ends_with("Hand") if not female else ("Forearm" in bone_of[v] and along(p, elbow, wrist) > 0.4 and along(p, elbow, wrist) < 0.75):
                var c: Color = source.get_pixelv(Vector2i(uvs[v].posmod(1.0) * size))
                total += Vector3(c.r, c.g, c.b); count += 1
        if count > 0: skin = Color(total.x / count, total.y / count, total.z / count)
        for t in range(0, indices.size(), 3):
            var ids: Array = [indices[t], indices[t + 1], indices[t + 2]]
            var a: Vector2 = uvs[ids[0]] * size
            var b: Vector2 = uvs[ids[1]] * size
            var c: Vector2 = uvs[ids[2]] * size
            var area: float = (b - a).cross(c - a)
            if absf(area) < 0.001: continue
            var low := Vector2i((a.min(b).min(c) - Vector2.ONE * 2).floor())
            var high := Vector2i((a.max(b).max(c) + Vector2.ONE * 2).ceil())
            for y in range(maxi(low.y, 0), mini(high.y + 1, int(size.y))):
                for x in range(maxi(low.x, 0), mini(high.x + 1, int(size.x))):
                    var q := Vector2(x + 0.5, y + 0.5)
                    var w1: float = (q - a).cross(c - a) / area
                    var w2: float = (b - a).cross(q - a) / area
                    var w0: float = 1.0 - w1 - w2
                    # A small margin covers seams.
                    if minf(w0, minf(w1, w2)) < -0.06: continue
                    var m: Vector3 = vertices[ids[0]] * w0 + vertices[ids[1]] * w1 + vertices[ids[2]] * w2
                    var p := Vector3(m.x, m.z, -m.y)
                    var lead: int = 0 if w0 >= w1 and w0 >= w2 else (1 if w1 >= w2 else 2)
                    var old: Color = source.get_pixel(x, y)
                    var colour: Color = female_colour(p, bone_of[ids[lead]], old, skin, elbow, wrist) if female else male_colour(p, bone_of[ids[lead]], old, skin, elbow, wrist)
                    image.set_pixel(x, y, colour)
    image.save_jpg("res://assets/character/dress_%s.jpg" % outfit, 0.92)
    scene.free()
    print("painted ", outfit)

func along(p: Vector3, elbow: Vector3, wrist: Vector3) -> float:
    var q := Vector3(absf(p.x), p.y, p.z)
    return (q - elbow).dot(wrist - elbow) / (wrist - elbow).length_squared()

func cloth(colour: Color, old: Color) -> Color:
    var k: float = clampf(0.85 + old.get_luminance() * 0.3, 0.85, 1.12)
    return Color(colour.r * k, colour.g * k, colour.b * k)

func cargo(p: Vector3, old: Color) -> Color:
    var black := Color(0.075, 0.073, 0.08)
    # Side cargo pockets with flap and stitching.
    if absf(p.x) > 0.135 and p.y > 0.54 and p.y < 0.74:
        if absf(p.y - 0.695) < 0.005 or p.y > 0.735 or p.y < 0.546: return Color(0.2, 0.19, 0.21)
        return cloth(Color(0.052, 0.05, 0.056), old)
    return cloth(black, old)

func sneaker(p: Vector3, old: Color) -> Color:
    if p.y < 0.028: return cloth(Color(0.82, 0.81, 0.8), old)
    if p.z > 0.12 or p.z < -0.085 or p.y > 0.095: return cloth(Color(0.42, 0.42, 0.44), old)
    if absf(p.y - 0.06 - p.z * 0.22) < 0.009: return Color(0.06, 0.06, 0.07)
    return cloth(Color(0.8, 0.8, 0.8), old)

func male_colour(p: Vector3, bone: String, old: Color, skin: Color, elbow: Vector3, wrist: Vector3) -> Color:
    if "Hand" in bone or "Finger" in bone or "Head" in bone: return old
    var jacket := Color(0.07, 0.068, 0.076)
    if "Forearm" in bone:
        var t: float = along(p, elbow, wrist)
        if t < 0.42: return cloth(jacket, old)
        if t < 0.52: return cloth(Color(0.045, 0.043, 0.05), old)
        if p.x > 0.0 and t > 0.86 and t < 0.95: return Color(0.04, 0.04, 0.045)
        return skin
    if "UpperArm" in bone: return cloth(jacket, old)
    if p.y < 0.115: return sneaker(p, old)
    if p.y < 0.93: return cargo(p, old)
    var tee := Color(0.6, 0.59, 0.61)
    if p.y < 0.985: return cloth(tee, old)
    if p.y > 1.50 and absf(p.x) < 0.075: return old
    var opening: float = 0.07 + (p.y - 1.0) * 0.035
    if p.z > 0.02 and absf(p.x) < opening:
        if p.y > 1.485: return old
        if absf(p.x) < 0.065 and absf(p.y - 1.34 - absf(p.x) * 2.0) < 0.005: return Color(0.72, 0.72, 0.76)
        return cloth(tee, old)
    if p.z > 0.02 and absf(p.x) < opening + 0.007: return Color(0.3, 0.3, 0.33)
    return cloth(jacket, old)

func female_colour(p: Vector3, bone: String, old: Color, skin: Color, elbow: Vector3, wrist: Vector3) -> Color:
    if "Hand" in bone or "Finger" in bone or "Head" in bone: return old
    var shade: float = 0.97 + 0.03 * sin(p.x * 90.0) * sin(p.y * 70.0)
    var bare := Color(skin.r * shade, skin.g * shade, skin.b * shade)
    if "Forearm" in bone:
        if p.x > 0.0 and along(p, elbow, wrist) > 0.86 and along(p, elbow, wrist) < 0.95: return Color(0.04, 0.04, 0.045)
        return old
    if "UpperArm" in bone: return bare
    if p.y < 0.115: return sneaker(p, old)
    if p.y < 0.955: return cargo(p, old)
    if p.y < 0.99:
        if p.z > 0.0 and absf(p.x) < 0.028: return Color(0.7, 0.7, 0.73)
        return Color(0.035, 0.033, 0.038)
    var top := Color(0.06, 0.058, 0.065)
    var neckline: float = 1.29 + minf(absf(p.x), 0.09) * 0.55
    if p.y > 1.165 and p.y < (neckline if p.z > -0.02 else 1.31): return cloth(top, old)
    if p.y >= 1.3 and p.y < 1.43 and absf(absf(p.x) - 0.092) < 0.013: return cloth(top, old)
    if p.y > 1.46 and absf(p.x) < 0.07: return old
    if p.z > 0.0 and absf(p.x) < 0.05 and absf(p.y - 1.34 - absf(p.x) * 1.6) < 0.0035: return Color(0.74, 0.74, 0.78)
    # A soft navel and waist line.
    if p.z > 0.0 and Vector2(p.x, (p.y - 1.055) * 0.6).length() < 0.007: return bare.darkened(0.3)
    return bare
