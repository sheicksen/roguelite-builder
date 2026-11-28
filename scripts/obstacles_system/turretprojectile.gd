## Projectile that flies in a straight line and damages the player on contact.

class_name TurretProjectile extends Obstacle

var direction: Vector2
var speed: float
var damage: int
var lifetime: float

func _init(_direction: Vector2, _speed: float = 150.0, _damage: int = 1, _lifetime: float = 3.0, _size: Vector2 = Vector2(6, 6)) -> void:
	direction = _direction
	speed = _speed
	damage = _damage
	lifetime = _lifetime
	hitbox_size = _size  # inherited from Obstacle

func _setup() -> void:
	# Layer 1 is the player
	var attack := AttackStats.new(damage, BaseStats.DamageType.DEFAULT, [1])

	# Last argument (true) makes the hitbox emit hit_made so we can disappear on impact
	var hitbox := Hitbox.new(attack, 0.0, _make_shape(), null, true)
	hitbox.hit_made.connect(_on_hit_made)
	add_child(hitbox)

	# Safety net: despawn if it never hits anything
	get_tree().create_timer(lifetime).timeout.connect(queue_free)
	queue_redraw()

func _physics_process(delta: float) -> void:
	position += direction * speed * delta

func _on_hit_made(_attacker, _target) -> void:
	queue_free()

func _draw() -> void:
	# Placeholder visual. Delete this when you have a sprite.
	draw_circle(Vector2.ZERO, hitbox_size.x, Color.ORANGE_RED)
