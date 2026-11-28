## Spike obstacle: damages the player on contact.

class_name Spike extends Obstacle

@export var damage: int = 1

func _setup() -> void:
	# Layer 1 is the player, so it only damages the player's hurtbox
	var attack := AttackStats.new(damage, BaseStats.DamageType.DEFAULT, [1])
	var hitbox := Hitbox.new(attack, 0.0, _make_shape())  # 0.0 = permanent
	add_child(hitbox)
