class_name Acampamento
extends Node2D

#ACAMPAMENTO: a base entre as expedições, numa tela só. Tem a casa (recordes e
#troca de personagem), a horta com 4 canteiros, a cozinha e a ponte que leva à
#expedição. Perto de cada um aparece o nome; a tecla E (no celular, o botão de
#cima) usa. Sementes, receitas e bônus ficam em systems/progresso.gd.

const CENA = "res://Acampamento/acampamento.tscn";
const CENA_EXPEDICAO = "res://main.tscn";
const GRUPO = "acampamento";

const TERRA = preload("res://Addons/Tiny Swords/Terrain/Ground/Tilemap_Flat.png");
const AGUA = preload("res://Addons/Tiny Swords/Terrain/Water/Water.png");
const PONTE = preload("res://Addons/Tiny Swords/Terrain/Bridge/Bridge_All.png");
const CASA = preload("res://Addons/Tiny Swords/Factions/Knights/Buildings/House/House_Blue.png");
const PLANTAS = preload("res://Acampamento/plantas.png");
const CANTEIRO = preload("res://Acampamento/canteiro.png");
const COZINHA = preload("res://Acampamento/cozinha.png");
const ARVORE = preload("res://Misc/tree.tscn");
const ESPUMA = preload("res://Misc/espuma.tscn");
const PEDRAS = [preload("res://Misc/rock.tscn"), preload("res://Misc/big_rock.tscn"), preload("res://Misc/small_rock.tscn")];
const DECO = "res://Addons/Tiny Swords/Deco/%02d.png";

#Ilha de grama, em blocos de 64 px (coluna, linha, largura, altura)
const ILHA = Rect2i(1, 1, 16, 8);
const LADO = 64;
#Onde o player pode andar (as bordas da ilha viram parede, menos a ponte)
const AREA_LIVRE = Rect2(80, 105, 990, 460);
const PONTE_Y = 340.0;
const PONTE_LARGURA = 56.0;

const POS_INICIO = Vector2(600, 370);
const POS_CASA = Vector2(250, 250);
const POS_COZINHA = Vector2(700, 262);
const POS_PLACA = Vector2(1020, 292);
const POS_CANTEIROS = [Vector2(230, 412), Vector2(350, 412), Vector2(230, 492), Vector2(350, 492)];
const RAIO_USO = 64.0;

@onready var player: Player = $Player

#Lugares que dá para usar: {pos, nome, acao, altura do aviso}
var pontos: Array = [];
var plantas: Array = [];
var cozinha: Sprite2D;
var tempo: float = 0.0;
var aviso: Label;
var painel: PainelAcampamento;
#A ponte abre o painel uma vez; só abre de novo depois de sair dela
var na_ponte: bool = false;

func _enter_tree():
	add_to_group(GRUPO);

func _ready():
	y_sort_enabled = true;
	montar_chao();
	player.pode_lutar = false;
	player.position = POS_INICIO;
	montar_limites();
	montar_casa();
	montar_horta();
	montar_cozinha();
	montar_saida();
	montar_enfeites();
	montar_aviso();
	painel = PainelAcampamento.new();
	add_child(painel);
	painel.mudou.connect(atualizar);
	#Versão celular: os controles de toque (o arquivo só existe nela)
	if ResourceLoader.exists("res://UI/touch_controls.gd"):
		var toque = CanvasLayer.new();
		toque.set_script(load("res://UI/touch_controls.gd"));
		add_child(toque);
	atualizar();

#region MONTAGEM
#Chão em camadas, bem no fundo: água, espuma e pedras animadas, depois ponte e
#grama. A terra dos canteiros e os enfeites baixos ficam entre o chão e quem anda
func montar_chao():
	var agua = Node2D.new();
	agua.name = "Agua";
	agua.z_index = -12;
	agua.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED;
	agua.draw.connect(func(): agua.draw_texture_rect(AGUA, Rect2(-640, -640, 2432, 1928), true));
	add_child(agua);
	montar_espuma();
	var chao = Node2D.new();
	chao.name = "Chao";
	chao.z_index = -10;
	chao.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED;
	chao.draw.connect(desenhar_chao.bind(chao));
	add_child(chao);

#Espuma batendo em cada bloco da borda da ilha, e pedras na água
func montar_espuma():
	for x in ILHA.size.x:
		for y in ILHA.size.y:
			if x > 0 and y > 0 and x < ILHA.size.x - 1 and y < ILHA.size.y - 1: continue
			var espuma: AnimatedSprite2D = ESPUMA.instantiate();
			espuma.position = (Vector2(ILHA.position + Vector2i(x, y)) + Vector2(0.5, 0.5)) * LADO;
			espuma.z_index = -11;
			add_child(espuma);
			espuma.frame = (x * 3 + y * 5) % 8;
	for p in [[0, Vector2(30, 250)], [1, Vector2(1118, 140)], [2, Vector2(1120, 560)], [0, Vector2(700, 622)], [2, Vector2(260, 26)]]:
		var pedra = PEDRAS[p[0]].instantiate();
		pedra.position = p[1];
		pedra.z_index = -11;
		add_child(pedra);

func desenhar_chao(chao: Node2D):
	#Ponte para a expedição, saindo da borda direita
	var y = PONTE_Y - 34.0;
	chao.draw_texture_rect_region(PONTE, Rect2(1040, y, 64, 64), Rect2(0, 0, 64, 64));
	for i in 3:
		chao.draw_texture_rect_region(PONTE, Rect2(1104 + i * 64, y, 64, 64), Rect2(64, 0, 64, 64));
	#Grama: cantos, bordas e meio do bloco 3x3 do Tilemap_Flat
	for x in ILHA.size.x:
		for yy in ILHA.size.y:
			var coluna = 0 if x == 0 else (2 if x == ILHA.size.x - 1 else 1);
			var linha = 0 if yy == 0 else (2 if yy == ILHA.size.y - 1 else 1);
			var destino = Rect2(Vector2(ILHA.position + Vector2i(x, yy)) * LADO, Vector2(LADO, LADO));
			chao.draw_texture_rect_region(TERRA, destino, Rect2(coluna * LADO, linha * LADO, LADO, LADO));
	#A ponte por cima da borda da grama
	chao.draw_texture_rect_region(PONTE, Rect2(1040, y, 64, 64), Rect2(0, 0, 64, 64));

func parede(retangulo: Rect2):
	var corpo = StaticBody2D.new();
	corpo.collision_layer = 1;
	var forma = CollisionShape2D.new();
	var shape = RectangleShape2D.new();
	shape.size = retangulo.size;
	forma.shape = shape;
	forma.position = retangulo.get_center();
	corpo.add_child(forma);
	add_child(corpo);
	return corpo;

func montar_limites():
	var a = AREA_LIVRE;
	parede(Rect2(-400, -400, 2000, a.position.y + 400));
	parede(Rect2(-400, a.end.y, 2000, 400));
	parede(Rect2(-400, -400, a.position.x + 400, 1400));
	var meio = PONTE_LARGURA / 2.0;
	parede(Rect2(a.end.x, -400, 800, PONTE_Y - meio + 400));
	parede(Rect2(a.end.x, PONTE_Y + meio, 800, 800));
	parede(Rect2(1150, -400, 400, 1400));

#Sprite com a base (os pés) na posição, para a ordem de desenho por altura
func sprite(textura: Texture2D, pos: Vector2, base: float, escala: float = 1.0) -> Sprite2D:
	var s = Sprite2D.new();
	s.texture = textura;
	s.position = pos;
	s.offset = Vector2(0, -base);
	s.scale = Vector2(escala, escala);
	add_child(s);
	return s;

#Abóboras, moitas e cogumelos: o personagem sempre passa por cima
func enfeite_baixo(textura: Texture2D, pos: Vector2, base: float):
	sprite(textura, pos, base).z_index = -1;

func obstaculo(pos: Vector2, tamanho: Vector2):
	parede(Rect2(pos - tamanho / 2.0, tamanho));

func ponto(pos: Vector2, nome: String, acao: Callable, altura: float):
	pontos.append({"pos": pos, "nome": nome, "acao": acao, "altura": altura});

func montar_casa():
	sprite(CASA, POS_CASA, 72.0);
	obstaculo(POS_CASA + Vector2(0, -26), Vector2(104, 48));
	ponto(POS_CASA + Vector2(0, 26), "Casa", func(): painel.abrir_casa(), 210.0);

func montar_horta():
	for i in POS_CANTEIROS.size():
		var pos: Vector2 = POS_CANTEIROS[i];
		var terra = sprite(CANTEIRO, pos, 0.0);
		terra.z_index = -1;
		var planta = Sprite2D.new();
		planta.texture = PLANTAS;
		planta.hframes = 4;
		planta.vframes = 3;
		planta.scale = Vector2(1.4, 1.4);
		planta.offset = Vector2(0, -19);
		planta.position = pos + Vector2(0, 8);
		add_child(planta);
		plantas.append(planta);
		ponto(pos, "Canteiro", painel_do_canteiro.bind(i), 70.0);
	#Espantalho e abóboras, do Tiny Swords
	sprite(load(DECO % 18), Vector2(470, 476), 70.0, 0.55);
	obstaculo(Vector2(470, 470), Vector2(20, 14));
	enfeite_baixo(load(DECO % 13), Vector2(120, 520), 30.0);
	enfeite_baixo(load(DECO % 12), Vector2(450, 540), 30.0);

func painel_do_canteiro(i: int):
	painel.abrir_canteiro(i);

func montar_cozinha():
	cozinha = sprite(COZINHA, POS_COZINHA, 46.0);
	cozinha.hframes = 4;
	obstaculo(POS_COZINHA + Vector2(0, -8), Vector2(70, 26));
	ponto(POS_COZINHA + Vector2(0, 30), "Cozinha", func(): painel.abrir_cozinha(), 120.0);

func montar_saida():
	sprite(load(DECO % 17), POS_PLACA, 52.0);
	obstaculo(POS_PLACA + Vector2(0, -4), Vector2(16, 10));
	ponto(Vector2(1060, PONTE_Y), "Expedição", func(): painel.abrir_saida(), 80.0);

func montar_enfeites():
	for pos in [Vector2(110, 330), Vector2(480, 150), Vector2(600, 540), Vector2(960, 530), Vector2(130, 150)]:
		var arvore = ARVORE.instantiate();
		arvore.position = pos;
		add_child(arvore);
	for d in [[8, Vector2(560, 300)], [9, Vector2(880, 420)], [10, Vector2(150, 420)], [3, Vector2(820, 180)], [2, Vector2(1000, 420)], [7, Vector2(560, 450)]]:
		enfeite_baixo(load(DECO % d[0]), d[1], 20.0);

func montar_aviso():
	aviso = Label.new();
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
	aviso.size = Vector2(200, 30);
	aviso.z_index = 20;
	var estilo = LabelSettings.new();
	estilo.font_size = 20;
	estilo.outline_size = 6;
	estilo.outline_color = Color(0.1, 0.07, 0.05);
	aviso.label_settings = estilo;
	aviso.visible = false;
	add_child(aviso);
#endregion

func toque() -> bool:
	return get_tree().get_first_node_in_group("touch_controls") != null;

func ponto_mais_perto():
	var melhor = null;
	var menor = RAIO_USO;
	for p in pontos:
		var d = player.global_position.distance_to(p.pos);
		if d < menor:
			menor = d;
			melhor = p;
	return melhor;

func _process(delta):
	tempo += delta;
	cozinha.frame = int(tempo * 7.0) % 4;
	#Canteiro pronto pisca de leve
	for i in plantas.size():
		plantas[i].modulate = Color(1, 1, 1) if not Progresso.pronto(i) else Color(1, 1, 1).lerp(Color(1.4, 1.3, 0.8), 0.5 + 0.5 * sin(tempo * 4.0));
	var perto = ponto_mais_perto();
	aviso.visible = perto != null and not painel.aberto();
	if perto:
		aviso.text = perto.nome if toque() else "E: " + perto.nome;
		aviso.position = perto.pos + Vector2(-100, -perto.altura);
		if Input.is_action_just_pressed("habilidade") and not painel.aberto():
			perto.acao.call();
	#Pisou na ponte: pergunta se quer partir
	var agora = player.global_position.x > AREA_LIVRE.end.x + 4;
	if agora and not na_ponte and not painel.aberto():
		painel.abrir_saida();
	na_ponte = agora;

func atualizar():
	for i in plantas.size():
		var estagio = Progresso.estagio(i);
		plantas[i].visible = estagio >= 0;
		if estagio >= 0:
			var linha = Progresso.ORDEM_SEMENTES.find(Progresso.horta[i].semente);
			plantas[i].frame = linha * 4 + estagio;

#Começa a expedição com o personagem e o prato escolhidos
func partir():
	Progresso.iniciar_expedicao();
	get_tree().paused = false;
	GameManager.reset();
	get_tree().change_scene_to_file(CENA_EXPEDICAO);
