class_name ChessLogic
extends RefCounted
## Pure chess rules. Operates on an 8x8 dictionary: {Vector2i: Piece}.
## Coords: (file 0..7 = a..h, rank 0..7 where 0 is White's back rank).

enum Kind { PAWN, KNIGHT, BISHOP, ROOK, QUEEN, KING }

static func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < 8 and c.y >= 0 and c.y < 8

static func legal_moves(board: Dictionary, from: Vector2i) -> Array:
	if not board.has(from):
		return []
	var piece = board[from]
	var moves: Array = []
	match piece.kind:
		Kind.PAWN:
			moves = _pawn_moves(board, from, piece)
		Kind.KNIGHT:
			moves = _step_moves(board, from, piece, [
				Vector2i(1,2), Vector2i(2,1), Vector2i(-1,2), Vector2i(-2,1),
				Vector2i(1,-2), Vector2i(2,-1), Vector2i(-1,-2), Vector2i(-2,-1)])
		Kind.BISHOP:
			moves = _slide_moves(board, from, piece, [Vector2i(1,1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(-1,-1)])
		Kind.ROOK:
			moves = _slide_moves(board, from, piece, [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)])
		Kind.QUEEN:
			moves = _slide_moves(board, from, piece, [
				Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1),
				Vector2i(1,1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(-1,-1)])
		Kind.KING:
			moves = _step_moves(board, from, piece, [
				Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1),
				Vector2i(1,1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(-1,-1)])
	return moves.filter(func(m): return not _move_leaves_king_in_check(board, from, m, piece.side))

static func _pawn_moves(board: Dictionary, from: Vector2i, piece) -> Array:
	var dir: int = 1 if piece.side == 0 else -1
	var start_rank: int = 1 if piece.side == 0 else 6
	var out: Array = []
	var one := Vector2i(from.x, from.y + dir)
	if in_bounds(one) and not board.has(one):
		out.append(one)
		var two := Vector2i(from.x, from.y + 2 * dir)
		if from.y == start_rank and in_bounds(two) and not board.has(two):
			out.append(two)
	for dx in [-1, 1]:
		var diag := Vector2i(from.x + dx, from.y + dir)
		if in_bounds(diag) and board.has(diag) and board[diag].side != piece.side:
			out.append(diag)
	return out

static func _step_moves(board: Dictionary, from: Vector2i, piece, offsets: Array) -> Array:
	var out: Array = []
	for o in offsets:
		var t: Vector2i = from + o
		if not in_bounds(t):
			continue
		if board.has(t) and board[t].side == piece.side:
			continue
		out.append(t)
	return out

static func _slide_moves(board: Dictionary, from: Vector2i, piece, dirs: Array) -> Array:
	var out: Array = []
	for d in dirs:
		var t: Vector2i = from + d
		while in_bounds(t):
			if board.has(t):
				if board[t].side != piece.side:
					out.append(t)
				break
			out.append(t)
			t += d
	return out

static func _find_king(board: Dictionary, side: int) -> Vector2i:
	for coord in board.keys():
		var p = board[coord]
		if p.kind == Kind.KING and p.side == side:
			return coord
	return Vector2i(-1, -1)

static func _move_leaves_king_in_check(board: Dictionary, from: Vector2i, to: Vector2i, side: int) -> bool:
	# Simulate the move on a shallow copy then test threats on our king.
	var snapshot := board.duplicate()
	var moving = snapshot[from]
	snapshot.erase(from)
	snapshot[to] = moving
	var king_at: Vector2i = _find_king(snapshot, side)
	if king_at == Vector2i(-1, -1):
		return false
	return is_square_attacked(snapshot, king_at, 1 - side)

static func is_square_attacked(board: Dictionary, target: Vector2i, by_side: int) -> bool:
	for coord in board.keys():
		var p = board[coord]
		if p.side != by_side:
			continue
		for m in _raw_moves(board, coord, p):
			if m == target:
				return true
	return false

static func _raw_moves(board: Dictionary, from: Vector2i, piece) -> Array:
	# Same as legal_moves minus the self-check filter (used to detect attacks).
	match piece.kind:
		Kind.PAWN:
			var dir: int = 1 if piece.side == 0 else -1
			var out: Array = []
			for dx in [-1, 1]:
				var t := Vector2i(from.x + dx, from.y + dir)
				if in_bounds(t):
					out.append(t)
			return out
		Kind.KNIGHT:
			return _step_moves(board, from, piece, [
				Vector2i(1,2), Vector2i(2,1), Vector2i(-1,2), Vector2i(-2,1),
				Vector2i(1,-2), Vector2i(2,-1), Vector2i(-1,-2), Vector2i(-2,-1)])
		Kind.BISHOP:
			return _slide_moves(board, from, piece, [Vector2i(1,1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(-1,-1)])
		Kind.ROOK:
			return _slide_moves(board, from, piece, [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)])
		Kind.QUEEN:
			return _slide_moves(board, from, piece, [
				Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1),
				Vector2i(1,1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(-1,-1)])
		Kind.KING:
			return _step_moves(board, from, piece, [
				Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1),
				Vector2i(1,1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(-1,-1)])
	return []

static func has_any_legal_move(board: Dictionary, side: int) -> bool:
	for coord in board.keys():
		if board[coord].side != side:
			continue
		if legal_moves(board, coord).size() > 0:
			return true
	return false

static func in_check(board: Dictionary, side: int) -> bool:
	var king: Vector2i = _find_king(board, side)
	if king == Vector2i(-1, -1):
		return false
	return is_square_attacked(board, king, 1 - side)
