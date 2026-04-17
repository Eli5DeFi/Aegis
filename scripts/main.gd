extends Control
## Main menu. "Play" loads the board + HUD; "Quit" exits.

@onready var play_btn: Button = $V/Play
@onready var quit_btn: Button = $V/Quit

const BoardScene := preload("res://scenes/Board.tscn")
const HUDScene := preload("res://scenes/HUD.tscn")

func _ready() -> void:
	play_btn.pressed.connect(_on_play)
	quit_btn.pressed.connect(func(): get_tree().quit())

func _on_play() -> void:
	var root := get_tree().root
	var board: Node = BoardScene.instantiate()
	var hud: Node = HUDScene.instantiate()
	root.add_child(board)
	root.add_child(hud)
	hud.call("bind_board", board)
	queue_free()
