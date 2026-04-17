class_name Piece
extends Node3D
## A single hero. Stats live here; the 3D visual is built procedurally
## from primitive meshes so no external art is required.

@export var kind: int = 0  # matches ChessLogic.Kind
@export var side: int = 0  # 0 = White, 1 = Black

var max_hp: int = 2
var hp: int = 2
var atk: int = 1
var board_coord: Vector2i = Vector2i.ZERO

# One-shot abilities.
var heal_used: bool = false
var teleport_used: bool = false

const HERO_NAMES := {
	0: "Footman",   # Pawn
	1: "Cavalier",  # Knight
	2: "Priestess", # Bishop
	3: "Guardian",  # Rook
	4: "Sorceress", # Queen
	5: "Champion",  # King
}

func _ready() -> void:
	_apply_stats()
	_build_visual()

func _apply_stats() -> void:
	match kind:
		0:
			max_hp = 2; atk = 1
		1:
			max_hp = 3; atk = 2
		2:
			max_hp = 2; atk = 1
		3:
			max_hp = 4; atk = 2
		4:
			max_hp = 3; atk = 3
		5:
			max_hp = 5; atk = 2
	hp = max_hp

func hero_name() -> String:
	return HERO_NAMES.get(kind, "Hero")

## Build a stacked-primitive 3D hero. Colors differ by side; silhouette by kind.
func _build_visual() -> void:
	var root := Node3D.new()
	root.name = "Visual"
	add_child(root)

	var team_color: Color = Color(0.95, 0.9, 0.78) if side == 0 else Color(0.18, 0.13, 0.2)
	var trim_color: Color = Color(0.83, 0.69, 0.22) if side == 0 else Color(0.55, 0.15, 0.35)

	# Pedestal.
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.42
	base_mesh.bottom_radius = 0.45
	base_mesh.height = 0.1
	base.mesh = base_mesh
	base.material_override = _solid_material(trim_color)
	base.position = Vector3(0, 0.05, 0)
	root.add_child(base)

	# Body (capsule).
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.22
	body_mesh.height = 0.9
	body.mesh = body_mesh
	body.material_override = _solid_material(team_color)
	body.position = Vector3(0, 0.55, 0)
	root.add_child(body)

	# Head (sphere).
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.15
	head_mesh.height = 0.3
	head.mesh = head_mesh
	head.material_override = _solid_material(Color(0.96, 0.84, 0.7) if side == 0 else Color(0.45, 0.35, 0.32))
	head.position = Vector3(0, 1.15, 0)
	root.add_child(head)

	# Kind-specific silhouette piece on top.
	_add_silhouette(root, trim_color, team_color)

func _add_silhouette(root: Node3D, trim: Color, team: Color) -> void:
	match kind:
		0:  # Pawn / Footman — small helmet
			var hat := MeshInstance3D.new()
			var m := SphereMesh.new()
			m.radius = 0.16
			m.height = 0.16
			hat.mesh = m
			hat.material_override = _solid_material(trim)
			hat.position = Vector3(0, 1.3, 0)
			root.add_child(hat)
			_add_weapon(root, trim, 0.6)  # short spear
		1:  # Knight / Cavalier — horned helm + lance
			var h1 := MeshInstance3D.new()
			h1.mesh = _cone_mesh(0.07, 0.28)
			h1.material_override = _solid_material(trim)
			h1.position = Vector3(-0.12, 1.28, 0)
			h1.rotation_degrees = Vector3(0, 0, 40)
			root.add_child(h1)
			var h2 := MeshInstance3D.new()
			h2.mesh = _cone_mesh(0.07, 0.28)
			h2.material_override = _solid_material(trim)
			h2.position = Vector3(0.12, 1.28, 0)
			h2.rotation_degrees = Vector3(0, 0, -40)
			root.add_child(h2)
			_add_weapon(root, trim, 1.2)  # lance
		2:  # Bishop / Priestess — mitre cone
			var mitre := MeshInstance3D.new()
			mitre.mesh = _cone_mesh(0.18, 0.38)
			mitre.material_override = _solid_material(trim)
			mitre.position = Vector3(0, 1.45, 0)
			root.add_child(mitre)
		3:  # Rook / Guardian — crenellated crown (box)
			var crown := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.38, 0.18, 0.38)
			crown.mesh = bm
			crown.material_override = _solid_material(trim)
			crown.position = Vector3(0, 1.38, 0)
			root.add_child(crown)
			# Shield.
			var shield := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.08, 0.45, 0.3)
			shield.mesh = sm
			shield.material_override = _solid_material(team)
			shield.position = Vector3(-0.3, 0.6, 0)
			root.add_child(shield)
		4:  # Queen / Sorceress — star crown (torus)
			var crown := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.16
			tm.outer_radius = 0.22
			crown.mesh = tm
			crown.material_override = _solid_material(trim)
			crown.rotation_degrees = Vector3(90, 0, 0)
			crown.position = Vector3(0, 1.32, 0)
			root.add_child(crown)
			var orb := MeshInstance3D.new()
			var om := SphereMesh.new()
			om.radius = 0.1
			om.height = 0.2
			orb.mesh = om
			orb.material_override = _solid_material(Color(0.5, 0.8, 1.0))
			orb.position = Vector3(0, 1.5, 0)
			root.add_child(orb)
		5:  # King / Champion — cross-topped crown
			var crown := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.22
			cm.bottom_radius = 0.22
			cm.height = 0.15
			crown.mesh = cm
			crown.material_override = _solid_material(trim)
			crown.position = Vector3(0, 1.32, 0)
			root.add_child(crown)
			var cross_v := MeshInstance3D.new()
			var cvm := BoxMesh.new()
			cvm.size = Vector3(0.04, 0.25, 0.04)
			cross_v.mesh = cvm
			cross_v.material_override = _solid_material(trim)
			cross_v.position = Vector3(0, 1.55, 0)
			root.add_child(cross_v)
			var cross_h := MeshInstance3D.new()
			var chm := BoxMesh.new()
			chm.size = Vector3(0.15, 0.04, 0.04)
			cross_h.mesh = chm
			cross_h.material_override = _solid_material(trim)
			cross_h.position = Vector3(0, 1.55, 0)
			root.add_child(cross_h)
			_add_weapon(root, trim, 0.9)  # greatsword

func _add_weapon(root: Node3D, color: Color, length: float) -> void:
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.025
	cm.height = length
	shaft.mesh = cm
	shaft.material_override = _solid_material(color)
	shaft.position = Vector3(0.28, 0.6 + length * 0.5 - 0.2, 0.05)
	root.add_child(shaft)

func _cone_mesh(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radius
	m.height = height
	return m

func _solid_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.55
	m.metallic = 0.05
	return m

func take_damage(amount: int) -> void:
	hp = max(0, hp - amount)

func heal_full() -> void:
	hp = max_hp
