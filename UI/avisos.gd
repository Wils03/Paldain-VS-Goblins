extends Control

#AVISOS da partida: seta que aponta para o baú fora da tela e a faixa com o
#nome e o efeito do item (ou "Um baú apareceu!").

const TEXTURA_BAU = preload("res://Misc/bau.png");
#Quanto a seta fica longe de cada borda da tela
const MARGEM_LADOS = 60.0;
const MARGEM_CIMA = 125.0;
const DURACAO = 4.0;
const COR = Color(1.0, 0.84, 0.31);

@onready var faixa: PanelContainer = $Faixa
@onready var icone: TextureRect = $Faixa/Linha/Icone
@onready var titulo: Label = $Faixa/Linha/Textos/Titulo
@onready var texto: Label = $Faixa/Linha/Textos/Texto

var tempo: float = 0.0;
var tempo_faixa: float = 0.0;

func _ready():
	add_to_group("avisos");
	faixa.visible = false;

func avisar(novo_titulo: String, novo_texto: String, imagem: Texture2D):
	titulo.text = novo_titulo;
	texto.text = novo_texto;
	icone.texture = imagem;
	#Encolhe de volta depois de um texto mais longo
	faixa.reset_size();
	tempo_faixa = DURACAO;

func avisar_bau():
	var quadro = AtlasTexture.new();
	quadro.atlas = TEXTURA_BAU;
	quadro.region = Rect2(0, 0, 64, 64);
	avisar("Um baú apareceu!", "Siga a seta para encontrar", quadro);

func _process(delta):
	tempo += delta;
	tempo_faixa -= delta;
	faixa.visible = tempo_faixa > 0.0;
	faixa.modulate.a = clampf(tempo_faixa / 0.4, 0.0, 1.0);
	queue_redraw();

func _draw():
	var bau = get_tree().get_first_node_in_group(Bau.GRUPO);
	if not bau or bau.aberto: return
	var tela = get_viewport_rect().size;
	#Posição do baú na tela (a câmera move o canvas do mundo)
	var alvo = get_viewport().canvas_transform * (bau.global_position + Vector2(0, -20));
	if Rect2(Vector2.ZERO, tela).grow(-20).has_point(alvo): return
	var ponto = alvo.clamp(Vector2(MARGEM_LADOS, MARGEM_CIMA), tela - Vector2.ONE * MARGEM_LADOS);
	var direcao = (alvo - ponto).normalized();
	var pulso = 3.0 * sin(tempo * 5.0);
	draw_circle(ponto, 27.0, Color(0.18, 0.118, 0.07, 0.8));
	draw_arc(ponto, 27.0, 0.0, TAU, 32, COR, 2.5, true);
	draw_texture_rect_region(TEXTURA_BAU, Rect2(ponto + Vector2(-24, -27), Vector2(48, 48)), Rect2(0, 0, 64, 64));
	var ponta = ponto + direcao * (46.0 + pulso);
	var base = ponto + direcao * (32.0 + pulso);
	var lado = direcao.orthogonal() * 10.0;
	draw_colored_polygon(PackedVector2Array([ponta, base + lado, base - lado]), COR);
