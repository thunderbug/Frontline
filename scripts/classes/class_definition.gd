extends Resource
class_name ClassDefinition

enum Role { SOLDIER, MEDIC, ENGINEER, SUPPORT, SCOUT }

const COUNT: int = Role.SCOUT + 1

@export var display_name: String
@export var primary_weapon: int
@export var specialist_weapon: WeaponDefinition.Slot = WeaponDefinition.Slot.COUNT
@export_range(1, 200) var max_health: int = 100
@export_range(0, 5) var health_packs: int = 0
@export_range(1, 100) var pack_healing: int = 35
@export_range(1, 30) var pack_seconds: float = 12.0
@export_range(0.1, 15.0) var ability_cooldown: float = 0.8
@export_range(1, 100) var revive_health: int = 45
@export_range(0.5, 5.0) var interaction_range: float = 2.4
@export_range(0.1, 5.0) var work_seconds: float = 1.0
@export_range(2, 30) var charge_seconds: float = 8.0
@export_range(0, 5) var ammo_charges: int = 0
@export_range(1, 100) var ammo_rounds: int = 30
@export_range(1.0, 100.0) var sighting_range: float = 32.0
@export_range(0.5, 10.0) var sighting_seconds: float = 4.0


func allows_weapon(index: int) -> bool:
	if index < 0 or index >= WeaponDefinition.Slot.COUNT:
		return false
	return (
		index == primary_weapon or index == specialist_weapon
		or index in [WeaponDefinition.Slot.RELAY, WeaponDefinition.Slot.SIDEARM, WeaponDefinition.Slot.PULSE]
	)
