extends Control

# ========== VARIABLES DE BALANCE GLOBALES ==========
# HP del jugador
var player_max_hp = 120
var healing_potion_amount = 30
var starting_potions = 2

# Daños de ataques del jugador (no específicos de entidad)
var basic_attack_damage = 25
var fire_damage_to_tree = 45
var water_heal_to_tree = 15
var lightning_auto_damage = 50
var lightning_player_damage_tree = 40
var lightning_player_damage_neutral = 20

# Mecánicas del sistema
var lightning_charges_needed = 2
var lightning_stun_chance = 0.4
var lightning_stun_duration = 1
var smoke_blind_chance = 0.5
var smoke_blind_duration = 2 

# ========== FIN VARIABLES DE BALANCE ==========

# Variables del jugador
var player_hp = player_max_hp
var healing_potions = starting_potions
var potion_used_this_turn = false
# Entities del combate
var tree: Entity
var cloud1: Entity
var cloud2: Entity
var player_turn = true
var rayo_unlocked = false

# Sistema de targeting
var action_selected = ""
var in_targeting_mode = false

@onready var fuego_btn = $VBoxContainer/FuegoBtn
@onready var agua_btn = $VBoxContainer/AguaBtn  
@onready var rayo_btn = $VBoxContainer/RayoBtn
@onready var ataque_btn = $VBoxContainer/AtaqueBtn
@onready var potion_btn = $VBoxContainer/PotionBtn
@onready var turn_label = $Label
@onready var tree_hp_label = $TreeHP
@onready var cloud_status_label = $CloudStatus
@onready var player_hp_label = $PlayerHP 

# Targeting
@onready var target_container = $TargetContainer
@onready var tree_target_btn = $TargetContainer/TreeTargetBtn
@onready var cloud1_target_btn = $TargetContainer/Cloud1TargetBtn
@onready var cloud2_target_btn = $TargetContainer/Cloud2TargetBtn
@onready var cancel_target_btn = $TargetContainer/CancelBtn

# UI

@onready var victory_screen = $VictoryScreen
@onready var defeat_screen = $DefeatScreen
@onready var game_log = $ScrollContainer/LogContainer/GameLog
@onready var tree_sprite = $GameArea/TreeSprite
@onready var cloud1_sprite = $GameArea/Cloud1Sprite
@onready var cloud2_sprite = $GameArea/Cloud2Sprite
@onready var player_sprite = $GameArea/PlayerSprite

func _ready():
	# Crear entities
	tree = Entity.create_tree()
	cloud1 = Entity.create_cloud()
	cloud2 = Entity.create_cloud()
	
	# Conectar botones de acción
	fuego_btn.pressed.connect(_on_fuego_pressed)
	agua_btn.pressed.connect(_on_agua_pressed)
	rayo_btn.pressed.connect(_on_rayo_pressed)
	ataque_btn.pressed.connect(_on_ataque_pressed)
	potion_btn.pressed.connect(_on_potion_pressed)
	
	# Conectar botones de targeting
	tree_target_btn.pressed.connect(_on_tree_target)
	cloud1_target_btn.pressed.connect(_on_cloud1_target)
	cloud2_target_btn.pressed.connect(_on_cloud2_target)
	cancel_target_btn.pressed.connect(_on_cancel_target)
	
	# Ocultar elementos
	rayo_btn.visible = false
	target_container.visible = false
	
	if game_log:
		game_log.text = "LOG INICIADO\n"
		print("Game log encontrado!")
	else:
		print("ERROR: game_log no encontrado!")
	update_ui()

# Botones de acción - entran en modo targeting
func _on_fuego_pressed():
	game_log.text += "TEST FUEGO\n"
	if not player_turn or in_targeting_mode:
		return
	action_selected = "fuego"
	enter_targeting_mode()

func _on_agua_pressed():
	if not player_turn or in_targeting_mode:	
		return
	action_selected = "agua"
	enter_targeting_mode()

func _on_ataque_pressed():
	if not player_turn or in_targeting_mode:
		return
	action_selected = "ataque"
	enter_targeting_mode()
	
func _on_rayo_pressed():
	if not player_turn or not rayo_unlocked:
		return
	action_selected = "rayo"
	enter_targeting_mode()
	
func _on_potion_pressed():
	if not player_turn or healing_potions <= 0 or potion_used_this_turn:
		return
	
	healing_potions -= 1
	potion_used_this_turn = true
	var heal_amount = min(healing_potion_amount, player_max_hp - player_hp)
	player_hp += heal_amount
	log_message("¡Usas una poción! +" + str(heal_amount) + " HP")
	
	update_ui()

# Sistema de targeting
func enter_targeting_mode():
	in_targeting_mode = true
	target_container.visible = true
	turn_label.text = "Selecciona objetivo..."
		
	tree_target_btn.visible = (tree.hp > 0)
	cloud1_target_btn.visible = (cloud1.hp > 0)
	cloud2_target_btn.visible = (cloud2.hp > 0)

func exit_targeting_mode():
	in_targeting_mode = false
	target_container.visible = false
	action_selected = ""
	turn_label.text = "Player Turn"

# Botones de targets
func _on_tree_target():	
	execute_action(tree)

func _on_cloud1_target():
	execute_action(cloud1)

func _on_cloud2_target():
	execute_action(cloud2)
	
func _on_cancel_target():
	exit_targeting_mode()
	log_message("Acción cancelada - selecciona otra acción")

# Ejecutar la acción seleccionada
func execute_action(target: Entity):
	log_message('-----------------------------------------------------')
	match action_selected:
		"ataque":
			log_message("¡Atacas a " + target.name + "!")			
			# Check evasion
			if target.has_resistance("physical_evasion") and randf() < target.get_stat("evasion_chance"):
				log_message("¡" + target.name + " esquiva tu ataque! El arma pasa a través de la nube.")
				show_enemy_miss(target)
			else:
				var final_damage = basic_attack_damage
				
				# Check armor
				if target.has_resistance("physical_armor"):
					final_damage = int(final_damage * target.get_stat("armor_reduction"))
					log_message("¡La corteza del " + target.name + " reduce el daño!")
				
				target.hp -= final_damage
				update_ui()
				show_enemy_damage(target, final_damage)
				log_message(target.name + " recibe " + str(final_damage) + " de daño!")
				
		"fuego":
			log_message("¡Usas fuego contra " + target.name + "!")
			use_fire_on(target)			
		"agua":
			log_message("¡Usas agua contra " + target.name + "!")
			use_water_on(target)
		"rayo":
			log_message("¡Usas rayo contra " + target.name + "!")
			use_rayo_on(target)
			
	exit_targeting_mode()		
	check_deaths()
	end_turn()

func use_fire_on(target: Entity):
	if target == tree:
		var can_extinguish = false
		
		# Check nubes que pueden apagar (y no están ciegas)
		if cloud1.hp > 0 and cloud1.has_ability("extinguish_fire") and not cloud1.has_effect("blinded"):
			can_extinguish = true
			log_message("¡Nube 1 apaga el fuego y cura al árbol!")
			var heal_amount = cloud1.get_stat("heal_amount_to_tree")
			tree.hp = min(tree.hp + heal_amount, tree.max_hp)
			update_ui()
			# Chance de humo cegador
			if cloud1.has_vulnerability("smoke_blind") and randf() < smoke_blind_chance:
				cloud1.add_timed_effect("blinded", smoke_blind_duration)
				update_ui()
				log_message("¡El humo ciega a Nube 1!")
				
		if cloud2.hp > 0 and cloud2.has_ability("extinguish_fire") and not cloud2.has_effect("blinded"):
			can_extinguish = true
			log_message("¡Nube 2 apaga el fuego y cura al árbol!")
			var heal_amount = cloud2.get_stat("heal_amount_to_tree")
			tree.hp = min(tree.hp + heal_amount, tree.max_hp)
			update_ui()
			# Chance de humo cegador
			if cloud2.has_vulnerability("smoke_blind") and randf() < smoke_blind_chance:
				cloud2.add_timed_effect("blinded", smoke_blind_duration)
				log_message("¡El humo ciega a Nube 2!")
		
		if not can_extinguish and tree.has_vulnerability("fire"):
			tree.hp -= fire_damage_to_tree
			update_ui()
			show_enemy_damage(tree, fire_damage_to_tree)
			log_message("¡Sin nubes, el fuego daña al árbol! -" + str(fire_damage_to_tree) + " HP")
			
	elif target.has_resistance("fire_immunity"):
		log_message("¡" + target.name + " es inmune al fuego!")

func use_water_on(target: Entity):
	if target == tree:
		# Agua DIRECTA al árbol = curación
		if tree.has_ability("heal_from_water"):
			tree.hp = min(tree.hp + water_heal_to_tree, tree.max_hp)
			update_ui()
			log_message("¡El agua cura al árbol! +" + str(water_heal_to_tree) + " HP")
			
	elif target.has_ability("strengthen_from_water"):
		# Agua a NUBE = solo carga, sin curar árbol
		target.add_effect("charged")
		var charges = target.count_effect("charged")
		log_message(target.name + " se carga! Nivel: " + str(charges))
		
		if charges >= lightning_charges_needed:
			log_message("¡" + target.name + " SE SOBRECARGA Y LANZA RAYO!")
			lightning_strike(target)

func lightning_strike(source: Entity):
	log_message("¡" + source.name + " lanza un rayo al árbol!")
	apply_lightning_damage(tree, lightning_auto_damage)
	source.clear_effects()	
	source.add_timed_effect("stunned", lightning_stun_duration)

func use_rayo_on(target: Entity):
	if target == tree:
		apply_lightning_damage(target, lightning_player_damage_tree)
	else:
		apply_lightning_damage(target, lightning_player_damage_neutral)

func apply_lightning_damage(target: Entity, damage: int):
	target.hp -= damage
	update_ui()
	show_enemy_damage(target, damage)
	log_message("¡El rayo daña a " + target.name + "! -" + str(damage) + " HP")
	
	# Check stun vulnerability
	if target.has_vulnerability("stun"):
		if randf() < lightning_stun_chance:			
			target.add_timed_effect("stunned", lightning_stun_duration)
			log_message("¡" + target.name + " queda aturdido por el rayo!")

func check_deaths():
	if tree.hp <= 0 and !rayo_unlocked:
		log_message("¡El árbol ha sido derrotado!")
		log_message("¡Has desbloqueado el poder del RAYO!")
		rayo_unlocked = true
		rayo_btn.visible = true
		
	if cloud1.hp <= 0:
		log_message("¡Nube 1 ha sido derrotada!")
	if cloud2.hp <= 0:
		log_message("¡Nube 2 ha sido derrotada!")
	
	# Check win condition
	if tree.hp <= 0 and cloud1.hp <= 0 and cloud2.hp <= 0:
		log_message("¡HAS GANADO!")
		player_turn = false
		victory_screen.visible = true

# Función para mostrar damage floating
func show_damage_text(damage: int, target_position: Vector2, color: Color = Color.RED):
	var damage_label = Label.new()
	damage_label.text = "-" + str(damage) + " HP"
	damage_label.modulate = color
	damage_label.z_index = 100  # Aparece encima de todo
	damage_label.position = target_position
	add_child(damage_label)
	
	# Animación: sube y se desvanece
	var tween = create_tween()
	tween.parallel().tween_property(damage_label, "position", target_position + Vector2(0, -30), 1.0)
	tween.parallel().tween_property(damage_label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(damage_label.queue_free)

func show_player_damage(damage: int):
	var player_hp_pos = player_hp_label.global_position
	show_damage_text(damage, player_hp_pos + Vector2(50, 0))

func show_enemy_damage(target: Entity, damage: int):
	var pos = get_enemy_position(target)
	show_damage_text(damage, pos, Color.ORANGE)

func get_enemy_position(target: Entity) -> Vector2:
	if target == tree:
		return tree_hp_label.global_position + Vector2(150, 0)
	elif target == cloud1:
		# Para cloud1, usar la parte izquierda del cloud_status_label
		return cloud_status_label.global_position + Vector2(50, 0)
	else:  # cloud2
		# Para cloud2, usar la parte derecha del cloud_status_label  
		return cloud_status_label.global_position + Vector2(200, 0)

func show_enemy_miss(target: Entity):
	var pos = get_enemy_position(target)
	var miss_label = Label.new()
	miss_label.text = "MISS!"
	miss_label.modulate = Color.GRAY
	miss_label.z_index = 100
	miss_label.position = pos
	add_child(miss_label)
	
	var tween = create_tween()
	tween.parallel().tween_property(miss_label, "position", pos + Vector2(0, -30), 1.0)
	tween.parallel().tween_property(miss_label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(miss_label.queue_free)

func end_turn():
	potion_used_this_turn = false
	if not player_turn:
		return
		
	player_turn = false
	await get_tree().create_timer(0.8).timeout 
	turn_label.text = "Enemy Turn"
	
	# Enemigos contraatacan
	enemy_attacks()
	reduce_effect_durations()
	await get_tree().create_timer(2.0).timeout
	
	# Check si el jugador murió
	if player_hp <= 0:
		turn_label.text = "¡HAS PERDIDO!"
		defeat_screen.visible = true
		return
		
	player_turn = true
	turn_label.text = "Player Turn"
	update_ui()
func reduce_effect_durations():
	# Reducir duraciones de cloud1
	if cloud1.has_effect("stunned"):
		var remaining = cloud1.get_effect_duration("stunned")
		log_message("Nube 1 stun se reduce (quedan " + str(remaining - 1) + " turnos)")
		cloud1.remove_one_effect("stunned")
	
	if cloud1.has_effect("blinded"):
		var remaining = cloud1.get_effect_duration("blinded")
		log_message("Nube 1 ceguera se reduce (quedan " + str(remaining - 1) + " turnos)")
		cloud1.remove_one_effect("blinded")
	
	# Igual para cloud2
	if cloud2.has_effect("stunned"):
		var remaining = cloud2.get_effect_duration("stunned")
		log_message("Nube 2 stun se reduce (quedan " + str(remaining - 1) + " turnos)")
		cloud2.remove_one_effect("stunned")
		
	if cloud2.has_effect("blinded"):
		var remaining = cloud2.get_effect_duration("blinded")
		log_message("Nube 2 ceguera se reduce (quedan " + str(remaining - 1) + " turnos)")
		cloud2.remove_one_effect("blinded")

func enemy_attacks():
	# Cloud1 ataca si está viva y no stunned
	log_message('--------------------------------------------')
	if cloud1.hp > 0 and not cloud1.has_effect("stunned") and not cloud1.has_effect("blinded"):
		var cloud1_charges = cloud1.count_effect("charged")
		if cloud1_charges > 0:
			var base_dmg = cloud1.get_stat("base_damage")
			var charge_bonus = cloud1.get_stat("charge_bonus_damage")
			var damage = base_dmg + cloud1_charges * charge_bonus
			player_hp -= damage
			log_message("¡Nube 1 CARGADA te ataca! -" + str(damage) + " HP")
			show_player_damage(damage)
			await get_tree().create_timer(0.8).timeout
		else:
			var damage = cloud1.get_stat("base_damage")
			player_hp -= damage
			log_message("¡Nube 1 te ataca con lluvia ácida! -" + str(damage) + " HP")
			show_player_damage(damage) 
			await get_tree().create_timer(0.8).timeout
	elif cloud1.has_effect("stunned"):		
		log_message("Nube 1 se recupera del stun...")
		var remaining = cloud1.get_effect_duration("stunned")
		log_message("Nube 1 stunned (quedan " + str(remaining - 1) + " turnos)...")
	
	# Recuperar de ceguera
	if cloud1.has_effect("blinded"):
		log_message("Nube 1 se recupera de la ceguera...")
		var remaining = cloud1.get_effect_duration("blinded")
		log_message("Nube 1 ciega (quedan " + str(remaining - 1) + " turnos)...")
	
	# Cloud2 igual lógica
	if cloud2.hp > 0 and not cloud2.has_effect("stunned") and not cloud2.has_effect("blinded"):
		var cloud2_charges = cloud2.count_effect("charged")
		if cloud2_charges > 0:
			var base_dmg = cloud2.get_stat("base_damage")
			var charge_bonus = cloud2.get_stat("charge_bonus_damage")
			var damage = base_dmg + cloud2_charges * charge_bonus
			player_hp -= damage
			show_player_damage(damage)
			await get_tree().create_timer(0.8).timeout
			log_message("¡Nube 2 CARGADA te ataca! -" + str(damage) + " HP")			
		else:
			var damage = cloud2.get_stat("base_damage")
			player_hp -= damage
			show_player_damage(damage)
			await get_tree().create_timer(0.8).timeout
			log_message("¡Nube 2 te ataca con viento cortante! -" + str(damage) + " HP")
	elif cloud2.has_effect("stunned"):		
		log_message("Nube 2 se recupera del stun...")
		var remaining = cloud2.get_effect_duration("stunned")
		log_message("Nube 2 stunned (quedan " + str(remaining - 1) + " turnos)...")
		
	# Recuperar de ceguera
	if cloud2.has_effect("blinded"):
		log_message("Nube 2 se recupera de la ceguera...")
		var remaining = cloud2.get_effect_duration("blinded")
		log_message("Nube 2 ciega (quedan " + str(remaining - 1) + " turnos)...")
	
	# Tree ataca si está vivo
	if tree.hp > 0:
		var attack_chance = tree.get_stat("attack_chance")
		if tree.hp <= tree.max_hp * 0.5:
			attack_chance = 0.5
		if randf() < attack_chance:
			var damage = tree.get_stat("base_damage")
			player_hp -= damage	
			show_player_damage(damage)
			await get_tree().create_timer(0.8).timeout
			log_message("¡El árbol te ataca con espinas! -" + str(damage) + " HP")
		else:
			var heal_amount = tree.get_stat("self_heal")
			tree.hp = min(tree.hp + heal_amount, tree.max_hp)
			log_message("¡El árbol se cura con sus raíces! +" + str(heal_amount) + " HP")
			
func log_message(message: String):
	game_log.text += message + "\n"
	print(message)  # Mantener en consola también
	
	# Auto-scroll al final
	await get_tree().process_frame
	var scroll = game_log.get_parent().get_parent() as ScrollContainer
	scroll.scroll_vertical = scroll.get_v_scroll_bar().max_value

func update_ui():
	tree_hp_label.text = tree.name + " HP: " + str(max(0, tree.hp))	
	# Mostrar HP + efectos de las nubes
	var cloud1_text = "Nube1: " + str(max(0, cloud1.hp))
	if cloud1.has_effect("stunned"):		
		var duration = cloud1.get_effect_duration("stunned")
		cloud1_text += " [STUNNED:" + str(duration) + "]"
	if cloud1.has_effect("blinded"):
		var duration = cloud1.get_effect_duration("blinded")
		cloud1_text += " [CIEGO:" + str(duration) + "]"
	if cloud1.has_effect("charged"):
		var charges = cloud1.count_effect("charged")
		cloud1_text += " [CARGA:" + str(charges) + "]"
	
	var cloud2_text = "Nube2: " + str(max(0, cloud2.hp))
	if cloud2.has_effect("stunned"):
		var duration = cloud2.get_effect_duration("stunned")
		cloud2_text += " [STUNNED:" + str(duration) + "]"
	if cloud2.has_effect("blinded"):
		var duration = cloud2.get_effect_duration("blinded")
		cloud2_text += " [CIEGO:" + str(duration) + "]"
	if cloud2.has_effect("charged"):
		var charges = cloud2.count_effect("charged")
		cloud2_text += " [CARGA:" + str(charges) + "]"
	
	cloud_status_label.text = cloud1_text + " | " + cloud2_text
	
	player_hp_label.text = "Jugador HP: " + str(player_hp) + "/" + str(player_max_hp)
	potion_btn.text = "Poción (" + str(healing_potions) + ")"
	potion_btn.disabled = (healing_potions <= 0 or potion_used_this_turn)
