extends SkeletonModifier3D
## Small airborne pose layered over the existing locomotion animation.
var target_amount: float = 0.0
var amount: float = 0.0
var female: bool = false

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
    if female:
        # Arms open for balance, both heels tucked behind.
        _rotate_bone(skeleton, ["Bip01 L UpperArm"], 0.8 * amount, Vector3.BACK)
        _rotate_bone(skeleton, ["Bip01 R UpperArm"], -0.8 * amount, Vector3.BACK)
        for side in ["L", "R"]:
            _rotate_bone(skeleton, ["Bip01 %s Thigh" % side], -0.2 * amount)
            _rotate_bone(skeleton, ["Bip01 %s Calf" % side], 1.15 * amount)
    else:
        # Athletic leap: leading knee drives up, arms swing forward.
        _rotate_bone(skeleton, ["Bip01 L UpperArm"], -0.9 * amount)
        _rotate_bone(skeleton, ["Bip01 R UpperArm"], 0.35 * amount)
        _rotate_bone(skeleton, ["Bip01 L Thigh"], -0.9 * amount)
        _rotate_bone(skeleton, ["Bip01 L Calf"], 1.2 * amount)
        _rotate_bone(skeleton, ["Bip01 R Thigh"], 0.15 * amount)
        _rotate_bone(skeleton, ["Bip01 R Calf"], 0.45 * amount)

func _rotate_bone(skeleton: Skeleton3D, names: Array, angle: float, axis: Vector3 = Vector3.RIGHT) -> void:
    for bone_name in names:
        var index: int = skeleton.find_bone(bone_name)
        if index < 0:
            continue
        var pose := skeleton.get_bone_global_pose(index)
        pose.basis = Basis(Quaternion(axis, angle)) * pose.basis
        skeleton.set_bone_global_pose(index, pose)
        return
