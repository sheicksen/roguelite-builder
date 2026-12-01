class_name BaseEnemy
extends CharacterBody2D

## Base class for configurable enemies.
## Handles stats, damage, recovery, movement options, and abilities.

# --- Enemy Configuration ---
@export_group("Stats")
@export var enemy_name: String = "Basic Enemy"
@export var max_health: int = 100
@export var move_speed: int = 100
@export var defense: int = 0

@export_group("Movement")
@export var jump_height: float = 64.0
@export var can_jump: bool = false
# Horizontal movement speed while jumping.
@export var jump_move_speed: float = 150.0

@export_group("Recovery")
@export var health_recovery_rate: float = 0.0

@export_group("Attack")
@export var attack_damage: int = 10

@export_enum("Default", "Fire", "Poison", "Ice", "Corrupted")
var attack_damage_type: int = BaseStats.DamageType.DEFAULT

@export_group("Contact Damage")
@export var contact_damage_enabled: bool = true
@export var contact_damage: int = 10
@export var contact_margin: float = 2.0

# --- Component References and Runtime State ---
var stats: EntityStats
var hurtbox: Hurtbox
var contact_area: Area2D

# Tracks fractional HP and individual ability cooldowns.
var _health_recovery_progress: float = 0.0

# --- Initialization ---
func _ready() -> void:
	# Initialize stats using the team's EntityStats system.
	stats = EntityStats.new(
		enemy_name,
		BaseStats.Faction.ENEMY,
		max_health,
		move_speed,
		defense
	)

	# Create the area where the enemy can receive damage.
	var hurtbox_shape := RectangleShape2D.new()
	hurtbox_shape.size = Vector2(32, 32)

	hurtbox = Hurtbox.new(
		stats,
		0.0,
		hurtbox_shape,
		false,
		true
	)

	hurtbox.health_changed.connect(_on_health_changed)
	add_child(hurtbox)

	# Initialize contact damage detection.
	setup_contact_damage()

# --- Frame Updates ---
func _process(delta: float) -> void:
	recover_health(delta)
	update_contact_damage()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()

# --- Health and Death ---
func _on_health_changed(
	old_health: int,
	new_health: int) -> void:

	if new_health <= 0:
		die()

func recover_health(delta: float) -> void:
	# Regeneration is disabled for dead enemies or when rate <= 0.
	if stats == null or health_recovery_rate <= 0.0:
		return

	if stats.health <= 0:
		return

	if stats.health >= stats.max_health:
		_health_recovery_progress = 0.0
		return

	# Accumulate fractional HP until a whole point can be healed.
	_health_recovery_progress += health_recovery_rate * delta
	var heal_amount: int = int(_health_recovery_progress)

	if heal_amount > 0:
		stats.heal(heal_amount)
		_health_recovery_progress -= heal_amount

func die() -> void:
	# Can be expanded later for death animations or loot drops.
	queue_free()

# --- Jumping ---
## Calculate the upward velocity needed for the desired jump height.
func get_jump_velocity() -> float:
	var gravity: float = get_gravity().y

	if gravity <= 0.0 or jump_height <= 0.0:
		return 0.0

	return -sqrt(2.0 * gravity * jump_height)

## Called by future enemy AI when attempting to jump.
func try_jump() -> bool:
	if not can_jump or not is_on_floor():
		return false

	velocity.y = get_jump_velocity()
	return true

## Creates an area that detects contact with the player.
func setup_contact_damage() -> void:
	contact_area = Area2D.new()
	contact_area.name = "ContactDamage"

	# Detect player hurtboxes only.
	contact_area.collision_layer = 0
	contact_area.collision_mask = 0
	contact_area.set_collision_mask_value(
		BaseStats.Faction.PLAYER,
		true
	)

	contact_area.monitoring = true
	contact_area.monitorable = false

	# Create a shape slightly larger than the enemy.
	var contact_shape := RectangleShape2D.new()
	contact_shape.size = Vector2(32, 32) + Vector2(
		contact_margin * 2.0,
		contact_margin * 2.0
	)

	var collider := CollisionShape2D.new()
	collider.shape = contact_shape

	contact_area.add_child(collider)
	add_child(contact_area)

## Damages the player while they are touching this enemy.
func update_contact_damage() -> void:
	# Check whether contact damage is enabled.
	if not contact_damage_enabled or contact_damage <= 0:
		return

	# Dead enemies cannot deal contact damage.
	if stats == null or stats.health <= 0:
		return

	if not is_instance_valid(contact_area):
		return

	# Check all overlapping player hurtboxes.
	for area in contact_area.get_overlapping_areas():
		if not area is Hurtbox:
			continue

		var player_hurtbox := area as Hurtbox

		# Only damage actual player characters.
		if not player_hurtbox.get_parent() is Player:
			continue

		# Respect the existing invincibility system.
		if player_hurtbox.invulnerable:
			continue

		if player_hurtbox.stats.health <= 0:
			continue

		# Create the contact damage attack.
		var contact_attack := AttackStats.new(
			contact_damage,
			BaseStats.DamageType.DEFAULT,
			[BaseStats.Faction.PLAYER]
		)

		# Use the enemy's position for directional knockback.
		player_hurtbox.receive_hit(
			contact_attack,
			global_position
		)
