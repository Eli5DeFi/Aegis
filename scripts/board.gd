extends Node3D
## 3D chess board. Owns the grid dictionary, spawns heroes, handles input,
## and exposes signals the HUD hooks into.

const PieceScript := preload("res://scripts/piece.gd")
const ChessLogicScript := preload("res://scripts/chess_logic.gd")
const DuelScript := preload("res://scripts/duel.gd")

const TILE_SIZE := 1.0
const BOARD_ORIGIN := Vector3(-3.5, 0, -3.5)

signal move_requested(from: Vector2i, to: Vector2i, is_capture: bool)
signal duel_resolved(result: Dictionary)
signal hero_info(coord: Vector2i, piece)

var pieces: Dictionary = {}           # Vector2i -> Piece
var tile_meshes: Dictionary = {}      # Vector2i -> MeshInstance3D
var highlighted: Array[Vector2i] = []
var selected: Vector2i = Vector2i(-1, -1)
var rng := RandomNumberGenerator.new()
var input_locked: bool = false

@onready var pieces_root: Node3D = $Pieces
@onready var tiles_root: Node3D = $Tiles
@onready var highlight_root: Node3D = $Highlights

func _ready() -> void:
	rng.randomize()
	_build_tiles()
	_setup_initial_position()
	GameManager.reset()

func _build_tiles() -> void:
	for x in range(8):
		for y in range(8):
			var tile := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(TILE_SIZE, 0.1, TILE_SIZE)
			tile.mesh = box
			var dark: bool = (x + y) % 2 == 0
			tile.material_override = _tile_material(
				Color(0.82, 0.75, 0.6) if not dark else Color(0.32, 0.24, 0.2))
			tile.position = _coord_to_world(Vector2i(x, y)) + Vector3(0, -0.05, 0)
			tile.name = "Tile_%d_%d" % [x, y]
			tiles_root.add_child(tile)
			tile_meshes[Vector2i(x, y)] = tile

			# Collision body for click-picking.
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var box_shape := BoxShape3D.new()
			box_shape.size = Vector3(TILE_SIZE, 0.1, TILE_SIZE)
			shape.shape = box_shape
			body.add_child(shape)
			body.position = tile.position
			body.set_meta("coord", Vector2i(x, y))
			body.input_ray_pickable = true
			body.input_event.connect(_on_tile_input.bind(Vector2i(x, y)))
			tiles_root.add_child(body)

func _tile_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m

func _coord_to_world(c: Vector2i) -> Vector3:
	return BOARD_ORIGIN + Vector3(c.x * TILE_SIZE, 0, c.y * TILE_SIZE)

func _spawn_piece(kind: int, side: int, coord: Vector2i) -> void:
	var p: Piece = PieceScript.new()
	p.kind = kind
	p.side = side
	p.board_coord = coord
	pieces_root.add_child(p)
	p.position = _coord_to_world(coord)
	if side == 1:
		p.rotation_degrees.y = 180
	pieces[coord] = p

func _setup_initial_position() -> void:
	# Back ranks.
	var back := [3, 1, 2, 4, 5, 2, 1, 3]  # Kind: Rook Knight Bishop Queen King Bishop Knight Rook
	for x in range(8):
		_spawn_piece(back[x], 0, Vector2i(x, 0))
		_spawn_piece(0, 0, Vector2i(x, 1))           # White pawns
		_spawn_piece(0, 1, Vector2i(x, 6))           # Black pawns
		_spawn_piece(back[x], 1, Vector2i(x, 7))

func _on_tile_input(_cam: Node, event: InputEvent, _pos: Vector3, _norm: Vector3, _idx: int, coord: Vector2i) -> void:
	if input_locked:
		return
	if GameManager.phase != GameManager.Phase.CHOOSE_MOVE:
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	_handle_click(coord)

func _handle_click(coord: Vector2i) -> void:
	# If a friendly piece is here, select it.
	if pieces.has(coord) and pieces[coord].side == GameManager.turn:
		selected = coord
		emit_signal("hero_info", coord, pieces[coord])
		_refresh_highlights(ChessLogicScript.legal_moves(_logic_board(), coord))
		return
	# Otherwise, if a selection exists and this is a legal target, propose the move.
	if selected == Vector2i(-1, -1):
		return
	if coord in highlighted:
		var is_capture: bool = pieces.has(coord)
		emit_signal("move_requested", selected, coord, is_capture)

func _logic_board() -> Dictionary:
	# Map of coord -> tiny record the logic layer wants.
	var out := {}
	for c in pieces.keys():
		var p = pieces[c]
		out[c] = {"kind": p.kind, "side": p.side}
	return out

func _refresh_highlights(legal: Array) -> void:
	for child in highlight_root.get_children():
		child.queue_free()
	highlighted.clear()
	for m in legal:
		highlighted.append(m)
		var marker := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.3
		mesh.bottom_radius = 0.3
		mesh.height = 0.02
		marker.mesh = mesh
		var color := Color(0.9, 0.2, 0.2, 0.7) if pieces.has(m) else Color(0.3, 0.9, 0.4, 0.6)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.8
		marker.material_override = mat
		marker.position = _coord_to_world(m) + Vector3(0, 0.02, 0)
		highlight_root.add_child(marker)

func clear_highlights() -> void:
	_refresh_highlights([])
	selected = Vector2i(-1, -1)

## Called by the HUD after the wager has been accepted.
func commit_move(from: Vector2i, to: Vector2i) -> void:
	input_locked = true
	var attacker: Piece = pieces[from]
	var defender: Piece = pieces.get(to, null)
	if defender != null:
		var result: Dictionary = DuelScript.resolve(attacker, defender, rng)
		emit_signal("duel_resolved", result)
		var pot: int = GameManager.pending_stake
		if result.attacker_won and result.defender_died:
			GameManager.award_pot(attacker.side, pot)
			var captured_kind: int = defender.kind
			var captured_side: int = defender.side
			defender.queue_free()
			pieces.erase(to)
			_place(attacker, to)
			_post_capture_check(captured_kind, captured_side, attacker)
		elif result.attacker_died:
			GameManager.award_pot(defender.side, pot)
			attacker.queue_free()
			pieces.erase(from)
		else:
			# Both survived — winner takes half the pot, other half returned.
			var half: int = pot / 2
			if result.attacker_won:
				GameManager.award_pot(attacker.side, half + (pot - half))
			else:
				GameManager.award_pot(defender.side, half + (pot - half))
	else:
		_place(attacker, to)
	clear_highlights()
	_check_end_conditions()
	GameManager.end_turn()
	input_locked = false

func _place(piece: Piece, to: Vector2i) -> void:
	pieces.erase(piece.board_coord)
	piece.board_coord = to
	pieces[to] = piece
	var tween := create_tween()
	tween.tween_property(piece, "position", _coord_to_world(to), 0.25)

func _post_capture_check(captured_kind: int, captured_side: int, attacker: Piece) -> void:
	if captured_kind == ChessLogicScript.Kind.KING:
		GameManager.declare_victory(attacker.side, "%s's Champion has fallen in a duel" % GameManager.side_name(captured_side))

func _check_end_conditions() -> void:
	var other: int = 1 - GameManager.turn
	if not ChessLogicScript.has_any_legal_move(_logic_board(), other):
		if ChessLogicScript.in_check(_logic_board(), other):
			GameManager.declare_victory(GameManager.turn, "Checkmate")
		else:
			GameManager.declare_victory(-1, "Stalemate")

func get_piece(coord: Vector2i) -> Piece:
	return pieces.get(coord, null)
