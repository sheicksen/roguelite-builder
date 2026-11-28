## Turret that continuously shoots a TurretProjectile at the player when in range.

class_name ProjectileTurret extends Obstacle

@export var fire_interval: float = 2.0
@export var projectile_speed: float = 150.0
@export var damage: int = 1
@export var detection_range: float = 250.0

func _setup() -> void:
	var timer := Timer.new()
	timer.wait_time = fire_interval
	timer.timeout.connect(_shoot)
	add_child(timer)
	timer.start()

func _shoot() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	if global_position.distance_to(player.global_position) > detection_range:
		return

	var direction: Vector2 = (player.global_position - global_position).normalized()
	var projectile := TurretProjectile.new(direction, projectile_speed, damage)

	# Add to the level, not the turret, so it doesn't move with the turret
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position
