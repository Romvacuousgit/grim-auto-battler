class_name UnitAvatar
extends Node3D
## Side-on fighter from the starter kit. Models face +Z; the hero turns
## toward +X and enemies toward -X.

const ROSTER := {
	"occultist": {"path": "res://assets/models/heroes/hero_occultist.glb", "scale": 0.926, "hit": true},
	"warrior": {"path": "res://assets/models/heroes/hero_warrior.glb", "scale": 0.963, "hit": true},
	"rogue": {"path": "res://assets/models/heroes/hero_rogue.glb", "scale": 0.615, "hit": true},
	"skeleton_minion": {"path": "res://assets/models/enemies/skeleton_minion.glb", "scale": 0.275, "hit": false},
	"skeleton_swordsman": {"path": "res://assets/models/enemies/skeleton_swordsman.glb", "scale": 1.268, "hit": true},
	"zombie": {"path": "res://assets/models/enemies/zombie.glb", "scale": 1.415, "hit": true},
	"wraith": {"path": "res://assets/models/enemies/wraith.glb", "scale": 0.606, "hit": true},
	"demon": {"path": "res://assets/models/enemies/demon.glb", "scale": 0.723, "hit": true, "tint": Color(0.42, 0.32, 0.36)},
	"orc": {"path": "res://assets/models/enemies/orc.glb", "scale": 0.721, "hit": true, "tint": Color(0.36, 0.4, 0.32)},
	"assassin": {"path": "res://assets/models/enemies/assassin.glb", "scale": 0.52, "hit": true},
	"wolf": {"path": "res://assets/models/enemies/wolf.glb", "scale": 0.342, "hit": true},
	"spider": {"path": "res://assets/models/enemies/spider.glb", "scale": 0.337, "hit": false},
	"dragon": {"path": "res://assets/models/enemies/dragon.glb", "scale": 0.62, "hit": true},
}

var unit_key: String = ""
var body_height: float = 1.7
var _visual: Node3D
var _anim: AnimationPlayer
var _has_hit := true
var _dead := false
var _idle := "Idle"


func setup(key: String) -> void:
	unit_key = key
	var spec: Dictionary = ROSTER[key]
	_has_hit = bool(spec["hit"])
	_visual = Node3D.new()
	add_child(_visual)
	var packed: PackedScene = load(str(spec["path"]))
	var model := packed.instantiate()
	_visual.add_child(model)
	_visual.scale = Vector3.ONE * float(spec["scale"])
	_anim = _find_anim(model)
	if _anim != null:
		for clip_name in ["Idle", "Walk", "Run"]:
			if _anim.has_animation(clip_name):
				_anim.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
		if _anim.has_animation("Idle"):
			_idle = "Idle"
	if spec.has("tint"):
		_tint(model, spec["tint"])
	play_idle()


func face_hero() -> void:
	rotation.y = PI / 2.0


func face_enemy() -> void:
	rotation.y = -PI / 2.0


func play_idle() -> void:
	if _dead or _anim == null:
		return
	_anim.play(_idle)


func play_cast() -> void:
	if _dead or _anim == null:
		return
	if _anim.has_animation("Attack"):
		_anim.play("Attack")
		_anim.queue(_idle)
	else:
		play_idle()


func play_hit() -> void:
	if _dead:
		return
	if _has_hit and _anim != null and _anim.has_animation("Hit"):
		_anim.play("Hit")
		_anim.queue(_idle)
	else:
		_flinch()


func play_block() -> void:
	play_hit()


func play_death() -> void:
	if _dead:
		return
	_dead = true
	if _anim != null and _anim.has_animation("Death"):
		_anim.play("Death")


static func key_for_enemy(enemy_id: String) -> String:
	if enemy_id.find("Threshold") >= 0 or enemy_id.find("Marsh") >= 0:
		return "skeleton_minion"
	if enemy_id.find("Crow") >= 0 or enemy_id.find("Choir") >= 0 or enemy_id == "ghost":
		return "wraith"
	if enemy_id.find("Thrall") >= 0:
		return "zombie"
	if enemy_id.find("Penitent") >= 0:
		return "skeleton_swordsman"
	if enemy_id.find("Blight") >= 0:
		return "orc"
	if enemy_id.find("Hound") >= 0:
		return "wolf"
	if enemy_id.find("Warden") >= 0:
		return "demon"
	if enemy_id.find("Rat King") >= 0:
		return "spider"
	if enemy_id.find("Gaoler") >= 0:
		return "dragon"
	return "skeleton_swordsman"


func _flinch() -> void:
	var home := _visual.position
	var tw := create_tween()
	tw.tween_property(_visual, "position", home + Vector3(0.12, 0, 0), 0.05)
	tw.tween_property(_visual, "position", home, 0.12)


func _tint(node: Node, color: Color) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh != null:
			for surface in mesh_node.mesh.get_surface_count():
				var active := mesh_node.get_active_material(surface)
				if active is StandardMaterial3D:
					var copy := (active as StandardMaterial3D).duplicate() as StandardMaterial3D
					copy.albedo_color = (active as StandardMaterial3D).albedo_color * color
					mesh_node.set_surface_override_material(surface, copy)
	for child in node.get_children():
		_tint(child, color)


func _find_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_anim(child)
		if found != null:
			return found
	return null
