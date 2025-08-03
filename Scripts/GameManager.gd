class_name GameManager
extends Node2D

@onready var network: NetworkManager = get_tree().root.get_node("Main/NetworkManager")

var player_game_scene = preload("res://Scenes/PlayerGame.tscn")
var card_scene = preload("res://Scenes/Card.tscn")

@onready var spawner = $MultiplayerSpawner

var players_in_game: int = 0
var current_characters: Array = []

var player_positions: Array[Vector2] = [
	Vector2(0, 500),  # South
	Vector2(-900, 0), # West
	Vector2(0, -500), # North
	Vector2(900, 0)   # East
]

var player_rotations: Array[float] = [
	0.0,          # South (0 degrees)
	PI / 2,       # West (90 degrees)
	PI,           # North (180 degrees)
	3 * PI / 2    # East (270 degrees)
]

func _ready():
	im_in_game.rpc(multiplayer.get_unique_id())

@rpc("any_peer", "call_local", "reliable")
func im_in_game(id: int):
	if multiplayer.is_server():
		players_in_game += 1
		if players_in_game == len(network.current_players):
			_spawn_players.rpc()

@rpc("any_peer", "call_local", "reliable")
func _spawn_players():
	# Find the local player's index in current_players
	var local_player_idx = -1
	for i in len(network.current_players):
		if network.current_players[i].player_id == multiplayer.get_unique_id():
			local_player_idx = i
			break
	
	if local_player_idx == -1:
		print("Error: Local player not found in current_players")
		return

	# Create a mapping for player indices to position indices
	var num_players = len(network.current_players)
	for i in num_players:
		# Calculate the position index for this player
		# Local player should be at position 0 (South)
		# Others are shifted accordingly: (i - local_player_idx) % num_players
		var pos_idx = (i - local_player_idx) % num_players
		var player = network.current_players[i]
		_spawn_player_character(player, player_positions[pos_idx], player_rotations[pos_idx])

func _spawn_player_character(player_info: Player, pos: Vector2, rot: float):
	var player_game: PlayerGame = player_game_scene.instantiate()
	player_game.name = player_info.name
	player_game.position = pos
	player_game.rotation = rot
	# Optionally, set the player's username or other properties
	player_game.set("username", player_info.username)
	var card : Card = card_scene.instantiate()
	card.set_multiplayer_authority(player_info.player_id)
	player_game.add_child(card)
	player_game.add_card_to_hand(card)
	card.position = Vector2.ZERO
	card.rotation = 0.0
	
	spawner.add_child(player_game, true)
	current_characters.append(player_game)
