extends SkeletonModifier3D
## Lower the pelvis and bend the knees toward the character's forward axis.
## The baked foot tracks remain at their original heights.
var amount := 0.0

func _process_modification() -> void:
    if amount < 0.001:
        return
    var skeleton := get_skeleton()
    var body := skeleton.find_bone("Body")
    var rig_from_world := skeleton.global_basis.inverse()
    var crouch_offset := rig_from_world * Vector3.DOWN * (0.38 * amount)
    var forward := Vector3.DOWN
    var pelvis := skeleton.get_bone_global_pose(body)
    pelvis.origin += crouch_offset
    skeleton.set_bone_global_pose(body, pelvis)
    for side in [".L", ".R"]:
        bend_leg(skeleton, side, forward)

func bend_leg(skeleton: Skeleton3D, side: String, forward: Vector3) -> void:
    var upper := skeleton.find_bone("UpperLeg" + side)
    var lower := skeleton.find_bone("LowerLeg" + side)
    var tip := skeleton.find_bone("LowerLeg" + side + "_end")
    var foot := skeleton.find_bone("Foot" + side)
    var thigh := skeleton.get_bone_global_pose(upper)
    var shin := skeleton.get_bone_global_pose(lower)
    var ankle := skeleton.get_bone_global_pose(tip).origin
    var target := skeleton.get_bone_global_pose(foot).origin
    var thigh_length := thigh.origin.distance_to(shin.origin)
    var shin_length := shin.origin.distance_to(ankle)
    var axis := (target - thigh.origin).normalized()
    var span := clampf(thigh.origin.distance_to(target), 0.0001, thigh_length + shin_length - 0.00001)
    var projection := (thigh_length * thigh_length - shin_length * shin_length + span * span) / (2.0 * span)
    var flex := sqrt(maxf(0.0, thigh_length * thigh_length - projection * projection))
    var bend_direction := (forward - axis * forward.dot(axis)).normalized()
    var knee := thigh.origin + axis * projection + bend_direction * flex
    swing_bone(skeleton, upper, thigh, shin.origin, knee)
    shin = skeleton.get_bone_global_pose(lower)
    ankle = skeleton.get_bone_global_pose(tip).origin
    swing_bone(skeleton, lower, shin, ankle, target)

func swing_bone(skeleton: Skeleton3D, bone: int, pose: Transform3D, old_end: Vector3, new_end: Vector3) -> void:
    var from := (old_end - pose.origin).normalized()
    var to := (new_end - pose.origin).normalized()
    pose.basis = Basis(Quaternion(from, to)) * pose.basis
    skeleton.set_bone_global_pose(bone, pose)
