class_name BolaDeNeve
extends Node2D

#BOLA DE NEVE do yeti: voa reta (dá para sair da frente ou esquivar), se
#desfaz na parede ou depois de um tempo e espirra neve onde bate. A posição é
#o ponto no chão embaixo dela (para paredes e acerto); a bola é desenhada no alto.

const RAIO = 11.0;
const ALCANCE_PLAYER = 28.0;
const DURACAO = 2.5;
const ALTURA = 42.0;
const TEMPO_ESPIRRO = 0.35;

var direcao: Vector2 = Vector2.RIGHT;
var velocidade: float = 300.0;
var dano: int = 3;
var vida: float = DURACAO;
var tempo: float = 0.0;
#Depois de bater: só o espirro de neve, sumindo
var espirro: float = -1.0;

static func lancar(mundo: Node, de: Vector2, para: Vector2, rapidez: float, dano_da_bola: int) -> BolaDeNeve:
	var bola = BolaDeNeve.new();
	bola.position = de;
	bola.direcao = (para - de).normalized();
	bola.velocidade = rapidez;
	bola.dano = dano_da_bola;
	mundo.add_child(bola);
	return bola;

func _ready():
	add_to_group("projeteis");
	z_index = 5;

func _physics_process(delta):
	tempo += delta;
	if espirro >= 0.0:
		espirro += delta;
		queue_redraw();
		if espirro >= TEMPO_ESPIRRO: queue_free();
		return
	vida -= delta;
	var passo = direcao * velocidade * delta;
	var consulta = PhysicsRayQueryParameters2D.create(global_position, global_position + passo, 1);
	if vida <= 0.0 or not get_world_2d().direct_space_state.intersect_ray(consulta).is_empty():
		desfazer();
		return
	position += passo;
	var player = GameManager.player;
	if player and is_instance_valid(player) and global_position.distance_to(GameManager.player_position) < ALCANCE_PLAYER:
		player.damage(dano);
		player.congelar(Player.GELO_DA_BOLA_DE_NEVE, Player.CHANCE_GELO);
		desfazer();
		return
	queue_redraw();

func desfazer():
	espirro = 0.0;
	queue_redraw();

func _draw():
	var contorno = Color(0.09, 0.11, 0.18);
	if espirro >= 0.0:
		#Pedacinhos de neve abrindo e sumindo
		var t = espirro / TEMPO_ESPIRRO;
		draw_set_transform(Vector2(0, -ALTURA * (1.0 - t * 0.5)));
		for i in 7:
			var lado = Vector2.from_angle(TAU * i / 7.0 + 0.4) * (6.0 + 26.0 * t);
			draw_circle(lado, 4.5 * (1.0 - t) + 1.0, Color(0.95, 0.98, 1.0, 1.0 - t));
		return
	#Sombra no chão
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45));
	draw_circle(Vector2.ZERO, RAIO * 0.9, Color(0, 0, 0, 0.25));
	draw_set_transform(Vector2(0, -ALTURA));
	#Rastro de neve
	for i in 3:
		var atras = -direcao * (9.0 + i * 8.0);
		draw_circle(atras, RAIO * (0.6 - i * 0.15), Color(0.9, 0.96, 1.0, 0.5 - i * 0.14));
	draw_circle(Vector2.ZERO, RAIO + 2.0, contorno);
	draw_circle(Vector2.ZERO, RAIO, Color(0.6, 0.78, 0.92));
	draw_circle(Vector2(-1.5, -1.5), RAIO * 0.8, Color(0.94, 0.98, 1.0));
	draw_circle(Vector2(-4, -4), RAIO * 0.25, Color(1, 1, 1));
