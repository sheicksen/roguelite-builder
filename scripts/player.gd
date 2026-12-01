class_name Player extends CharacterBody2D

# Default values used
const SPEED = 300.0
const JUMP_VELOCITY = -400.0
const AIR_FRICTION = 150.0
const JUMP_LENIENCY = 0.2

# Physical collision layers.
const ENEMY_BODY_LAYER: int = 4
const PLAYER_BODY_LAYER: int = 5

# Player specific stats
var stats: EntityStats # Passed into hurtbox
var health_recovery: float = 0
var max_stamina: int = 100
var stamina: float = 100
var stamina_recovery: float = 0.05

# Player's Children
var hurtbox: Hurtbox
var abilities: Array[Ability] = []

# Jump handling.
var can_jump: bool = true
var num_jumps: int = 1
var jump_timer: Timer
var jumps_made: int = 0

# Platform drop-through settings.
const DROP_THROUGH_TIME: float = 0.12
var drop_through_timer: float = 0.0

# Movement feel
@export var jump_height: float = -500.0
@export var air_friction: int = 0

# Damage response settings
@export_group("Damage Response")
@export var invincibility_duration: float = 1.0
@export var flash_interval: float = 0.08
@export var knockback_strength: float = 300.0
@export var knockback_upward: float = 150.0
@export var hitstun_duration: float = 0.2
@export var enemy_pass_through_duration: float = 0.35

# Damage response state
var invincibility_remaining: float = 0.0
var flash_timer: float = 0.0
var hitstun_remaining: float = 0.0
var knockback_velocity_x: float = 0.0
var enemy_pass_through_remaining: float = 0.0

var sprint_boost: int       # Amount speed is increased by when sprinting
var sprinting = false       # Tracks if the character is currently sprinting
var current_speed: int      # manages current speed (stats.speed + speed boost)

var crouching: bool = false
var facing: int = 1
# Visuals
@onready var player_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D

func _init(
	_name: String = "Player",
	_faction: int = 1,
	_health: int = 100,
	_speed: int = 300,
	_sprint_boost: int = 200,
	_stamina: int = 100,
	_abilities: Array = [],
	) -> void:
	sprint_boost = _sprint_boost
	current_speed = _speed
	stats = EntityStats.new(_name, _faction, _health, _speed)
	jump_timer = Timer.new()
	jump_timer.set_one_shot(true)
	add_child(jump_timer)
	jump_timer.timeout.connect(disable_jump)
	
	stats.speed_changed.connect(update_speed)
	
	var new_ability = Ability.new("Knife", KnifeConfig.new())
	add_child(new_ability)
	abilities.append(new_ability)
	var second_ability = RangedAbility.new("Gun", PoisonGunConfig.new())
	add_child(second_ability)
	abilities.append(second_ability)
	
	var third_ability = Ability.new("Sword", SwordConfig.new())
	add_child(third_ability)
	abilities.append(third_ability)

		# Allow all player melee abilities to damage destructible terrain.
	for ability in abilities:
		if ability is RangedAbility:
			continue

		var targets = ability.data.stats.targets

		if not targets.has(BaseStats.Faction.ENVIRONMENT):
			targets.append(BaseStats.Faction.ENVIRONMENT)

func _ready() -> void:
	hurtbox = Hurtbox.new(
		stats,
		0,
		$PlayerCollider.shape,
		false,
		true
	)

	hurtbox.name = "Hurtbox"
	add_child(hurtbox)

	hurtbox.damage_taken.connect(_on_damage_taken)

	# Allow enemy AI to locate the player.
	add_to_group("player")

func _physics_process(delta: float) -> void:
	# Update damage response timers.
	update_invincibility(delta)
	update_enemy_pass_through(delta)

	# Restore platform collisions after the drop-through period.
	if drop_through_timer > 0.0:
		drop_through_timer -= delta

	if drop_through_timer <= 0.0:
		set_collision_mask_value(2, true)

	# Handle knockback and temporary loss of control.
	if hitstun_remaining > 0.0:
		hitstun_remaining = maxf(
			0.0,
			hitstun_remaining - delta
		)

		# Maintain horizontal knockback throughout hitstun.
		velocity.x = knockback_velocity_x

		# Continue applying gravity.
		if not is_on_floor() or velocity.y < 0.0:
			velocity += get_gravity() * delta

		player_sprite.play("jump")

		move_and_slide()
		return

	# Normal player behavior resumes after hitstun.
	if sprinting:
		drain_stamina.call_deferred()
	else:
		regain_stamina.call_deferred()

	# Enable jumping and sprinting when on the floor.
	if is_on_floor():
		air_friction = 0

		if not can_jump:
			can_jump = true

		jumps_made = 0

		if Input.is_action_just_pressed("sprint"):
			if stamina > 0:
				sprint()

		if Input.is_action_just_released("sprint") or stamina <= 0:
			end_sprint()

	# Handle falling, jump forgiveness, and air friction.
	if not is_on_floor():
		if velocity.x == 0:
			air_friction = AIR_FRICTION

		velocity += get_gravity() * delta

		if jump_timer.get_time_left() <= 0.0 and jumps_made == 0:
			jump_timer.call_deferred("start", JUMP_LENIENCY)

	# Handle jumping or dropping through a platform.
	if Input.is_action_just_pressed("jump") and can_jump:

		if Input.is_action_pressed("look_down") and is_on_floor():
			drop_through_platform()

		elif jumps_made < num_jumps:
			jumps_made += 1
			velocity.y = jump_height

	# Handle crouching.
	if Input.is_action_just_pressed("crouch"):
		toggle_crouch.call_deferred()

	# Get the input direction and handle movement/deceleration.
	var direction := Input.get_axis("move_left", "move_right")

	if direction:
		if direction > 0:
			player_sprite.flip_h = true
			facing = 1
		else:
			facing = -1
			player_sprite.flip_h = false

		velocity.x = direction * (current_speed - air_friction)
	else:
		velocity.x = move_toward(
			velocity.x,
			0,
			current_speed - air_friction
		)

	# Handle player abilities.
	if Input.is_action_just_pressed("ability_1"):
		abilities[0].use_ability(self, facing)

	if Input.is_action_just_pressed("ability_2"):
		abilities[1].use_ability(self, facing)

	if Input.is_action_just_pressed("ability_3"):
		abilities[2].use_ability(self, facing)

	# Update player animations.
	if is_on_floor():
		if velocity.x != 0:
			player_sprite.play("walk")
		else:
			player_sprite.play("idle")
	else:
		player_sprite.play("jump")

	move_and_slide()

func _process(_delta: float) -> void:
	if Input.is_action_pressed("look_down") and is_on_floor():
		if camera.offset.y < 100:
			camera.offset.y += 5
	elif camera.offset.y > 0:
		camera.offset.y -= 5

func disable_jump() -> void:
	if jumps_made >= num_jumps - 1:
		can_jump = false

func add_jump(amount:int) -> int:
	if amount < 0:
		push_error("Cannot add negative jumps")
		return -1
	num_jumps += amount
	return num_jumps

func sprint() -> void:
	if not sprinting:
		sprinting = true
		player_sprite.speed_scale = 3.0
		current_speed = stats.speed + sprint_boost

func end_sprint() -> void:
	if sprinting:
		sprinting = false
		player_sprite.speed_scale = 1.0
		current_speed = stats.speed

func update_speed() -> int:
	if sprinting:
		current_speed = stats.speed + sprint_boost
	else:
		current_speed = stats.speed
	return current_speed
	
func drain_stamina() -> float:
	var new_stamina = stamina - 0.2
	if new_stamina < 0:
		new_stamina = 0
	stamina = new_stamina
	return stamina

func regain_stamina() -> float:
	var new_stamina = stamina + stamina_recovery
	if new_stamina >= max_stamina:
		new_stamina = max_stamina
	stamina = new_stamina
	return stamina
	
func toggle_crouch() -> void:
	if crouching and not $RoofCheckRay.is_colliding():
		crouching = false
		$PlayerCollider.scale.y = 1
	else:
		crouching = true
		$PlayerCollider.scale.y = 0.5

## Allows the player to fall through one-way platforms.
func drop_through_platform() -> void:
	# Temporarily ignore platform collision (Layer 2).
	set_collision_mask_value(2, false)

	# Begin the drop-through period.
	drop_through_timer = DROP_THROUGH_TIME

	# Push the player downward.
	velocity.y = 150.0

## Activates the player's damage response when health decreases.
func _on_damage_taken(
	old_health: int,
	new_health: int,
	source_position: Vector2) -> void:
	if new_health >= old_health:
		return

	start_invincibility()
	apply_knockback(source_position)

## Temporarily prevents damage and enemy collisions.
func start_invincibility() -> void:
	invincibility_remaining = maxf(0.0, invincibility_duration)
	hurtbox.invulnerable = invincibility_remaining > 0.0
	flash_timer = 0.0

	# Enemy pass-through has its own shorter duration.
	enemy_pass_through_remaining = clampf(
		enemy_pass_through_duration,
		0.0,
		invincibility_remaining
	)

	if enemy_pass_through_remaining > 0.0:
		set_enemy_collision_enabled.call_deferred(false)

## Updates invincibility duration and visual feedback.
func update_invincibility(delta: float) -> void:
	if not hurtbox.invulnerable:
		return

	invincibility_remaining -= delta

	if invincibility_remaining <= 0.0:
		invincibility_remaining = 0.0
		hurtbox.invulnerable = false
		player_sprite.visible = true
		return

	# Flash the player sprite while invincible.
	flash_timer += delta

	if flash_timer >= flash_interval:
		flash_timer = 0.0
		player_sprite.visible = not player_sprite.visible

## Pushes the player away from the incoming attack.
func apply_knockback(source_position: Vector2) -> void:
	# Default to knocking the player backward.
	var knockback_direction: float = -float(facing)

	# Determine the direction away from the attack.
	if source_position != Vector2.INF:
		var difference: float = global_position.x - source_position.x

		if not is_zero_approx(difference):
			knockback_direction = signf(difference)

	# Cancel sprinting.
	end_sprint()

	# Store horizontal knockback for the duration of hitstun.
	knockback_velocity_x = knockback_direction * knockback_strength

	# Apply initial knockback velocity.
	velocity.x = knockback_velocity_x
	velocity.y = -knockback_upward

	# Temporarily prevent normal movement input.
	hitstun_remaining = hitstun_duration

## Enables or disables physical collision with enemies.
func set_enemy_collision_enabled(enabled: bool) -> void:
	# Controls whether the player collides with enemies.
	set_collision_mask_value(ENEMY_BODY_LAYER, enabled)

	# Controls whether enemies collide with the player.
	set_collision_layer_value(PLAYER_BODY_LAYER, enabled)

## Restores enemy collisions independently of invincibility.
func update_enemy_pass_through(delta: float) -> void:
	if enemy_pass_through_remaining <= 0.0:
		return

	enemy_pass_through_remaining = maxf(
		0.0,
		enemy_pass_through_remaining - delta
	)

	if enemy_pass_through_remaining <= 0.0:
		set_enemy_collision_enabled(true)
