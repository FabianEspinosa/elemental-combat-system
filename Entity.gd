class_name Entity
extends RefCounted

var name: String
var hp: int
var max_hp: int
var properties: Dictionary = {
	"resistances": [],      # Inmunidades y resistencias
	"vulnerabilities": [],  # Debilidades a efectos
	"abilities": [],        # Habilidades activas
	"elements": []          # Tipo elemental
}
var stats: Dictionary = {}  # Stats numéricos de la entidad
var effects: Array[String] = []

func _init(entity_name: String, entity_hp: int, entity_properties: Dictionary, entity_stats: Dictionary = {}):
	name = entity_name
	hp = entity_hp
	max_hp = entity_hp
	properties = entity_properties
	stats = entity_stats

# ========== PROPERTY CHECKERS ==========
func has_resistance(resistance: String) -> bool:
	return resistance in properties.resistances

func has_vulnerability(vuln: String) -> bool:
	return vuln in properties.vulnerabilities

func has_ability(ability: String) -> bool:
	return ability in properties.abilities

func has_element(element: String) -> bool:
	return element in properties.elements

# Backward compatibility (optional - remove if not needed)
func has_property(prop: String) -> bool:
	return (prop in properties.resistances or 
			prop in properties.vulnerabilities or 
			prop in properties.abilities or 
			prop in properties.elements)

# ========== STATS HELPERS ==========
func get_stat(stat_name: String, default_value = 0):
	return stats.get(stat_name, default_value)

# ========== EFFECT MANAGEMENT ==========
func add_effect(effect: String):	
	effects.append(effect)

func remove_effect(effect: String):
	effects.erase(effect)

func has_effect(effect: String) -> bool:
	return effect in effects
	
func count_effect(effect: String) -> int:
	return effects.count(effect)
	
func clear_effects():
	effects.clear()
	
func add_timed_effect(effect: String, duration: int):
	for i in duration:
		effects.append(effect)

func remove_one_effect(effect: String):
	var index = effects.find(effect)
	if index >= 0:
		effects.remove_at(index)

func get_effect_duration(effect: String) -> int:
	return effects.count(effect)
# ========== FACTORY FUNCTIONS ==========
static func create_tree() -> Entity:
	var tree_properties = {
		"resistances": ["physical_armor"],
		"vulnerabilities": ["fire", "lightning", "stun"],
		"abilities": ["heal_from_water"],
		"elements": ["nature"]
	}
	var tree_stats = {
		"self_heal": 15,
		"armor_reduction": 0.75,
		"base_damage": 12,
		"attack_chance": 0.7
	}
	return Entity.new("Árbol", 120, tree_properties, tree_stats)

static func create_cloud() -> Entity:
	var cloud_properties = {
		"resistances": ["fire_immunity", "physical_evasion"],
		"vulnerabilities": ["stun", "smoke_blind"],
		"abilities": ["strengthen_from_water", "extinguish_fire", "conduct_lightning"],
		"elements": ["water", "air"]
	}
	var cloud_stats = {
		"base_damage": 8,
		"charge_bonus_damage": 2,
		"evasion_chance": 0.4,
		"heal_amount_to_tree": 10
	}
	return Entity.new("Nube", 50, cloud_properties, cloud_stats)
