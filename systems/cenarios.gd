class_name Cenarios

#Cenários da expedição. O terreno é o mesmo mapa (penhasco, água, ponte, vila), mas:
#- as folhas do Tiny Swords trocam pelas do cenário (mesma grade e tamanho;
#  tools/recortar_cenarios.py gera as imagens);
#- na neve e na fazenda as árvores e os enfeites do mapa saem e cada cenário
#  espalha os seus com uma disposição própria (sorteio com semente fixa: o mapa
#  é sempre o mesmo para o mesmo cenário);
#- na neve, parte dos goblins de tocha que nascem pelo mapa vira esqueleto de
#  gelo e, a partir do minuto 3, um yeti entra na roda (as casas seguem goblins).
const LISTA = ["campos", "neve", "fazenda"];
const NOMES = {"campos": "Campos", "neve": "Neve", "fazenda": "Fazenda"};
const DESCRICOES = {
	"campos": "Grama e areia: a terra dos goblins de sempre.",
	"neve": "Bosques nevados, lagos congelados, esqueletos de gelo e um yeti.",
	"fazenda": "Campo aberto com roças, cercas, feno e coelhos.",
};
const PASTA = "res://Cenarios/%s/";
const SITIO = "res://Acampamento/sitio/%s.png";
const COELHO = preload("res://Misc/coelho.tscn");
const ARVORE = preload("res://Misc/tree.tscn");
const COELHOS = {"neve": 6, "fazenda": 10};

#INIMIGOS DA NEVE: fatia da cota dos goblins de tocha que vira esqueleto e
#quantos yetis entram nas fases a partir de YETI_DESDE minutos
const TOCHA = "res://Enimes/goblin_torch.tscn";
const ESQUELETO = "res://Enimes/esqueleto_gelo.tscn";
const YETI = "res://Enimes/yeti.tscn";
const FATIA_ESQUELETOS = 0.6;
const YETIS = 1;
const YETI_DESDE = 3.0;

#Folha original -> nome da folha do cenário (só troca se o cenário tiver a dele)
const TROCAS = {
	"res://Addons/Tiny Swords/Terrain/Ground/Tilemap_Flat.png": "flat",
	"res://Addons/Tiny Swords/Terrain/Ground/Tilemap_Elevation.png": "elevation",
	"res://Addons/Tiny Swords/Terrain/Water/Water.png": "water",
};

#Longe destes pontos não se põe nada (casas, início, ponte, escadas)
const FOLGA_CASA = 230.0;
const FOLGA_INICIO = 300.0;
const FOLGA_PASSAGEM = 190.0;

static func nome(cenario: String) -> String:
	return NOMES.get(cenario, NOMES["campos"]);

static func textura(cenario: String, arquivo: String) -> Texture2D:
	var caminho = (PASTA % cenario) + arquivo + ".png";
	return load(caminho) if ResourceLoader.exists(caminho) else null;

static func peca(cenario: String, arquivo: String) -> Texture2D:
	return textura(cenario, "pecas/" + arquivo);

static func do_sitio(arquivo: String) -> Texture2D:
	return load(SITIO % arquivo);

static func aplicar(mapa: Node, cenario: String):
	if cenario == "campos" or not cenario in LISTA: return
	var solo: TileMap = mapa.get_node_or_null("Solo");
	var disposicao = Disposicao.new(mapa, solo, cenario);
	if solo: trocar_folhas(solo, cenario);
	for n in mapa.find_children("*", "", true, false):
		match n.scene_file_path:
			"res://Misc/goblin_house.tscn": trocar_casa_goblin(n, cenario);
			"res://Misc/casa.tscn":
				var t = textura(cenario, "casa");
				if t: n.texture = t;
	disposicao.montar();
	trocar_inimigos(mapa, cenario);

#A TileSet vem da cena e fica guardada no cache: troca numa cópia
static func trocar_folhas(tm: TileMap, cenario: String):
	var copia: TileSet = tm.tile_set.duplicate(true);
	for i in copia.get_source_count():
		var fonte = copia.get_source(copia.get_source_id(i));
		if not (fonte is TileSetAtlasSource) or fonte.texture == null: continue
		var original = fonte.texture.resource_path;
		var nova: Texture2D = null;
		if TROCAS.has(original):
			nova = textura(cenario, TROCAS[original]);
		elif original.begins_with("res://Addons/Tiny Swords/Deco/"):
			nova = textura(cenario, "deco_" + original.get_file().get_basename());
		if nova: fonte.texture = nova;
	tm.tile_set = copia;

static func trocar_casa_goblin(casa: Node, cenario: String):
	var inteira = textura(cenario, "goblin_house");
	var destruida = textura(cenario, "goblin_house_destruida");
	if inteira:
		var estava_destruida = casa.texture == casa.destroyed_texture;
		casa.intact_texture = inteira;
		if destruida: casa.destroyed_texture = destruida;
		casa.texture = casa.destroyed_texture if estava_destruida else inteira;


#As fases do MobSpawner vêm da cena (cache): troca em cópias
static func trocar_inimigos(mapa: Node, cenario: String):
	if cenario != "neve": return
	var spawner = mapa.get_node_or_null("MobSpawner");
	if not spawner: return
	var esqueleto: PackedScene = load(ESQUELETO);
	var yeti: PackedScene = load(YETI);
	var novas: Array[SpawnFase] = [];
	for fase in spawner.fases:
		if not fase: continue
		var copia: SpawnFase = fase.duplicate();
		var cotas: Dictionary[PackedScene, int] = {};
		for cena in fase.cotas:
			var n: int = fase.cotas[cena];
			if cena.resource_path == TOCHA:
				var esqueletos = ceili(n * FATIA_ESQUELETOS);
				cotas[esqueleto] = esqueletos;
				if n - esqueletos > 0: cotas[cena] = n - esqueletos;
			else:
				cotas[cena] = n;
		if fase.a_partir_do_minuto >= YETI_DESDE:
			cotas[yeti] = YETIS;
		copia.cotas = cotas;
		novas.append(copia);
	spawner.fases = novas;

#Monta a disposição de um cenário sobre o chão livre do mapa
class Disposicao:
	var mapa: Node;
	var solo: TileMap;
	var cenario: String;
	var sorteio = RandomNumberGenerator.new();
	var pai: Node2D;
	var camada: int = -1;
	var fontes = {};
	#Células de grama longe das bordas, das casas e das passagens
	var livres: Array[Vector2i] = [];
	var eh_livre = {};
	var usadas = {};
	#Onde já há algo de pé: [posição, raio]
	var ocupado: Array = [];

	func _init(_mapa: Node, _solo: TileMap, _cenario: String):
		mapa = _mapa; solo = _solo; cenario = _cenario;
		sorteio.seed = hash("disposicao_" + cenario);
		if solo: achar_chao_livre();

	func montar():
		if solo == null or livres.is_empty(): return
		tirar_o_que_havia();
		pai = mapa.get_node_or_null("Trees");
		if pai == null:
			pai = Node2D.new(); pai.y_sort_enabled = true; mapa.add_child(pai);
		camada = solo.get_layers_count();
		solo.add_layer(-1);
		solo.set_layer_name(camada, "Cenario");
		solo.set_layer_z_index(camada, -1);
		match cenario:
			"neve": montar_neve();
			"fazenda": montar_fazenda();
		espalhar_coelhos();

	#region CHÃO LIVRE
	func eh_grama(cel: Vector2i) -> bool:
		var fonte = solo.tile_set.get_source(solo.get_cell_source_id(0, cel)) if solo.get_cell_source_id(0, cel) >= 0 else null;
		return fonte is TileSetAtlasSource and fonte.texture.resource_path.get_file() in ["Tilemap_Flat.png", "flat.png"] \
			and solo.get_cell_atlas_coords(0, cel) == Vector2i(1, 1);

	func achar_chao_livre():
		var proibidos: Array = [];
		for n in mapa.find_children("*", "", true, false):
			if n.scene_file_path in ["res://Misc/goblin_house.tscn", "res://Misc/casa.tscn"]:
				proibidos.append([n.global_position, Cenarios.FOLGA_CASA]);
		var player = mapa.get_node_or_null("Player");
		if player: proibidos.append([player.global_position, Cenarios.FOLGA_INICIO]);
		for L in solo.get_layers_count():
			for cel in solo.get_used_cells(L):
				var fonte = solo.tile_set.get_source(solo.get_cell_source_id(L, cel));
				if not (fonte is TileSetAtlasSource): continue
				var arquivo = fonte.texture.resource_path.get_file();
				var escada = arquivo == "Tilemap_Elevation.png" and solo.get_cell_atlas_coords(L, cel).y == 7;
				if arquivo == "Bridge_All.png" or escada:
					proibidos.append([pos(cel), Cenarios.FOLGA_PASSAGEM]);
		for cel in solo.get_used_cells(0):
			if not eh_grama(cel): continue
			var ok = true;
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					if not eh_grama(cel + Vector2i(dx, dy)): ok = false;
			if not ok: continue
			var p = pos(cel);
			if proibidos.any(func(x): return p.distance_to(x[0]) < x[1]): continue
			livres.append(cel);
			eh_livre[cel] = true;

	func pos(cel: Vector2i) -> Vector2:
		return solo.to_global(solo.map_to_local(cel));

	func celula_livre() -> Vector2i:
		for i in 40:
			var cel = livres[sorteio.randi() % livres.size()];
			if not usadas.has(cel): return cel
		return livres[sorteio.randi() % livres.size()];

	#Ponto livre perto de um centro (ou em qualquer lugar), longe do que já está de pé
	func ponto(centro = null, raio: float = 0.0, distancia: float = 40.0):
		for i in 30:
			var p: Vector2;
			if centro == null: p = pos(celula_livre()) + Vector2(sorteio.randf_range(-28, 28), sorteio.randf_range(-28, 28));
			else: p = centro + Vector2.from_angle(sorteio.randf() * TAU) * sqrt(sorteio.randf()) * raio;
			var cel = solo.local_to_map(solo.to_local(p));
			if not eh_livre.has(cel) or usadas.has(cel): continue
			if ocupado.any(func(o): return p.distance_to(o[0]) < distancia + o[1] * 0.5): continue
			return p
		return null

	func tirar_o_que_havia():
		for n in mapa.find_children("*", "", true, false):
			if n.scene_file_path == "res://Misc/tree.tscn":
				n.get_parent().remove_child(n);
				n.queue_free();
		for cel in solo.get_used_cells(1):
			var fonte = solo.tile_set.get_source(solo.get_cell_source_id(1, cel));
			if fonte is TileSetAtlasSource and fonte.texture.resource_path.contains("/deco_"):
				solo.erase_cell(1, cel);
	#endregion

	#region PEÇAS
	#Peça de pé: o pé fica no ponto; com raio, tem colisão (o player e os inimigos contornam)
	func de_pe(textura: Texture2D, p: Vector2, raio: float = 0.0, virar: bool = false) -> Node2D:
		if textura == null: return null
		var s = Sprite2D.new();
		s.texture = textura;
		s.offset = Vector2(0, -textura.get_height() / 2.0 + 2.0);
		s.flip_h = virar;
		var no: Node2D = s;
		if raio > 0.0:
			var corpo = StaticBody2D.new();
			corpo.collision_layer = 1;
			corpo.collision_mask = 0;
			var forma = CollisionShape2D.new();
			forma.shape = CircleShape2D.new();
			forma.shape.radius = raio;
			forma.position = Vector2(0, -raio * 0.4);
			corpo.add_child(forma);
			corpo.add_child(s);
			no = corpo;
		no.position = pai.to_local(p);
		pai.add_child(no);
		ocupado.append([p, raio if raio > 0.0 else 8.0]);
		return no;

	#Árvore de verdade (a cena da árvore, com o tronco que bloqueia), com a textura do cenário
	func arvore(textura: Texture2D, p: Vector2):
		var a = ARVORE.instantiate();
		a.position = pai.to_local(p);
		pai.add_child(a);
		var s = a.get_node("Sprite2D");
		s.texture = textura;
		s.region_rect = Rect2(Vector2.ZERO, textura.get_size());
		s.position = Vector2(-1, -81) if textura.get_size() == Vector2(192, 192) else Vector2(0, -textura.get_height() / 2.0 + 2.0);
		ocupado.append([p, 15.0]);

	#Desenho no chão (lago, terra arada, feno): vira um bloco na camada do cenário
	func no_chao(textura: Texture2D, cel: Vector2i):
		if textura == null: return
		var chave = textura.resource_path;
		if not fontes.has(chave):
			var fonte = TileSetAtlasSource.new();
			fonte.texture = textura;
			fonte.texture_region_size = Vector2i(textura.get_size());
			fonte.create_tile(Vector2i.ZERO);
			fontes[chave] = solo.tile_set.add_source(fonte);
		solo.set_cell(camada, cel, fontes[chave], Vector2i.ZERO);
		#Quantas células o desenho cobre (para nada de pé cair em cima)
		var meia = Vector2i(ceili(textura.get_width() / 128.0), ceili(textura.get_height() / 128.0));
		for dx in range(-meia.x, meia.x + 1):
			for dy in range(-meia.y, meia.y + 1):
				usadas[cel + Vector2i(dx, dy)] = true;

	func area_livre(cel: Vector2i, largura: int, altura: int) -> bool:
		for dx in largura:
			for dy in altura:
				var c = cel + Vector2i(dx, dy);
				if not eh_livre.has(c) or usadas.has(c): return false
		return true

	func qualquer(nomes: Array) -> Texture2D:
		return peca(cenario, nomes[sorteio.randi() % nomes.size()]);

	func peca(c: String, arquivo: String) -> Texture2D:
		return Cenarios.peca(c, arquivo);
	#endregion

	#region NEVE
	func montar_neve():
		var pinheiros = [];
		for i in range(1, 17): pinheiros.append(Cenarios.textura("neve", "arvore_%d" % i));
		#Lagos congelados primeiro (o chão deles fica livre de peças)
		for i in 4:
			var cel = celula_livre();
			if area_livre(cel - Vector2i(2, 2), 5, 4): no_chao(peca("neve", "lago"), cel);
		for i in 7:
			no_chao(qualquer(["poca_1", "poca_2", "poca_3"]), celula_livre());
		#Bosques: grupos fechados de pinheiros, às vezes com um bosque pronto no meio
		for i in 13:
			var centro = ponto(null, 0.0, 90.0);
			if centro == null: continue
			if sorteio.randf() < 0.5:
				de_pe(qualquer(["bosque_1", "bosque_2", "bosque_3", "bosque_4", "bosque_5"]), centro, 38.0);
			for j in sorteio.randi_range(5, 9):
				var p = ponto(centro, 150.0, 46.0);
				if p != null: arvore(pinheiros[sorteio.randi() % pinheiros.size()], p);
			for j in 3:
				var p = ponto(centro, 170.0, 26.0);
				if p != null: de_pe(qualquer(["arbusto_1", "arbusto_2", "moita_1", "moita_2", "moita_3", "moita_4"]), p);
		#Pinheiros sozinhos
		for i in 14:
			var p = ponto(null, 0.0, 60.0);
			if p != null: de_pe(qualquer(["pinheirinho_1", "pinheirinho_2", "pinheirinho_3", "pinheirinho_4", "pinheirinho_5", "pinheirinho_6"]), p, 9.0, sorteio.randf() < 0.5);
		#Rochedos em grupo
		for i in 8:
			var centro = ponto(null, 0.0, 80.0);
			if centro == null: continue
			for j in sorteio.randi_range(2, 4):
				var p = ponto(centro, 90.0, 40.0);
				if p == null: continue
				if sorteio.randf() < 0.5: de_pe(qualquer(["rochedo_1", "rochedo_2", "rochedo_3", "rochedo_4", "rochedo_5", "rochedo_6"]), p, 24.0, sorteio.randf() < 0.5);
				else: de_pe(qualquer(["rocha_1", "rocha_2", "rocha_3", "rocha_4", "rocha_5", "monte_1", "monte_2", "monte_3"]), p, 18.0, sorteio.randf() < 0.5);
		#Jardins de cristais de gelo
		for i in 9:
			var centro = ponto(null, 0.0, 70.0);
			if centro == null: continue
			for j in sorteio.randi_range(3, 6):
				var p = ponto(centro, 80.0, 22.0);
				if p == null: continue
				if sorteio.randf() < 0.4: de_pe(qualquer(["cristal_1", "cristal_2", "cristal_3", "cristal_4", "cristal_5", "cristal_6", "cristal_7", "cristal_8", "gelo_1", "gelo_2"]), p, 12.0, sorteio.randf() < 0.5);
				else: de_pe(qualquer(["cristalzinho_1", "cristalzinho_2", "cristalzinho_3", "cristalzinho_4"]), p);
		#Troncos e tocos caídos
		for i in 10:
			var p = ponto(null, 0.0, 50.0);
			if p == null: continue
			if sorteio.randf() < 0.5: de_pe(qualquer(["tronco_1", "tronco_2"]), p, 16.0, sorteio.randf() < 0.5);
			else: de_pe(qualquer(["toco_1", "toco_2"]), p, 12.0);
		#Miúdos pelo chão: geada, montinhos de neve, plantas
		for i in 45:
			var p = ponto(null, 0.0, 24.0);
			if p != null: de_pe(qualquer(["geada_1", "geada_2", "geada_3", "neve_1", "neve_2", "pedrinhas", "planta_1", "planta_2"]), p, 0.0, sorteio.randf() < 0.5);
	#endregion

	#region FAZENDA
	func montar_fazenda():
		var pinheiros = [Cenarios.do_sitio("pinheiro"), Cenarios.do_sitio("pinheiro_grande"), Cenarios.do_sitio("pinheiro_medio")];
		#Roças: blocos de terra arada (3x2 blocos de 128 px) com uma plantação em fileiras
		var plantacoes = [["abobora_1", "abobora_2", "abobora_3"], ["broto_1", "broto_2"], ["broto_3", "broto_4", "muda"]];
		var feitas = 0;
		for tentativa in 60:
			if feitas >= 7: break
			var cel = celula_livre();
			if not area_livre(cel - Vector2i(1, 1), 8, 6): continue
			feitas += 1;
			var cultura = plantacoes[sorteio.randi() % plantacoes.size()];
			for i in 3:
				for j in 2:
					no_chao(peca("fazenda", "terra"), cel + Vector2i(i * 2, j * 2));
			#Fileiras: 4 sulcos por bloco, uma planta a cada ~34 px
			var canto = pos(cel) - Vector2(56, 61);
			var tam = pos(cel + Vector2i(6, 4)) - pos(cel);
			for sulco in 8:
				var y = canto.y + 22.0 + sulco * tam.y / 8.0;
				var x = canto.x + 18.0;
				while x < canto.x + tam.x - 12.0:
					if sorteio.randf() < (0.85 if not cultura[0].begins_with("abobora") else 0.7):
						var p = Vector2(x + sorteio.randf_range(-3, 3), y);
						var t = qualquer(cultura) if not cultura[0].begins_with("abobora") else Cenarios.do_sitio(cultura[sorteio.randi() % 3]);
						de_pe(t, p, 0.0, sorteio.randf() < 0.5);
						ocupado.pop_back();
					x += 34.0 if not cultura[0].begins_with("abobora") else 54.0;
			#Cerca em cima e espantalho em algumas
			var topo = canto + Vector2(tam.x / 2.0, -8.0);
			cerca(topo, tam.x);
			var lado = canto + Vector2(tam.x + 26.0, tam.y * 0.5);
			if sorteio.randf() < 0.6 and eh_livre.has(solo.local_to_map(solo.to_local(lado))):
				de_pe(Cenarios.do_sitio("espantalho"), lado, 10.0);
		#Montes de feno com carroça, barris, sacos e caixotes perto
		for i in 5:
			var cel = celula_livre();
			if not area_livre(cel - Vector2i(1, 1), 3, 3): continue
			no_chao(peca("fazenda", "feno"), cel);
			var centro = pos(cel);
			for nome_peca in ["carrinho", "barris", "saco", "caixote_cenouras", "caixote_frutas", "cesta_frutas"]:
				if sorteio.randf() < 0.55:
					var p = ponto(centro, 130.0, 36.0);
					if p != null: de_pe(Cenarios.do_sitio(nome_peca), p, 14.0 if nome_peca in ["carrinho", "barris"] else 9.0, sorteio.randf() < 0.5);
		#Árvores soltas, em pares ou trios
		for i in 16:
			var centro = ponto(null, 0.0, 120.0);
			if centro == null: continue
			for j in sorteio.randi_range(1, 3):
				var p = ponto(centro, 90.0, 60.0);
				if p != null: arvore(pinheiros[sorteio.randi() % pinheiros.size()], p);
		#Miúdos: flores, capim, moitas, pedras, cogumelos e abóboras soltas
		for i in 70:
			var p = ponto(null, 0.0, 22.0);
			if p == null: continue
			if sorteio.randf() < 0.15: de_pe(Cenarios.do_sitio(["abobora_1", "abobora_2", "abobora_3", "moita_1", "moita_4", "planta_1"][sorteio.randi() % 6]), p, 0.0, sorteio.randf() < 0.5);
			else: de_pe(qualquer(["flores_1", "flores_2", "capim_1", "capim_2", "moita_1", "moita_2", "pedra_1", "pedra_2", "pedra_3", "cogumelo"]), p, 0.0, sorteio.randf() < 0.5);

	#Cerca do acampamento ao longo de uma largura, com colisão
	func cerca(centro: Vector2, largura: float):
		var x = centro.x - largura / 2.0;
		var fim = centro.x + largura / 2.0;
		while x < fim - 30.0:
			var nome_peca = "cerca_longa" if fim - x > 289.0 else ("cerca" if fim - x > 133.0 else "cerca_curta");
			var t = Cenarios.do_sitio(nome_peca);
			var s = Sprite2D.new();
			s.texture = t;
			s.position = pai.to_local(Vector2(x + t.get_width() / 2.0, centro.y));
			s.offset = Vector2(0, -t.get_height() / 2.0 + 2.0);
			pai.add_child(s);
			var corpo = StaticBody2D.new();
			corpo.collision_layer = 1;
			corpo.collision_mask = 0;
			var forma = CollisionShape2D.new();
			forma.shape = RectangleShape2D.new();
			forma.shape.size = Vector2(t.get_width() - 6.0, 12.0);
			forma.position = Vector2(0, -6.0);
			corpo.add_child(forma);
			corpo.position = s.position;
			pai.add_child(corpo);
			x += t.get_width() - 4.0;
	#endregion

	#Coelhos pelo chão livre (só enfeite: ninguém bate neles)
	func espalhar_coelhos():
		for i in Cenarios.COELHOS.get(cenario, 0):
			var p = ponto(null, 0.0, 20.0);
			if p == null: continue
			var coelho = COELHO.instantiate();
			coelho.position = p;
			mapa.add_child(coelho);
