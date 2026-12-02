extends RigidBody3D
class_name Dice3D

const DICE_SIZE := 1.22

## サイコロの各目に対応するローカル法線ベクトル（対面同士の和が7）
const FACE_NORMALS := {
	1: Vector3.UP,
	6: Vector3.DOWN,
	2: Vector3.BACK,
	5: Vector3.FORWARD,
	3: Vector3.RIGHT,
	4: Vector3.LEFT,
}

## 各目のピップ（点）の2D配置座標（-1.0 ~ 1.0 の正規化空間）
const PIP_LAYOUTS := {
	1: [Vector2(0, 0)],
	2: [Vector2(-0.5, -0.5), Vector2(0.5, 0.5)],
	3: [Vector2(-0.5, -0.5), Vector2(0, 0), Vector2(0.5, 0.5)],
	4: [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)],
	5: [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0, 0), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)],
	6: [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)],
}

static var _face_materials_by_tier: Dictionary = {}
static var _rounded_dice_mesh: ArrayMesh = null

## マテリアル段階（0:通常 / 1:木 / 2:銅 / 3:銀 / 4:金）
var material_tier: int = 0

## シミュレーション・リプレイ状態
var is_physics_only: bool = false
var is_settled: bool = false
var is_recording: bool = false
var settled_timer: float = 0.0
var roll_elapsed: float = 0.0
var recorded_transforms: Array[Transform3D] = []
var recorded_impacts: Array[float] = []
var _prev_transform: Transform3D
var _prev_vel: Vector3 = Vector3.ZERO
var _last_impact_frame: int = -1

var _mesh_inst: MeshInstance3D
var _highlight_mat: StandardMaterial3D


func _ready() -> void:
	if is_physics_only:
		_setup_collision()
	else:
		collision_layer = 0
		collision_mask = 0
		freeze = true
		_setup_visuals()


func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * DICE_SIZE
	col.shape = box
	add_child(col)


func _setup_visuals() -> void:
	if _rounded_dice_mesh == null:
		_rounded_dice_mesh = _create_rounded_dice_mesh(10, 0.14)

	_mesh_inst = MeshInstance3D.new()
	_mesh_inst.mesh = _rounded_dice_mesh
	_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	set_material_tier(material_tier)

	# ぞろ目時の発光オーバーレイマテリアル
	_highlight_mat = StandardMaterial3D.new()
	_highlight_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_mat.albedo_color = Color(1.0, 0.85, 0.3, 0.28)
	_highlight_mat.emission_enabled = true
	_highlight_mat.emission = Color(1.0, 0.78, 0.2)
	_highlight_mat.emission_energy_multiplier = 1.6

	add_child(_mesh_inst)


static func _create_rounded_dice_mesh(subdiv: int, bevel_radius: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var inner_half := 0.5 - bevel_radius
	var face_order := [1, 6, 2, 5, 3, 4]

	for face in face_order:
		var n: Vector3 = FACE_NORMALS[face]
		var ref_up := Vector3.FORWARD if absf(n.y) > 0.9 else Vector3.UP
		var tangent := ref_up.cross(n).normalized()
		var bitangent := n.cross(tangent).normalized()

		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()

		var stride := subdiv + 1
		for iy in range(stride):
			var v := float(iy) / float(subdiv)
			for ix in range(stride):
				var u := float(ix) / float(subdiv)
				var p := n * 0.5 + tangent * (u - 0.5) + bitangent * (v - 0.5)
				var c := p.clamp(
					Vector3(-inner_half, -inner_half, -inner_half),
					Vector3(inner_half, inner_half, inner_half)
				)
				var rn := (p - c).normalized()
				var rp := c + rn * bevel_radius
				verts.append(rp * DICE_SIZE)
				normals.append(rn)
				uvs.append(Vector2(u, v))

		# 最初の四角形で巻き順が外向き(CW: 外積が -n 方向)か確認する
		var flip_winding := (verts[1] - verts[0]).cross(verts[stride] - verts[0]).dot(n) > 0.0

		for iy in range(subdiv):
			for ix in range(subdiv):
				var i00 := iy * stride + ix
				var i10 := i00 + 1
				var i01 := i00 + stride
				var i11 := i01 + 1
				if flip_winding:
					indices.append_array([i00, i01, i11, i00, i11, i10])
				else:
					indices.append_array([i00, i10, i11, i00, i11, i01])

		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	return mesh


func set_material_tier(tier: int) -> void:
	material_tier = clampi(tier, 0, 4)
	if is_physics_only or _mesh_inst == null:
		return
	var mats := _get_tier_materials(material_tier)
	var face_order := [1, 6, 2, 5, 3, 4]
	for surf_idx in range(face_order.size()):
		var face: int = face_order[surf_idx]
		_mesh_inst.set_surface_override_material(surf_idx, mats[face])


static func _get_tier_materials(tier: int) -> Dictionary:
	if not _face_materials_by_tier.has(tier):
		var mats := {}
		for face in range(1, 7):
			mats[face] = _create_face_material(face, tier)
		_face_materials_by_tier[tier] = mats
	return _face_materials_by_tier[tier]


static func _create_face_material(face: int, tier: int = 0) -> StandardMaterial3D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)

	var base_col := Color(0.96, 0.94, 0.89, 1.0)
	var pip_col := Color(0.82, 0.13, 0.15, 1.0) if face == 1 else Color(0.11, 0.13, 0.18, 1.0)
	var shadow_col := Color(0.75, 0.72, 0.66, 1.0)
	var roughness := 0.18
	var metallic := 0.04
	var emit_col := Color(0.0, 0.0, 0.0)
	var emit_energy := 0.0

	match tier:
		1:
			# 木（明るいナチュラルウッド）
			base_col = Color(0.82, 0.66, 0.46, 1.0)
			pip_col = Color(0.76, 0.16, 0.13, 1.0) if face == 1 else Color(0.20, 0.11, 0.06, 1.0)
			shadow_col = Color(0.54, 0.38, 0.22, 1.0)
			roughness = 0.55
			metallic = 0.0
		2:
			# 銅（明るめのカッパー）
			base_col = Color(0.94, 0.64, 0.44, 1.0)
			pip_col = Color(0.76, 0.14, 0.12, 1.0) if face == 1 else Color(0.18, 0.09, 0.05, 1.0)
			shadow_col = Color(0.62, 0.36, 0.22, 1.0)
			roughness = 0.30
			metallic = 0.48
			emit_col = Color(0.94, 0.62, 0.42)
			emit_energy = 0.10
		3:
			# 銀（クールで明るいメタリックシルバー）
			base_col = Color(0.80, 0.84, 0.90, 1.0)
			pip_col = Color(0.82, 0.13, 0.15, 1.0) if face == 1 else Color(0.11, 0.13, 0.18, 1.0)
			shadow_col = Color(0.50, 0.54, 0.62, 1.0)
			roughness = 0.22
			metallic = 0.52
			emit_col = Color(0.75, 0.80, 0.88)
			emit_energy = 0.12
		4:
			# 金（明るいゴールド）
			base_col = Color(1.00, 0.88, 0.44, 1.0)
			pip_col = Color(0.85, 0.12, 0.14, 1.0) if face == 1 else Color(0.16, 0.11, 0.04, 1.0)
			shadow_col = Color(0.72, 0.56, 0.18, 1.0)
			roughness = 0.22
			metallic = 0.55
			emit_col = Color(1.00, 0.84, 0.34)
			emit_energy = 0.18

	if tier == 0:
		img.fill(base_col)
	elif tier == 1:
		# プロシージャル木目テクスチャ
		for py in range(size):
			for px in range(size):
				var wave := sin(float(py) * 0.13 + sin(float(px) * 0.045) * 2.4)
				var fine := sin(float(py) * 0.42 + float(px) * 0.03) * 0.35
				var shade := clampf(0.5 + (wave * 0.35 + fine * 0.25) * 0.5, 0.0, 1.0)
				var dark_wood := Color(0.72, 0.56, 0.38, 1.0)
				var light_wood := Color(0.88, 0.74, 0.54, 1.0)
				img.set_pixel(px, py, dark_wood.lerp(light_wood, shade))
	else:
		# 銅・銀・金の微細なヘアライン（ブラッシュドメタル）
		for py in range(size):
			var streak := sin(float(py) * 0.75) * 0.03 + sin(float(py) * 2.1) * 0.018
			var c := Color(
				clampf(base_col.r + streak, 0.0, 1.0),
				clampf(base_col.g + streak, 0.0, 1.0),
				clampf(base_col.b + streak, 0.0, 1.0),
				1.0
			)
			for px in range(size):
				img.set_pixel(px, py, c)

	var radius := 28.0 if face == 1 else 21.0
	var center_offset := size * 0.5
	var spread := size * 0.43

	var coords: Array = PIP_LAYOUTS[face]
	for p: Vector2 in coords:
		var cx := center_offset + p.x * spread
		var cy := center_offset + p.y * spread
		# わずかに上方向へ陰影をつけて彫り込み感を出す
		_draw_smooth_circle(img, cx, cy - 2.0, radius + 2.5, shadow_col)
		_draw_smooth_circle(img, cx, cy, radius, pip_col)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = roughness
	mat.metallic = metallic
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if emit_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emit_col
		mat.emission_energy_multiplier = emit_energy
	return mat


static func _draw_smooth_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var outer := r + 1.5
	var x0 := maxi(0, int(floor(cx - outer)))
	var x1 := mini(img.get_width() - 1, int(ceil(cx + outer)))
	var y0 := maxi(0, int(floor(cy - outer)))
	var y1 := mini(img.get_height() - 1, int(ceil(cy + outer)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx := float(x) - cx
			var dy := float(y) - cy
			var dist := sqrt(dx * dx + dy * dy)
			if dist <= r - 1.0:
				img.set_pixel(x, y, col)
			elif dist < r + 1.0:
				var t := clampf((r + 1.0 - dist) * 0.5, 0.0, 1.0)
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(col, t))


func start_presimulation(spawn_pos: Vector3, throw_vel: Vector3, angular_vel: Vector3, bounce: float, start_basis: Basis = Basis.IDENTITY, use_custom_basis: bool = false) -> void:
	is_settled = false
	is_recording = true
	settled_timer = 0.0
	roll_elapsed = 0.0
	recorded_transforms.clear()
	recorded_impacts.clear()
	set_highlight(false)

	if _mesh_inst:
		_mesh_inst.visible = false
		_mesh_inst.transform.basis = Basis.IDENTITY

	freeze = false
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_AUTO
	center_of_mass = Vector3.ZERO

	var mat := PhysicsMaterial.new()
	mat.bounce = bounce
	mat.friction = 0.65
	physics_material_override = mat

	var init_basis := start_basis if use_custom_basis else Basis.from_euler(Vector3(
		randf_range(0.0, TAU),
		randf_range(0.0, TAU),
		randf_range(0.0, TAU)
	))
	var xform := Transform3D(init_basis, spawn_pos)
	global_transform = xform
	_prev_transform = xform
	_prev_vel = throw_vel
	linear_velocity = throw_vel
	angular_velocity = angular_vel
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, xform)
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, throw_vel)
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, angular_vel)
	sleeping = false
	recorded_transforms.append(xform)
	recorded_impacts.append(0.0)


func _physics_process(delta: float) -> void:
	if not is_recording:
		return

	roll_elapsed += delta
	var cur_xform := global_transform
	recorded_transforms.append(cur_xform)

	# 重力を除いた急激な速度変化からバウンド・衝突の強さを記録
	var expected_vel := _prev_vel + Vector3(0.0, -9.8 * delta, 0.0)
	var dv := (linear_velocity - expected_vel).length()
	var impact := clampf((dv - 0.85) / 7.5, 0.0, 1.0)
	recorded_impacts.append(impact)
	_prev_vel = linear_velocity

	# 静止判定：外力を加えず、位置・回転の変化量と速度が完全に静止した状態が一定時間続いたら終了
	var pos_delta := cur_xform.origin.distance_to(_prev_transform.origin)
	var rot_delta := cur_xform.basis.get_rotation_quaternion().angle_to(_prev_transform.basis.get_rotation_quaternion())
	var lin_speed := linear_velocity.length()
	var ang_speed := angular_velocity.length()
	_prev_transform = cur_xform

	var is_completely_still := (
		pos_delta < 0.0005
		and rot_delta < 0.001
		and lin_speed < 0.01
		and ang_speed < 0.015
	)
	if (is_completely_still and roll_elapsed > 0.5) or roll_elapsed > 15.0:
		settled_timer += delta
		if settled_timer >= 0.45 or roll_elapsed > 15.0:
			is_settled = true
			is_recording = false
	else:
		settled_timer = 0.0


func prepare_replay_from(planned_face: int, sim_dice: Dice3D) -> void:
	set_highlight(false)
	var sim_top := sim_dice.get_top_face()
	_apply_face_remap(planned_face, sim_top)
	recorded_transforms = sim_dice.recorded_transforms.duplicate()
	recorded_impacts = sim_dice.recorded_impacts.duplicate()
	_last_impact_frame = 0
	if recorded_transforms.size() > 0:
		global_transform = recorded_transforms[0]


func consume_impact_up_to(frame_float: float) -> float:
	var count := recorded_impacts.size()
	if count == 0:
		return 0.0
	var cur_idx := mini(int(floor(frame_float)), count - 1)
	if cur_idx <= _last_impact_frame:
		return 0.0
	var max_imp := 0.0
	for i in range(_last_impact_frame + 1, cur_idx + 1):
		if recorded_impacts[i] > max_imp:
			max_imp = recorded_impacts[i]
	_last_impact_frame = cur_idx
	return max_imp


func apply_replay_time(frame_float: float) -> void:
	var count := recorded_transforms.size()
	if count == 0:
		return
	var idx0 := mini(int(floor(frame_float)), count - 1)
	var idx1 := mini(idx0 + 1, count - 1)
	if idx0 == idx1:
		global_transform = recorded_transforms[idx0]
	else:
		var t := frame_float - float(idx0)
		global_transform = recorded_transforms[idx0].interpolate_with(recorded_transforms[idx1], t)


## 事前シミュレーションで上を向いた物理面(sim_top_face)の位置に、
## 抽選した目標の目(planned_face)が来るようメッシュを90度単位で回転させる
func _apply_face_remap(planned_face: int, sim_top_face: int) -> void:
	if _mesh_inst == null:
		return
	var from_n: Vector3 = FACE_NORMALS[planned_face]
	var to_n: Vector3 = FACE_NORMALS[sim_top_face]

	if from_n.is_equal_approx(to_n):
		_mesh_inst.transform.basis = Basis.IDENTITY
	elif from_n.is_equal_approx(-to_n):
		var ortho := Vector3.RIGHT if absf(from_n.x) < 0.9 else Vector3.UP
		_mesh_inst.transform.basis = Basis(ortho, PI)
	else:
		var axis := from_n.cross(to_n).normalized()
		_mesh_inst.transform.basis = Basis(axis, PI * 0.5)


func get_top_face() -> int:
	var best_face := 1
	var best_dot := -2.0
	for face in FACE_NORMALS:
		var local_normal: Vector3 = FACE_NORMALS[face]
		var world_normal := (global_transform.basis * local_normal).normalized()
		var d := world_normal.dot(Vector3.UP)
		if d > best_dot:
			best_dot = d
			best_face = face
	return best_face


func set_highlight(active: bool) -> void:
	if _mesh_inst:
		_mesh_inst.material_overlay = _highlight_mat if active else null
