class_name ChuvaDeFlechas
extends Node2D

#CHUVA DE FLECHAS: especial do arqueiro. Fica parada na área escolhida e
#acerta tudo que estiver dentro dela algumas vezes.

@export var raio: float = 120.0;
@export var duracao: float = 3.0;
#Segundos entre cada onda de dano
@export var intervalo: float = 0.5;
@export var flechas_por_segundo: float = 30.0;

const TEMPO_QUEDA = 0.22;
const TEMPO_CRAVADA = 0.5;
const ALTURA = 230.0;
const ESCALA = 0.7;
#A área é achatada na vertical, como as sombras do jogo
const ACHATADO = 0.7;

var textura: Texture2D = preload("res://Addons/Tiny Swords/Factions/Knights/Troops/Archer/Arrow/Arrow.png");
var damage_amout: float = 14.0;
var tempo: float = 0.0;
var proxima_onda: float = TEMPO_QUEDA;
var falta_soltar: float = 0.0;
#Flechas na tela: {"pos": onde cai, "t": tempo desde que foi solta}
var flechas: Array = [];

func _ready():
	add_to_group("projeteis");

func _physics_process(delta):
	tempo += delta;
	if tempo >= proxima_onda and proxima_onda < duracao:
		proxima_onda += intervalo;
		causar_dano();
	if tempo < duracao - TEMPO_QUEDA:
		falta_soltar += flechas_por_segundo * delta;
		while falta_soltar >= 1.0:
			falta_soltar -= 1.0;
			var ponto = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * raio;
			flechas.append({"pos": ponto * Vector2(1, ACHATADO), "t": 0.0});
	for flecha in flechas:
		flecha.t += delta;
	flechas = flechas.filter(func(f): return f.t < TEMPO_QUEDA + TEMPO_CRAVADA);
	queue_redraw();
	if tempo >= duracao + TEMPO_CRAVADA:
		queue_free();

func dentro(ponto: Vector2) -> bool:
	return ((ponto - global_position) / Vector2(1, ACHATADO)).length() <= raio;

func causar_dano():
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if dentro(enemy.global_position + Vector2(0, 17)):
			enemy.damage(roundi(damage_amout * randf_range(0.7, 1.0)));
	for casa in get_tree().get_nodes_in_group("goblin_houses"):
		#O pé da casa fica abaixo do centro do desenho
		if dentro(casa.global_position + Vector2(0, 50)) or dentro(casa.global_position):
			casa.damage(roundi(damage_amout * randf_range(0.7, 1.0)));

func _draw():
	#Área marcada no chão
	var forca = clampf((duracao - tempo) / 0.4, 0.0, 1.0);
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, ACHATADO));
	draw_circle(Vector2.ZERO, raio, Color(1.0, 0.85, 0.35, 0.13 * forca));
	draw_arc(Vector2.ZERO, raio, 0.0, TAU, 48, Color(1.0, 0.88, 0.45, 0.65 * forca), 2.5);
	var quadro = Vector2(64, 64);
	for flecha in flechas:
		var caindo = flecha.t < TEMPO_QUEDA;
		var altura = ALTURA * (1.0 - flecha.t / TEMPO_QUEDA) if caindo else 0.0;
		var alfa = 1.0 if caindo else 1.0 - (flecha.t - TEMPO_QUEDA) / TEMPO_CRAVADA;
		draw_set_transform(flecha.pos + Vector2(-altura * 0.15, -altura - 16), deg_to_rad(81.0), Vector2.ONE * ESCALA);
		#Linha de baixo da folha: flecha cravada, sem a ponta
		var origem = Rect2(Vector2(0, 0 if caindo else 64), quadro);
		draw_texture_rect_region(textura, Rect2(-quadro / 2.0, quadro), origem, Color(1, 1, 1, alfa));
	draw_set_transform(Vector2.ZERO);
