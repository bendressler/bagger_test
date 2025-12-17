extends Node3D
class_name Cable

@onready var plug_a : Node3D = $Plug_A
@onready var plug_b : Node3D = $Plug_B
@onready var mi: MeshInstance3D = $MeshInstance3D

@export var max_length : float

@export var segments: int = 24
@export var width: float = 0.03
@export var max_sag: float = 0.6
@export var clamp_plug_b_position: bool = true

@export var ground_clearance: float = 0.05
@export var raycast_distance: float = 50.0
@export var static_only_ground_clamp: bool = true
@export var is_static: bool = false # set true when neither end is moving/held

var _mesh := ArrayMesh.new()

func _ready() -> void:
	mi.mesh = _mesh
	
func _process(_dt: float) -> void:
	if plug_a == null or plug_b == null:
		return

	var cam := get_viewport().get_camera_3d()

	if cam == null:
		return

	var a := plug_a.global_transform.origin
	var b := plug_b.global_transform.origin

	var vector := b - a
	var dist := vector.length()

	# --- Curve control (sag depends on slack) ---
	dist = (b - a).length()
	var slack : float = max(max_length - dist, 0.0)
	var sag : float = clamp(slack, 0.0, max_sag)

	# "Down" direction. If your world uses different gravity, change this.
	var down := -Vector3.UP
	var mid := (a + b) * 0.5
	var control := mid + down * sag

	if (not static_only_ground_clamp) or is_static:
		control = _clamp_control_above_ground(a, b, control)
	
	# Sample curve points
	var pts: PackedVector3Array = PackedVector3Array()
	pts.resize(segments + 1)
	for i in range(segments + 1):
		var t := float(i) / float(segments)
		pts[i] = _quadratic_bezier(a, control, b, t)

	_build_billboard_ribbon(pts, cam)


func _quadratic_bezier(p0: Vector3, p1: Vector3, p2: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return u*u*p0 + 2.0*u*t*p1 + t*t*p2


func _build_billboard_ribbon(pts: PackedVector3Array, cam: Camera3D) -> void:
	_mesh.clear_surfaces()
	
	if pts.size() < 2:
		return
	
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_w := width * 0.5
	var cam_pos := cam.global_transform.origin

	# Build quads between consecutive points (2 triangles each)
	for i in range(pts.size() - 1):
		var p0 := pts[i]
		var p1 := pts[i + 1]

		var tangent := (p1 - p0)
		var tan_len := tangent.length()
		if tan_len < 0.000001:
			continue
		tangent /= tan_len

		# Billboard: ribbon normal faces camera.
		# Right vector across the ribbon = tangent x view_dir
		var view_dir := (cam_pos - p0).normalized()
		var right := tangent.cross(view_dir)
		if right.length() < 0.000001:
			# Degenerate case: tangent points at camera; pick a fallback axis
			right = tangent.cross(Vector3.UP)
			if right.length() < 0.000001:
				right = tangent.cross(Vector3.FORWARD)
		right = right.normalized()

		var l0 := p0 - right * half_w
		var r0 := p0 + right * half_w
		var l1 := p1 - right * half_w
		var r1 := p1 + right * half_w

		var u0 := float(i) / float(pts.size() - 1)
		var u1 := float(i + 1) / float(pts.size() - 1)

		# Triangle 1: l0, r0, r1
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(to_local(l0))
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(to_local(r0))
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(to_local(r1))

		# Triangle 2: l0, r1, l1
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(to_local(l0))
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(to_local(r1))
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(to_local(l1))

	st.generate_normals()
	st.commit(_mesh)

func _clamp_control_above_ground(a: Vector3, b: Vector3, control: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var mid := (a + b) * 0.5

	var from := mid + Vector3.UP * 0.5
	var to := mid + Vector3.DOWN * raycast_distance

	var query := PhysicsRayQueryParameters3D.create(from, to)
	# Optional: ignore plugs, cable mesh, etc.
	# query.exclude = [plug_a.get_rid(), plug_b.get_rid(), mi.get_rid()]

	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return control

	var ground_y : float = hit.position.y
	var min_y := ground_y + ground_clearance

	# If control point is below allowed height, lift it.
	if control.y < min_y:
		control.y = min_y

	return control
