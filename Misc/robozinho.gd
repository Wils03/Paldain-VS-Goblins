class_name Robozinho
extends CharacterBody2D

#ROBOZINHO: especial do Artificer. Monta-se no chão, acompanha o player e
#atira sozinho no inimigo mais perto até a bateria acabar. Os inimigos o ignoram.

@export var duracao: float = 12.0;
@export var alcance: float = 290.0;
#Segundos entre um tiro e outro
@export var intervalo: float = 0.6;
#Dano de cada tiro, em fração do dano do especial
@export var fracao_do_dano: float = 0.35;
@export var velocidade: float = 250.0;
@export var disparo_scene: PackedScene;

const PE_DO_INIMIGO = Vector2(0, 17);
const TEMPO_MONTAR = 0.4;
const FOLGA = 26.0;
const PERDIDO = 420.0;
const SAIDA_DO_TIRO = Vector2(20, -8);

#Lugar dele em relação ao player
var posto: Vector2 = Vector2(-60, 0);
var damage_amout: float = 18.0;
var tempo: float = 0.0;
var ate_o_tiro: float = 0.5;
var mostrando_tiro: float = 0.0;

@onready var sprite: Sprite2D = $Sprite2D;
@onready var escala: Vector2 = sprite.scale;

func _ready():
	#Removido pelo PhaseManager no fim da fase
	add_to_group("projeteis");

func _physics_process(delta):
	var player = GameManager.player;
	if not player or not is_instance_valid(player):
		queue_free();
		return
	tempo += delta;
	#Monta-se crescendo e se desmonta encolhendo
	var pronto = clampf(minf(tempo, duracao - tempo) / TEMPO_MONTAR, 0.0, 1.0);
	sprite.scale = escala * Vector2(1.0, pronto);
	if tempo >= duracao:
		queue_free();
		return
	#Pisca quando a bateria está acabando
	sprite.modulate.a = 0.55 if duracao - tempo < 2.0 and fmod(tempo, 0.3) < 0.15 else 1.0;
	if tempo < TEMPO_MONTAR: return
	acompanhar(player);
	ate_o_tiro -= delta;
	mostrando_tiro -= delta;
	if ate_o_tiro <= 0.0: atirar();
	if mostrando_tiro > 0.0:
		sprite.frame = 4 if mostrando_tiro > 0.08 else 5;
	else:
		sprite.frame = int(tempo * 9.0) % 4 if velocity.length() > 30.0 else 1;

func acompanhar(player: Player):
	var ate = player.global_position + posto - global_position;
	if ate.length() > PERDIDO:
		global_position = player.global_position;
		return
	var desejada = Vector2.ZERO;
	if ate.length() > FOLGA:
		desejada = ate.normalized() * minf(velocidade, ate.length() * 4.0);
	velocity = velocity.lerp(desejada, 0.2);
	move_and_slide();
	if mostrando_tiro <= 0.0 and absf(velocity.x) > 20.0:
		virar(velocity.x);

func virar(lado: float):
	sprite.flip_h = lado < 0.0;

func atirar():
	var alvo = inimigo_mais_perto();
	if not alvo: return
	ate_o_tiro = intervalo;
	mostrando_tiro = 0.18;
	var mira = alvo.global_position + PE_DO_INIMIGO - global_position;
	virar(mira.x);
	var tiro = disparo_scene.instantiate();
	#Sai do cano, mas a colisão corre na altura do pé, como a flecha
	tiro.position = position + Vector2(SAIDA_DO_TIRO.x * signf(mira.x), 0);
	tiro.direcao = (alvo.global_position + PE_DO_INIMIGO - tiro.position).normalized();
	tiro.dano = damage_amout * fracao_do_dano;
	get_parent().add_child(tiro);
	Sfx.play("robot_shot", -8.0);

func inimigo_mais_perto() -> Node2D:
	var melhor: Node2D = null;
	var distancia = alcance;
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_queued_for_deletion(): continue
		var d = global_position.distance_to(enemy.global_position + PE_DO_INIMIGO);
		if d < distancia:
			distancia = d;
			melhor = enemy;
	return melhor;
