## Landmine: damages the player once on initial contact, then deactivates.

class_name Landmine extends Obstacle

@export var damage: int = 10
@export var remove_after_hit: bool = false  # also delete the whole trap after it fires

var hitbox: Hitbox

func _setup() -> void:
	var attack := AttackStats.new(damage, BaseStats.DamageType.DEFAULT, [1])
	#player on layer 1
	# 5th argument (true) makes the hitbox emit hit_made so we know when it fired
	hitbox = Hitbox.new(attack, 0.0, _make_shape(), null, true)
	hitbox.hit_made.connect(_on_hit_made)
	add_child(hitbox)

func _on_hit_made(_attacker, _target) -> void:
	# queue_free is deferred, so the hit that triggered this still goes through
	hitbox.queue_free()
	if remove_after_hit:
		queue_free()
