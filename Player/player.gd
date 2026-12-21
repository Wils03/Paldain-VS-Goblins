class_name Player
extends CharacterBody2D

@onready var animation_player: AnimationPlayer = $AnimationPlayer ;
@onready var area_da_espada: Area2D = $AreaEspada;
@onready var hitbox_area: Area2D = $HitboxArea;
@onready var health_progress_bar: ProgressBar = $HealthProgressBar;
#Itens achados nos baús
@onready var equipamentos: Equipamentos = $Equipamentos;
@onready var esquiva: Esquiva = $Esquiva;

@export_category("Movement")
@export var speed: float = 3;
#Resposta ao comando: 0.05 = escorregadio, 1.0 = instantâneo
@export_range(0.01, 1.0) var aceleracao: float = 0.18;
#CERCO: o player atravessa a horda empurrando, mas cada inimigo no caminho o deixa mais lento
@export var lentidao_por_inimigo: float = 0.18;
#Por mais cercado que esteja, nunca anda abaixo desta fração da velocidade
@export_range(0.1, 1.0) var velocidade_minima_cercado: float = 0.4;
const RAIO_CERCO = 40.0;

@export_category("Sword")
@export var attack_player = 10;

@export_category("Ritual")
@export var ritual_damage: int = 20;
@export var ritual_interval: float = 30;
@export var ritual_scene: PackedScene;
@export var ritual_cooldown: float = 0.0;
var input_spell: bool

@export_category("Inventory")
@export var gold_in_bag: int = 0;

@export_category("Life")
@export var health: float = 100.0;
@export var max_health: float = health;
@export var death_prefab: PackedScene
@export var hitbox_cooldown: float = 0;


#PERSONAGEM escolhido na tela de seleção (ficha em Player/personagens.gd)
var personagem: Dictionary = {};
@export_category("Arqueiro")
@export var flecha_scene: PackedScene;
@export var chuva_scene: PackedScene;
#Distância máxima da chuva de flechas
@export var alcance_especial: float = 280.0;
@export_category("Artificer")
@export var robo_scene: PackedScene;
#No acampamento o player só anda e rola: sem ataque, especial ou habilidade
var pode_lutar: bool = true;
#PRATO comido no acampamento (Progresso.PRATOS): bônus da expedição inteira
var prato: String = "";
var regeneracao_prato: float = 0.0;
var tempo_regeneracao: float = 0.0;
#HABILIDADE (tecla E): recarga própria, separada da do especial
var habilidade_cooldown: float = 0.0;
#Distância máxima do frasco de óleo
const ALCANCE_OLEO = 240.0;
#A flecha sai da altura do peito, mas a colisão corre perto do chão
const SAIDA_FLECHA = Vector2(0, -10);
#Centro da colisão dos goblins em relação à posição deles
const PE_DO_INIMIGO = Vector2(0, 17);
#No toque, a flecha procura o inimigo mais perto dentro deste ângulo da mira
const ABERTURA_MIRA_TOQUE = deg_to_rad(30.0);
var direcao_do_tiro: Vector2 = Vector2.RIGHT;
#MIRA DO ARCO (PC): segurando o clique aparece a linha da flecha; ao soltar, atira
const TEMPO_PARA_MIRA = 0.12;
var mirando: bool = false;
var tempo_mirando: float = 0.0;
#Soltou o clique no meio de outro tiro ou rolando: atira assim que der
var tiro_guardado: bool = false;
var mira: MiraArco;
#MIRA DO ESPECIAL (PC): segurando o Q aparece a área da chuva; ao soltar, chove
var mirando_especial: bool = false;
var tempo_mirando_especial: float = 0.0;
var mira_especial: MiraArea;
var raio_chuva: float = 120.0;
#MIRA DO ÓLEO (PC): segurando o E aparece onde o frasco cai; ao soltar, joga
var mirando_oleo: bool = false;
var tempo_mirando_oleo: float = 0.0;
var mira_oleo: MiraArea;
var raio_oleo: float = 95.0;
#MIRA NO CELULAR: os controles de toque preenchem estes vetores enquanto o dedo
#arrasta a partir do botão. Zero = sem mira (vale o alvo automático)
#Ataque: só a direção. Área: comprimento de 0 a 1, a fração do alcance
var toque_mira_ataque: Vector2 = Vector2.ZERO;
var toque_mira_area: Vector2 = Vector2.ZERO;
var alcance_flecha: float = 360.0;

var input_vector: Vector2 = Vector2(0, 0);
var is_running: bool = false;
var was_running: bool = false;
var is_attacking: bool = false;
var attack_cooldown: float = 0.0;
var attack_direction: Vector2;
#Última direção em que andou: é a mira quando não há mouse (celular)
var ultima_direcao: Vector2 = Vector2.RIGHT;
#Inclinação do golpe de lado para virar golpe na diagonal
const INCLINACAO_DIAGONAL = deg_to_rad(35.0);
#Quanto a área da espada avança na direção do golpe (antes ela pegava mais em cima do que embaixo)
const AVANCO_ESPADA = 60.0;
@onready var posicao_espada: Vector2 = area_da_espada.position;

signal gold_colected(value: int); #O player emite este sinal quando pega ouro

#Antes do _ready dos filhos: os Upgrades guardam os atributos base já do personagem certo
func _enter_tree():
	if personagem.is_empty():
		aplicar_personagem(Settings.personagem);
		if Progresso.em_expedicao:
			aplicar_prato(Progresso.prato_da_expedicao);

func aplicar_personagem(id: String):
	personagem = Personagens.ficha(id);
	max_health = roundf(max_health * personagem.vida);
	health = max_health;
	attack_player = attack_player * personagem.dano * (1.0 + personagem.get("bonus_ataque", 0.0));
	speed *= personagem.velocidade;
	ritual_damage = roundi(ritual_damage * personagem.dano_especial);
	ritual_interval *= personagem.recarga_especial;
	var sprite: Sprite2D = $Sprite2D;
	sprite.texture = load(personagem.textura);
	sprite.frame = 0;
	sprite.hframes = personagem.hframes;
	sprite.vframes = personagem.vframes;
	#A cena já vem com as animações do paladino
	match personagem.ataque:
		"arco": trocar_animacoes(Personagens.animacoes_do_arqueiro());
		"adaga": trocar_animacoes(Personagens.animacoes_do_artificer());

#Soma o bônus do prato aos atributos base (antes dos upgrades guardarem a base)
func aplicar_prato(id: String):
	var ficha: Dictionary = Progresso.PRATOS.get(id, {});
	if ficha.is_empty(): return
	prato = id;
	max_health += ficha.get("vida", 0.0);
	health = max_health;
	speed *= 1.0 + ficha.get("velocidade", 0.0);
	attack_player *= 1.0 + ficha.get("dano", 0.0);
	ritual_damage = roundi(ritual_damage * (1.0 + ficha.get("dano", 0.0)));
	regeneracao_prato = ficha.get("regeneracao", 0.0);

func trocar_animacoes(biblioteca: AnimationLibrary):
	var animacoes: AnimationPlayer = $AnimationPlayer;
	animacoes.remove_animation_library("");
	animacoes.add_animation_library("", biblioteca);

func _ready():
	GameManager.player = self;
	GameManager.gold_counter = gold_in_bag;
	#Ouro e equipamentos que vieram do acampamento
	if Progresso.em_expedicao:
		GameManager.gold_counter += Progresso.ouro_da_expedicao;
		equipamentos.restaurar(Progresso.equipados_da_expedicao, Progresso.mochila_da_expedicao);
	#Soma o valor do item coletado (moeda = 1, saco = 5)
	gold_colected.connect(func(value: int) : GameManager.gold_counter += equipamentos.ouro_com_bonus(value) );
	if personagem.has("companheiro"):
		chamar_companheiro.call_deferred();
	mira = MiraArco.new();
	add_child(mira);
	if flecha_scene:
		var flecha = flecha_scene.instantiate();
		alcance_flecha = flecha.alcance;
		flecha.free();
	mira_especial = MiraArea.new();
	add_child(mira_especial);
	if chuva_scene:
		var chuva = chuva_scene.instantiate();
		raio_chuva = chuva.raio;
		chuva.free();
	if personagem.get("ataque", "") == "adaga":
		mira_oleo = MiraArea.new();
		mira_oleo.cor = MiraArea.COR_OLEO;
		mira_oleo.arremesso = true;
		add_child(mira_oleo);
		var oleo = load("res://Misc/oleo.tscn").instantiate();
		raio_oleo = oleo.raio;
		oleo.free();

#Fica no mapa, e não dentro do player, para voar solto
func chamar_companheiro():
	var companheiro = load(personagem.companheiro).instantiate();
	companheiro.position = position + Vector2(-50, -50);
	get_parent().add_child(companheiro);

func _process(delta: float) -> void:
	GameManager.player_position = position;
	read_input();
	update_attack_cooldown(delta);
	if Input.is_action_just_pressed("dodge"):
		esquiva.comecar();
	if not esquiva.ativa():
		if pode_lutar and Input.is_action_just_pressed("attack_1"):
			if usa_mira():
				mirando = true;
				tempo_mirando = 0.0;
			else:
				attack();
		#Processar animação e rotação do sprite
		play_run_idle_animation();
		if not is_attacking:
			rotate_animation();
	atualizar_mira(delta);
	#PROCESSAR DANO
	update_hitbox_detection(delta);
	#RITUAL
	input_spell = pode_lutar and Input.is_action_just_pressed("sacred_spell")
	if usa_mira():
		input_spell = atualizar_mira_especial(delta, input_spell);
	update_ritual(delta, input_spell);
	#HABILIDADE
	habilidade_cooldown = maxf(habilidade_cooldown - delta, 0.0);
	var apertou_habilidade = pode_lutar and Input.is_action_just_pressed("habilidade");
	if mira_oleo and not mira_por_toque():
		apertou_habilidade = atualizar_mira_oleo(delta, apertou_habilidade);
	if mira_por_toque():
		mostrar_mira_de_area_no_toque(delta);
	if apertou_habilidade:
		usar_habilidade();
	regenerar_pelo_prato(delta);
	
	#ATUALIZAR BARRA DE VIDA
	health_progress_bar.max_value = max_health;
	health_progress_bar.value = health;

func _physics_process(delta: float) -> void:
	if esquiva.ativa():
		velocity = esquiva.direcao * esquiva.velocidade;
		move_and_slide();
		return
#MODIFICAR VELOCIDADE
	var target_velocity = input_vector * speed * 100.0;
	if is_attacking:
		target_velocity *= personagem.lentidao_atacando;
	target_velocity *= fator_cerco() * Congelamento.fator(self);
	velocity = lerp( velocity , target_velocity , aceleracao )
	move_and_slide()

#Quanto da velocidade sobra com os inimigos que estão na frente do movimento
func fator_cerco() -> float:
	if input_vector.is_zero_approx(): return 1.0
	var na_frente = 0;
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var offset = enemy.global_position - global_position;
		if offset.length() < RAIO_CERCO and offset.normalized().dot(input_vector.normalized()) > 0.3:
			na_frente += 1;
	return maxf(velocidade_minima_cercado, 1.0 - lentidao_por_inimigo * na_frente);

func update_attack_cooldown(delta) -> void:
	# Atualizar temporizador do ataque
	if is_attacking:	
		attack_cooldown -= delta;
		if attack_cooldown <= 0.0:
			is_attacking = false;
			is_running = false;
			$Sprite2D.rotation = 0.0;
			animation_player.play("Idle")

func rotate_animation() -> void:
	#GIRAR SPRITE
	if input_vector.x > 0:
		$Sprite2D.flip_h = false;
	elif input_vector.x < 0:
		$Sprite2D.flip_h = true;

func play_run_idle_animation() -> void:
	#ANIMAÇÕES
	if not is_attacking:
		if was_running != is_running:
			if is_running:
				animation_player.play("Run");
			else:
				animation_player.play("Idle");

func read_input() -> void:
	#OBTER INPUT VECTOR
	input_vector = Input.get_vector( "move_left" , "move_right" , "move_up" , "move_down" );
	#DEADZONE
	var deadzone = 0.15
	if abs(input_vector.x) < 0.15:
		input_vector.x = 0.0
	if abs(input_vector.y) < 0.15:
		input_vector.y = 0.0;

	#ATUALIZAR IS_RUNNING
	was_running = is_running;
	is_running = not input_vector.is_zero_approx();
	if is_running:
		ultima_direcao = input_vector;

#MIRA: no PC segue o cursor do mouse; no celular (controles de toque na
#cena) segue a direção em que o player anda ou andou por último
func mira_por_toque() -> bool:
	return get_tree().get_first_node_in_group("touch_controls") != null;

func vetor_de_mira() -> Vector2:
	if mira_por_toque() and toque_mira_ataque != Vector2.ZERO:
		return toque_mira_ataque.normalized() * 100.0;
	if not mira_por_toque():
		var ate_o_mouse = get_global_mouse_position() - $Sprite2D.global_position;
		if ate_o_mouse.length() > 4.0:
			return ate_o_mouse;
	return ultima_direcao;

#A mira encaixada em 8 direções, para escolher a pose do ataque
func em_8_direcoes(mira: Vector2) -> Vector2:
	return Vector2.from_angle(snappedf(mira.angle(), PI / 4.0));

func direcao_de_mira() -> Vector2:
	return em_8_direcoes(vetor_de_mira());

#Só o arco no PC: no celular a flecha já procura o inimigo sozinha
func usa_mira() -> bool:
	return personagem.get("ataque", "") == "arco" and not mira_por_toque();

func atualizar_mira(delta: float):
	if mirando:
		tempo_mirando += delta;
		if not Input.is_action_pressed("attack_1") or not pode_lutar:
			mirando = false;
			tiro_guardado = pode_lutar;
	if tiro_guardado and not is_attacking and not esquiva.ativa():
		tiro_guardado = false;
		attack();
	if mira == null: return
	var no_toque = mira_por_toque() and toque_mira_ataque != Vector2.ZERO;
	if (mirando and tempo_mirando >= TEMPO_PARA_MIRA) or no_toque:
		var alvo = vetor_de_mira();
		mira.mostrar(global_position + SAIDA_FLECHA, alvo, alcance_flecha, equipamentos.cor_da_arma(), delta);
		#Vira para o lado da mira enquanto espera
		if not is_attacking and not esquiva.ativa() and absf(alvo.x) > 4.0:
			$Sprite2D.flip_h = alvo.x < 0;
	else:
		mira.esconder();

#Devolve true no quadro em que o Q é solto (aí a chuva cai)
func atualizar_mira_especial(delta: float, apertou: bool) -> bool:
	if apertou and ritual_cooldown <= 0.0:
		mirando_especial = true;
		tempo_mirando_especial = 0.0;
	var soltou = false;
	if mirando_especial:
		tempo_mirando_especial += delta;
		if not Input.is_action_pressed("sacred_spell") or not pode_lutar:
			mirando_especial = false;
			soltou = pode_lutar;
	if mira_especial:
		if mirando_especial and tempo_mirando_especial >= TEMPO_PARA_MIRA:
			mira_especial.mostrar(global_position, global_position + mira_da_area(alcance_especial), alcance_especial, raio_chuva, delta);
		else:
			mira_especial.esconder();
	return soltou;

#Devolve true no quadro em que o E é solto (aí o frasco é jogado)
func atualizar_mira_oleo(delta: float, apertou: bool) -> bool:
	if apertou and habilidade_cooldown <= 0.0:
		mirando_oleo = true;
		tempo_mirando_oleo = 0.0;
	var soltou = false;
	if mirando_oleo:
		tempo_mirando_oleo += delta;
		if not Input.is_action_pressed("habilidade") or not pode_lutar:
			mirando_oleo = false;
			soltou = pode_lutar;
	if mirando_oleo and tempo_mirando_oleo >= TEMPO_PARA_MIRA:
		mira_oleo.mostrar(global_position, global_position + mira_da_area(ALCANCE_OLEO), ALCANCE_OLEO, raio_oleo, delta);
	else:
		mira_oleo.esconder();
	return soltou;

#CELULAR: a área aparece enquanto o dedo arrasta do botão do especial (arqueiro)
#ou da habilidade (artificer), se estiver pronto
func mostrar_mira_de_area_no_toque(delta: float):
	var arrastando = toque_mira_area != Vector2.ZERO;
	if arrastando and personagem.get("ataque", "") == "arco" and ritual_cooldown <= 0.0:
		mira_especial.mostrar(global_position, global_position + mira_da_area(alcance_especial), alcance_especial, raio_chuva, delta);
	else:
		mira_especial.esconder();
	if mira_oleo:
		if arrastando and habilidade_cooldown <= 0.0:
			mira_oleo.mostrar(global_position, global_position + mira_da_area(ALCANCE_OLEO), ALCANCE_OLEO, raio_oleo, delta);
		else:
			mira_oleo.esconder();

#Chamados pelos controles de toque quando o dedo solta o botão
func atirar_mirado():
	if pode_lutar: tiro_guardado = true;

func lancar_especial_mirado():
	if pode_lutar and ritual_cooldown <= 0.0:
		call_ritual();
		ritual_cooldown = ritual_interval;
	toque_mira_area = Vector2.ZERO;

func usar_habilidade_mirada():
	if pode_lutar: usar_habilidade();
	toque_mira_area = Vector2.ZERO;

func attack() -> void:
	if is_attacking: return
	if personagem.ataque == "arco":
		atirar();
	else:
		golpe_de_espada();

#ARCO: a flecha vai exatamente para onde se mira; só a pose usa as 8 direções
func atirar():
	direcao_do_tiro = vetor_de_mira().normalized();
	if mira_por_toque() and toque_mira_ataque != Vector2.ZERO:
		#Mirado arrastando o dedo: vai na direção escolhida (e a mira é gasta)
		toque_mira_ataque = Vector2.ZERO;
	elif mira_por_toque():
		#Parado, atira no inimigo mais perto; andando, só nos que estão na frente
		var abertura = PI if input_vector.is_zero_approx() else ABERTURA_MIRA_TOQUE;
		var alvo = inimigo_mais_perto(360.0, abertura);
		if alvo:
			direcao_do_tiro = (alvo.global_position + PE_DO_INIMIGO - global_position - SAIDA_FLECHA).normalized();
	attack_direction = em_8_direcoes(direcao_do_tiro);
	var pose = "Attack_side";
	if absf(attack_direction.x) < 0.1:
		pose = "Attack_down" if attack_direction.y > 0 else "Attack_up";
	elif absf(attack_direction.y) > 0.1:
		pose = "Attack_diag_down" if attack_direction.y > 0 else "Attack_diag_up";
	if absf(attack_direction.x) > 0.1:
		$Sprite2D.flip_h = attack_direction.x < 0;
	animation_player.play(pose);
	attack_cooldown = animation_player.get_animation(pose).length;
	is_attacking = true;

#Chamado pela animação do tiro, no quadro em que a flecha sai do arco
func disparar_flecha():
	var flecha = flecha_scene.instantiate();
	flecha.direcao = direcao_do_tiro;
	flecha.dano = attack_player;
	flecha.arma = equipamentos;
	flecha.position = position + SAIDA_FLECHA;
	get_parent().add_child(flecha);
	Sfx.play("bow_shot");

func inimigo_mais_perto(distancia: float, abertura: float) -> Node2D:
	var melhor: Node2D = null;
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_queued_for_deletion(): continue
		var offset = enemy.global_position + PE_DO_INIMIGO - global_position;
		if offset.length() < distancia and absf(ultima_direcao.angle_to(offset)) <= abertura:
			distancia = offset.length();
			melhor = enemy;
	return melhor;

func golpe_de_espada() -> void:
	var a = RandomNumberGenerator.new();
	if is_attacking:
		return;
	else:
		attack_direction = direcao_de_mira();
		area_da_espada.position = posicao_espada + attack_direction * AVANCO_ESPADA;
		$Sprite2D.rotation = 0.0;
		#Só para cima ou só para baixo
		if absf(attack_direction.x) < 0.1:
			var vertical = "Attack_down_" if attack_direction.y > 0 else "Attack_up_";
			animation_player.play( vertical + str(a.randi_range(1,2)) );

		#Lados e diagonais: golpe de lado, inclinado quando é diagonal
		else:
			animation_player.play( ( "Attack_side_" + str(a.randi_range(1,2))) );
			$Sprite2D.flip_h = attack_direction.x < 0;
			if absf(attack_direction.y) > 0.1:
				$Sprite2D.rotation = INCLINACAO_DIAGONAL * signf(attack_direction.y) * signf(attack_direction.x);

		#Configurar temporizador
		attack_cooldown = personagem.get("tempo_golpe", 0.6);

		# Marcar que esta atacando
		is_attacking = true;
		Sfx.play("sword_swing");

#Cada golpe da espada tira entre esta fração e 100% do dano (nunca zero)
const DANO_MINIMO_ESPADA = 0.5;

func sortear_dano_da_espada() -> int:
	return maxi(roundi(attack_player * randf_range(DANO_MINIMO_ESPADA, 1.0)), 1);

func deal_damage_to_enemies():
	var bodies = area_da_espada.get_overlapping_bodies();
	var hit_enemy = false;
	for body in bodies:
		if body.is_in_group("enemies"):
			var enemy: Enemy = body
			var offset = enemy.position - position;
			var dot_product = offset.normalized().dot(attack_direction);
			#Colado no player a direção não quer dizer nada: acerta sempre
			if dot_product > 0.3 or offset.length() < 12.0:
				enemy.damage(sortear_dano_da_espada());
				equipamentos.efeitos_da_arma(enemy);
				hit_enemy = true;
		elif body.is_in_group("estruturas"):
			#Casas dos goblins (o corpo de colisão é filho da casa)
			var direction_to_structure = (body.global_position - global_position).normalized();
			if direction_to_structure.dot(attack_direction) > 0.0:
				body.owner.damage(sortear_dano_da_espada());
	if hit_enemy:
		Sfx.play("sword_hit");

var sobra_dano: float = 0.0;

func update_hitbox_detection(delta):
	#TEMPORIZADOR
	hitbox_cooldown -= delta
	if hitbox_cooldown > 0 : return
	#FREQUÊNCIA (1x por segundo)
	hitbox_cooldown = 1
	#Processar HitboxArea
	var bodies = hitbox_area.get_overlapping_bodies();
	var total = 0.0;
	var fogo = 0.0;
	var gelo = 0.0;
	for body in bodies:
		if body.is_in_group("enemies"):
			total += body.attack_enemy * body.fator_dano;
			#Atordoado ou preparando um golpe (ataque zerado) não queima nem congela;
			#cada inimigo sorteia a chance de o seu golpe pôr fogo ou gelo
			if body.attack_enemy > 0 and randf() < body.chance_do_efeito:
				fogo = maxf(fogo, body.fogo_no_golpe * body.fator_dano);
				gelo = maxf(gelo, body.gelo_no_golpe);
	if total <= 0.0 or esquiva.ativa(): return
	#O dano cresce em fração a cada fase: o que não completa 1 fica para o próximo golpe
	sobra_dano += total;
	var inteiro = floori(sobra_dano + 0.001);
	sobra_dano = maxf(sobra_dano - inteiro, 0.0);
	damage(inteiro);
	incendiar(fogo);
	congelar(gelo);

#Chance de os golpes e projéteis de fogo dos goblins (bola de fogo, círculo,
#dinamite) porem fogo no player, e de a bola de neve do yeti congelar
const CHANCE_FOGO = 0.5;
const CHANCE_GELO = 0.5;
#Segundos de congelamento da bola de neve
const GELO_DA_BOLA_DE_NEVE = 2.5;

#Golpe dos goblins: queima por 3 segundos. Rolar apaga o fogo.
#chance < 1: sorteia se o golpe pega fogo
func incendiar(dano_por_segundo: float, chance: float = 1.0):
	if health <= 0 or esquiva.ativa(): return
	if randf() >= chance: return
	Queimadura.aplicar(self, dano_por_segundo);

#Golpe do yeti e do esqueleto de gelo: anda mais devagar por alguns segundos
func congelar(segundos: float, chance: float = 1.0):
	if health <= 0 or esquiva.ativa(): return
	if randf() >= chance: return
	Congelamento.aplicar(self, segundos);

func damage(amout: int):
	if health <= 0: return
	#Rolando, nada acerta
	if esquiva.ativa(): return
	#A armadura e o escudo do guardião evitam parte do dano
	amout = equipamentos.dano_reduzido(amout);
	if amout <= 0: return
	#ESCUDO (poção azul) absorve o dano antes da vida
	var escudo = get_node_or_null("Escudo");
	if escudo:
		amout = escudo.absorver(amout);
		if amout <= 0: return

	modulate = Color.RED;
	var tween = create_tween();
	tween.set_ease(Tween.EASE_IN);
	tween.set_trans(Tween.TRANS_QUINT);
	tween.tween_property(self, "modulate", Color.WHITE, 0.3);
	
	health -= amout;
	print("Player recebeu dano de ", amout, ". A vida restante é ", health,"/",max_health);
	if health <= 0:
		die();
	else:
		Sfx.play("player_hurt");

func die():
	Sfx.play("player_death");
	GameManager.end_game();
	if death_prefab:
		var death_object = death_prefab.instantiate();
		death_object.global_position = position;
		get_parent().add_child(death_object);
	
	print("Player morreu!")
	queue_free();

func heal(amout: int) -> int:
	health += amout
	if health > max_health: health = max_health;
	print("Player regenerou ", amout ," de vida.", health,"/",max_health);
	return health

#Torta da colheita: 1 de vida a cada poucos segundos
func regenerar_pelo_prato(delta: float):
	if regeneracao_prato <= 0.0 or health <= 0 or health >= max_health: return
	tempo_regeneracao += delta;
	if tempo_regeneracao >= regeneracao_prato:
		tempo_regeneracao -= regeneracao_prato;
		heal(1);

#Quanto a carne e a poção rendem para este personagem (passiva do Artificer)
func consumivel(valor: float) -> float:
	return roundf(valor * (1.0 + personagem.get("bonus_consumiveis", 0.0)));

func update_ritual(delta, input):
	# Atualizar temporizador
	ritual_cooldown -= delta
	if ritual_cooldown > 0: return
	if input:
		call_ritual();
		ritual_cooldown = ritual_interval

func call_ritual():
	if personagem.ataque == "arco":
		chover_flechas();
		return
	if personagem.ataque == "adaga":
		montar_robos();
		return
# Criar ritual
	var ritual = ritual_scene.instantiate()
	ritual.damage_amout = ritual_damage;
	add_child(ritual);
	Sfx.play("ritual_cast");

#ESPECIAL DO ARQUEIRO: no cursor do mouse (PC) ou no inimigo mais perto (toque)
func chover_flechas():
	var chuva = chuva_scene.instantiate();
	chuva.damage_amout = ritual_damage;
	chuva.position = position + mira_da_area(alcance_especial);
	get_parent().add_child(chuva);
	Sfx.play("arrow_rain");

#Onde cai um golpe de área, em relação ao player
func mira_da_area(distancia: float) -> Vector2:
	if mira_por_toque() and toque_mira_area != Vector2.ZERO:
		return toque_mira_area.limit_length(1.0) * distancia;
	if not mira_por_toque():
		return (get_global_mouse_position() - global_position).limit_length(distancia);
	var alvo = inimigo_mais_perto(distancia, PI);
	return alvo.global_position + PE_DO_INIMIGO - global_position if alvo else ultima_direcao.normalized() * 130.0;

#ESPECIAL DO ARTIFICER: um robozinho de cada lado
func montar_robos():
	for lado in [-1.0, 1.0]:
		var robo = robo_scene.instantiate();
		robo.posto = Vector2(62.0 * lado, 14.0);
		#Encostado numa parede ou na água, aquele robô nasce junto do player
		var parede = PhysicsRayQueryParameters2D.create(global_position, global_position + robo.posto * 1.2, 1, [get_rid()]);
		var livre = get_world_2d().direct_space_state.intersect_ray(parede).is_empty();
		robo.position = position + (robo.posto if livre else Vector2.ZERO);
		robo.damage_amout = ritual_damage;
		get_parent().add_child(robo);
	Sfx.play("robot_build");

#region HABILIDADE (tecla E), uma por personagem
func usar_habilidade():
	if habilidade_cooldown > 0.0: return
	habilidade_cooldown = personagem.recarga_habilidade;
	match personagem.ataque:
		"arco": abrir_fumaca();
		"adaga": jogar_oleo();
		_: chamar_anjos();

func chamar_anjos():
	for i in 3:
		var anjo = load("res://Misc/anjo.tscn").instantiate();
		anjo.angulo = TAU * i / 3.0;
		#Não mergulham todos juntos
		anjo.espera = 0.4 + 0.3 * i;
		anjo.damage_amout = ritual_damage;
		anjo.position = position + Vector2(0, -anjo.altura) + Vector2.from_angle(anjo.angulo) * 30.0;
		get_parent().add_child(anjo);
	Sfx.play("angel_call");

func abrir_fumaca():
	var fumaca = load("res://Misc/fumaca.tscn").instantiate();
	fumaca.position = position;
	get_parent().add_child(fumaca);
	Sfx.play("smoke_bomb");

func jogar_oleo():
	var oleo = load("res://Misc/oleo.tscn").instantiate();
	var destino = mira_da_area(ALCANCE_OLEO);
	oleo.position = position + destino;
	oleo.origem = -destino + Vector2(0, -20);
	oleo.damage_amout = ritual_damage;
	get_parent().add_child(oleo);
	#Desenhado antes do player: a poça fica no chão, embaixo de todos
	get_parent().move_child(oleo, get_index());
	Sfx.play("dodge");
#endregion

func obtain_gold(amout: int) -> int:
	gold_in_bag += amout
	print("Player obteve ", amout, " de ouro. A bolsa contém: ", gold_in_bag, ".");
	return gold_in_bag
