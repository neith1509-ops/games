extends SkeletonModifier3D
## Small airborne pose layered over the existing locomotion animation.
var target_amount: float = 0.0
var amount: float = 0.0

func _ready() -> void:
    set_process(true)

func _process(delta: float) -> void:
    amount = move_toward(amount, target_amount, delta * 9.0)

func _process_modification() -> void:
    if amount < 0.001:
        return
    var skeleton := get_skeleton()
    if skeleton == null:
        return
    _rotate_bone(skeleton, ["Bip01 L UpperArm", "Bip01 Left UpperArm", "LeftArm", "UpperArm.L"], -0.42 * amount)
    _rotate_bone(skeleton, ["Bip01 R UpperArm", "Bip01 Right UpperArm", "RightArm", "UpperArm.R"], -0.42 * amount)
    _rotate_bone(skeleton, ["Bip01 L Thigh", "Bip01 Left Thigh", "UpperLeg.L"], -0.16 * amount)
    _rotate_bone(skeleton, ["Bip01 R Thigh", "Bip01 Right Thigh", "UpperLeg.R"], -0.16 * amount)
    _rotate_bone(skeleton, ["Bip01 L Calf", "Bip01 Left Calf", "LowerLeg.L"], 0.22 * amount)
    _rotate_bone(skeleton, ["Bip01 R Calf", "Bip01 Right Calf", "LowerLeg.R"], 0.22 * amount)

func _rotate_bone(skeleton: Skeleton3D, names: Array, angle: float) -> void:
    for bone_name in names:
        var index: int = skeleton.find_bone(bone_name)
        if index < 0:
            continue
        var pose := skeleton.get_bone_global_pose(index)
        pose.basis = Basis(Quaternion(Vector3.RIGHT, angle)) * pose.basis
        skeleton.set_bone_global_pose(index, pose)
        return
