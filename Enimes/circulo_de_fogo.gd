class_name CirculoDeFogo
extends Node2D

#CÍRCULO DE FOGO do Xamã goblin: primeiro aparece só o contorno (dá tempo de
#sair), depois o chão pega fogo por alguns segundos e fere quem fica dentro.

const AVISO = 1.1;
const QUEIMA = 3.2;
const INTERVALO_DANO = 0.5;

var raio: float = 70.0;
var dano: int = 4;
var fogo: float = 1.5;
var tempo: float = 0.0;
var ate_ferir: float = 0.0;

static func acender(mundo: Node, onde: Vector2, raio_do_fogo: float, dano_do_fogo: int, fogo_do_fogo: float) -> CirculoDeFogo:
	var circulo = CirculoDeFogo.new();
	circulo.position = onde;
	circulo.raio = raio_do_fogo;
	circulo.dano = dano_do_fogo;
	circulo.fogo = fogo_do_fogo;
	mundo.add_child(circulo);
	return circulo;

func _ready():
	add_to_group("projeteis");
	#No chão: embaixo de quem anda
	z_index = -1;

func queimando() -> bool:
	return tempo >= AVISO;

func _physics_process(delta):
	tempo += delta;
	if tempo >= AVISO + QUEIMA:
		queue_free();
		return
	if queimando():
		if tempo - delta < AVISO: Sfx.play("oil_ignite", -6.0);
		ate_ferir -= delta;
		var player = GameManager.player;
		if ate_ferir <= 0.0 and player and is_instance_valid(player) and global_position.distance_to(GameManager.player_position) < raio:
			ate_ferir = INTERVALO_DANO;
			player.damage(dano);
			player.incendiar(fogo, Player.CHANCE_FOGO);
	queue_redraw();

func _draw():
	if not queimando():
		var cheio = tempo / AVISO;
		draw_circle(Vector2.ZERO, raio, Color(1.0, 0.4, 0.05, 0.12));
		draw_circle(Vector2.ZERO, raio * cheio, Color(1.0, 0.4, 0.05, 0.18));
		draw_arc(Vector2.ZERO, raio, 0.0, TAU, 48, Color(1.0, 0.5, 0.1, 0.5 + 0.4 * cheio), 3.0);
		return
	var fim = clampf((AVISO + QUEIMA - tempo) / 0.4, 0.0, 1.0);
	draw_circle(Vector2.ZERO, raio, Color(0.35, 0.08, 0.02, 0.35 * fim));
	#Chamas em volta e espalhadas pelo meio, tremulando
	for i in 18:
		var a = TAU * i / 18.0;
		var r = raio * (0.92 if i % 2 == 0 else 0.55);
		var p = Vector2.from_angle(a) * r;
		var t = 0.6 + 0.4 * sin(tempo * 14.0 + i * 1.7);
		draw_circle(p, 9.0 * t, Color(1.0, 0.35, 0.05, 0.8 * fim));
		draw_circle(p + Vector2(0, -3), 5.0 * t, Color(1.0, 0.75, 0.2, 0.9 * fim));
