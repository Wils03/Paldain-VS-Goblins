class_name Cenarios

#Cenários da expedição: o mapa é o mesmo, mas as folhas do Tiny Swords trocam pelas
#do cenário (mesma grade e mesmo tamanho; tools/recortar_cenarios.py gera as imagens)
const LISTA = ["campos", "neve", "fazenda"];
const NOMES = {"campos": "Campos", "neve": "Neve", "fazenda": "Fazenda"};
const DESCRICOES = {
	"campos": "Grama e areia: a terra dos goblins de sempre.",
	"neve": "Neve, gelo e cabanas cobertas de neve.",
	"fazenda": "Pasto verde, abóboras e coelhos.",
};
const PASTA = "res://Cenarios/%s/";
const COELHO = preload("res://Misc/coelho.tscn");
const COELHOS = {"neve": 6, "fazenda": 8};

#Folha original -> nome da folha do cenário (só troca se o cenário tiver a dele)
const TROCAS = {
	"res://Addons/Tiny Swords/Terrain/Ground/Tilemap_Flat.png": "flat",
	"res://Addons/Tiny Swords/Terrain/Ground/Tilemap_Elevation.png": "elevation",
	"res://Addons/Tiny Swords/Terrain/Water/Water.png": "water",
};

static func nome(cenario: String) -> String:
	return NOMES.get(cenario, NOMES["campos"]);

static func textura(cenario: String, arquivo: String) -> Texture2D:
	var caminho = (PASTA % cenario) + arquivo + ".png";
	return load(caminho) if ResourceLoader.exists(caminho) else null;

static func aplicar(mapa: Node, cenario: String):
	if cenario == "campos" or not cenario in LISTA: return
	for tm in mapa.find_children("*", "TileMap", true, false):
		trocar_folhas(tm, cenario);
	var arvores = PackedStringArray();
	var lugares: Array[Vector2] = [];
	for n in mapa.find_children("*", "", true, false):
		match n.scene_file_path:
			"res://Misc/tree.tscn": trocar_arvore(n, cenario); lugares.append(n.global_position);
			"res://Misc/goblin_house.tscn": trocar_casa_goblin(n, cenario);
			"res://Misc/casa.tscn":
				var t = textura(cenario, "casa");
				if t: n.texture = t;
	espalhar_coelhos(mapa, cenario, lugares);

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

#Cada árvore pega uma das variações pela posição (sempre a mesma no mesmo lugar)
static func trocar_arvore(arvore: Node, cenario: String):
	var variacoes = [];
	for i in range(1, 17):
		var t = textura(cenario, "arvore_%d" % i);
		if t == null: break
		variacoes.append(t);
	var sprite = arvore.get_node_or_null("Sprite2D");
	if variacoes.is_empty() or sprite == null: return
	var p = arvore.global_position;
	sprite.texture = variacoes[absi(int(p.x * 7 + p.y * 13)) % variacoes.size()];
	sprite.region_rect = Rect2(0, 0, 192, 192);

static func trocar_casa_goblin(casa: Node, cenario: String):
	var inteira = textura(cenario, "goblin_house");
	var destruida = textura(cenario, "goblin_house_destruida");
	if inteira:
		var estava_destruida = casa.texture == casa.destroyed_texture;
		casa.intact_texture = inteira;
		if destruida: casa.destroyed_texture = destruida;
		casa.texture = casa.destroyed_texture if estava_destruida else inteira;

#Coelhos andando entre as árvores (só enfeite: ninguém bate neles)
static func espalhar_coelhos(mapa: Node, cenario: String, lugares: Array[Vector2]):
	if lugares.is_empty(): return
	var sorteio = RandomNumberGenerator.new();
	sorteio.seed = hash(cenario);
	for i in COELHOS.get(cenario, 0):
		var coelho = COELHO.instantiate();
		coelho.position = lugares[sorteio.randi() % lugares.size()] + Vector2(sorteio.randf_range(-50, 50), sorteio.randf_range(30, 60));
		mapa.add_child(coelho);
