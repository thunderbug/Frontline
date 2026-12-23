extends Label

@export var player: PlayerMovement


func _process(_delta: float) -> void:
	var stance := "Standing"
	if player.crouching:
		stance = "Crouched"
	elif player.sprinting:
		stance = "Sprinting"
	var contact := "Grounded" if player.is_on_floor() else "Airborne"
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	text = "%.1f m/s   |   Stamina %d%%   |   %s   |   %s" % [
		speed, roundi(player.stamina * 100.0), stance, contact
	]
