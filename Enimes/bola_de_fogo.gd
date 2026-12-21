class_name BolaDeFogo
extends Node2D

#BOLA DE FOGO do Xamã goblin: voa reto, some na parede ou depois de um tempo;
#se pegar no player fere e põe fogo nele (rolando apaga). A posição é o ponto
#no chão embaixo dela (para paredes e acerto); a bola é desenhada no alto.

const RAIO = 14.0;
const ALCANCE_PLAYER = 26.0;
const DURACAO = 3.5;
const ALTURA = 45.0;

var direcao: Vector2 = Vector2.RIGHT;
var velocidade: float = 260.0;
var dano: int = 6;
var fogo: float = 2.0;
var vida: float = DURACAO;
var tempo: float = 0.0;

static func lancar(mundo: Node, de: Vector2, para: Vector2, rapidez: float, dano_da_bola: int, fogo_da_bola: float) -> BolaDeFogo:
	var bola = BolaDeFogo.new();
	bola.position = de;
	bola.direcao = (para - de).normalized();
	bola.velocidade = rapidez;
	bola.dano = dano_da_bola;
	bola.fogo = fogo_da_bola;
	mundo.add_child(bola);
	return bola;

func _ready():
	add_to_group("projeteis");
	z_index = 5;

func _physics_process(delta):
	tempo += delta;
	vida -= delta;
	var passo = direcao * velocidade * delta;
	var consulta = PhysicsRayQueryParameters2D.create(global_position, global_position + passo, 1);
	if vida <= 0.0 or not get_world_2d().direct_space_state.intersect_ray(consulta).is_empty():
		queue_free();
		return
	position += passo;
	var player = GameManager.player;
	if player and is_instance_valid(player) and global_position.distance_to(GameManager.player_position) < ALCANCE_PLAYER:
		player.damage(dano);
		player.incendiar(fogo, Player.CHANCE_FOGO);
		queue_free();
		return
	queue_redraw();

func _draw():
	#Sombra no chão
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45));
	draw_circle(Vector2.ZERO, RAIO * 0.9, Color(0, 0, 0, 0.25));
	draw_set_transform(Vector2(0, -ALTURA));
	#Rastro e chama que tremula
	for i in 4:
		var atras = -direcao * (8.0 + i * 7.0);
		draw_circle(atras, RAIO * (0.8 - i * 0.17), Color(1.0, 0.45, 0.1, 0.45 - i * 0.1));
	var pulso = 1.0 + 0.12 * sin(tempo * 30.0);
	draw_circle(Vector2.ZERO, RAIO * pulso, Color(0.85, 0.25, 0.05));
	draw_circle(Vector2.ZERO, RAIO * 0.7 * pulso, Color(1.0, 0.6, 0.15));
	draw_circle(Vector2(-2, -2), RAIO * 0.35, Color(1.0, 0.95, 0.6));
