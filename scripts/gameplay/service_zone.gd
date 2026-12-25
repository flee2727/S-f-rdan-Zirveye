class_name ServiceZone
extends Area3D
## Yakıt ve tamir servis alanı (Aşama 4). Araç durduğunda otomatik hizmet verir.
## Benzinlik önünde yakıt, garaj içinde tamir ve yakıt için kullanılır.

var kind := "fuel"
var zone_size := Vector3(6.0, 3.0, 4.0)
var service_enabled := true

var _cooldown := 0.0

func setup(p_kind: String, size: Vector3) -> void:
	kind = p_kind
	zone_size = size
	_build_shape()

func _build_shape() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = zone_size
	shape.shape = box
	shape.position = Vector3(0.0, zone_size.y * 0.5, 0.0)
	add_child(shape)
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1

func _physics_process(delta: float) -> void:
	if not service_enabled:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if _cooldown > 0.0:
		return
	for body in get_overlapping_bodies():
		if body is not Vehicle:
			continue
		var vehicle: Vehicle = body
		if vehicle.speed_kmh() > 4.0:
			continue
		if kind == "fuel" or kind == "both":
			if vehicle.fuel < Balance.FUEL_MAX - 0.5 and vehicle.refuel():
				_cooldown = 1.5
				return
		if kind == "repair" or kind == "both":
			if vehicle.condition < Balance.CONDITION_MAX - 0.5 and vehicle.repair():
				_cooldown = 1.5
				return
