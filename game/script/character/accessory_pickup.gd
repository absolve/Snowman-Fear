class_name AccessoryPickup
extends Area2D


var item_type: int = WeaponCatalog.ItemType.SNOW_CRYSTAL
var amount: int = 1
var collected: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if collected or not body is PlayerCharacter:
		return

	collected = true
	var player: PlayerCharacter = body as PlayerCharacter
	player.add_item(item_type, amount)
	queue_free()
