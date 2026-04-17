extends CanvasLayer
## HUD: turn banner, gold totals, hero info, wager modal, duel log, game over.

@onready var turn_label: Label = $Top/Turn
@onready var white_gold: Label = $Top/WhiteGold
@onready var black_gold: Label = $Top/BlackGold
@onready var hero_panel: PanelContainer = $HeroPanel
@onready var hero_text: RichTextLabel = $HeroPanel/Text
@onready var wager_panel: PanelContainer = $WagerPanel
@onready var wager_slider: HSlider = $WagerPanel/V/Slider
@onready var wager_value: Label = $WagerPanel/V/Value
@onready var wager_confirm: Button = $WagerPanel/V/Buttons/Confirm
@onready var wager_fold: Button = $WagerPanel/V/Buttons/Fold
@onready var log_label: RichTextLabel = $LogPanel/Text
@onready var gameover_panel: PanelContainer = $GameOverPanel
@onready var gameover_label: Label = $GameOverPanel/V/Label
@onready var gameover_restart: Button = $GameOverPanel/V/Restart

var board: Node = null
var pending_from: Vector2i
var pending_to: Vector2i
var pending_is_capture: bool

func bind_board(b: Node) -> void:
	board = b
	b.move_requested.connect(_on_move_requested)
	b.duel_resolved.connect(_on_duel_resolved)
	b.hero_info.connect(_on_hero_info)
	GameManager.turn_changed.connect(_on_turn_changed)
	GameManager.gold_changed.connect(_on_gold_changed)
	GameManager.game_over.connect(_on_game_over)
	GameManager.log_message.connect(_append_log)
	_on_turn_changed(GameManager.turn)
	_on_gold_changed(GameManager.gold[0], GameManager.gold[1])
	wager_panel.hide()
	gameover_panel.hide()
	hero_panel.hide()
	wager_slider.value_changed.connect(_on_wager_changed)
	wager_confirm.pressed.connect(_on_wager_confirm)
	wager_fold.pressed.connect(_on_wager_fold)
	gameover_restart.pressed.connect(func():
		get_tree().reload_current_scene())

func _on_turn_changed(side: int) -> void:
	turn_label.text = "%s to move" % GameManager.side_name(side)

func _on_gold_changed(w: int, b: int) -> void:
	white_gold.text = "White: %d g" % w
	black_gold.text = "Black: %d g" % b

func _on_hero_info(_coord: Vector2i, piece) -> void:
	hero_panel.show()
	hero_text.text = "[b]%s[/b]\nHP %d / %d    ATK %d" % [piece.hero_name(), piece.hp, piece.max_hp, piece.atk]

func _on_move_requested(from: Vector2i, to: Vector2i, is_capture: bool) -> void:
	pending_from = from
	pending_to = to
	pending_is_capture = is_capture
	if is_capture:
		var max_stake: int = GameManager.gold[GameManager.turn]
		wager_slider.min_value = 0
		wager_slider.max_value = max_stake
		wager_slider.value = min(3, max_stake)
		_on_wager_changed(wager_slider.value)
		wager_panel.show()
		GameManager.set_phase(GameManager.Phase.WAGER)
	else:
		# Quiet move — commit immediately.
		board.commit_move(from, to)

func _on_wager_changed(v: float) -> void:
	wager_value.text = "Stake: %d g" % int(v)

func _on_wager_confirm() -> void:
	var stake: int = int(wager_slider.value)
	if not GameManager.deduct_stake(GameManager.turn, stake):
		_append_log("[color=red]Not enough gold[/color]")
		return
	# Matching stake from defender side (auto-call for now; AI lever later).
	var defender_side: int = 1 - GameManager.turn
	var defender_paid: int = min(stake, GameManager.gold[defender_side])
	GameManager.gold[defender_side] -= defender_paid
	GameManager.emit_signal("gold_changed", GameManager.gold[0], GameManager.gold[1])
	GameManager.pending_stake = stake + defender_paid
	_append_log("Stake set to [b]%d g[/b] (pot %d)" % [stake, GameManager.pending_stake])
	wager_panel.hide()
	GameManager.set_phase(GameManager.Phase.DUEL)
	board.commit_move(pending_from, pending_to)

func _on_wager_fold() -> void:
	# Attacker walks away; selection cleared, no gold changes.
	wager_panel.hide()
	board.clear_highlights()
	GameManager.set_phase(GameManager.Phase.CHOOSE_MOVE)
	_append_log("Attacker stood down.")

func _on_duel_resolved(r: Dictionary) -> void:
	var line := "Duel! Atk %d vs Def %d" % [r.atk_roll, r.def_roll]
	if r.defender_died:
		line += " — [color=gold]defender slain[/color]"
	elif r.attacker_died:
		line += " — [color=red]attacker slain[/color]"
	else:
		line += " — attacker -%d / defender -%d" % [r.damage_to_attacker, r.damage_to_defender]
	_append_log(line)

func _on_game_over(winner: int, reason: String) -> void:
	gameover_panel.show()
	if winner == -1:
		gameover_label.text = "Draw: %s" % reason
	else:
		gameover_label.text = "%s wins — %s" % [GameManager.side_name(winner), reason]

func _append_log(text: String) -> void:
	log_label.append_text(text + "\n")
