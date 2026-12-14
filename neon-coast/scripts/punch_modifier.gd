extends SkeletonModifier3D
## Short procedural right-arm punch layered over the current locomotion animation.
var elapsed: float = 1.0
var female: bool = false

func length() -> float:
    return 0.32 if female else 0.44

func _ready() -> void:
    set_process(true)

func trigger() -> void:
    elapsed = 0.0

func _process(delta: float) -> void:
    if elapsed < length():
        elapsed = minf(length(), elapsed + delta)

func _process_modification() -> void:
    if elapsed >= length():
        return
    var skeleton := get_skeleton()
    if skeleton == null:
        return
    var power: float = sin((elapsed / length()) * PI)
    if female:
        # Quick rising hook with more hip rotation and the other hand guarding.
        _turn(skeleton, "Bip01 Spine1", Vector3.UP, 0.6 * power)
        _turn(skeleton, "Bip01 R UpperArm", Vector3.RIGHT, -1.35 * power)
        _turn(skeleton, "Bip01 R Forearm", Vector3.RIGHT, -0.95 * power)
        _turn(skeleton, "Bip01 L UpperArm", Vector3.RIGHT, -0.45 * power)
        _turn(skeleton, "Bip01 L Forearm", Vector3.RIGHT, -1.1 * power)
    else:
        # Heavy straight punch driven by the shoulders.
        _turn(skeleton, "Bip01 Spine1", Vector3.UP, 0.4 * power)
        _turn(skeleton, "Bip01 Spine2", Vector3.RIGHT, 0.14 * power)
        _turn(skeleton, "Bip01 R UpperArm", Vector3.RIGHT, -1.45 * power)
        _turn(skeleton, "Bip01 R Forearm", Vector3.RIGHT, -0.15 * power)
        _turn(skeleton, "Bip01 L Forearm", Vector3.RIGHT, -0.7 * power)

func _turn(skeleton: Skeleton3D, bone_name: String, axis: Vector3, angle: float) -> void:
    var index := skeleton.find_bone(bone_name)
    if index < 0:
        return
    var pose := skeleton.get_bone_global_pose(index)
    pose.basis = Basis(Quaternion(axis, angle)) * pose.basis
    skeleton.set_bone_global_pose(index, pose)
