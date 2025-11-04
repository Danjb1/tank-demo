class_name Tank
extends CharacterBody3D

@export var acceleration := 100.0
@export var max_speed := 30.0
@export var deceleration := 100.0
@export var aim_speed := 45.0
@export var turn_speed := 45.0
@export var reload_time := 1.0
@export var missile_velocity := 50.0
@export var Missile := preload("uid://blrfb4kq2cofl")

@onready var _model_scene := %TankModel
@onready var _skeleton: Skeleton3D = _model_scene.get_node("Recon_Tank_Rig/Skeleton3D")
#@onready var _mesh: MeshInstance3D = _skeleton.get_node("Recon_Tank")
@onready var _turret_bone_idx := _skeleton.find_bone("Turret")
@onready var _barrel_end_bone_idx := _skeleton.find_bone("Barrel_end")

var _reload_time_elapsed := 0.0


func _ready() -> void:
	pass


func _physics_process(delta: float) -> void:
	_apply_acceleration(delta)
	move_and_slide()
	_update_rotation(delta)
	_update_turret_rotation(delta)
	_try_shoot(delta)


func _apply_acceleration(delta: float) -> void:
	# Get input
	var input := _get_input()

	if input.x == 0.0 and input.y == 0.0:
		# No input -> apply deceleration
		velocity = velocity.move_toward(Vector3.ZERO, deceleration * delta)
		return

	# Apply acceleration
	var vel_change := acceleration * Vector3(input.x, 0.0, input.y)
	velocity = (velocity + vel_change * delta).limit_length(max_speed)


func _get_input() -> Vector2:
	return Vector2.ZERO


func _update_rotation(delta: float) -> void:
	if velocity.is_zero_approx():
		return

	# Find the angle of our movement direction
	var move_dir := Vector2(velocity.x, velocity.z).normalized()
	var desired_angle := deg_to_rad(90.0) - move_dir.angle()

	# Rotate towards desired angle
	var current_angle := global_rotation.y
	var final_angle := rotate_toward(current_angle, desired_angle, turn_speed * delta)
	var angle_delta := angle_difference(current_angle, final_angle)
	global_rotate(Vector3.UP, angle_delta)


func _update_turret_rotation(delta: float) -> void:
	# Find the mouse position in the world
	var viewport := get_viewport()
	var mouse_pos_viewport := viewport.get_mouse_position()
	var camera = viewport.get_camera_3d()
	var camera_pos_3d = camera.project_ray_origin(mouse_pos_viewport)
	var camera_to_mouse_dir = camera.project_ray_normal(mouse_pos_viewport)
	var mouse_pos_on_ground: Variant = Plane.PLANE_XZ.intersects_ray(camera_pos_3d, camera_to_mouse_dir)
	if not mouse_pos_on_ground:
		# Should never happen as long as the camera is looking at the ground!
		return

	# Find the desired angle to look towards the mouse
	var player_pos_2d := Vector2(global_position.x, global_position.z)
	var mouse_world_2d := Vector2(mouse_pos_on_ground.x, mouse_pos_on_ground.z)
	var look_vector := (mouse_world_2d - player_pos_2d).normalized()
	var desired_angle := deg_to_rad(90.0) - look_vector.angle()

	# Take the tank's own rotation into account
	desired_angle -= global_rotation.y

	# Rotate towards desired angle
	var current_angle := _get_turret_relative_angle()
	var final_angle := rotate_toward(current_angle, desired_angle, aim_speed * delta)
	var quat := Quaternion.from_euler(Vector3(0.0, final_angle, 0.0))
	_skeleton.set_bone_pose_rotation(_turret_bone_idx, quat)


func _get_turret_relative_angle() -> float:
	var current_rotation := _skeleton.get_bone_pose_rotation(_turret_bone_idx)
	return current_rotation.get_euler().y


func _get_aim_angle() -> float:
	return global_rotation.y + _get_turret_relative_angle()


func _try_shoot(delta: float) -> void:
	# Wait until shot is ready
	_reload_time_elapsed += delta
	if _reload_time_elapsed < reload_time:
		return

	# Reset reload time
	_reload_time_elapsed = 0.0

	# Spawn missile
	var missile := Missile.instantiate()
	get_tree().root.add_child(missile)

	# Set initial position to the end of the barrel
	var barrel_end_pose = _skeleton.get_bone_global_pose(_barrel_end_bone_idx)
	missile.global_position = (_skeleton.global_transform * barrel_end_pose).origin

	# Set initial velocity
	var aim_angle := _get_aim_angle()
	var missile_dir := Vector2.from_angle(deg_to_rad(90.0) - aim_angle)
	missile.velocity = velocity + missile_velocity * Vector3(missile_dir.x, 0.0, missile_dir.y)
