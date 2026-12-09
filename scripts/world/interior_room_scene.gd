class_name InteriorRoomScene
extends Node2D

# Godot Editorunde duzenlenebilir ic mekan oda sahnesi koku.
# Beklenen 4 ana dugum grubu: Visuals, Props (y_sort_enabled=true), Markers, Interactables.

@export var interior_id: StringName = &"home"
@export var room_size: Vector2 = Vector2(288.0, 144.0)
@export var room_origin: Vector2 = Vector2(-112.0, -78.0)
@export var door_center_x: float = 112.0
@export var use_baked_colliders: bool = true
@export var dividers: Array[Dictionary] = []
@export var extra_walls: Array[Dictionary] = []
@export var knock_doors: Array[Dictionary] = []
@export var zones: Array[Dictionary] = []
@export var day_bg_texture: Texture2D = null
@export var night_bg_texture: Texture2D = null

func get_room_background() -> Sprite2D:
	return get_node_or_null("Visuals/RoomBackground") as Sprite2D

func get_props_group() -> Node2D:
	return get_node_or_null("Props") as Node2D

func get_markers_group() -> Node2D:
	return get_node_or_null("Markers") as Node2D

func get_interactables_group() -> Node2D:
	return get_node_or_null("Interactables") as Node2D
