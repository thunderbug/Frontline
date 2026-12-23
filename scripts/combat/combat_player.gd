extends RefCounted
class_name CombatPlayer

const WEAPONS: Array[WeaponDefinition] = [
	preload("res://resources/weapons/ridge_rifle.tres"),
	preload("res://resources/weapons/relay_smg.tres"),
]

var team: int = 0
var health: int = 0
var active_weapon: int = 0
var magazines := PackedInt32Array([0, 0])
var reserve := PackedInt32Array([0, 0])
var reload_end: int = 0
var respawn_tick: int = 0
var kills: int = 0
var deaths: int = 0
var shots: int = 0
var hits: int = 0
var life_start: int = 0
var cooldown_end: int = 0
var recoil: float = 0.0


func is_alive() -> bool:
	return health > 0


func begin_life(tick: int, max_health: int) -> void:
	life_start = tick
	health = max_health
	respawn_tick = 0
	active_weapon = 0
	reload_end = 0
	cooldown_end = tick
	recoil = 0.0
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
	if command.weapon >= 0 and command.weapon != active_weapon:
		active_weapon = command.weapon
		reload_end = 0
		cooldown_end = maxi(cooldown_end, tick + ceili(0.2 * rate))
	var weapon := WEAPONS[active_weapon]
	if command.reload and reload_end == 0 and magazines[active_weapon] < weapon.capacity and reserve[active_weapon] > 0:
		reload_end = tick + ceili(weapon.reload_seconds * rate)
	if not command.fire or reload_end > 0 or tick < cooldown_end or magazines[active_weapon] <= 0:
		return null
	magazines[active_weapon] -= 1
	shots += 1
	cooldown_end = tick + maxi(1, ceili(weapon.shot_interval * rate))
	return weapon
