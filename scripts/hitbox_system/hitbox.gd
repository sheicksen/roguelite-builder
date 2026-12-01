class_name Hitbox extends Area2D
## Detects target Hurtbox. Inflicts stat changes determined by its AttackStats object on overlap.
##
## Hitbox is a 2D region that triggers stat changes on overlap with [b]Hurtbox[/b].
## Useful for enemies, abilities, and obstacles that inflict slowness, damage, etc. to anything
## with a Hurtbox.
## Target layer(s) and stats are determined by the AttackStats passed into _attack_effects.
## [br][br]
## Emits signal [b]hit_made[/b] with references to self and defending Hurtbox when emit_signal is enabled.

signal hit_made(attacker, target)

var attack_effects: AttackStats ## Determines target Hurtbox layers and stat changes
var hitbox_lifetime: float ## Seconds until hitbox is freed. Permanent if 0.0
var shape: Shape2D ## Shape of the Hitbox
var hit_log: HitLog ## Optional. Prevents repeat interactions with Hurtbox.
var emit_signal: bool ## Optional. Enables the hit_made signal.

## Horizontal direction of the attack.
## -1 = left, 0 = unspecified, 1 = right.
var attack_direction: int = 0


func _init(
	_attack_effects: AttackStats,
	_hitbox_lifetime: float,
	_shape: Shape2D,
	_hit_log: HitLog = null,
	_emit_signal: bool = false
) -> void:
	attack_effects = _attack_effects
	hitbox_lifetime = _hitbox_lifetime
	shape = _shape
	hit_log = _hit_log
	emit_signal = _emit_signal


func _ready() -> void:
	monitorable = false
	area_entered.connect(_on_area_entered)

	# Set the lifetime of temporary hitboxes.
	if hitbox_lifetime > 0.0:
		var timer = Timer.new()
		add_child(timer)
		timer.timeout.connect(queue_free)
		timer.call_deferred("start", hitbox_lifetime)

	# Create the collision shape.
	if shape:
		var collision_shape = CollisionShape2D.new()
		collision_shape.shape = shape
		add_child(collision_shape)

	# Disable default collision layers and masks.
	set_collision_mask_value(1, false)
	set_collision_layer_value(1, false)

	# Enable collision masks for affected targets.
	for i in attack_effects.targets:
		set_collision_mask_value(i, true)


func _on_area_entered(target: Area2D) -> void:
	if not target.has_method("receive_hit"):
		return

	# Track destructible tiles individually.
	var hurtbox_owner: Node = target.get_parent()

	if target is TerrainHurtbox:
		hurtbox_owner = target

	if hit_log:
		if hit_log.has_hit(hurtbox_owner):
			return

		hit_log.log_hit(hurtbox_owner)

	if target is Hurtbox:
		var entity_hurtbox := target as Hurtbox
		var source_position: Vector2 = global_position

		# Use the attack direction rather than the hitbox
		# center when the direction is known.
		if attack_direction != 0:
			source_position.x = (
				entity_hurtbox.global_position.x
				- float(attack_direction) * 100.0
			)

		entity_hurtbox.receive_hit(
			attack_effects,
			source_position
		)
	else:
		target.receive_hit(attack_effects)

	if emit_signal:
		hit_made.emit(owner, target)
