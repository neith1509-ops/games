extends SkeletonModifier3D
## Short procedural right-arm punch layered over the current locomotion animation.
var elapsed: float = 1.0
const DURATION: float = 0.38

func _ready() -> void:
    set_process(true)

func trigger() -> void:
    elapsed = 0.0

func _process(delta: float) -> void:
    if elapsed < DURATION:
        elapsed = minf(DURATION, elapsed + delta)

func _process_modification() -> void:
    if elapsed >= DURATION:
        return
    var skeleton := get_skeleton()
    if skeleton == null:
        return
    var power: float = sin((elapsed / DURATION) * PI)
    var shoulder := _find_bone(skeleton, ["Bip01 R UpperArm", "Bip01 Right UpperArm", "RightArm", "UpperArm.R"])
    var elbow := _find_bone(skeleton, ["Bip01 R Forearm", "Bip01 Right Forearm", "RightForeArm", "LowerArm.R"])
    if shoulder >= 0:
        var pose := skeleton.get_bone_global_pose(shoulder)
        pose.basis = Basis(Quaternion(Vector3.RIGHT, -1.05 * power)) * pose.basis
        skeleton.set_bone_global_pose(shoulder, pose)
    if elbow >= 0:
        var pose := skeleton.get_bone_global_pose(elbow)
        pose.basis = Basis(Quaternion(Vector3.RIGHT, 0.48 * power)) * pose.basis
        skeleton.set_bone_global_pose(elbow, pose)

func _find_bone(skeleton: Skeleton3D, names: Array) -> int:
    for bone_name in names:
        var index: int = skeleton.find_bone(bone_name)
        if index >= 0:
            return index
    return -1
