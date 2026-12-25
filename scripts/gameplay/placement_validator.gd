class_name PlacementValidator
extends RefCounted
## Ekipman yerleştirme kuralları: ızgara, sınırlar, yasak bölgeler ve çakışma.
## Saf fonksiyonlar olduğu için birim testlerde doğrudan çağrılır.

const EPSILON := 0.02

static func snap_position(pos: Vector3, step: float = Balance.GRID_STEP) -> Vector3:
	if step <= 0.0:
		return pos
	return Vector3(snappedf(pos.x, step), pos.y, snappedf(pos.z, step))

static func rect_for(pos: Vector3, size: Vector2, rot_y_deg: float) -> Rect2:
	var s := size
	var rot := int(round(rot_y_deg)) % 360
	if rot == 90 or rot == 270:
		s = Vector2(size.y, size.x)
	return Rect2(pos.x - s.x * 0.5, pos.z - s.y * 0.5, s.x, s.y)

## { "valid": bool, "reason": String } döndürür.
static func validate(pos: Vector3, size: Vector2, rot_y_deg: float, existing: Array) -> Dictionary:
	var rect := rect_for(pos, size, rot_y_deg)
	if not Balance.GYM_BUILD_BOUNDS.encloses(rect):
		return {"valid": false, "reason": "out_of_bounds"}
	for zone in Balance.NO_BUILD_ZONES:
		if rect.intersects(zone):
			return {"valid": false, "reason": "blocked_zone"}
	var shrunk := rect.grow(-EPSILON)
	for other in existing:
		var other_rect: Rect2 = other
		if shrunk.intersects(other_rect):
			return {"valid": false, "reason": "occupied"}
	return {"valid": true, "reason": ""}

static func reason_text(reason: String) -> String:
	match reason:
		"out_of_bounds":
			return Loc.t("placement_invalid")
		"blocked_zone":
			return Loc.t("placement_invalid")
		"occupied":
			return Loc.t("placement_invalid")
		_:
			return Loc.t("placement_valid")
