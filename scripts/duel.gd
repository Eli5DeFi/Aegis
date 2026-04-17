class_name Duel
extends RefCounted
## Resolves attacker-vs-defender duels. Returns a structured result for the HUD/board.

static func resolve(attacker, defender, rng: RandomNumberGenerator) -> Dictionary:
	var atk_roll: int = rng.randi_range(1, 6) + attacker.atk
	var def_roll: int = rng.randi_range(1, 6) + defender.atk
	var result := {
		"atk_roll": atk_roll,
		"def_roll": def_roll,
		"attacker_won": false,
		"attacker_died": false,
		"defender_died": false,
		"damage_to_defender": 0,
		"damage_to_attacker": 0,
	}
	if atk_roll > def_roll:
		var dmg: int = atk_roll - def_roll
		defender.hp -= dmg
		result.damage_to_defender = dmg
		if defender.hp <= 0:
			result.defender_died = true
			result.attacker_won = true
		else:
			result.attacker_won = true
	elif def_roll > atk_roll:
		var dmg: int = def_roll - atk_roll
		attacker.hp -= dmg
		result.damage_to_attacker = dmg
		if attacker.hp <= 0:
			result.attacker_died = true
	# Ties: both survive with a glancing blow (1 dmg each).
	else:
		attacker.hp -= 1
		defender.hp -= 1
		result.damage_to_attacker = 1
		result.damage_to_defender = 1
		if attacker.hp <= 0:
			result.attacker_died = true
		if defender.hp <= 0:
			result.defender_died = true
	return result
