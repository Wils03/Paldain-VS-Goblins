class_name Acampamento
extends Node2D

#ACAMPAMENTO: a base entre as expedições, numa tela só, no estilo de um sítio
#(montagem e arte do Wilson, recortadas por tools/recortar_acampamento.py).
#A casa no alto, com a cozinha de forno ao lado; a trilha de pedras desce até a
#saída; os canteiros ficam dos dois lados da trilha, entre cercas; embaixo à
#esquerda, o gramado com a fogueira e o espantalho. Perto de cada lugar aparece o
#nome; a tecla E (no celular, o botão de usar) usa. Sementes, receitas e bônus
#ficam em systems/progresso.gd.

const CENA = "res://Acampamento/acampamento.tscn";
const CENA_EXPEDICAO = "res://main.tscn";
const GRUPO = "acampamento";

const TERRA = preload("res://Addons/Tiny Swords/Terrain/Ground/Tilemap_Flat.png");
const SITIO = "res://Acampamento/sitio/%s.png";
const CANTEIRO = preload("res://Acampamento/sitio/canteiro.png");
const PLANTAS = preload("res://Acampamento/sitio/plantas.png");
const FOGUEIRA = "res://Acampamento/enfeites/fogueira.png";

const LADO = 64;
#Pátio de terra (areia do Tilemap_Flat), em blocos de 64 px
const PATIO = Rect2i(2, 3, 14, 8);
#Onde o player pode andar; embaixo, a trilha sai da tela
const AREA_LIVRE = Rect2(30, 238, 1092, 372);
const TRILHA_X = 576.0;
const TRILHA_LARGURA = 60.0;

const POS_INICIO = Vector2(576, 300);
#Pé da escada da casa (a porta fica em cima, no meio da trilha)
const POS_CASA = Vector2(576, 254);
const POS_COZINHA = Vector2(400, 262);
const POS_CANTEIROS = [
	Vector2(330, 318), Vector2(460, 318), Vector2(330, 398), Vector2(460, 398),
	Vector2(692, 318), Vector2(822, 318), Vector2(692, 398), Vector2(822, 398),
];
#Gramado com a fogueira, embaixo à esquerda
const GRAMADO_CENTRO = Vector2(248, 572);
const GRAMADO_RAIOS = Vector2(104, 70);
const POS_FOGUEIRA = Vector2(250, 580);
const RAIO_USO = 64.0;
#Colisão de cada canteiro (a caixa de terra); sobra corredor de 30 px entre eles
const TAMANHO_CANTEIRO = Vector2(100, 40);

@onready var player: Player = $Player

#Lugares que dá para usar: {pos, nome, acao, altura do aviso}
var pontos: Array = [];
var plantas: Array = [];
var tempo: float = 0.0;
var aviso: Label;
var painel: PainelAcampamento;
#A saída abre o painel uma vez; só abre de novo depois de sair dela
var na_saida: bool = false;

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
	montar_cercas();
	montar_saida();
	montar_gramado();
	montar_arvores_e_lagos();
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

#region CHÃO
#Grama, pátio de terra, gramado e trilha num nó bem no fundo: os canteiros vazios
#e os enfeites baixos ficam entre o chão e quem anda por cima
#Texturas do chão guardadas aqui: o desenho só guarda a referência, e uma textura
#que existisse só dentro de desenhar_chao seria apagada e apareceria branca
var textura_gramado: Texture2D;
var texturas_trilha: Array[Texture2D] = [];

func montar_chao():
	textura_gramado = ImageTexture.create_from_image(TERRA.get_image().get_region(Rect2i(LADO, LADO, LADO, LADO)));
	for n in 4:
		texturas_trilha.append(load(SITIO % ("pedras_trilha_%d" % (n + 1))));
	var chao = Node2D.new();
	chao.name = "Chao";
	chao.z_index = -10;
	chao.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED;
	chao.draw.connect(desenhar_chao.bind(chao));
	add_child(chao);

func bloco(chao: Node2D, destino: Vector2, coluna: int, linha: int):
	chao.draw_texture_rect_region(TERRA, Rect2(destino, Vector2(LADO, LADO)), Rect2(coluna * LADO, linha * LADO, LADO, LADO));

func desenhar_chao(chao: Node2D):
	#Grama por toda a tela (o meio do bloco 3x3), passando das bordas
	for x in range(-2, 21):
		for y in range(-2, 13):
			bloco(chao, Vector2(x, y) * LADO, 1, 1);
	#Pátio: cantos e bordas de cima e dos lados do bloco de areia (colunas 5 a 7);
	#embaixo ele continua para fora da tela
	for x in PATIO.size.x:
		for y in PATIO.size.y:
			var coluna = 5 if x == 0 else (7 if x == PATIO.size.x - 1 else 6);
			var linha = 0 if y == 0 else 1;
			bloco(chao, Vector2(PATIO.position + Vector2i(x, y)) * LADO, coluna, linha);
	#Gramado: um recorte de grama por cima da areia, de borda irregular
	var borda = PackedVector2Array();
	var uvs = PackedVector2Array();
	for i in 28:
		var a = TAU * i / 28.0;
		var r = 1.0 + 0.07 * sin(a * 5.0) + 0.04 * sin(a * 9.0 + 1.0);
		var p = GRAMADO_CENTRO + Vector2.from_angle(a) * GRAMADO_RAIOS * r;
		borda.append(p);
		uvs.append(p / LADO);
	chao.draw_colored_polygon(borda, Color(1, 1, 1), uvs, textura_gramado);
	borda.append(borda[0]);
	chao.draw_polyline(borda, Color(0.36, 0.5, 0.2, 0.6), 2.0);
	#Trilha de pedras da porta até a saída
	var y = POS_CASA.y + 6.0;
	var i = 0;
	while y < 680.0:
		var pedras = texturas_trilha[i % 4];
		chao.draw_texture(pedras, Vector2(TRILHA_X - pedras.get_width() / 2.0, y));
		y += 44.0;
		i += 1;
#endregion

#region MONTAGEM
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
	var meio = TRILHA_LARGURA / 2.0;
	parede(Rect2(-400, -400, 2000, a.position.y + 400));
	parede(Rect2(-400, -400, a.position.x + 400, 1600));
	parede(Rect2(a.end.x, -400, 800, 1600));
	#Embaixo, a parede tem a abertura da trilha
	parede(Rect2(-400, a.end.y, TRILHA_X - meio + 400, 800));
	parede(Rect2(TRILHA_X + meio, a.end.y, 1600, 800));
	parede(Rect2(-400, 700, 2000, 400));

#O ponto de ordem do player fica uns 10 px acima dos pés: as peças em pé usam o
#mesmo recuo, senão uma peça logo atrás do player era desenhada por cima das pernas
const RECUO_ORDEM = 10.0;

#Peça da arte do sítio com o pé em "pes". "ancora" é o ponto da imagem que fica
#no pé (0.5, 1 = meio da base). z < 0: sempre embaixo de quem anda
func peca(nome: String, pes: Vector2, ancora: Vector2 = Vector2(0.5, 1.0), z: int = 0) -> Sprite2D:
	var s = Sprite2D.new();
	s.texture = load(SITIO % nome);
	s.centered = false;
	s.offset = -s.texture.get_size() * ancora;
	s.position = pes;
	if z == 0:
		s.position.y -= RECUO_ORDEM;
		s.offset.y += RECUO_ORDEM;
	s.z_index = z;
	add_child(s);
	return s;

func obstaculo(pos: Vector2, tamanho: Vector2):
	parede(Rect2(pos - tamanho / 2.0, tamanho));

#Colisão do tamanho da base da peça: "largura" e "fundo" a partir do pé, para cima
func base(pes: Vector2, largura: float, fundo: float):
	parede(Rect2(pes.x - largura / 2.0, pes.y - fundo, largura, fundo));

#Peça em pé com colisão na base (85% da largura da arte, fundo de 30% da altura)
func solido(nome: String, pes: Vector2) -> Sprite2D:
	var s = peca(nome, pes);
	var tamanho = s.texture.get_size();
	base(pes, tamanho.x * 0.85, clampf(tamanho.y * 0.3, 8.0, 18.0));
	return s;

func ponto(pos: Vector2, nome: String, acao: Callable, altura: float):
	pontos.append({"pos": pos, "nome": nome, "acao": acao, "altura": altura});

#A casa tem a cozinha (forno) do lado esquerdo e caixotes e vasos na frente
func montar_casa():
	#A porta fica a 56,7% da largura da imagem; o pé da escada, 15 px acima da base
	var casa = peca("casa", POS_CASA, Vector2(0.567, 263.0 / 278.0));
	var esquerda = POS_CASA.x - casa.texture.get_width() * 0.567;
	var direita = esquerda + casa.texture.get_width();
	obstaculo(Vector2((esquerda + direita) / 2.0, 182), Vector2(direita - esquerda, 124));
	#Caixotes à esquerda da escada e vasos à direita
	obstaculo(Vector2(500, 256), Vector2(92, 20));
	obstaculo(Vector2(662, 252), Vector2(116, 16));
	ponto(POS_CASA + Vector2(0, 16), "Casa", func(): painel.abrir_casa(), 230.0);
	ponto(POS_COZINHA, "Cozinha", func(): painel.abrir_cozinha(), 130.0);

func montar_horta():
	for i in POS_CANTEIROS.size():
		var pos: Vector2 = POS_CANTEIROS[i];
		var terra = Sprite2D.new();
		terra.texture = CANTEIRO;
		terra.position = pos;
		terra.offset = Vector2(0, -26);
		terra.z_index = -1;
		add_child(terra);
		#A terra do canteiro (120x96, a caixa ocupa a parte de baixo) não deixa
		#pisar: passa-se pelos corredores entre eles
		obstaculo(pos, TAMANHO_CANTEIRO);
		#A planta vem desenhada com o canteiro; fica na ordem de quem anda pelo meio
		var planta = Sprite2D.new();
		planta.texture = PLANTAS;
		planta.hframes = 4;
		planta.vframes = 3;
		planta.offset = Vector2(0, -26);
		planta.position = pos;
		add_child(planta);
		plantas.append(planta);
		ponto(pos, "Canteiro", painel_do_canteiro.bind(i), 80.0);

func painel_do_canteiro(i: int):
	painel.abrir_canteiro(i);

#Cercas da arte, com colisão, de "de" para a direita
func cerca(nomes: Array, de: float, y: float):
	var x = de;
	for nome in nomes:
		var s = peca(nome, Vector2(x, y), Vector2(0.0, 1.0));
		x += s.texture.get_width() - 4;
	obstaculo(Vector2((de + x) / 2.0, y - 8), Vector2(x - de, 14));

func montar_cercas():
	#Dos dois lados da casa, atrás dos canteiros
	cerca(["cerca"], 150, 256);
	cerca(["cerca", "cerca_curta"], 806, 256);
	#Abaixo dos canteiros, com a passagem da trilha
	cerca(["cerca_longa", "cerca_curta"], 150, 472);
	cerca(["cerca_longa", "cerca_curta"], 617, 472);

func montar_saida():
	peca("placa", Vector2(649, 588));
	obstaculo(Vector2(649, 584), Vector2(20, 10));
	ponto(Vector2(TRILHA_X, 590), "Expedição", func(): painel.abrir_saida(), 80.0);

#Gramado: fogueira acesa, troncos para sentar e o espantalho
func montar_gramado():
	var fogueira = Sprite2D.new();
	fogueira.texture = load(FOGUEIRA);
	fogueira.position = POS_FOGUEIRA;
	fogueira.offset = Vector2(0, -fogueira.texture.get_height() / 2.0 + 4.0 + RECUO_ORDEM);
	fogueira.position.y -= RECUO_ORDEM;
	add_child(fogueira);
	#As pedras em volta do fogo (a arte tem 62x42)
	base(POS_FOGUEIRA + Vector2(0, 4), 54, 20);
	montar_chamas(POS_FOGUEIRA + Vector2(0, -10));
	for d in [["tronco_1", Vector2(196, 548)], ["tronco_2", Vector2(196, 618)], ["tronco_pequeno", Vector2(300, 622)]]:
		solido(d[0], d[1]);
	peca("espantalho", Vector2(304, 546));
	obstaculo(Vector2(304, 542), Vector2(14, 10));
	for d in [["capim", Vector2(170, 590)], ["mato", Vector2(330, 590)], ["mato_2", Vector2(236, 512)]]:
		peca(d[0], d[1], Vector2(0.5, 1.0), -1);

func arvore(nome: String, pes: Vector2):
	peca(nome, pes);
	if AREA_LIVRE.has_point(pes):
		obstaculo(pes + Vector2(0, -6), Vector2(26, 14));

func montar_arvores_e_lagos():
	peca("lago_pequeno", Vector2(156, 176), Vector2(0.5, 1.0), -1);
	peca("lago", Vector2(930, 192), Vector2(0.5, 1.0), -1);
	montar_floresta();

#Floresta fechada em volta do sítio: pinheiros da arte e árvores do Tiny Swords
#espalhados pela grama (sorteio com semente fixa: sempre o mesmo desenho)
const ARVORE_TS = preload("res://Misc/tree.tscn");
const PINHEIROS = ["pinheiro", "pinheiro", "pinheiro_grande", "pinheiro_grande", "pinheiro_medio", "pinheiro_duplo", "pinheiro_trio"];
const DISTANCIA_ARVORES = 44.0;
#Lugares sem árvore: pátio, casa (atrás dela pode), lagos
const SEM_ARVORE = [Rect2(118, 182, 916, 600), Rect2(318, 75, 460, 205), Rect2(80, 110, 175, 110), Rect2(820, 48, 222, 158)];

func montar_floresta():
	var sorteio = RandomNumberGenerator.new();
	sorteio.seed = 20261220;
	var usados: Array[Vector2] = [];
	var y = 10.0;
	while y < 720.0:
		var x = -20.0 + fmod(y, 2.0 * 26.0);
		while x < 1180.0:
			var pes = Vector2(x, y) + Vector2(sorteio.randf_range(-14, 14), sorteio.randf_range(-12, 12));
			x += sorteio.randf_range(30.0, 44.0);
			if SEM_ARVORE.any(func(r): return r.has_point(pes)): continue
			if usados.any(func(u): return u.distance_to(pes) < DISTANCIA_ARVORES): continue
			usados.append(pes);
			if sorteio.randf() < 0.2:
				var arvore_ts = ARVORE_TS.instantiate();
				arvore_ts.position = pes;
				add_child(arvore_ts);
			else:
				arvore(PINHEIROS[sorteio.randi() % PINHEIROS.size()], pes);
		y += sorteio.randf_range(26.0, 36.0);
	#Pinheirinhos nas beiradas do pátio, entre a grama e a areia
	for pes in [Vector2(104, 230), Vector2(1046, 236), Vector2(100, 640), Vector2(1050, 650)]:
		arvore("pinheiro_pequeno", pes);

func montar_enfeites():
	#Em pé (com colisão): carrinho e saco
	#Em pé (com colisão na base): carrinho, saco, cestos, regador, abóboras,
	#moitas e plantas
	for d in [
		["carrinho", Vector2(482, 590)], ["saco", Vector2(1006, 318)],
		["cesta_frutas", Vector2(248, 440)], ["regador", Vector2(518, 440)], ["cesta", Vector2(912, 292)],
		["abobora_1", Vector2(420, 520)], ["abobora_3", Vector2(378, 570)], ["abobora_1", Vector2(797, 520)],
		["abobora_3", Vector2(980, 510)], ["abobora_2", Vector2(900, 560)], ["abobora_2", Vector2(758, 592)],
		["moita_2", Vector2(500, 512)], ["moita_1", Vector2(860, 512)], ["moita_4", Vector2(463, 628)], ["moita_1", Vector2(705, 628)],
		["moita_3", Vector2(128, 290)], ["moita_grande", Vector2(1040, 290)], ["moita_3", Vector2(1040, 600)],
		["planta_4", Vector2(1060, 480)], ["planta_1", Vector2(100, 520)],
	]:
		solido(d[0], d[1]);
	#Rentes ao chão (sem colisão, o player passa por cima): mato, capim, pedras, cogumelos
	for d in [
		["cogumelo", Vector2(118, 450)], ["cogumelo", Vector2(702, 510)], ["cogumelos", Vector2(840, 630)],
		["mato", Vector2(945, 610)], ["mato_2", Vector2(1010, 630)],
		["capim", Vector2(1000, 175)], ["capim", Vector2(205, 170)], ["pedras", Vector2(120, 185)],
	]:
		peca(d[0], d[1], Vector2(0.5, 1.0), -1);

#Fogo de partículas por cima da fogueira (a arte vem apagada)
func montar_chamas(pos: Vector2):
	var fogo = CPUParticles2D.new();
	fogo.position = pos;
	fogo.amount = 26;
	fogo.lifetime = 0.7;
	fogo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE;
	fogo.emission_rect_extents = Vector2(9, 2);
	fogo.direction = Vector2(0, -1);
	fogo.spread = 12.0;
	fogo.gravity = Vector2(0, -40);
	fogo.initial_velocity_min = 18.0;
	fogo.initial_velocity_max = 36.0;
	fogo.scale_amount_min = 3.0;
	fogo.scale_amount_max = 6.0;
	var cores = Gradient.new();
	cores.colors = PackedColorArray([Color(1, 0.95, 0.5, 1), Color(1, 0.55, 0.1, 0.9), Color(0.7, 0.15, 0.05, 0)]);
	cores.offsets = PackedFloat32Array([0.0, 0.45, 1.0]);
	fogo.color_ramp = cores;
	#Por cima das pedras da fogueira
	fogo.z_index = 1;
	add_child(fogo);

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
	#Desceu a trilha até a beira da tela: pergunta se quer partir
	var agora = player.global_position.y > AREA_LIVRE.end.y + 4;
	if agora and not na_saida and not painel.aberto():
		painel.abrir_saida();
	na_saida = agora;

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
	GameManager.fase_atual = Progresso.fase_inicial;
	get_tree().change_scene_to_file(CENA_EXPEDICAO);
