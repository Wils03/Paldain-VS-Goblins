extends Node

#ARREMESSO DE BOLA DE NEVE (yeti): de longe, com o caminho livre, para, pega
#uma bola de neve e joga em linha reta no player. De perto quem age é o
#"Follow Player" (a pancada). Enquanto arremessa, o "Follow Player" fica desligado.

@export var alcance_minimo: float = 130.0;
@export var alcance_maximo: float = 400.0;
@export var velocidade_bola: float = 300.0;
@export var dano_bola: int = 3;
#Segundos entre um arremesso e o próximo (sorteado entre os dois)
@export var espera_minima: float = 3.5;
@export var espera_maxima: float = 5.5;
@export var animacao: String = "Throw";
#Quadro da animação em que a bola sai da mão
@export var quadro_soltar: int = 3;
#De onde a bola sai, em relação ao yeti virado para a direita: o ponto no chão;
#a bola é desenhada BolaDeNeve.ALTURA acima dele, no punho do soco (quadro 3)
@export var mao: Vector2 = Vector2(50, 23);

const PES = Vector2(0, 17);

var enemy: Enemy;
var sprite: AnimatedSprite2D;
var perseguir: Node;
var espera: float = 0.0;
var arremessando: bool = false;
var soltou: bool = false;
var alvo: Vector2;

func _ready():
	enemy = get_parent();
	sprite = enemy.get_node("AnimatedSprite2D");
	perseguir = enemy.get_node_or_null("Follow Player");
	espera = randf_range(espera_minima, espera_maxima) * 0.5;
	sprite.frame_changed.connect(quadro_mudou);
	sprite.animation_finished.connect(acabou);

func _physics_process(delta):
	if GameManager.is_game_over:
		if arremessando: terminar();
		return
	if arremessando:
		#Mira até soltar
		if not soltou: virar_para(GameManager.player_position);
		return
	espera -= delta;
	if espera > 0.0: return
	var player = GameManager.player;
	if not player or not is_instance_valid(player): return
	var distancia = (GameManager.player_position - (enemy.global_position + PES)).length();
	if distancia < alcance_minimo or distancia > alcance_maximo: return
	if player.hitbox_area.overlaps_body(enemy): return
	if not caminho_livre(GameManager.player_position): return
	comecar();

func caminho_livre(ate: Vector2) -> bool:
	var consulta = PhysicsRayQueryParameters2D.create(enemy.global_position + PES, ate, 1);
	return enemy.get_world_2d().direct_space_state.intersect_ray(consulta).is_empty();

func virar_para(ponto: Vector2):
	var dx = ponto.x - enemy.global_position.x;
	if absf(dx) > 1.0: sprite.flip_h = dx < 0.0;

func comecar():
	arremessando = true;
	soltou = false;
	if perseguir: perseguir.set_physics_process(false);
	enemy.velocity = Vector2.ZERO;
	virar_para(GameManager.player_position);
	sprite.play(animacao);

func quadro_mudou():
	if not arremessando or soltou or sprite.animation != animacao: return
	if sprite.frame >= quadro_soltar:
		soltar();

func soltar():
	soltou = true;
	var lado = -1.0 if sprite.flip_h else 1.0;
	var de = enemy.global_position + Vector2(mao.x * lado, mao.y);
	BolaDeNeve.lancar(enemy.get_parent(), de, GameManager.player_position, velocidade_bola,
		roundi(dano_bola * enemy.fator_dano));
	Sfx.play("sword_swing", -4.0);

func acabou():
	if arremessando and sprite.animation == animacao:
		terminar();

func terminar():
	arremessando = false;
	espera = randf_range(espera_minima, espera_maxima);
	if perseguir: perseguir.set_physics_process(true);
	sprite.play("Run");
