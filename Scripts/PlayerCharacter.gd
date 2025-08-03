extends CharacterBody2D

const SPEED = 50
const JUMP_VELOCITY = -150
const GRAVITY = 400

@onready var input = $InputSync

# give input authority to the local player
func _enter_tree ():
	$InputSync.set_multiplayer_authority(name.to_int())

# only the server will run the movement code
func _physics_process (delta):
	if multiplayer.is_server():
		_move(delta)

func _move (delta):
	# Add the gravity.
	if not is_on_floor():
		velocity.y += GRAVITY * delta

  # Handle jump.
	if input.jump_input and is_on_floor():
		velocity.y = JUMP_VELOCITY

  # Get the input direction and handle the movement/deceleration.
  # As good practice, you should replace UI actions with custom gameplay actions.
	var direction = input.move_input
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()
