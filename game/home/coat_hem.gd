extends RefCounted
const Seat := preload("res://home/seat_motion.gd")

# The outside flap gathers above the padded lip before the seat rolls
# beneath it. Recut shell and trim identically in the standing pattern.
static func cut(mesh: ArrayMesh, targets: Array[Array], points: PackedVector3Array) -> void:
	var gathered := points.duplicate()
	for i in points.size():
		var p := points[i]
		if p.y>.86: continue
		var outside := 1.-smoothstep(.012,.124,.6*p.x+.8*p.z)
		var k := clampf((.86-p.y)/.309,0.,1.)
		var flare := Vector3(p.x,0.,p.z).normalized()
		gathered[i] += outside*k*(Vector3.UP*.249+flare*(.048+.016*sin(17.*k+5.*p.x)))
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = gathered
	mesh.add_blend_shape("Gather")
	targets.append(shape)

static func pull(step: Seat) -> float:
	return step.gather*(.48+.56*step.sit)
