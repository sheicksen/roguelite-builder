extends GutTest

var player: Player
var enemy: BaseEnemy


func before_each() -> void:
	player = load("res://scenes/Player.tscn").instantiate()
	enemy = load("res://scenes/Enemy.tscn").instantiate()

	enemy.contact_damage = 10
	enemy.contact_damage_enabled = true

	add_child_autofree(player)
	add_child_autofree(enemy)

	# Disable automatic movement and processing.
	# Tests will control contact damage manually.
	player.set_physics_process(false)
	enemy.set_physics_process(false)
	enemy.set_process(false)

	player.global_position = Vector2(100, 100)
	enemy.global_position = Vector2(120, 100)

	# Allow Godot to register overlapping collision areas.
	await get_tree().physics_frame
	await get_tree().physics_frame


## Verify contact damage initialization.
func test_contact_area_created() -> void:
	assert_not_null(enemy.contact_area)
	assert_true(enemy.contact_area.monitoring)
	assert_false(enemy.contact_area.monitorable)


## Verify touching an enemy damages the player.
func test_enemy_contact_damages_player() -> void:
	enemy.update_contact_damage()

	assert_eq(player.stats.health, 90)


## Verify contact damage activates invincibility.
func test_contact_damage_activates_invincibility() -> void:
	enemy.update_contact_damage()

	assert_true(player.hurtbox.invulnerable)


## Verify repeated contact respects invincibility.
func test_contact_damage_respects_invincibility() -> void:
	for i in range(10):
		enemy.update_contact_damage()

	assert_eq(player.stats.health, 90)


## Verify damage resumes after invincibility expires.
func test_contact_damage_resumes_after_invincibility() -> void:
	enemy.update_contact_damage()

	player.update_invincibility(
		player.invincibility_duration + 0.01
	)

	enemy.update_contact_damage()

	assert_eq(player.stats.health, 80)


## Verify contact damage can be disabled.
func test_contact_damage_disabled() -> void:
	enemy.contact_damage_enabled = false

	enemy.update_contact_damage()

	assert_eq(player.stats.health, 100)


## Verify contact damage is configurable.
func test_custom_contact_damage() -> void:
	enemy.contact_damage = 25

	enemy.update_contact_damage()

	assert_eq(player.stats.health, 75)


## Verify zero contact damage is harmless.
func test_zero_contact_damage() -> void:
	enemy.contact_damage = 0

	enemy.update_contact_damage()

	assert_eq(player.stats.health, 100)
	assert_false(player.hurtbox.invulnerable)


## Verify enemies do not damage themselves.
func test_contact_damage_does_not_hurt_enemy() -> void:
	enemy.update_contact_damage()

	assert_eq(enemy.stats.health, enemy.max_health)


## Verify knockback away from an enemy on the right.
func test_contact_knockback_from_right() -> void:
	enemy.update_contact_damage()

	assert_true(player.knockback_velocity_x < 0.0)


## Verify knockback away from an enemy on the left.
func test_contact_knockback_from_left() -> void:
	enemy.global_position = Vector2(80, 100)

	await get_tree().physics_frame
	await get_tree().physics_frame

	enemy.update_contact_damage()

	assert_true(player.knockback_velocity_x > 0.0)


## Verify distant enemies cannot deal contact damage.
func test_no_damage_without_contact() -> void:
	enemy.global_position = Vector2(500, 100)

	await get_tree().physics_frame
	await get_tree().physics_frame

	enemy.update_contact_damage()

	assert_eq(player.stats.health, 100)


## Verify dead enemies cannot deal contact damage.
func test_dead_enemy_cannot_deal_contact_damage() -> void:
	enemy.stats.health = 0

	enemy.update_contact_damage()

	assert_eq(player.stats.health, 100)


## Verify contact damage activates hitstun.
func test_contact_damage_activates_hitstun() -> void:
	enemy.update_contact_damage()

	assert_eq(
		player.hitstun_remaining,
		player.hitstun_duration
	)
