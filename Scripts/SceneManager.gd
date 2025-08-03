class_name SceneManager

extends Node2D

var menu_scene : PackedScene = preload("res://Scenes/Menu.tscn")
var game_scene : PackedScene = preload("res://Scenes/Game.tscn")

var menu
var game

func _ready():
	menu = menu_scene.instantiate()
	game = game_scene.instantiate()
	add_child(menu)

@rpc("authority", "call_local", "reliable")
func load_menu_scene():
	if has_node(NodePath(game.name)):
		remove_child(game)
	if not has_node(NodePath(menu.name)):
		add_child(menu)

@rpc("authority", "call_local", "reliable")
func load_game_scene():
	if has_node(NodePath(menu.name)):
		remove_child(menu)
	if not has_node(NodePath(game.name)):
		add_child(game)
