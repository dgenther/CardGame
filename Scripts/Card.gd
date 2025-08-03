class_name Card extends Area2D

var card_string: String = 'XX'
var owner_player_num: int = -1
var suit: String
var value: int
var color: String

@onready var deck : Deck = get_tree().root.get_node("Main/Game/Deck")

var in_card_area: bool = false
var discard_drop_bool: bool = false

var sprite_dict : Dictionary = {
	"blue": preload("res://assets/back_blue.png"), 
	"green": preload("res://assets/back_green.png"), 
	"red": preload("res://assets/back_red.png"), 
	"C2": preload("res://assets/C2.png"), 
	"C3": preload("res://assets/C3.png"), 
	"C4": preload("res://assets/C4.png"), 
	"C5": preload("res://assets/C5.png"), 
	"C6": preload("res://assets/C6.png"), 
	"C7": preload("res://assets/C7.png"), 
	"C8": preload("res://assets/C8.png"), 
	"C9": preload("res://assets/C9.png"), 
	"C10": preload("res://assets/C10.png"), 
	"CA": preload("res://assets/CA.png"), 
	"CJ": preload("res://assets/CJ.png"), 
	"CK": preload("res://assets/CK.png"), 
	"CQ": preload("res://assets/CQ.png"), 
	"D2": preload("res://assets/D2.png"), 
	"D3": preload("res://assets/D3.png"), 
	"D4": preload("res://assets/D4.png"), 
	"D5": preload("res://assets/D5.png"), 
	"D6": preload("res://assets/D6.png"), 
	"D7": preload("res://assets/D7.png"), 
	"D8": preload("res://assets/D8.png"), 
	"D9": preload("res://assets/D9.png"), 
	"D10": preload("res://assets/D10.png"), 
	"DA": preload("res://assets/DA.png"), 
	"DJ": preload("res://assets/DJ.png"), 
	"DK": preload("res://assets/DK.png"), 
	"DQ": preload("res://assets/DQ.png"), 
	"H2": preload("res://assets/H2.png"), 
	"H3": preload("res://assets/H3.png"), 
	"H4": preload("res://assets/H4.png"), 
	"H5": preload("res://assets/H5.png"), 
	"H6": preload("res://assets/H6.png"), 
	"H7": preload("res://assets/H7.png"), 
	"H8": preload("res://assets/H8.png"), 
	"H9": preload("res://assets/H9.png"), 
	"H10": preload("res://assets/H10.png"), 
	"HA": preload("res://assets/HA.png"), 
	"HJ": preload("res://assets/HJ.png"), 
	"HK": preload("res://assets/HK.png"), 
	"HQ": preload("res://assets/HQ.png"), 
	"S2": preload("res://assets/S2.png"), 
	"S3": preload("res://assets/S3.png"), 
	"S4": preload("res://assets/S4.png"), 
	"S5": preload("res://assets/S5.png"), 
	"S6": preload("res://assets/S6.png"), 
	"S7": preload("res://assets/S7.png"), 
	"S8": preload("res://assets/S8.png"), 
	"S9": preload("res://assets/S9.png"), 
	"S10": preload("res://assets/S10.png"), 
	"SA": preload("res://assets/SA.png"), 
	"SJ": preload("res://assets/SJ.png"), 
	"SK": preload("res://assets/SK.png"), 
	"SQ": preload("res://assets/SQ.png")}

func _get_suit_value_from_string():
	if 'X' in card_string:
		push_error("Card has not been initialized")
		return -1

	suit = card_string[0]
	color = card_string[len(card_string) - 1]
	var value_str = card_string.split(suit)[1].split(color)[0]
	value = 1 if value_str == 'A' else 11 if value_str == 'J' else 12 if value_str == 'Q' else 13 if value_str == 'K' else int(value_str)

func _input(event):	
	# card not initialized yet
	if card_string == 'XX':
		return
	
	var parent = get_parent()
	if 'Player1' in parent.get_name():
		var player: PlayerGame = parent
		if in_card_area and event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT:
			player.add_to_clicked_list(self)
				
		if in_card_area and event is InputEventMouseButton and event.is_released() and event.button_index == MOUSE_BUTTON_LEFT:
			if !deck.discard_pile.is_empty() and deck.discard_pile[0].in_card_area and player.turn_state == PlayerGame.WAITING_FOR_DISCARD_STATE:
				var g_pos = global_position
				player.remove_child(self)
				deck.discard_area.add_child(self)
				deck.discard_pile.append(self)
				global_position = g_pos
				player.turn_state = PlayerGame.WAITING_FOR_TURN_STATE
				player.drop_discard_card()
			else:
				player.hand.insert(player.held_card_idx, player.held_card)
			player.held_card = null
			player.held_card_idx = -1
			player.held_card_offset = Vector2.ZERO

func m_enter_card_area():
	in_card_area = true

func m_exit_card_area():
	in_card_area = false

func update_card_sprite():
	
	print("CardString = %s" % card_string)
	
	_get_suit_value_from_string()
	var parent = get_parent()
	
	if 'Player' in parent.get_name():
		owner_player_num = parent.player_num
		
	#var sprite: Sprite2D = get_node('Sprite2D')
	#if owner_player_num == 0 or 'Discard' in parent.get_name():
		#for sprite_path in sprite_list:
			#if card_string.split(color)[0] in sprite_path:
				#sprite.texture = load(sprite_path)
	#else:
		#for sprite_path in sprite_list:
			#if 'back' in sprite_path and sprite_path.split('_')[1][0].to_upper() == color:
				#sprite.texture = load(sprite_path)
