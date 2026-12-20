class_name CorvoMecanico
extends Node2D

#CORVO MECÂNICO: companheiro fixo do Artificer. Voa em volta dele e, sozinho,
#mergulha no inimigo mais perto, bica uma vez e volta.

#Distância do player em que procura inimigos
@export var alcance: float = 270.0;
@export var velocidade_mergulho: float = 560.0;
@export var velocidade_volta: float = 380.0;
#Segundos entre voltar e mergulhar de novo
@export var espera_ataque: float = 0.9;
#Dano de cada bicada, em fração do dano de ataque do player
@export var fracao_do_dano: float = 0.5;
@export var raio_orbita: Vector2 = Vector2(58, 26);
@export var altura: float = 38.0;
#Voltas por segundo em torno do player
@export var giro: float = 0.28;

const PE_DO_INIMIGO = Vector2(0, 17);
const PERTO_DO_ALVO = 16.0;
#Longe demais (ex.: o player voltou ao início da fase): reaparece ao lado dele
const PERDIDO = 600.0;

enum Estado { RONDAR, MERGULHAR, VOLTAR }
var estado: Estado = Estado.RONDAR;
var espera: float = 1.0;
var angulo: float = 0.0;
var tempo: float = 0.0;
var alvo: Node2D = null;

@onready var sprite: Sprite2D = $Sprite2D;

func _physics_process(delta):
	var player = GameManager.player;
	if not player or not is_instance_valid(player):
		queue_free();
		return
	tempo += delta;
	angulo = fmod(angulo + TAU * giro * delta, TAU);
	if global_position.distance_to(player.global_position) > PERDIDO:
		global_position = lugar_na_orbita(player);
		estado = Estado.RONDAR;
	var antes = global_position;
	match estado:
		Estado.RONDAR: rondar(player, delta);
		Estado.MERGULHAR: mergulhar(player, delta);
		Estado.VOLTAR:
			global_position = global_position.move_toward(lugar_na_orbita(player), velocidade_volta * delta);
			if global_position.distance_to(lugar_na_orbita(player)) < PERTO_DO_ALVO:
				estado = Estado.RONDAR;
				espera = espera_ataque;
	animar(global_position.x - antes.x);

func lugar_na_orbita(player: Node2D) -> Vector2:
	return player.global_position + Vector2(cos(angulo), sin(angulo)) * raio_orbita + Vector2(0, -altura);

func rondar(player: Player, delta: float):
	#Segue com suavidade: fica um pouco para trás quando o player corre
	global_position = global_position.lerp(lugar_na_orbita(player), 1.0 - exp(-9.0 * delta));
	espera -= delta;
	if espera > 0.0: return
	alvo = player.inimigo_mais_perto(alcance, PI);
	if alvo:
		estado = Estado.MERGULHAR;

func mergulhar(player: Player, delta: float):
	if not is_instance_valid(alvo) or alvo.is_queued_for_deletion():
		estado = Estado.VOLTAR;
		return
	var destino = alvo.global_position;
	global_position = global_position.move_toward(destino, velocidade_mergulho * delta);
	if global_position.distance_to(destino) > PERTO_DO_ALVO: return
	estado = Estado.VOLTAR;
	ferir(player);

func ferir(player: Player):
	alvo.damage(maxi(roundi(player.attack_player * fracao_do_dano * randf_range(0.7, 1.0)), 1));
	Queimadura.aplicar(alvo, player.equipamentos.dano_da_queimadura());
	Sfx.play("crow_peck", -6.0);

func animar(andou: float):
	if absf(andou) > 0.2:
		sprite.flip_h = andou < 0.0;
	if estado == Estado.MERGULHAR:
		sprite.frame = 4 + int(tempo * 14.0) % 2;
	else:
		sprite.frame = int(tempo * 11.0) % 4;
	#Desenha na frente ou atrás do player conforme o lado da volta
	z_index = 0 if estado == Estado.RONDAR and sin(angulo) < 0.0 else 2;
