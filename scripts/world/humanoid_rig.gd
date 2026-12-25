class_name HumanoidRig
extends Skeleton3D
## İskelet rig: Skeleton3D kemik hiyerarşisi + BoneAttachment3D ile parça tabanlı gövde.
## Kemikler kodla üretilir (kalça, omurga, baş, iki kemikli kol/bacak); pozlar da kodla
## hesaplanır. Vertex skinning yoktur: her parça bir kemiğe bağlıdır (geçici varlık).

const HIP_HEIGHT := 0.92

const BONE_HIPS := 0
const BONE_SPINE := 1
const BONE_HEAD := 2
const BONE_UPPER_ARM_L := 3
const BONE_LOWER_ARM_L := 4
const BONE_UPPER_ARM_R := 5
const BONE_LOWER_ARM_R := 6
const BONE_UPPER_LEG_L := 7
const BONE_LOWER_LEG_L := 8
const BONE_UPPER_LEG_R := 9
const BONE_LOWER_LEG_R := 10

var _phase := 0.0
var _idle_time := 0.0
var _hips_rest := Vector3.ZERO

## Renk paleti: skin, shirt, pants, shoe, accent.
func build(palette: Dictionary) -> void:
	var skin: Material = palette.get("skin", MeshFactory.material(Color(0.85, 0.68, 0.55)))
	var shirt: Material = palette.get("shirt", MeshFactory.material(Color(0.2, 0.45, 0.75)))
	var pants: Material = palette.get("pants", MeshFactory.material(Color(0.17, 0.18, 0.22)))
	var shoe: Material = palette.get("shoe", MeshFactory.material(Color(0.1, 0.1, 0.12)))
	var accent: Material = palette.get("accent", shirt)
	_build_skeleton()
	_part("hips", Vector3(0.34, 0.24, 0.26), Vector3(0.0, -0.02, 0.0), pants)
	_part("spine", Vector3(0.46, 0.5, 0.27), Vector3(0.0, 0.24, 0.0), shirt)
	_part("spine", Vector3(0.2, 0.1, 0.28), Vector3(0.0, 0.44, 0.0), accent)
	_part("head", Vector3(0.3, 0.32, 0.29), Vector3(0.0, 0.16, 0.0), skin)
	_part("head", Vector3(0.315, 0.09, 0.3), Vector3(0.0, 0.3, 0.0), accent)
	_part("upper_arm_l", Vector3(0.13, 0.3, 0.14), Vector3(0.0, -0.14, 0.0), shirt)
	_part("lower_arm_l", Vector3(0.115, 0.3, 0.125), Vector3(0.0, -0.15, 0.0), skin)
	_part("upper_arm_r", Vector3(0.13, 0.3, 0.14), Vector3(0.0, -0.14, 0.0), shirt)
	_part("lower_arm_r", Vector3(0.115, 0.3, 0.125), Vector3(0.0, -0.15, 0.0), skin)
	_part("upper_leg_l", Vector3(0.17, 0.4, 0.19), Vector3(0.0, -0.2, 0.0), pants)
	_part("lower_leg_l", Vector3(0.155, 0.4, 0.175), Vector3(0.0, -0.19, 0.0), pants)
	_part("lower_leg_l", Vector3(0.17, 0.09, 0.29), Vector3(0.0, -0.37, 0.05), shoe)
	_part("upper_leg_r", Vector3(0.17, 0.4, 0.19), Vector3(0.0, -0.2, 0.0), pants)
	_part("lower_leg_r", Vector3(0.155, 0.4, 0.175), Vector3(0.0, -0.19, 0.0), pants)
	_part("lower_leg_r", Vector3(0.17, 0.09, 0.29), Vector3(0.0, -0.37, 0.05), shoe)
	_hips_rest = get_bone_pose_position(BONE_HIPS)

func _build_skeleton() -> void:
	add_bone("hips")
	set_bone_rest(BONE_HIPS, Transform3D(Basis(), Vector3(0.0, HIP_HEIGHT, 0.0)))
	set_bone_pose_position(BONE_HIPS, Vector3(0.0, HIP_HEIGHT, 0.0))
	_bone("spine", BONE_HIPS, Vector3(0.0, 0.22, 0.0))
	_bone("head", BONE_SPINE, Vector3(0.0, 0.5, 0.0))
	_bone("upper_arm_l", BONE_SPINE, Vector3(-0.27, 0.42, 0.0))
	_bone("lower_arm_l", BONE_UPPER_ARM_L, Vector3(0.0, -0.28, 0.0))
	_bone("upper_arm_r", BONE_SPINE, Vector3(0.27, 0.42, 0.0))
	_bone("lower_arm_r", BONE_UPPER_ARM_R, Vector3(0.0, -0.28, 0.0))
	_bone("upper_leg_l", BONE_HIPS, Vector3(-0.12, -0.04, 0.0))
	_bone("lower_leg_l", BONE_UPPER_LEG_L, Vector3(0.0, -0.4, 0.0))
	_bone("upper_leg_r", BONE_HIPS, Vector3(0.12, -0.04, 0.0))
	_bone("lower_leg_r", BONE_UPPER_LEG_R, Vector3(0.0, -0.4, 0.0))

func _bone(bone_name: String, parent: int, rest: Vector3) -> void:
	var idx := get_bone_count()
	add_bone(bone_name)
	set_bone_parent(idx, parent)
	set_bone_rest(idx, Transform3D(Basis(), rest))
	set_bone_pose_position(idx, rest)

func _part(bone_name: String, size: Vector3, offset: Vector3, mat: Material) -> void:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone_name
	add_child(attachment)
	MeshFactory.box(attachment, size, offset, mat)

## Yürüme pozunda kemikleri açar. amount 0..1 arası hareket şiddeti.
func set_walk(delta: float, speed: float, amount: float = 1.0) -> void:
	_phase += delta * maxf(speed, 0.1) * 2.6
	var swing := sin(_phase) * 0.6 * amount
	var knee_l := maxf(0.0, -sin(_phase)) * 0.9 * amount
	var knee_r := maxf(0.0, sin(_phase)) * 0.9 * amount
	_set_rot(BONE_UPPER_LEG_L, swing)
	_set_rot(BONE_LOWER_LEG_L, -knee_l)
	_set_rot(BONE_UPPER_LEG_R, -swing)
	_set_rot(BONE_LOWER_LEG_R, -knee_r)
	_set_rot(BONE_UPPER_ARM_L, -swing * 0.8)
	_set_rot(BONE_UPPER_ARM_R, swing * 0.8)
	_set_rot(BONE_LOWER_ARM_L, -0.25 - knee_l * 0.3)
	_set_rot(BONE_LOWER_ARM_R, -0.25 - knee_r * 0.3)
	_set_tilt(BONE_SPINE, 0.04 * amount, sin(_phase) * 0.05 * amount)
	_set_hips_offset(Vector3(0.0, absf(sin(_phase)) * 0.045 * amount, 0.0))

## Duruş pozu: hafif nefes alma ve kol salınımı.
func set_idle(delta: float) -> void:
	_idle_time += delta
	var breathe := sin(_idle_time * 1.6) * 0.03
	_set_rot(BONE_UPPER_LEG_L, 0.0)
	_set_rot(BONE_UPPER_LEG_R, 0.0)
	_set_rot(BONE_LOWER_LEG_L, 0.0)
	_set_rot(BONE_LOWER_LEG_R, 0.0)
	_set_rot(BONE_UPPER_ARM_L, 0.0)
	_set_rot(BONE_UPPER_ARM_R, 0.0)
	_set_rot(BONE_LOWER_ARM_L, -0.18 + breathe)
	_set_rot(BONE_LOWER_ARM_R, -0.18 + breathe)
	_set_tilt(BONE_SPINE, breathe, 0.0)
	_set_hips_offset(Vector3(0.0, 0.0, 0.0))

## Antrenman pozu: dönüşümlü kol çevirme (dambıl) ve hafif çömelme.
func set_workout(delta: float, intensity: float = 1.0) -> void:
	_phase += delta * 5.0
	var pump := sin(_phase) * 0.55 * intensity
	_set_rot(BONE_UPPER_ARM_L, -0.9 + pump)
	_set_rot(BONE_UPPER_ARM_R, -0.9 - pump)
	_set_rot(BONE_LOWER_ARM_L, -1.15 - pump * 0.4)
	_set_rot(BONE_LOWER_ARM_R, -1.15 + pump * 0.4)
	_set_rot(BONE_UPPER_LEG_L, 0.12)
	_set_rot(BONE_UPPER_LEG_R, 0.12)
	_set_rot(BONE_LOWER_LEG_L, -0.24)
	_set_rot(BONE_LOWER_LEG_R, -0.24)
	_set_tilt(BONE_SPINE, -0.08, 0.0)
	_set_hips_offset(Vector3(0.0, -0.05 + absf(pump) * 0.02, 0.0))

func _set_rot(bone: int, x_rad: float) -> void:
	set_bone_pose_rotation(bone, Quaternion(Vector3.RIGHT, x_rad))

func _set_tilt(bone: int, x_rad: float, z_rad: float) -> void:
	var q := Quaternion(Vector3.RIGHT, x_rad) * Quaternion(Vector3.BACK, z_rad)
	set_bone_pose_rotation(bone, q)

func _set_hips_offset(offset: Vector3) -> void:
	set_bone_pose_position(BONE_HIPS, _hips_rest + offset)
