# Aegis: High-Stakes Heroes Chess — Game Plan

A 3D tactical chess built in **Godot 4** where every piece is a hero with HP and
abilities, and every move can be wagered. Lose a duel, lose the piece AND the stake.

## 1. Core Pitch

Classic chess moves, but captures are resolved as **duels** between heroes with
HP and attack stats. Before each turn, the active player places a **stake** from
their gold pool; the defender can call, fold, or raise. The winner of the duel
takes the stake — so tempo, position, and bankroll all matter.

## 2. Hero Roster (maps to classic chess pieces)

| Chess Piece | Hero         | HP | ATK | Ability                                        |
|-------------|--------------|----|-----|------------------------------------------------|
| Pawn        | Footman      | 2  | 1   | Promotes on rank 8 to any fallen hero          |
| Knight      | Cavalier     | 3  | 2   | Ignores terrain; +1 ATK on the charge          |
| Bishop      | Priestess    | 2  | 1   | Once per game: heal an allied hero to full HP  |
| Rook        | Guardian     | 4  | 2   | Gains +1 ATK when defending the King           |
| Queen       | Sorceress    | 3  | 3   | Once per game: teleport to any empty tile      |
| King        | Champion     | 5  | 2   | If reduced to 1 HP, declares Last Stand (+2 ATK) |

Heroes are rendered with stacked primitive meshes (capsule body, sphere head,
cone hat, weapons as boxes/cylinders). No external art needed.

## 3. High-Stakes Layer

- **Gold pool**: each side starts with 20 gold.
- **Wager**: before every move, active player declares a stake (0 – remaining gold).
- **Duel** (only on capture):
  - Both heroes roll `1..6 + ATK`.
  - Loser takes `HP damage = delta`. If HP <= 0, hero dies and the tile goes
    to the winner.
  - If attacker loses but survives, attacker returns to origin tile.
- **Payouts**:
  - Winner of duel takes `2 * stake`.
  - If defender folds pre-duel, attacker takes tile for free but earns only
    `stake / 2` and defending hero retreats one tile (if possible).
- **Bankroll loss condition**: run out of gold AND lose a piece on the same turn → forfeit.

## 4. Win Conditions

1. Classic checkmate of the enemy King.
2. Slay the King in a duel (checkmate shortcut).
3. Opponent bankrupt-forfeits.

## 5. Project Layout

```
/project.godot            Godot 4 project config (autoloads GameManager)
/icon.svg                 Project icon
/GAMEPLAN.md              This doc
/scenes/
    Main.tscn             Main menu
    Board.tscn            3D board + camera + lights
    Piece.tscn            Generic hero piece (visual swaps by type)
    HUD.tscn              Turn indicator, gold, stake, duel panel
/scripts/
    game_manager.gd       Global singleton: turn state, gold, wagers
    board.gd              Board grid, tile highlights, input routing
    piece.gd              Hero stats, visuals, movement shapes
    chess_logic.gd        Pure chess rule helpers (legal moves, check)
    duel.gd               Duel resolution
    hud.gd                UI wiring
    main.gd               Menu -> board
```

## 6. Controls

- **Left-click** a friendly piece to select; legal tiles highlight green,
  captures highlight red.
- **Left-click** a highlighted tile to declare the move. A wager modal opens.
- **Right-click drag** orbits the camera.
- **Esc** returns to menu.

## 7. Milestones

1. **M1 Skeleton** — project builds, board renders, pieces spawn. ✅
2. **M2 Rules** — legal moves, turn switching, check detection. ✅
3. **M3 Stakes** — gold, wager modal, duel resolution. ✅
4. **M4 Polish** — particles on duel, camera shake, sfx hooks (stubbed).
5. **M5 AI** — minimax opponent that also plays the wager meta-game.

This repo ships M1–M3. M4/M5 are stubs with TODOs.
