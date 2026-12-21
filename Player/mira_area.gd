class_name MiraArea
extends Node2D

#MIRA DE ÁREA (PC): enquanto a tecla está segura, mostra o alcance em volta do
#player (círculo tracejado) e a área onde o golpe vai cair (achatada como as
#áreas do jogo). Usada na chuva de flechas (Q do arqueiro) e no óleo (E do
#artificer, com o arco do arremesso). Solta do player (top_level).

const COR_CHUVA = Color(1.0, 0.88, 0.45);
const COR_OLEO = Color(1.0, 0.58, 0.28);
#Arremesso do frasco: sai da mão (acima do pé) e sobe até esta altura
const MAO = Vector2(0, -20);
const ALTURA_ARREMESSO = 60.0;
const COR_CONTORNO = Color(0.1, 0.06, 0.03, 0.5);
const TEMPO_SURGIR = 0.12;
#Igual à ChuvaDeFlechas.ACHATADO
const ACHATADO = 0.7;

var centro: Vector2 = Vector2.ZERO;
var alcance: float = 280.0;
var raio: float = 120.0;
var surgir: float = 0.0;
var tempo: float = 0.0;
var cor: Color = COR_CHUVA;
#Desenha a curva do arremesso até a área
var arremesso: bool = false;

func _ready():
	top_level = true;
	z_as_relative = false;
	z_index = 20;
	visible = false;

#de: posição do player; para: centro da área (posições globais)
func mostrar(de: Vector2, para: Vector2, distancia_max: float, raio_area: float, delta: float):
	global_position = de;
	centro = para - de;
	alcance = distancia_max;
	raio = raio_area;
	surgir = minf(surgir + delta / TEMPO_SURGIR, 1.0);
	tempo += delta;
	visible = true;
	queue_redraw();

func esconder():
	visible = false;
	surgir = 0.0;
	tempo = 0.0;

func _draw():
	#Alcance: círculo tracejado e fraco em volta do player
	var partes = 48;
	for i in partes:
		if i % 2: continue
		var a0 = TAU * i / partes;
		draw_arc(Vector2.ZERO, alcance, a0, a0 + TAU / partes, 4, Color(cor, 0.35 * surgir), 2.0);
	#Curva do arremesso: pontinhos do player até a área
	if arremesso:
		var pontos = 14;
		for i in range(1, pontos):
			var t = float(i) / pontos;
			var p = MAO.lerp(centro, t) + Vector2(0, -sin(t * PI) * ALTURA_ARREMESSO);
			draw_circle(p, 3.0, Color(COR_CONTORNO, COR_CONTORNO.a * surgir));
			draw_circle(p, 1.8, Color(cor, 0.75 * surgir));
	#Área: cresce ao surgir e pulsa de leve
	var r = raio * (0.6 + 0.4 * surgir) * (1.0 + 0.03 * sin(tempo * 8.0));
	draw_set_transform(centro, 0.0, Vector2(1, ACHATADO));
	draw_circle(Vector2.ZERO, r, Color(cor, 0.12 * surgir));
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(COR_CONTORNO, COR_CONTORNO.a * surgir), 4.5);
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(cor, 0.8 * surgir), 2.5);
	#Marca no centro
	draw_set_transform(centro, 0.0, Vector2.ONE);
	for i in 4:
		var v = Vector2.from_angle(PI / 4.0 + i * PI / 2.0);
		draw_line(v * 3.0, v * 9.0, Color(cor, surgir), 2.0);
