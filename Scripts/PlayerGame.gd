class_name PlayerGame extends Node2D

@export var username: String = ""
@onready var username_label: Label = $UsernameLabel

@onready var game_manager: Node2D = $"../Deck"
@onready var sort_suit_button: Button = $SortSuitButton
@onready var sort_rank_button: Button = $SortRankButton
@onready var make_set_button: Button = $MakeSetButton
@onready var make_run_button: Button = $MakeRunButton
@onready var go_down_button: Button = $GoDownButton

@onready var deal_button: Button = $DealButton
@onready var draw_card_from_deck_button: Button = $DrawCardDeckButton
@onready var draw_card_from_discard_button: Button = $DrawCardDiscardButton
@onready var discard_button: Button = $DiscardButton
@onready var buy_button: Button = $BuyButton
@onready var need_button: Button = $NeedButton
@onready var dont_need_button: Button = $DontNeedButton

@onready var add_card_button: Button = $TEMP_AddCardButton
@onready var reset_button: Button = $TEMP_ResetButton

@onready var batch_area: Node2D = $BatchArea
@onready var down_area: Node2D = $DownArea

@onready var deck: Node2D = $"../Deck"

@onready var main_game_text = $MainGameText

var lock: bool = false
var computer_time_per_state: float = 1.5

enum {DRAW_STATE, WAITING_FOR_DISCARD_STATE, WAITING_FOR_TURN_STATE}

var turn_state: int = WAITING_FOR_TURN_STATE

var player_num: int = -1
var turn_num: int = -1

var hand: Array = []
var previous_hand: Array = []

var clicked_list: Array = []

var selected_card_idxs: Dictionary = {}
var previous_selection: Array = []

var batches: Array = []
var previous_batches: Array = []

var held_card: Area2D = null
var previous_held_card_idx: int = -1
var held_card_idx: int = -1
var held_card_offset: Vector2 = Vector2.ZERO
var held_card_original_position: Vector2 = Vector2.ZERO
var time_held: float = 0

var sort_suit_flip: bool = false
var sort_rank_flip: bool = false

const move_speed: float = 2500.0
const rotation_speed: float = move_speed / 300

var sets_needed_rule: int = 0
var runs_needed_rule: int = 0
var sets_needed: int = 0
var runs_needed: int = 0

var is_down: bool = false

var is_ai: bool = false

var want_need: bool = false
var check_want_need: bool = false


func _____BUTTONS_____():
	pass

func b_add_card():
	deck.draw_card(0)

func b_reset_card():
	deck._reset_and_clear_all()

func b_sort_value():
	_sort_hand(_custom_value_sort, "sort_rank_flip")

func b_sort_suit():
	_sort_hand(_custom_suit_sort, "sort_suit_flip")

func _get_hand_str() -> String:
	var card_array = []
	for card: Card in hand:
		card_array.append(card.card_string)
	return ' '.join(card_array)

func _sort_hand(sort_function, flip_flag):
	
	# Get previously selected cards
	var hand_selection_list = []
	for idx in selected_card_idxs.keys():
		hand_selection_list.append(hand[idx])
	
	# Create temp_hand and identify wild cards
	var sorted_hand = hand.duplicate()
	var wilds_idxs = []
	for i in range(len(hand)):
		if _is_wild(hand[i]):
			wilds_idxs.append(i)
			sorted_hand.remove_at(i)
	
	# Perform sort
	sorted_hand.sort_custom(sort_function)
	self.set(flip_flag, !self.get(flip_flag))
	
	# Put wilds back in
	for idx in wilds_idxs:
		sorted_hand.insert(idx, hand[idx])
	
	# Update selected cards
	selected_card_idxs.clear()
	for i in range(len(sorted_hand)):
		if sorted_hand[i] in hand_selection_list:
			selected_card_idxs[i] = null
	
	# Return sorted_hand to hand
	hand = sorted_hand

func b_deal_cards():
	deck.deal_cards()
	deal_button.visible = false
	turn_state = WAITING_FOR_TURN_STATE

func b_draw_card_from_deck():
	deck.draw_card(turn_num)
	turn_state = WAITING_FOR_DISCARD_STATE
	draw_card_from_deck_button.visible = false
	draw_card_from_discard_button.visible = false

func b_draw_card_from_discard_pile():
	deck.draw_discard(turn_num)
	turn_state = WAITING_FOR_DISCARD_STATE
	draw_card_from_deck_button.visible = false
	draw_card_from_discard_button.visible = false

func b_discard_card():
	turn_state = WAITING_FOR_TURN_STATE
	discard_button.visible = false
	var idx = selected_card_idxs.keys()[0]
	var card = hand.pop_at(idx)
	var parent = card.get_parent()
	var original_pos = card.global_position
	var original_rot = card.global_rotation
	selected_card_idxs.clear()
	parent.remove_child(card)
	deck.discard_area.add_child(card)
	deck.discard_pile.append(card)
	card.update_card_sprite()
	card.global_position = original_pos
	card.global_rotation = original_rot
	deck.turn_num = (deck.turn_num + 1) % 4

func drop_discard_card():
	turn_state = WAITING_FOR_TURN_STATE
	discard_button.visible = false
	deck.turn_num = (deck.turn_num + 1) % 4
	selected_card_idxs.clear()

func b_add_set_to_batches():
	var set_batch = []
	for idx in selected_card_idxs.keys():
		set_batch.append(hand[idx])
	for card in set_batch:
		if card in hand:
			hand.remove_at(hand.find(card))
		var previous_global_pos = card.global_position
		card.get_parent().remove_child(card)
		batch_area.add_child(card)
		card.global_position = previous_global_pos
	batches.append(set_batch)
	sets_needed -= 1
	selected_card_idxs.clear()
	
func b_add_run_to_batches():
	var run_batch = []
	for idx in selected_card_idxs.keys():
		run_batch.append(hand[idx])
	for card in run_batch:
		if card in hand:
			hand.remove_at(hand.find(card))
		var previous_global_pos = card.global_position
		card.get_parent().remove_child(card)
		batch_area.add_child(card)
		card.global_position = previous_global_pos
	batches.append(run_batch)
	runs_needed -= 1
	selected_card_idxs.clear()

func b_go_down():
	for batch in batches:
		for card in batch:
			var previous_parent = card.get_parent()
			var previous_global_position = card.global_position
			previous_parent.remove_child(card)
			down_area.add_child(card)
			card.global_position = previous_global_position
			card.rotation = rotation
	is_down = true
	go_down_button.visible = false

func b_buy_card_button():
	deck.buy_pause = true
	deck.buy_player = player_num
	if deck.players[turn_num].turn_state == WAITING_FOR_DISCARD_STATE:
		deck.buy_check_player = (turn_num + 1) % 4
	elif deck.players[turn_num].turn_state == DRAW_STATE:
		deck.buy_check_player = turn_num
	elif deck.players[turn_num].turn_state == WAITING_FOR_TURN_STATE:
		deck.buy_check_player = (turn_num + 1) % 4
	
	var i = deck.buy_check_player
	while i != deck.buy_player:
		deck.players[i].check_want_need = true
		#print("Player%s.check_want_need = %s" % [deck.players[i].player_num, deck.players[i].check_want_need])
		i = (i + 1) % 4

func b_need_button():
	# Deny the current requesting player's buy. 
	# This player instead becomes the buyer and any players ahead.
	want_need = true
	if deck.buy_check_player == player_num:
		main_game_text = "You bought that card!\n"
		#await get_tree().create_timer(computer_time_per_state).timeout
	else:
		main_game_text = "Player %s wants to buy that card.\n" % (deck.buy_player + 1)
		main_game_text = "You also want to buy that card.\n"
		main_game_text = "Checking with Player %s first." % (deck.buy_check_player + 1)
	check_want_need = false
	
func b_dont_need_button():
	want_need = false
	if deck.buy_check_player == player_num:
		deck.buy_check_player = (deck.buy_check_player + 1) % 4
	else:
		main_game_text = "Player %s wants to buy that card.\n" % (deck.buy_player + 1)
		main_game_text = "You don't need that card.\n"
		main_game_text = "Checking with Player %s first." % (deck.buy_check_player + 1)
	check_want_need = false

func _____PRIVATE_____():
	pass

func _display_buy_need_buttons():
	if is_ai:
		return
	
	if deck.buy_pause == true and deck.buy_player != player_num and turn_state == WAITING_FOR_TURN_STATE:
		buy_button.visible = false
		need_button.visible = true
		dont_need_button.visible = true
	elif deck.buy_pause == false and turn_state == WAITING_FOR_TURN_STATE:
		buy_button.visible = true
		need_button.visible = false
		dont_need_button.visible = false
	
func _finish_buy():
	
	if deck.buy_pause == false:
		return
	for player in deck.players:
		if player.check_want_need == true:
			return
	var taken: bool = false
	var i = turn_num
	var text = ''
	text += "Player %s requested to buy the card" % (deck.buy_player + 1)
	while i != deck.buy_player:
		if deck.players[i].want_need == true and i == turn_num:
			taken = true
			text += ", but Player %s was able to draw the card, instead." % (deck.players[i].player_num + 1)
			deck.draw_discard(deck.players[i].player_num)
			deck.buy_pause = false
			deck.buy_player = -1
			deck.buy_check_player = -1
			for player in deck.players:
				player.want_need = false
				player.check_want_need = false
			break
		elif deck.players[i].want_need == true:
			taken = true
			text += ", but Player %s bought the card, instead." % (deck.players[i].player_num + 1)
			deck.draw_discard(deck.players[i].player_num)
			deck.draw_card(deck.players[i].player_num)
			deck.buy_pause = false
			deck.buy_player = -1
			deck.buy_check_player = -1
			for player in deck.players:
				player.want_need = false
				player.check_want_need = false
			break
		i = (i + 1) % 4
	if not taken:
		text += " and they were able to buy it."
		deck.draw_discard(deck.players[deck.buy_player].player_num)
		deck.draw_card(deck.players[deck.buy_player].player_num)
		deck.buy_pause = false
		deck.buy_player = -1
		deck.buy_check_player = -1
		for player in deck.players:
			player.want_need = false
			player.check_want_need = false
	print(text)

func _check_batches_vs_round_rule():
	# does the player have enough to "go down"?
	if len(batches) != sets_needed_rule + runs_needed_rule:
		return false
		
	
	if is_down:
		return false
	elif sets_needed == 0 and runs_needed == 0:
		return true
	else:
		return false

func _get_round_rule():
	var rule = game_manager.round_rules[game_manager.round_num]
	for c in rule:
		if c == 'S':
			sets_needed += 1
		if c == 'R':
			runs_needed += 1
	sets_needed_rule = int(sets_needed)
	runs_needed_rule = int(runs_needed)

func _is_wild(card):
	if card:
		if card.value == 2 and card.suit == 'C':
			return true
		else:
			return false
	else:
		push_error("Card is no longer valid")

func _has_set():
	if len(selected_card_idxs) < 3:
		return false
	
	var selected_cards = []
	for idx in selected_card_idxs:
		selected_cards.append(hand[idx] if len(hand) > idx else held_card)
	
	var set_value = -1
	var set_count = 0

	for card in selected_cards:
		if card == null:
			return false
		if _is_wild(card) or set_value == card.value or set_value == -1:
			set_value = card.value if set_value == -1 else set_value
			set_count += 1
		else:
			return false
	
	return set_count >= 3

func _has_run():
	if len(selected_card_idxs) < 4:
		return false
	
	var selected_cards = []
	for idx in selected_card_idxs:
		selected_cards.append(hand[idx] if len(hand) > idx else held_card)
	
	selected_cards.sort_custom(_compare_cards)
	
	var count = 0
	var suit = 'X'
	var first_value = -1
	
	for card in selected_cards:
		if card == null:
			return false
	
	for i in range(len(selected_cards)):
		var card = selected_cards[i]
		if _is_wild(card):
			count += 1
		elif suit == 'X':
			suit = card.suit
			first_value = card.value
			count += 1
		elif card.suit == suit and (card.value == first_value + i or card.value == first_value - i or (card.value == 1 and (first_value + i == 14 or first_value - i == 14))):
			count += 1
		else:
			return false
	
	return count >= 4

func _compare_cards(a, b):
	if _is_wild(a) and not _is_wild(b):
		return -1
	elif not _is_wild(a) and _is_wild(b):
		return 1
	elif _is_wild(a) and _is_wild(b):
		return 0
	else:
		return a.value - b.value

func _custom_suit_sort(a, b):
	if a.suit == b.suit:
		return false
	elif sort_suit_flip:
		return a.suit > b.suit
	else:
		return a.suit < b.suit
		
func _custom_value_sort(a, b):
	if sort_rank_flip:
		return a.value < b.value
	else:
		return a.value > b.value

func _reorder_cards_in_batch_area(delta):
	if is_down == true:
		return
	if len(batches) == 0:
		return
	var j = 0
	for batch in batches:
		var num_cards = len(batch)
		var total_space = 500.0
		var spacing = total_space / num_cards
		var min_spacing = 50.0
		var height_spacing = 200.0
		if spacing > min_spacing:
			spacing = min_spacing
		
		var i = 0
		for card in batch:
			var x = 0 - spacing * ((num_cards - 1.0) / 2.0) + i * spacing
			var y = 0 - j * height_spacing
			var destination = Vector2(x, y)
			card.position = card.position.move_toward(destination, move_speed * delta)
			card.rotation = move_toward(card.rotation, 0, rotation_speed * delta)
			card.z_index = i
			i += 1
		j += 1

func _reorder_cards_in_down_area(delta):
	if is_down == false:
		return
	
	if len(batches) == 0:
		return
	
	var j = 0
	for batch in batches:
		var num_batches = len(batches)
		var num_cards = len(batch)

		var total_space = 500.0
		var spacing = total_space / num_cards
		var min_spacing = 50.0
		var horizontal_batch_spacing = 500.0
		if spacing > min_spacing:
			spacing = min_spacing
		
		var i = 0
		for card in batch:
			var center_x = 0 - horizontal_batch_spacing * ((num_batches - 1.0) / 2.0) + j * horizontal_batch_spacing
			var x = center_x - spacing * ((num_cards - 1.0) / 2.0) + i * spacing
			var destination = Vector2(x, 0)
			card.position = card.position.move_toward(destination, move_speed * delta)
			card.rotation = move_toward(card.rotation, 0, rotation_speed * delta)
			card.z_index = i
			i += 1
		j += 1

func _reorder_cards_in_hand(delta):
	var num_cards = len(hand) + (1 if held_card else 0)
	
	if num_cards == 0:
		return
	
	var total_space = 1500.0
	var spacing = total_space / num_cards
	var min_spacing = 100.0
	if spacing > min_spacing:
		spacing = min_spacing
	
	if held_card:
		held_card.position = (get_viewport().get_mouse_position() - Vector2(get_window().size) / 2) * 2 + held_card_offset
	
	# PERFECT FOR LOOP, DONT MESS WITH
	var i = 0
	for card in hand:
		if i == held_card_idx:
			i += 1
			
		if held_card:
			held_card.z_index = held_card_idx
			
		if held_card and (card.position.x < held_card.position.x and i > held_card_idx):
			if selected_card_idxs.has(i) and selected_card_idxs.has(held_card_idx):
				pass
			elif selected_card_idxs.has(i) and not selected_card_idxs.has(held_card_idx):
				selected_card_idxs.erase(i)
				selected_card_idxs[i - 1] = null
			elif not selected_card_idxs.has(i) and selected_card_idxs.has(held_card_idx):
				selected_card_idxs.erase(held_card_idx)
				selected_card_idxs[held_card_idx + 1] = null
			held_card_idx = i
			
		if held_card and (card.position.x > held_card.position.x and i < held_card_idx):
			if selected_card_idxs.has(i) and selected_card_idxs.has(held_card_idx):
				pass
			elif selected_card_idxs.has(i) and not selected_card_idxs.has(held_card_idx):
				selected_card_idxs.erase(i)
				selected_card_idxs[i + 1] = null
			elif not selected_card_idxs.has(i) and selected_card_idxs.has(held_card_idx):
				selected_card_idxs.erase(held_card_idx)
				selected_card_idxs[held_card_idx - 1] = null
			held_card_idx = i
			i += 1
		
		var height_offset: float = 0.0
		if i in selected_card_idxs:
			height_offset = -40.0 * card.scale.y
		
		var destination = Vector2(0 - spacing * ((num_cards - 1.0) / 2.0) + i * spacing, height_offset)
		
		card.position = card.position.move_toward(destination, move_speed * delta)
		card.rotation = move_toward(card.rotation, 0, rotation_speed * delta)
		card.z_index = i
		i += 1

func _parse_clicked_list():
	if len(clicked_list) > 0:
		var max_z = -1
		for i in len(clicked_list):
			if clicked_list[i] and clicked_list[i].z_index > max_z:
				max_z = clicked_list[i].z_index
		held_card_idx = max_z
		held_card = hand.pop_at(held_card_idx)
		if held_card:
			held_card_original_position = Vector2(held_card.position)
			held_card_offset = held_card.position - (get_viewport().get_mouse_position() - Vector2(get_window().size) / 2) * 2
		clicked_list.clear()

func _sort_indices():
	var idx_list = selected_card_idxs.keys().duplicate()
	idx_list.sort()
	selected_card_idxs.clear()
	for idx in idx_list:
		selected_card_idxs[idx] = null

func _handle_held_card(delta):
	
	if held_card:
		time_held += delta
		previous_held_card_idx = held_card_idx
		var mouse_pos = (get_viewport().get_mouse_position() - Vector2(get_window().size)/2) * 2
		# IF MOUSE EXITS SCREEN WHILE HOLDING CARD
		if abs(mouse_pos.x) > get_window().size.x or abs(mouse_pos.y) > get_window().size.y:
			hand.insert(held_card_idx, held_card)
			held_card = null
			held_card_idx = -1
			held_card_offset = Vector2.ZERO
	else:
		if time_held != 0.0 and time_held < 0.2:
			# card was grabbed and let go quickly, if it wasn't moved very far, count as selected.
			if (hand[previous_held_card_idx].position - held_card_original_position).length() < 50:
				if previous_held_card_idx != -1 and not selected_card_idxs.has(previous_held_card_idx):
					selected_card_idxs[previous_held_card_idx] = null
				elif previous_held_card_idx != -1:
					selected_card_idxs.erase(previous_held_card_idx)
				_sort_indices()
		time_held = 0.0

func _get_turn_num():
	return game_manager.turn_num

func _player_take_turn():
	if deck.buy_pause == true:
		#print("%s: WE'RE PAUSED BECAUSE Player%s WANTS TO BUY" % [player_num, deck.buy_player])
		# if we want to buy
		if deck.buy_player == player_num:
			main_game_text.text = "Requesting to Buy.\n"
			main_game_text.text += "Checking with Player %s" % deck.buy_check_player
			
			
			pass
		# if someone else wants to buy
		else:
			pass

	elif turn_num == player_num and not deck.is_dealt:
		main_game_text.text = "The game is ready to start.\nPress Deal Cards to start the game."
		deal_button.visible = true
		return
	elif turn_num == player_num and deck.is_dealt:
		if turn_state == WAITING_FOR_TURN_STATE:
			deal_button.visible = false
			buy_button.visible = false
			main_game_text.text = "It's player %s's turn.\nPlease wait."
			turn_state = DRAW_STATE
			return

		# DRAW_STATE
		elif turn_state == DRAW_STATE:
			main_game_text.text = "Round: %s\n" % deck.round_rules[deck.round_num]
			main_game_text.text += "It's your turn.\nYou may Draw from the Deck or Discard Pile."
			draw_card_from_deck_button.visible = true
			make_set_button.visible = false
			make_run_button.visible = false
			go_down_button.visible = false
			if len(deck.discard_pile) > 0:
				draw_card_from_discard_button.visible = true
			else:
				draw_card_from_discard_button.visible = false
			return
		
		# WAITING_FOR_DISCARD_STATE 
		elif turn_state == WAITING_FOR_DISCARD_STATE:
			main_game_text.text = "Round: %s\n" % deck.round_rules[deck.round_num]
			main_game_text.text += "It's your turn.\n"
			if not is_down:
				main_game_text.text +="You are not down yet.\n"
				if sets_needed_rule > 0:
					main_game_text.text += "You need %s more set%s.\n" % [sets_needed,'' if sets_needed == 1 else 's']
				if runs_needed_rule > 0:
					main_game_text.text += "You need %s more run%s.\n" % [runs_needed,'' if runs_needed == 1 else 's']
				main_game_text.text += "Discard a card to end your turn."
			else:
				main_game_text.text +="You are down.\n"
				main_game_text.text +="You may play on other players' down areas.\n"
			if len(selected_card_idxs.keys()) == 1:
				discard_button.visible = true
			else:
				discard_button.visible = false
			
			if previous_batches != batches:
				go_down_button.visible = _check_batches_vs_round_rule()
			if previous_selection != selected_card_idxs.keys():
				make_set_button.visible = _has_set() if sets_needed > 0 else false
				make_run_button.visible = _has_run() if runs_needed > 0 else false
				previous_selection = selected_card_idxs.keys()
			return

	else:
		main_game_text.text = "Round: %s\n" % deck.round_rules[deck.round_num]
		main_game_text.text += "It's player %s's turn.\n" % (turn_num + 1)
		main_game_text.text += "You may request to buy the discard."
		make_set_button.visible = false
		make_run_button.visible = false
		go_down_button.visible = false
		draw_card_from_deck_button.visible = false
		draw_card_from_discard_button.visible = false
		deal_button.visible = false
		discard_button.visible = false
		if turn_num == player_num + 2:
			buy_button.visible = true

func _ai_evaluate_hand():
	var potential_sets = []
	var potential_runs = []
	
	# Check for potential sets
	for i in range(len(hand)):
		for j in range(i + 1, len(hand)):
			for k in range(j + 1, len(hand)):
				if (hand[i].value == hand[j].value and hand[j].value == hand[k].value) or _is_wild(hand[i]) or _is_wild(hand[j]) or _is_wild(hand[k]):
					potential_sets.append([hand[i], hand[j], hand[k]])
	
	# Check for potential runs
	for i in range(len(hand)):
		for j in range(i + 1, len(hand)):
			for k in range(j + 1, len(hand)):
				for l in range(k + 1, len(hand)):
					if (hand[i].suit == hand[j].suit and hand[j].suit == hand[k].suit and hand[k].suit == hand[l].suit) or _is_wild(hand[i]) or _is_wild(hand[j]) or _is_wild(hand[k]) or _is_wild(hand[l]):
						potential_runs.append([hand[i], hand[j], hand[k], hand[l]])
	
	return [potential_sets, potential_runs]

func _ai_hand_highest_value_set(potential_sets):
	var highest_value_set = []
	var highest_value = -1
	
	for s in potential_sets:
		var set_value = 0
		for card in s:
			set_value += card.value if not _is_wild(card) else 0
		if set_value > highest_value:
			highest_value = set_value
			highest_value_set = s
	
	return highest_value_set

func _ai_hand_highest_value_run(potential_runs):
	var highest_value_run = []
	var highest_value = -1
	
	for run in potential_runs:
		var run_value = 0
		for card in run:
			run_value += card.value if not _is_wild(card) else 0
		if run_value > highest_value:
			highest_value = run_value
			highest_value_run = run
	
	return highest_value_run

func _ai_take_turn():
	var potentials = _ai_evaluate_hand()
	if turn_num == player_num and not deck.is_dealt:
		await get_tree().create_timer(computer_time_per_state).timeout
		b_deal_cards()
		
	elif turn_num == player_num and deck.is_dealt:
		# WAITING_FOR_TURN_STATE
		if turn_state == WAITING_FOR_TURN_STATE:
			turn_state = DRAW_STATE

		# DRAW_STATE
		elif turn_state == DRAW_STATE:
			if lock == false:
				lock = true
				await get_tree().create_timer(computer_time_per_state).timeout
				b_draw_card_from_deck()
				lock = false
		
		# WAITING_FOR_DISCARD_STATE 
		elif turn_state == WAITING_FOR_DISCARD_STATE:
			if lock == false:
				lock = true
				await get_tree().create_timer(computer_time_per_state).timeout
				potentials = _ai_evaluate_hand()
				var highest_value_set = _ai_hand_highest_value_set(potentials[0])
				var highest_value_run = _ai_hand_highest_value_run(potentials[1])
				
				if highest_value_set.size() >= 3:
					# AI found a set, discard a non-set card
					for i in range(len(hand)):
						if hand[i] not in highest_value_set:
							selected_card_idxs[i] = null
							break
				elif highest_value_run.size() >= 4:
					# AI found a run, discard a non-run card
					for i in range(len(hand)):
						if hand[i] not in highest_value_run:
							selected_card_idxs[i] = null
							break
				else:
					# No set or run found, discard a random card
					selected_card_idxs[randi() % len(hand)] = null
				
				b_discard_card()
				lock = false



func _____PUBLIC_____():
	pass

func add_card_to_hand(card: Area2D):
	card.owner_player_num = player_num
	hand.append(card)
	if 'Player' not in card.get_parent():
		var previous_parent = card.get_parent()
		previous_parent.remove_child(card)
		add_child(card)
		card.position = to_local(previous_parent.position)
		card.rotation = rotation
	card.update_card_sprite()

func add_to_clicked_list(card):
	clicked_list.append(card)

func _____GODOT_INTERNAL_____():
	pass

func _ready():
	print(get_name())
	pass
	player_num = int(get_name().split('Player')[1]) - 1
	if player_num != 0:
		add_card_button.visible = false
		reset_button.visible = false
		is_ai = true
	make_set_button.visible = false
	make_run_button.visible = false
	go_down_button.visible = false
	sort_suit_button.visible = false
	sort_rank_button.visible = false
	draw_card_from_deck_button.visible = false
	draw_card_from_discard_button.visible = false
	deal_button.visible = false
	discard_button.visible = false
	buy_button.visible = false
	need_button.visible = false
	dont_need_button.visible = false
	
	main_game_text.visible = true if player_num == 0 else false
	turn_num = 0
	turn_state = WAITING_FOR_TURN_STATE
	_get_round_rule()
	pass

func _process(delta):
	_reorder_cards_in_hand(delta)
	_reorder_cards_in_down_area(delta)
	_reorder_cards_in_batch_area(delta)
	_handle_held_card(delta)
	_parse_clicked_list()
	
	turn_num = _get_turn_num()
	
	_finish_buy()
	
	if is_ai:
		if deck.buy_pause == true and check_want_need == true:
			# perform ai buy check
			# 25% chance the ai will want the card
			var ran = randf()
			print("AI Player%s: random = %s" % [player_num, ran])
			if ran > 0.90:
				want_need = true
			else:
				want_need = false
				
			check_want_need = false
			
		elif deck.buy_pause == true:
			# ai must wait
			pass
		else:
			_ai_take_turn()
	else:
		sort_suit_button.visible = (len(hand) > 2)
		sort_rank_button.visible = (len(hand) > 2)
		if deck.buy_pause == true and check_want_need == true:
			# display need_button and dont_need_button
			buy_button.visible = false
			need_button.visible = true
			dont_need_button.visible = true
		elif deck.buy_pause == true:
			# don't display need_button and dont_need_button
			buy_button.visible = false
			need_button.visible = false
			dont_need_button.visible = false
		else:
			_player_take_turn()

	#for card in hand:
		#text += "%s%s, " % [card.value, card.suit]
	#print(text)
	#pass
