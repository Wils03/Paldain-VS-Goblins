class_name Chefe
extends Enemy

#BASE dos inimigos grandes (invasor e chefes): barra de vida no topo da tela,
#seta de aviso, aura, volta para perto quando se perde e prêmio ao morrer.

#Grupo dos inimigos com barra de vida grande no topo da tela
const GRUPO_CHEFES = "chefes";
#Centro da colisão (os pés) em relação à posição
const PES = Vector2(0, 17);

@export var nome: String = "Chefe";

@export_category("Avisos")
#Folha do sprite; o retrato é o primeiro quadro dela
@export var folha_do_retrato: Texture2D;
@export var cor_do_aviso: Color = Color(1.0, 0.25, 0.18);
@export var aviso_chegada: String = "";
@export var aviso_dica: String = "";
@export var aviso_derrota: String = "";

@export_category("Prêmio")
@export var sacos_de_ouro: int = 5;
#Sacos a mais quando o player já tem todos os itens
@export var sacos_sem_item: int = 3;
const OURO = preload("res://Misc/gold.tscn");
const SACOS_POR_ANEL = 8;

#Longe demais por este tempo, ou preso num obstáculo: reaparece perto, fora da tela
const LONGE = 700.0;
const TEMPO_LONGE = 8.0;
#Preso = saiu menos que isto do lugar durante este tempo, sem estar no player
const PASSO_MINIMO = 80.0;
const TEMPO_PRESO = 4.0;
const COLADO = 110.0;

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

func _ready():
	super();
	vida_maxima = health;
	add_to_group(GRUPO_CHEFES);

func _process(delta):
	tempo += delta;
	var pulso = 0.5 + 0.5 * sin(tempo * 4.0);
	aura.scale = escala_aura * (1.0 + 0.1 * pulso);
	aura.modulate.a = 0.65 + 0.35 * pulso;

func ate_o_player() -> Vector2:
	return GameManager.player_position - (global_position + PES);

#Chamado enquanto persegue: se ficou longe ou preso, reaparece perto do player
func conferir_distancia(delta: float):
	var distancia = ate_o_player().length();
	tempo_distante = tempo_distante + delta if distancia > LONGE else 0.0;
	if global_position.distance_to(lugar_anterior) > PASSO_MINIMO or distancia < COLADO:
		lugar_anterior = global_position;
		tempo_preso = 0.0;
	tempo_preso += delta;
	if tempo_distante >= TEMPO_LONGE or tempo_preso >= TEMPO_PRESO:
		tempo_distante = 0.0;
		tempo_preso = 0.0;
		get_tree().call_group(PhaseManager.GROUP, "aproximar_chefe", self);

#Grandes demais para a fumaça e para a paralisia
func atordoar(_segundos: float, _paralisia: bool = false):
	pass

func parar():
	perseguicao.set_physics_process(false);
	velocity = Vector2.ZERO;

func raio_na_parede(ate: Vector2) -> Dictionary:
	var consulta = PhysicsRayQueryParameters2D.create(global_position + PES, ate, 1);
	return get_world_2d().direct_space_state.intersect_ray(consulta);

func caminho_livre(ate: Vector2) -> bool:
	return raio_na_parede(ate).is_empty();

func die():
	soltar_premio();
	super();
	get_tree().call_group("avisos", "avisar_chefe_derrotado", self);
	get_tree().call_group(PhaseManager.GROUP, "chefe_derrotado", self);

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
		#Muitos sacos: um anel por fora do outro
		var anel = i / SACOS_POR_ANEL;
		var no_anel = mini(SACOS_POR_ANEL, sacos - anel * SACOS_POR_ANEL);
		var lado = Vector2.from_angle(TAU * (i % SACOS_POR_ANEL) / no_anel - PI / 2.0) * (70.0 + 50.0 * anel);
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
