extends SkeletonModifier3D
## Directional punch layered over locomotion, crouch and airborne poses.
var elapsed: float = 1.0
var female: bool = false
var lateral: float = 0.0
var crouched: bool = false
var airborne: bool = false

func length() -> float:
    return 0.52 if female else 0.58

func _ready() -> void:
    set_process(true)

func trigger(direction: Vector2 = Vector2.ZERO, is_crouched: bool = false, is_airborne: bool = false) -> void:
    elapsed = 0.0
    lateral = clampf(direction.x, -1.0, 1.0)
    crouched = is_crouched
    airborne = is_airborne

func _process(delta: float) -> void:
    if elapsed < length():
        elapsed = minf(length(), elapsed + delta)

func _process_modification() -> void:
    if elapsed >= length():
        return
    var t: float = clampf(elapsed / length(), 0.0, 1.0)
    # Brief shoulder preparation, decisive extension, then a readable recovery.
    var windup: float = 1.0 - smoothstep(0.0, 0.20, t)
    var extension: float = smoothstep(0.12, 0.36, t) * (1.0 - smoothstep(0.54, 0.96, t))
    var recovery: float = 1.0 - smoothstep(0.58, 1.0, t)
    var torso_scale: float = 1.0 if not crouched else 0.78
    if airborne:
        torso_scale *= 0.82

    # Hips and torso rotate into the punch. Lateral input adds a controlled lean.
    _turn(skeleton(), "Bip01 Spine1", Vector3.UP, (0.12 + lateral * 0.20) * extension)
    _turn(skeleton(), "Bip01 Spine2", Vector3.FORWARD, -lateral * 0.16 * extension)
    _turn(skeleton(), "Bip01 Spine2", Vector3.RIGHT, -0.10 * torso_scale * extension)
    _turn(skeleton(), "Bip01 R UpperArm", Vector3.RIGHT, (-0.28 * windup - 1.18 * extension) * torso_scale)
    _turn(skeleton(), "Bip01 R Forearm", Vector3.RIGHT, (-0.10 * windup - 0.62 * extension) * torso_scale)
    # The non-striking arm stays up as a guard instead of hanging loose.
    _turn(skeleton(), "Bip01 L UpperArm", Vector3.RIGHT, -0.20 * recovery)
    _turn(skeleton(), "Bip01 L Forearm", Vector3.RIGHT, -0.58 * recovery)
    # A small counter-rotation gives the body weight without exaggerating the pose.
    _turn(skeleton(), "Bip01 Spine1", Vector3.FORWARD, lateral * 0.08 * extension)

func skeleton() -> Skeleton3D:
    return get_skeleton()

func _turn(skeleton: Skeleton3D, bone_name: String, axis: Vector3, angle: float) -> void:
    if skeleton == null or absf(angle) < 0.0001:
        return
    var index := skeleton.find_bone(bone_name)
    if index < 0:
        return
    var pose := skeleton.get_bone_global_pose(index)
    pose.basis = Basis(Quaternion(axis, angle)) * pose.basis
    skeleton.set_bone_global_pose(index, pose)
