extends Node3D
## Rigged adult avatars (Microsoft Rocketbox, MIT), used by the player and club NPCs.
const DIR = "res://assets/character/"
## Girth added around each bone, weighted by the vertex's skin weights.
const CURVES = {"Pelvis": 0.13, "Thigh": 0.095, "Calf": 0.03, "Spine2": 0.04}
## Subtle athletic shaping for male avatars: chest, arms and legs, without changing the waist or hips.
## Loose cargo trousers and jacket volume for the protagonists.
const LEROY_M = {"Calf": 0.12, "Thigh": 0.05, "Spine2": 0.015, "UpperArm": 0.04}
const LEROY_F = {"Calf": 0.2, "Thigh": 0.07, "Pelvis": 0.05, "Spine2": 0.03}
const ATHLETIC_CURVES = {"Thigh": 0.035, "Calf": 0.018, "Spine2": 0.055, "UpperArm": 0.045, "Forearm": 0.022}
static var meshes: Dictionary = {}
static var clips: Dictionary = {}
## Set before adding to the tree. Defaults describe the playable character.
var avatar: String = "female"
var curvy: bool = true
var athletic: bool = false
var outfit: String = ""
var routine: String = ""
var animation: AnimationPlayer
var ground_speed: Dictionary = {}
var current: String = ""
var target_animation_rate: float = 1.0
var crouching: bool = false
var crouch_modifier: SkeletonModifier3D
var punch_modifier: SkeletonModifier3D
var jump_modifier: SkeletonModifier3D

func _ready() -> void:
    var model: Node3D = load(DIR + avatar + ".fbx").instantiate()
    add_child(model)
    # The avatar faces +Z; the controller walks toward -Z.
    model.rotation.y = PI
    var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
    var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
    crouch_modifier = load("res://scripts/courier_crouch.gd").new()
    crouch_modifier.name = "CrouchModifier"
    skeleton.add_child(crouch_modifier)
    punch_modifier = load("res://scripts/punch_modifier.gd").new()
    punch_modifier.name = "PunchModifier"
    skeleton.add_child(punch_modifier)
    jump_modifier = load("res://scripts/jump_modifier.gd").new()
    jump_modifier.name = "JumpModifier"
    skeleton.add_child(jump_modifier)
    var key: String = "%s:%s:%s:%s" % [avatar, curvy, athletic, outfit]
    if not meshes.has(key):
        meshes[key] = _shape(mesh, skeleton)
    mesh.mesh = meshes[key]
    for old in model.find_children("*", "AnimationPlayer", true, false):
        old.get_parent().remove_child(old); old.queue_free()
    animation = AnimationPlayer.new()
    model.add_child(animation)
    var library := AnimationLibrary.new()
    var wanted: Array = [routine] if routine != "" else ["idle", "walk", "run", "crouch"]
    for clip in wanted:
        library.add_animation(clip, _clip(clip, skeleton))
    punch_modifier.female = not avatar.begins_with("m")
    jump_modifier.female = not avatar.begins_with("m")
    animation.add_animation_library("", library)
    if routine != "":
        animation.play(routine)
        # Desynchronise the crowd.
        animation.seek(randf() * animation.current_animation_length, true)
    else:
        move(0.0)

func set_crouch(value: float) -> void:
    if is_instance_valid(crouch_modifier):
        crouching = value > 0.5
        if not crouching: crouch_modifier.amount = 0.0

func play_punch(direction: Vector2 = Vector2.ZERO, is_crouched: bool = false, airborne: bool = false) -> void:
    if is_instance_valid(punch_modifier):
        punch_modifier.trigger(direction, is_crouched, airborne)

func set_airborne(value: bool) -> void:
    if is_instance_valid(jump_modifier):
        jump_modifier.target_amount = 1.0 if value else 0.0

func move(speed: float) -> void:
    # Cross-fade locomotion states and smooth playback-rate changes instead of snapping.
    var wanted: String = "idle" if speed < 0.15 else ("walk" if speed < 6.5 else "run")
    if crouching:
        wanted = "crouch" if speed < 0.15 else "walk"
        crouch_modifier.amount = move_toward(crouch_modifier.amount, 0.0 if wanted == "crouch" else 1.0, get_process_delta_time() * 7.5)
    if wanted != current:
        var previous: String = current
        current = wanted
        animation.play(wanted, 0.32 if wanted == "idle" or previous == "idle" else 0.24)
    target_animation_rate = 1.0 if wanted in ["idle", "crouch"] else clampf(speed / maxf(ground_speed.get(wanted, speed), 0.1), 0.72, 1.55)
    animation.speed_scale = lerpf(animation.speed_scale, target_animation_rate, 1.0 - exp(-get_process_delta_time() * 8.0))

func _clip(clip: String, skeleton: Skeleton3D) -> Animation:
    var cache: String = avatar + ":" + clip
    if clips.has(cache):
        ground_speed[clip] = clips[cache][1]
        return clips[cache][0]
    # Locomotion has separate male and female motion capture.
    var file: String = clip
    if clip in ["idle", "walk", "run", "crouch"]:
        file = ("m_" if avatar.begins_with("m") else "f_") + clip
        if file == "m_idle": file = "m_idle_neutral_01"
    var scene: Node = load(DIR + "anim_" + file + ".fbx").instantiate()
    var source: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
    var result: Animation = source.get_animation(source.get_animation_list()[0]).duplicate()
    scene.free()
    result.loop_mode = Animation.LOOP_LINEAR
    for track in range(result.get_track_count() - 1, -1, -1):
        var bone: String = String(result.track_get_path(track)).get_slice(":", 1)
        var type: int = result.track_get_type(track)
        var root: bool = bone == "Bip01" or bone == "Bip01 Pelvis"
        # Keep rotations; positions only for the hips so body proportions survive.
        if skeleton.find_bone(bone) < 0 or type == Animation.TYPE_SCALE_3D or (type == Animation.TYPE_POSITION_3D and not root):
            result.remove_track(track)
        elif type == Animation.TYPE_POSITION_3D and bone == "Bip01":
            # Play in place: the physics body supplies the travel.
            var keys: int = result.track_get_key_count(track)
            var first: Vector3 = result.track_get_key_value(track, 0)
            var last: Vector3 = result.track_get_key_value(track, keys - 1)
            ground_speed[clip] = Vector2(last.x - first.x, last.z - first.z).length() / result.length
            for key in keys:
                var value: Vector3 = result.track_get_key_value(track, key)
                result.track_set_key_value(track, key, Vector3(first.x, value.y, first.z))
    clips[cache] = [result, ground_speed.get(clip, 0.0)]
    return result

func _shape(instance: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
    var source: Mesh = instance.mesh
    var skin: Skin = instance.skin
    var bones: Array = []
    for i in skin.get_bind_count():
        var index: int = skin.get_bind_bone(i)
        if index < 0:
            index = skeleton.find_bone(skin.get_bind_name(i))
        bones.append(index)
    var result := ArrayMesh.new()
    for surface in source.get_surface_count():
        var arrays: Array = source.surface_get_arrays(surface)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
        var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
        var per: int = joints.size() / vertices.size()
        for v in vertices.size():
            var point: Vector3 = vertices[v]
            # The imported mesh is Z-up while the bones are Y-up.
            var upright := Vector3(point.x, point.z, -point.y)
            var offset := Vector3.ZERO
            for k in per:
                var weight: float = weights[v * per + k]
                if weight <= 0.0:
                    continue
                var bone: int = bones[joints[v * per + k]]
                var name: String = skeleton.get_bone_name(bone).get_slice(" ", skeleton.get_bone_name(bone).get_slice_count(" ") - 1)
                var profile: Dictionary = CURVES if curvy else (ATHLETIC_CURVES if athletic else {})
                if outfit.begins_with("leroy"):
                    profile = LEROY_M if outfit == "leroy_m" else LEROY_F
                if not profile.has(name):
                    continue
                var centre: Vector3 = skeleton.get_bone_global_rest(bone).origin
                var radial := Vector3(upright.x - centre.x, 0, upright.z - centre.z)
                if name == "Spine2":
                    radial.x *= 0.2
                    radial.z = maxf(radial.z, 0.0)
                elif name == "Pelvis" and radial.z < 0.0:
                    radial.z *= 1.3
                offset += radial * float(profile[name]) * weight
            vertices[v] = point + Vector3(offset.x, -offset.z, offset.y)
        arrays[Mesh.ARRAY_VERTEX] = vertices
        # Empty custom channels come back typed wrong and make the surface fail to build.
        for channel in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM3 + 1):
            arrays[channel] = null
        var flags: int = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
        result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
        var label: String = source.surface_get_material(surface).resource_name
        result.surface_set_material(surface, _skin_material(label))
    return result

func _skin_material(label: String) -> StandardMaterial3D:
    var part: String = label.get_slice("_", 1)
    var base: String = DIR + ("" if avatar == "female" else avatar + "_")
    var mat := StandardMaterial3D.new()
    mat.roughness = 0.62
    if part == "opacity":
        mat.albedo_texture = load(base + "opacity_color.png")
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        if outfit.begins_with("leroy"): mat.albedo_color = Color(0.2, 0.18, 0.2)
    else:
        var custom_outfit_body: bool = outfit != "" and part == "body"
        mat.albedo_texture = load(DIR + "dress_%s.jpg" % outfit if custom_outfit_body else base + part + "_color.jpg")
        if custom_outfit_body:
            # The imported body normal map belongs to the old shirt/jeans UV texture.
            # Reusing it over bare skin makes the new skin areas look woven like fabric.
            mat.normal_enabled = false
            mat.roughness = 0.46
            mat.subsurf_scatter_enabled = true
            mat.subsurf_scatter_strength = 0.16
            mat.subsurf_scatter_skin_mode = true
        else:
            mat.normal_enabled = true
            mat.normal_texture = load(base + part + "_normal.png")
    if part == "head":
        mat.subsurf_scatter_enabled = true
        mat.subsurf_scatter_strength = 0.12
        mat.subsurf_scatter_skin_mode = true
    return mat
