class_name Deck

extends Node

@onready var network: NetworkManager = get_tree().root.get_node("Main/NetworkManager")

@onready var game : GameManager = get_tree().root.get_node("Main/Game")

const NUM_PLAYERS: int = 4
const STARTING_CARD_COUNT: int = 11
const deal_speed: float = 0.01
const move_speed: float = 2500.0
const rotation_speed: float = move_speed / 300

var card_scene: PackedScene = null

var fullscreen_bool: bool = false

var full_deck = [
  "C2", "C3", "C4", "C5", "C6", "C7", "C8", "C9", "C10", "CA", "CJ", "CK", "CQ",
  "D2", "D3", "D4", "D5", "D6", "D7", "D8", "D9", "D10", "DA", "DJ", "DK", "DQ",
  "H2", "H3", "H4", "H5", "H6", "H7", "H8", "H9", "H10", "HA", "HJ", "HK", "HQ",
  "S2", "S3", "S4", "S5", "S6", "S7", "S8", "S9", "S10", "SA", "SJ", "SK", "SQ"
]

var colors = ['R', 'G', 'B']

var current_deck = []
var current_deck_control_objs = []

var discard_pile = []
var previous_discard_pile = []

@onready var deck_area = $DeckArea
@onready var discard_area = $DiscardArea

var turn_num = 0	# corresponds to a player number. 1 <= turn_num <= 4

var is_dealt: bool = false
var buy_pause: bool = false
var buy_player: int = -1
var buy_check_player: int = -1

var round_num = 0		# index for round_rules

var round_rules = [ # 'S' = set, 'R' = run
   # 3	  4    6     7     8     9		10	   11	  12
	'S', 'R', 'SS', 'SR', 'RR', 'SSS', 'SSR', 'SRR', 'RRR'
	]

func draw_card(player_num):
	if current_deck.size() == 0:
		push_error("DECK IS EMPTY")
		return
	var idx = randi() % current_deck.size()
	var card = _new_card_obj(idx)
	card.card_string = _new_card(idx)
	game.current_characters[player_num].add_card_to_hand(card)
	await get_tree().create_timer(deal_speed).timeout

func draw_discard(player_num):
	if len(discard_pile) > 0:
		var card = discard_pile.pop_back()
		game.current_characters[player_num].add_card_to_hand(card)
		await get_tree().create_timer(deal_speed).timeout
	else:
		push_error("Player%s tried to draw from discard when it was empty" % (player_num + 1))

func deal_cards():
	var idx
	for j in STARTING_CARD_COUNT:
		for player in game.current_characters:
			idx = randi() % current_deck.size()
			var card = _new_card_obj(idx)
			card.card_string = _new_card(idx)
			player.add_card_to_hand(card)
			_reorder_deck()
			await get_tree().create_timer(deal_speed).timeout
	idx = randi() % current_deck.size()
	var first_discard = _new_card_obj()
	first_discard.card_string = _new_card(idx)
	discard_pile.append(first_discard)
	var previous_pos = first_discard.global_position
	var parent = first_discard.get_parent()
	parent.remove_child(first_discard)
	discard_area.add_child(first_discard)
	first_discard.global_position = previous_pos
	first_discard.update_card_sprite()
	await get_tree().create_timer(deal_speed*10).timeout
	is_dealt = true

func _reset_and_clear_all():
	turn_num = 0 # randi() % 4
	for player in game.current_characters:
		player.turn_state = PlayerGame.WAITING_FOR_TURN_STATE
		
		for card in player.hand:
			card.queue_free()
		player.hand.clear()
		player.previous_hand.clear()
		player.selected_card_idxs.clear()
		player.previous_selection.clear()
		player.batches.clear()
		player.previous_batches.clear()
		player.is_down = false
		player.held_card = null
	
	_build_deck()

func _build_deck():
	# Clear deck
	if not current_deck_control_objs.is_empty():
		for obj in current_deck_control_objs:
			obj.queue_free()
		current_deck_control_objs.clear()
	
	# Two decks = One deck for every two people. Currently a 4 player game. Can be expanded to 6 or 8
	var red_deck = full_deck.duplicate()
	var green_deck = full_deck.duplicate()
	var blue_deck = full_deck.duplicate()
	
	var j = 0
	var potential_decks = []
	for card_str in full_deck:
		red_deck[j] += "R"
		green_deck[j] += "G"
		blue_deck[j] += "B"
		j += 1
		
	potential_decks.append(red_deck)
	potential_decks.append(green_deck)
	potential_decks.append(blue_deck)
	
	var rand_deck_idx = randi_range(0,2) # 0, 1, 2
	
	current_deck = potential_decks[rand_deck_idx]
	current_deck += potential_decks[(rand_deck_idx + 1) % 3]
	if NUM_PLAYERS > 4:
		current_deck += potential_decks[(rand_deck_idx + 2) % 3]
	
	for i in len(current_deck):
		var card = card_scene.instantiate()
		deck_area.add_child(card)
		@warning_ignore("integer_division")
		card.position = Vector2(0+(i/5),0-(i/2.5))
		
		current_deck_control_objs.append(card)
	is_dealt = false

func _reorder_deck():
	var i = 0
	for card in current_deck_control_objs:
		@warning_ignore("integer_division")
		card.position = Vector2(0+(i/5),0-(i/2.5))
		i += 1

func _reorder_discard_pile(delta):
	if len(discard_pile) == 0:
		return
	
	var i = 0
	for card in discard_pile:
		@warning_ignore("integer_division")
		card.position = card.position.move_toward(Vector2(0+(i/10),0-(i/5)), move_speed * delta)
		card.rotation = move_toward(card.rotation, 0, rotation_speed * delta)
		card.z_index = -len(discard_pile) - 50 + i
		i += 1

func _new_card(idx):
	return current_deck.pop_at(idx)
	
func _new_card_obj(idx=len(current_deck_control_objs)-1):
	return current_deck_control_objs.pop_at(idx)

# Called when the node enters the scene tree for the first time.
func _ready():
	card_scene = preload("res://Scenes/Card.tscn")
	_reset_and_clear_all()
	_build_deck()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	_reorder_discard_pile(delta)
	if previous_discard_pile != discard_pile:
		for player in game.current_characters:
			if player.is_down and len(player.hand) == 0:
				# ROUND IS OVER, THIS PLAYER WINS
				print("ROUND IS OVER, PLAYER %s WINS" % (player.player_num + 1))
		previous_discard_pile = discard_pile
