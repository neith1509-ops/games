extends SkeletonModifier3D
## Procedural crouch modifier for the playable character rig.
var amount: float = 0.0

func _process_modification() -> void:
    if amount < 0.001:
        return
    var skeleton := get_skeleton()
    if skeleton == null:
        return
    var pelvis := _find_first(skeleton, ["Body", "Bip01 Pelvis", "Pelvis"])
    if pelvis >= 0:
        var pose := skeleton.get_bone_global_pose(pelvis)
        pose.origin += skeleton.global_basis.inverse() * Vector3.DOWN * (0.30 * amount)
        skeleton.set_bone_global_pose(pelvis, pose)
    _bend_leg(skeleton, ["UpperLeg.L", "Bip01 L Thigh", "Bip01 Left Thigh"], -0.30 * amount)
    _bend_leg(skeleton, ["UpperLeg.R", "Bip01 R Thigh", "Bip01 Right Thigh"], -0.30 * amount)
    _bend_leg(skeleton, ["LowerLeg.L", "Bip01 L Calf", "Bip01 Left Calf"], 0.48 * amount)
    _bend_leg(skeleton, ["LowerLeg.R", "Bip01 R Calf", "Bip01 Right Calf"], 0.48 * amount)
    # Fold the upper body forward and keep the elbows slightly tucked.
    _bend_leg(skeleton, ["Bip01 Spine1", "Spine1"], -0.12 * amount)
    _bend_leg(skeleton, ["Bip01 Spine2", "Spine2"], -0.08 * amount)
    _bend_leg(skeleton, ["Bip01 L UpperArm", "UpperArm.L"], -0.10 * amount)
    _bend_leg(skeleton, ["Bip01 R UpperArm", "UpperArm.R"], -0.10 * amount)

func _find_first(skeleton: Skeleton3D, names: Array) -> int:
    for bone_name in names:
        var index: int = skeleton.find_bone(bone_name)
        if index >= 0:
            return index
    return -1

func _bend_leg(skeleton: Skeleton3D, names: Array, angle: float) -> void:
    var index := _find_first(skeleton, names)
    if index < 0:
        return
    var pose := skeleton.get_bone_global_pose(index)
    pose.basis = Basis(Quaternion(Vector3.RIGHT, angle)) * pose.basis
    skeleton.set_bone_global_pose(index, pose)
