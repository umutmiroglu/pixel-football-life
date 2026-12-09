class_name InteriorInteractable
extends Area2D

# Godot Editorunde fareyle tasinabilir etkilesim alani (Interactables/ altinda).
# Fizik carpismasini etkilemez; yalnizca etkilesim merkezi, yaricapi ve aksiyon bilgisini tasir.

@export var action_id: StringName = &""
@export var prompt_text: String = ""
@export var interact_radius: float = 24.0
@export var required_item: StringName = &""
@export var forbidden_item: StringName = &""
@export var variant_tag: StringName = &""
@export var linked_prop: NodePath = NodePath("")
@export var linked_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 0

func get_effective_position() -> Vector2:
	if not linked_prop.is_empty():
		var target: Node2D = get_node_or_null(linked_prop) as Node2D
		if target != null:
			return (target.global_position if target.is_inside_tree() else target.position) + linked_offset
	return global_position if is_inside_tree() else position

func get_effective_radius() -> float:
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null and col.shape is CircleShape2D:
		return maxf((col.shape as CircleShape2D).radius, 8.0)
	return maxf(interact_radius, 8.0)
