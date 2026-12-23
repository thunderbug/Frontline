extends RefCounted
class_name CombatPlayer

const WEAPONS: Array[WeaponDefinition] = [
	preload("res://resources/weapons/ridge_rifle.tres"),
	preload("res://resources/weapons/relay_smg.tres"),
	preload("res://resources/weapons/jetty_sidearm.tres"),
	preload("res://resources/weapons/breaker_support_gun.tres"),
	preload("res://resources/weapons/spindle_carbine.tres"),
	preload("res://resources/weapons/surveyor_rifle.tres"),
	preload("res://resources/weapons/echo_pulse.tres"),
]
const CLASSES: Array[ClassDefinition] = [
	preload("res://resources/classes/soldier.tres"),
	preload("res://resources/classes/medic.tres"),
	preload("res://resources/classes/engineer.tres"),
	preload("res://resources/classes/support.tres"),
	preload("res://resources/classes/scout.tres"),
]

var team: int = 0
var health: int = 0
var active_weapon: int = 0
var magazines := PackedInt32Array()
var reserve := PackedInt32Array()
var reload_end: int = 0
var respawn_tick: int = 0
var kills: int = 0
var deaths: int = 0
var shots: int = 0
var hits: int = 0
var life_start: int = 0
var cooldown_end: int = 0
var recoil: float = 0.0
var role: int = ClassDefinition.Role.SOLDIER
var requested_role: int = role
var packs_used: int = 0
var ammo_charges_used: int = 0
var next_ability_tick: int = 0
var revived_life: bool = false


func _init() -> void:
	magazines.resize(WEAPONS.size())
	reserve.resize(WEAPONS.size())


func class_config() -> ClassDefinition:
	return CLASSES[role]


func change_role(selection: int, tick: int) -> void:
	role = selection
	health = mini(health, class_config().max_health)
	if not class_config().allows_weapon(active_weapon):
		switch_weapon(class_config().primary_weapon, tick, float(Engine.physics_ticks_per_second))


func switch_weapon(index: int, tick: int, rate: float) -> void:
	active_weapon = index
	reload_end = 0
	cooldown_end = maxi(cooldown_end, tick + ceili(0.2 * rate))


func is_alive() -> bool:
	return health > 0


func begin_life(tick: int) -> void:
	role = requested_role
	life_start = tick
	health = class_config().max_health
	respawn_tick = 0
	active_weapon = class_config().primary_weapon
	reload_end = 0
	cooldown_end = tick
	recoil = 0.0
	packs_used = 0
	ammo_charges_used = 0
	next_ability_tick = 0
	revived_life = false
	for index in WEAPONS.size():
		magazines[index] = WEAPONS[index].capacity
		reserve[index] = WEAPONS[index].starting_reserve


func advance(tick: int, delta: float) -> void:
	recoil = move_toward(recoil, 0.0, deg_to_rad(3.0) * delta)
	if reload_end == 0 or tick < reload_end:
		return
	var index := active_weapon
	var count := mini(reserve[index], WEAPONS[index].capacity - magazines[index])
	magazines[index] += count
	reserve[index] -= count
	reload_end = 0


func request_actions(command: NetworkInput, tick: int, rate: float) -> WeaponDefinition:
	if not is_alive() or command.observed_tick < life_start:
		return null
	if command.weapon != active_weapon and class_config().allows_weapon(command.weapon):
		switch_weapon(command.weapon, tick, rate)
	var weapon := WEAPONS[active_weapon]
	if command.reload and reload_end == 0 and magazines[active_weapon] < weapon.capacity and reserve[active_weapon] > 0:
		reload_end = tick + ceili(weapon.reload_seconds * rate)
	if not command.fire or reload_end > 0 or tick < cooldown_end or magazines[active_weapon] <= 0:
		return null
	magazines[active_weapon] -= 1
	shots += 1
	cooldown_end = tick + maxi(1, ceili(weapon.shot_interval * rate))
	return weapon
