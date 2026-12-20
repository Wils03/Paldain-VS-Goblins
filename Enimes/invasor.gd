class_name Invasor
extends Enemy

#INVASOR: goblin gigante que aparece em momentos aleatórios das fases (quem
#sorteia é o PhaseManager). Persegue como um goblin comum e, de tempos em
#tempos, marca uma faixa no chão e investe em linha reta: é a hora de esquivar.

#Grupo dos inimigos com barra de vida grande no topo da tela
const GRUPO_CHEFES = "chefes";
#Centro da colisão (os pés) em relação à posição
const PES = Vector2(0, 17);

@export var nome: String = "Invasor";

@export_category("Investida")
@export var dano_investida: int = 20;
@export var velocidade_investida: float = 650.0;
@export var distancia_investida: float = 440.0;
#Só investe com o player a até esta distância
@export var alcance: float = 380.0;
#Segundos entre o fim de uma investida e a marca da próxima
@export var espera_investida: float = 4.0;
@export var largura_marca: float = 84.0;
#Duração da marca no chão; no fim dela a mira trava e dá para sair da frente
@export var tempo_marca: float = 0.8;
@export var tempo_mira_travada: float = 0.45;
#Parado depois da investida (chance de bater nele); maior se bateu numa parede
@export var tempo_cansado: float = 1.0;
@export var tempo_tonto: float = 1.8;

@export_category("Prêmio")
@export var sacos_de_ouro: int = 5;
#Sacos a mais quando o player já tem todos os itens
@export var sacos_sem_item: int = 3;
const OURO = preload("res://Misc/gold.tscn");

#Longe demais por este tempo, ou preso num obstáculo: reaparece perto, fora da tela
const LONGE = 700.0;
const TEMPO_LONGE = 8.0;
#Preso = saiu menos que isto do lugar durante este tempo, sem estar no player
const PASSO_MINIMO = 80.0;
const TEMPO_PRESO = 4.0;
const COLADO = 110.0;
const INTERVALO_DO_RASTRO = 0.05;

enum Estado { PERSEGUIR, PREPARAR, INVESTIR, CANSADO }
var estado: Estado = Estado.PERSEGUIR;
var restante: float = 0.0;
var espera: float = 2.0;
var direcao: Vector2 = Vector2.RIGHT;
var percorrido: float = 0.0;
var acertou: bool = false;
var ate_o_rastro: float = 0.0;
var tempo_distante: float = 0.0;
var tempo_preso: float = 0.0;
var lugar_anterior: Vector2 = Vector2.INF;
var tempo: float = 0.0;
var vida_maxima: float;

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D;
@onready var aura: Sprite2D = $Aura;
@onready var perseguicao: Node = $"Follow Player";
@onready var sprite_x: float = sprite.position.x;
@onready var escala_aura: Vector2 = aura.scale;
@onready var mascara_normal: int = collision_mask;

func _ready():
	super();
	vida_maxima = health;
	add_to_group(GRUPO_CHEFES);

func _process(delta):
	tempo += delta;
	var pulso = 0.5 + 0.5 * sin(tempo * 4.0);
	aura.scale = escala_aura * (1.0 + 0.1 * pulso);
	aura.modulate.a = 0.65 + 0.35 * pulso;

func _physics_process(delta):
	if GameManager.is_game_over:
		perseguicao.set_physics_process(false);
		sprite.play("Idle");
		return
	restante -= delta;
	match estado:
		Estado.PERSEGUIR: perseguir(delta);
		Estado.PREPARAR: preparar();
		Estado.INVESTIR: investir(delta);
		Estado.CANSADO:
			if restante <= 0.0: voltar_a_perseguir();

func ate_o_player() -> Vector2:
	return GameManager.player_position - (global_position + PES);

func perseguir(delta: float):
	espera -= delta;
	var distancia = ate_o_player().length();
	if espera <= 0.0 and distancia <= alcance and caminho_livre(GameManager.player_position):
		comecar_marca();
		return
	tempo_distante = tempo_distante + delta if distancia > LONGE else 0.0;
	if global_position.distance_to(lugar_anterior) > PASSO_MINIMO or distancia < COLADO:
		lugar_anterior = global_position;
		tempo_preso = 0.0;
	tempo_preso += delta;
	if tempo_distante >= TEMPO_LONGE or tempo_preso >= TEMPO_PRESO:
		tempo_distante = 0.0;
		tempo_preso = 0.0;
		get_tree().call_group(PhaseManager.GROUP, "aproximar_invasor", self);

func voltar_a_perseguir():
	estado = Estado.PERSEGUIR;
	espera = espera_investida;
	sprite.play("Run");
	perseguicao.set_physics_process(true);

#region INVESTIDA
func comecar_marca():
	estado = Estado.PREPARAR;
	restante = tempo_marca;
	perseguicao.set_physics_process(false);
	velocity = Vector2.ZERO;
	sprite.play("Idle");
	Sfx.play("invader_charge");
	mirar();

func mirar():
	var offset = ate_o_player();
	if offset.length() > 1.0:
		direcao = offset.normalized();
	sprite.flip_h = direcao.x < 0.0;

func preparar():
	if restante > tempo_mira_travada:
		mirar();
	#Treme enquanto toma impulso
	sprite.position.x = sprite_x + randf_range(-3.0, 3.0);
	if restante <= 0.0:
		estado = Estado.INVESTIR;
		sprite.position.x = sprite_x;
		percorrido = 0.0;
		acertou = false;
		ate_o_rastro = 0.0;
		#Passa por cima do player em vez de parar nele
		collision_mask = 1;
		sprite.play("Run", 2.5);
	queue_redraw();

func investir(delta: float):
	var antes = global_position;
	velocity = direcao * velocidade_investida;
	move_and_slide();
	var passo = global_position.distance_to(antes);
	percorrido += passo;
	acertar_player();
	ate_o_rastro -= delta;
	if ate_o_rastro <= 0.0:
		ate_o_rastro = INTERVALO_DO_RASTRO;
		deixar_rastro();
	if passo < velocidade_investida * delta * 0.25:
		Sfx.play("house_hit");
		cansar(tempo_tonto);
	elif percorrido >= distancia_investida:
		cansar(tempo_cansado);

func acertar_player():
	var player = GameManager.player;
	if acertou or not player or not is_instance_valid(player): return
	if not player.hitbox_area.overlaps_body(self): return
	#Uma chance por investida: quem rolou na hora certa escapou dela inteira
	acertou = true;
	player.damage(roundi(dano_investida * fator_dano));

func cansar(segundos: float):
	estado = Estado.CANSADO;
	restante = segundos;
	velocity = Vector2.ZERO;
	collision_mask = mascara_normal;
	sprite.play("Idle");
	queue_redraw();

func deixar_rastro():
	var copia = Sprite2D.new();
	copia.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame);
	copia.flip_h = sprite.flip_h;
	get_parent().add_child(copia);
	copia.global_transform = sprite.global_transform;
	copia.modulate = Color(1.0, 0.25, 0.2, 0.45);
	var tween = copia.create_tween();
	tween.tween_property(copia, "modulate:a", 0.0, 0.25);
	tween.tween_callback(copia.queue_free);

func raio_na_parede(ate: Vector2) -> Dictionary:
	var consulta = PhysicsRayQueryParameters2D.create(global_position + PES, ate, 1);
	return get_world_2d().direct_space_state.intersect_ray(consulta);

func caminho_livre(ate: Vector2) -> bool:
	return raio_na_parede(ate).is_empty();

#Faixa vermelha no chão: enche até a hora da investida
func _draw():
	if estado != Estado.PREPARAR: return
	var origem = global_position + PES;
	var parede = raio_na_parede(origem + direcao * distancia_investida);
	var comprimento = distancia_investida if parede.is_empty() else origem.distance_to(parede.position);
	var meia = largura_marca / 2.0;
	var travada = restante <= tempo_mira_travada;
	var cheio = clampf(1.0 - restante / tempo_marca, 0.0, 1.0);
	draw_set_transform(PES, direcao.angle());
	draw_rect(Rect2(0, -meia, comprimento, largura_marca), Color(1.0, 0.15, 0.1, 0.16));
	draw_rect(Rect2(0, -meia, comprimento * cheio, largura_marca), Color(1.0, 0.15, 0.1, 0.22));
	draw_rect(Rect2(0, -meia, comprimento, largura_marca), Color(1.0, 0.3, 0.15, 0.95 if travada else 0.5), false, 4.0 if travada else 2.0);
	#Setas mostrando para onde ele vai
	var x = 50.0;
	while x < comprimento - 10.0:
		draw_polyline(PackedVector2Array([Vector2(x - 14, -20), Vector2(x + 6, 0), Vector2(x - 14, 20)]), Color(1.0, 0.55, 0.35, 0.75), 5.0);
		x += 60.0;
	draw_set_transform(Vector2.ZERO);
#endregion

func die():
	soltar_premio();
	super();
	get_tree().call_group("avisos", "avisar_invasor_derrotado");

#Sacos de ouro em volta e um equipamento que o player ainda não tem
func soltar_premio():
	var pes = loot.pes_do_inimigo(position);
	var sacos = sacos_de_ouro;
	var player = GameManager.player;
	if player and is_instance_valid(player):
		var id = player.equipamentos.sortear();
		if id == "":
			sacos += sacos_sem_item;
		else:
			EquipamentoItem.soltar(get_parent(), id, pes, pes);
	for i in sacos:
		var saco = OURO.instantiate();
		SpawnUtils.marcar_no_ar(saco);
		var lado = Vector2.from_angle(TAU * i / sacos - PI / 2.0) * 70.0;
		saco.position = SpawnUtils.ajustar_drop(self, pes + lado, pes);
		get_parent().add_child(saco);
		SpawnUtils.animar_drop(saco, pes, 0.1 + i * 0.06);

#ONDE APARECE: fora da tela, perto do player e, se der, sem água ou parede no caminho.
#"pontos" são os lugares aonde dá para andar. Vector2.INF = nenhum serve.
const PERTO = 450.0;
const DISTANTE = 1000.0;

func sortear_lugar(mundo: Node2D, pontos: Array) -> Vector2:
	var alvo = GameManager.player_position;
	var tela = mundo.get_viewport_rect().grow(70);
	var tela_do_mundo = mundo.get_viewport().canvas_transform;
	var solo = SpawnUtils.find_solo(mundo.get_tree());
	var espaco = mundo.get_world_2d().direct_space_state;
	var candidatos = pontos.filter(func(p):
		var d = p.distance_to(alvo);
		return d >= PERTO and d <= DISTANTE and not tela.has_point(tela_do_mundo * p));
	candidatos.shuffle();
	var reserva = Vector2.INF;
	for ponto in candidatos:
		if not SpawnUtils.ponto_valido(mundo, ponto, self, solo): continue
		var raio = PhysicsRayQueryParameters2D.create(ponto + PES, alvo, 1);
		if espaco.intersect_ray(raio).is_empty(): return ponto
		reserva = ponto;
	return reserva;
