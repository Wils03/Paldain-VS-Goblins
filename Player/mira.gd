class_name MiraArco
extends Node2D

#MIRA DO ARCO (PC): enquanto o clique está seguro, mostra por onde a flecha
#vai passar (linha tracejada até o fim do alcance) e um alvo no cursor.
#Fica solta do player (top_level) para não herdar a escala dele.

const TRACO = 10.0;
const VAO = 7.0;
const RAIO_ALVO = 9.0;
const COR = Color(1.0, 0.97, 0.85);
const COR_CONTORNO = Color(0.1, 0.06, 0.03, 0.55);
#Tempo para a mira aparecer inteira
const TEMPO_SURGIR = 0.12;

var direcao: Vector2 = Vector2.RIGHT;
#Onde fica o alvo (o cursor, limitado ao alcance)
var distancia: float = 100.0;
#Até onde a flecha chega
var alcance: float = 360.0;
#Cor da arma (fogo, gelo, trovão); branco = arco comum
var cor_arma: Color = Color.WHITE;
var surgir: float = 0.0;

func _ready():
	top_level = true;
	z_as_relative = false;
	z_index = 20;
	visible = false;

func mostrar(de: Vector2, para: Vector2, distancia_max: float, cor_da_arma: Color, delta: float):
	global_position = de;
	direcao = para.normalized();
	alcance = distancia_max;
	distancia = clampf(para.length(), 30.0, alcance);
	cor_arma = cor_da_arma;
	surgir = minf(surgir + delta / TEMPO_SURGIR, 1.0);
	visible = true;
	queue_redraw();

func esconder():
	visible = false;
	surgir = 0.0;

func _draw():
	var cor = COR if cor_arma == Color.WHITE else cor_arma;
	#Linha tracejada: mais forte perto do arco, some no fim do alcance
	var d = 14.0;
	while d < alcance:
		var fim = minf(d + TRACO, alcance);
		var a = direcao * d;
		var b = direcao * fim;
		var forca = (1.0 - d / alcance * 0.75) * surgir;
		draw_line(a, b, Color(COR_CONTORNO, COR_CONTORNO.a * forca), 4.0);
		draw_line(a, b, Color(cor, 0.85 * forca), 2.0);
		d += TRACO + VAO;
	#Alvo no cursor: círculo com quatro marcas
	var c = direcao * distancia;
	var r = RAIO_ALVO * (1.6 - 0.6 * surgir);
	draw_arc(c, r, 0.0, TAU, 24, Color(COR_CONTORNO, COR_CONTORNO.a * surgir), 4.0);
	draw_arc(c, r, 0.0, TAU, 24, Color(cor, surgir), 2.0);
	for i in 4:
		var v = Vector2.from_angle(i * PI / 2.0);
		draw_line(c + v * (r - 4.0), c + v * (r + 4.0), Color(cor, surgir), 2.0);
	draw_circle(c, 1.5, Color(cor, surgir));
