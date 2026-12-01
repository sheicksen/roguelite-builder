extends GutTest

var player: Player
var attack: AttackStats


func before_each() -> void:
	player = load("res://scenes/Player.tscn").instantiate()
	add_child_autofree(player)

	# Manually control physics and timers during testing.
	player.set_physics_process(false)

	attack = AttackStats.new(
		20,
		BaseStats.DamageType.DEFAULT,
		[BaseStats.Faction.PLAYER]
	)


## Verify that the player receives damage.
func test_player_takes_damage() -> void:
	player.hurtbox.receive_hit(attack)

	assert_eq(player.stats.health, 80)
	assert_true(player.hurtbox.invulnerable)


## Verify that invincibility prevents additional damage.
func test_invincibility_prevents_damage() -> void:
	player.hurtbox.receive_hit(attack)
	player.hurtbox.receive_hit(attack)

	assert_eq(player.stats.health, 80)


## Verify that damage can occur again after invincibility.
func test_invincibility_expires() -> void:
	player.hurtbox.receive_hit(attack)

	player.update_invincibility(
		player.invincibility_duration + 0.01
	)

	assert_false(player.hurtbox.invulnerable)

	player.hurtbox.receive_hit(attack)

	assert_eq(player.stats.health, 60)


## Verify knockback from an attack on the left.
func test_knockback_from_left() -> void:
	var source := player.global_position + Vector2(-100, 0)

	player.hurtbox.receive_hit(attack, source)

	assert_eq(
		player.knockback_velocity_x,
		player.knockback_strength
	)

	assert_true(player.velocity.x > 0.0)


## Verify knockback from an attack on the right.
func test_knockback_from_right() -> void:
	var source := player.global_position + Vector2(100, 0)

	player.hurtbox.receive_hit(attack, source)

	assert_eq(
		player.knockback_velocity_x,
		-player.knockback_strength
	)

	assert_true(player.velocity.x < 0.0)


## Verify that player facing does not determine knockback.
func test_knockback_independent_of_facing() -> void:
	player.facing = -1

	var source := player.global_position + Vector2(100, 0)

	player.hurtbox.receive_hit(attack, source)

	assert_true(player.velocity.x < 0.0)


## Verify upward knockback.
func test_vertical_knockback() -> void:
	player.hurtbox.receive_hit(attack)

	assert_eq(
		player.velocity.y,
		-player.knockback_upward
	)


## Verify that damage activates hitstun.
func test_damage_activates_hitstun() -> void:
	player.hurtbox.receive_hit(attack)

	assert_eq(
		player.hitstun_remaining,
		player.hitstun_duration
	)


## Verify horizontal knockback persists during hitstun.
func test_knockback_persists_during_hitstun() -> void:
	var source := player.global_position + Vector2(100, 0)

	player.hurtbox.receive_hit(attack, source)

	var starting_x := player.global_position.x

	player._physics_process(0.016)

	assert_true(player.global_position.x < starting_x)
	assert_true(player.hitstun_remaining > 0.0)


## Verify enemy collision is disabled after taking damage.
func test_enemy_collision_disabled_on_damage() -> void:
	player.hurtbox.receive_hit(attack)

	# Allow deferred collision changes to execute.
	await get_tree().process_frame

	assert_false(
		player.get_collision_mask_value(4)
	)

	assert_false(
		player.get_collision_layer_value(5)
	)


## Verify terrain collision remains active.
func test_terrain_collision_preserved() -> void:
	player.hurtbox.receive_hit(attack)

	await get_tree().process_frame

	assert_true(player.get_collision_mask_value(1))
	assert_true(player.get_collision_mask_value(2))


## Verify enemy collisions return before damage immunity ends.
func test_enemy_collision_restored_before_invincibility() -> void:
	player.hurtbox.receive_hit(attack)

	await get_tree().process_frame

	player.update_enemy_pass_through(
		player.enemy_pass_through_duration + 0.01
	)

	assert_true(player.get_collision_mask_value(4))
	assert_true(player.get_collision_layer_value(5))
	assert_true(player.hurtbox.invulnerable)


## Verify the sprite flashes during invincibility.
func test_sprite_flashes_during_invincibility() -> void:
	player.hurtbox.receive_hit(attack)

	var original_visibility := player.player_sprite.visible

	player.update_invincibility(
		player.flash_interval + 0.01
	)

	assert_ne(
		player.player_sprite.visible,
		original_visibility
	)


## Verify the sprite becomes visible after invincibility.
func test_sprite_visibility_restored() -> void:
	player.hurtbox.receive_hit(attack)
	player.player_sprite.visible = false

	player.update_invincibility(
		player.invincibility_duration + 0.01
	)

	assert_true(player.player_sprite.visible)

## Verify that zero pass-through duration preserves enemy collisions.
func test_zero_pass_through_preserves_collision() -> void:
	player.enemy_pass_through_duration = 0.0

	player.hurtbox.receive_hit(attack)

	await get_tree().process_frame

	assert_true(player.get_collision_mask_value(4))
	assert_true(player.get_collision_layer_value(5))
	assert_true(player.hurtbox.invulnerable)
