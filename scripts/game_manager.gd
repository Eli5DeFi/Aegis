extends Node
## Global singleton. Tracks turn, gold pools, pending wager, and game result.

enum Side { WHITE, BLACK }
enum Phase { CHOOSE_MOVE, WAGER, DUEL, GAME_OVER }

signal turn_changed(side: int)
signal gold_changed(white: int, black: int)
signal phase_changed(phase: int)
signal game_over(winner: int, reason: String)
signal log_message(text: String)

const STARTING_GOLD := 20

var turn: int = Side.WHITE
var phase: int = Phase.CHOOSE_MOVE
var gold := {Side.WHITE: STARTING_GOLD, Side.BLACK: STARTING_GOLD}
var pending_stake: int = 0
var pending_move: Dictionary = {}  # {from: Vector2i, to: Vector2i, attacker, defender}

func reset() -> void:
	turn = Side.WHITE
	phase = Phase.CHOOSE_MOVE
	gold = {Side.WHITE: STARTING_GOLD, Side.BLACK: STARTING_GOLD}
	pending_stake = 0
	pending_move.clear()
	emit_signal("turn_changed", turn)
	emit_signal("gold_changed", gold[Side.WHITE], gold[Side.BLACK])
	emit_signal("phase_changed", phase)

func set_phase(new_phase: int) -> void:
	phase = new_phase
	emit_signal("phase_changed", phase)

func end_turn() -> void:
	turn = Side.BLACK if turn == Side.WHITE else Side.WHITE
	pending_stake = 0
	pending_move.clear()
	set_phase(Phase.CHOOSE_MOVE)
	emit_signal("turn_changed", turn)

func award_pot(winner: int, amount: int) -> void:
	# Both sides already escrowed into the pot during the wager phase,
	# so awarding is a pure credit to the winner.
	gold[winner] += amount
	emit_signal("gold_changed", gold[Side.WHITE], gold[Side.BLACK])

func deduct_stake(side: int, amount: int) -> bool:
	if gold[side] < amount:
		return false
	gold[side] -= amount
	emit_signal("gold_changed", gold[Side.WHITE], gold[Side.BLACK])
	return true

func declare_victory(winner: int, reason: String) -> void:
	set_phase(Phase.GAME_OVER)
	emit_signal("game_over", winner, reason)

func side_name(s: int) -> String:
	return "White" if s == Side.WHITE else "Black"
