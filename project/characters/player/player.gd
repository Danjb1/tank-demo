extends Tank


func _get_input() -> Vector2:
	var input_x := Input.get_axis("left", "right")
	var input_z := Input.get_axis("up", "down")

	if input_x == 0.0 and input_z == 0.0:
		return Vector2.ZERO

	# Get camera basis
	var camera := get_viewport().get_camera_3d()
	var cam_basis := camera.global_transform.basis
	var cam_forward := cam_basis.z
	var cam_right := cam_basis.x

	# Remove any vertical component
	var cam_forward_2d := Vector2(cam_forward.x, cam_forward.z).normalized()
	var cam_right_2d := Vector2(cam_right.x, cam_right.z).normalized()

	# Convert our input vector to camera space
	# TODO: maybe this shouldn't be normalized if we want to support analog
	return (cam_right_2d * input_x + cam_forward_2d * input_z).normalized()
