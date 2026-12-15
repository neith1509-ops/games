extends Node3D
## Temporary stand-in for the player until the new protagonists arrive.
## Keeps the interface on_foot.gd expects from scripts/character.gd.

func _ready() -> void:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("8a929c")
    mat.roughness = 0.7
    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.28
    capsule.height = 1.72
    body.mesh = capsule
    body.material_override = mat
    body.position.y = 0.86
    add_child(body)
    # Marks the facing direction (-Z).
    var visor := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(0.3, 0.09, 0.1)
    visor.mesh = box
    visor.position = Vector3(0, 1.5, -0.27)
    add_child(visor)

func move(_speed: float) -> void:
    pass

func set_crouch(value: float) -> void:
    scale.y = 0.65 if value > 0.5 else 1.0

func play_punch(_direction: Vector2 = Vector2.ZERO, _is_crouched: bool = false, _airborne: bool = false) -> void:
    pass

func set_airborne(_value: bool) -> void:
    pass
