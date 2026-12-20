extends Control

#AVISOS da partida: setas que apontam para o baú, o invasor e o chefe fora da tela e a
#faixa com o nome e o efeito do item (ou "Um baú apareceu!").

const TEXTURA_BAU = preload("res://Misc/bau.png");
const QUADRO_BAU = Rect2(0, 0, 64, 64);
#Primeiro quadro da folha do goblin (invasor e chefes)
const QUADRO_GOBLIN = Rect2(50, 46, 92, 92);
#Quanto a seta fica longe de cada borda da tela
const MARGEM_LADOS = 60.0;
const MARGEM_CIMA = 125.0;
const DURACAO = 4.0;
const COR = Color(1.0, 0.84, 0.31);
#A faixa desce quando a barra de vida do invasor ou do chefe está na tela
const FAIXA_Y = 116.0;
const FAIXA_Y_COM_BARRA = 148.0;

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
	avisar("Um baú apareceu!", "Siga a seta para encontrar", recorte(TEXTURA_BAU, QUADRO_BAU));

func avisar_chefe(chefe: Chefe):
	avisar(chefe.aviso_chegada, chefe.aviso_dica, retrato(chefe));

func avisar_chefe_derrotado(chefe: Chefe):
	avisar(chefe.aviso_derrota, "Recolha o prêmio", retrato(chefe));

func avisar_furia(chefe: Chefe):
	avisar("O tempo acabou: fúria!", "Ele está mais rápido e mais forte", retrato(chefe));

func retrato(chefe: Chefe) -> AtlasTexture:
	return recorte(chefe.folha_do_retrato, QUADRO_GOBLIN);

func recorte(textura: Texture2D, quadro: Rect2) -> AtlasTexture:
	var imagem = AtlasTexture.new();
	imagem.atlas = textura;
	imagem.region = quadro;
	return imagem;

func _process(delta):
	tempo += delta;
	tempo_faixa -= delta;
	faixa.visible = tempo_faixa > 0.0;
	faixa.position.y = FAIXA_Y_COM_BARRA if get_tree().get_first_node_in_group(Chefe.GRUPO_CHEFES) else FAIXA_Y;
	faixa.modulate.a = clampf(tempo_faixa / 0.4, 0.0, 1.0);
	queue_redraw();

func _draw():
	var bau = get_tree().get_first_node_in_group(Bau.GRUPO);
	if bau and not bau.aberto:
		desenhar_seta(bau.global_position + Vector2(0, -20), TEXTURA_BAU, QUADRO_BAU, COR);
	var chefe = get_tree().get_first_node_in_group(Chefe.GRUPO_CHEFES);
	if chefe:
		desenhar_seta(chefe.global_position, chefe.folha_do_retrato, QUADRO_GOBLIN, chefe.cor_do_aviso);

#Seta na borda da tela, só enquanto o alvo está fora dela
func desenhar_seta(no_mundo: Vector2, textura: Texture2D, quadro: Rect2, cor: Color):
	var tela = get_viewport_rect().size;
	#Posição do alvo na tela (a câmera move o canvas do mundo)
	var alvo = get_viewport().canvas_transform * no_mundo;
	if Rect2(Vector2.ZERO, tela).grow(-20).has_point(alvo): return
	var ponto = alvo.clamp(Vector2(MARGEM_LADOS, MARGEM_CIMA), tela - Vector2.ONE * MARGEM_LADOS);
	var direcao = (alvo - ponto).normalized();
	var pulso = 3.0 * sin(tempo * 5.0);
	draw_circle(ponto, 27.0, Color(0.18, 0.118, 0.07, 0.8));
	draw_arc(ponto, 27.0, 0.0, TAU, 32, cor, 2.5, true);
	draw_texture_rect_region(textura, Rect2(ponto + Vector2(-24, -27), Vector2(48, 48)), quadro);
	var ponta = ponto + direcao * (46.0 + pulso);
	var base = ponto + direcao * (32.0 + pulso);
	var lado = direcao.orthogonal() * 10.0;
	draw_colored_polygon(PackedVector2Array([ponta, base + lado, base - lado]), cor);
