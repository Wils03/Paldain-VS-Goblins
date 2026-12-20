class_name Personagens
extends RefCounted

#FICHAS DOS PERSONAGENS jogáveis. Para criar outro, adicione um id em ORDEM e
#uma ficha em DEFINICOES: a tela de seleção, o player e a loja leem daqui.
#
#Os atributos são multiplicadores dos valores base do Player (Inspector do
#main.tscn). O paladino usa tudo em 1.0, ou seja, os valores base.
#
#ROLAGEM: "folha_rolagem" é uma folha à parte (6 quadros: de lado, de frente, de
#costas). Sem ela, as cambalhotas vêm da folha principal (Artificer).
#
#PASSIVA: "passiva" e "passiva_texto" são o que o jogador lê; o efeito vem de
# protecao ............ parte do dano recebido que é evitada
# bonus_ataque ........ aumento do dano de ataque
# bonus_consumiveis ... quanto a carne e a poção rendem a mais
# desconto_loja ....... redução no preço dos upgrades

const PALADINO = "paladino";
const ARQUEIRO = "arqueiro";
const ARTIFICER = "artificer";
const ORDEM = [PALADINO, ARQUEIRO, ARTIFICER];

const DEFINICOES = {
	PALADINO: {
		"nome": "Paladino",
		"descricao": "Luta de perto e acerta vários inimigos a cada golpe.",
		"passiva": "Armadura", "passiva_texto": "recebe 15% menos dano",
		"textura": "res://Addons/Tiny Swords/Factions/Knights/Troops/Warrior/Yellow/Warrior_Yellow.png",
		"hframes": 6, "vframes": 8,
		"ataque": "espada",
		"vida": 1.0, "dano": 1.0, "velocidade": 1.0, "dano_especial": 1.0,
		"recarga_especial": 1.0, "lentidao_atacando": 0.25,
		#Parte do dano evitada pela armadura, e multiplicador da recarga da esquiva
		"protecao": 0.15, "recarga_esquiva": 1.0,
		"especial": "Ritual sagrado", "especial_texto": "dano em volta por 5 s",
		"habilidade": "Anjos dourados", "habilidade_texto": "três lutam ao seu lado por 10 s",
		"habilidade_curta": "Anjos", "recarga_habilidade": 25.0, "icone_habilidade": "res://UI/icons/anjo.png",
		"folha_rolagem": "res://Player/rolagem_paladino.png",
		"especial_curto": "Ritual", "nome_dano_especial": "Dano do ritual",
		"nome_dano": "Dano de ataque",
		"icone_ataque": "res://Addons/Tiny Swords/UI/Icons Loja/sword.png",
		"icone_especial": "res://UI/icons/magic_star.png",
		#Barras da tela de seleção (1 a 5)
		"barras": {"Vida": 5, "Dano": 3, "Alcance": 1, "Velocidade": 3},
		#Pontos do corpo no quadro de 192 px ligados aos cartões da loja: especial, ataque, vida, velocidade
		"pontos_loja": [Vector2(92, 56), Vector2(134, 80), Vector2(100, 118), Vector2(104, 134)],
	},
	ARQUEIRO: {
		"nome": "Arqueiro",
		"descricao": "Ataca de longe e é mais rápido, mas aguenta menos dano.",
		"passiva": "Olho de águia", "passiva_texto": "flechas causam 10% mais dano",
		"bonus_ataque": 0.1,
		"textura": "res://Addons/Tiny Swords/Factions/Knights/Troops/Archer/Yellow/Archer_Yellow.png",
		"hframes": 8, "vframes": 7,
		"ataque": "arco",
		"vida": 0.7, "dano": 0.7, "velocidade": 1.08, "dano_especial": 0.7,
		#Atirando, anda quase na velocidade de um goblin: fugir atirando já não é de graça
		"recarga_especial": 1.0, "lentidao_atacando": 0.34,
		"protecao": 0.0, "recarga_esquiva": 1.5,
		"especial": "Chuva de flechas", "especial_texto": "dano na área por 3 s",
		"habilidade": "Cortina de fumaça", "habilidade_texto": "atordoa os inimigos em volta",
		"habilidade_curta": "Fumaça", "recarga_habilidade": 18.0, "icone_habilidade": "res://UI/icons/fumaca.png",
		"folha_rolagem": "res://Player/rolagem_arqueiro.png",
		"especial_curto": "Chuva", "nome_dano_especial": "Dano da chuva",
		"nome_dano": "Dano da flecha",
		"icone_ataque": "res://UI/icons/arco.png",
		"icone_especial": "res://UI/icons/chuva_flechas.png",
		"barras": {"Vida": 3, "Dano": 2, "Alcance": 5, "Velocidade": 4},
		"pontos_loja": [Vector2(97, 80), Vector2(122, 96), Vector2(97, 115), Vector2(110, 126)],
	},
	ARTIFICER: {
		"nome": "Artificer",
		"descricao": "Adaga rápida e um corvo mecânico que ataca sozinho.",
		"passiva": "Engenhoso", "passiva_texto": "carne e poção +30%, upgrades 5% mais baratos",
		"bonus_consumiveis": 0.3, "desconto_loja": 0.05,
		#Arte própria, desenhada por tools/gerar_artificer.py
		"textura": "res://Player/artificer.png",
		"hframes": 6, "vframes": 8,
		"ataque": "adaga", "tempo_golpe": 0.42,
		"companheiro": "res://Misc/corvo_mecanico.tscn",
		"vida": 0.85, "dano": 0.65, "velocidade": 1.04, "dano_especial": 0.9,
		"recarga_especial": 1.0, "lentidao_atacando": 0.35,
		"protecao": 0.05, "recarga_esquiva": 1.1,
		"especial": "Robozinhos", "especial_texto": "dois atiram por 12 s",
		"habilidade": "Óleo inflamável", "habilidade_texto": "poça que deixa lento e pega fogo",
		"habilidade_curta": "Óleo", "recarga_habilidade": 16.0, "icone_habilidade": "res://UI/icons/oleo.png",
		"especial_curto": "Robôs", "nome_dano_especial": "Dano dos robôs",
		"nome_dano": "Dano de ataque",
		"icone_ataque": "res://UI/icons/adaga.png",
		"icone_especial": "res://UI/icons/robozinho.png",
		"barras": {"Vida": 4, "Dano": 3, "Alcance": 3, "Velocidade": 3},
		"pontos_loja": [Vector2(104, 76), Vector2(113, 110), Vector2(96, 108), Vector2(102, 124)],
	},
};

static func ficha(id: String) -> Dictionary:
	return DEFINICOES.get(id, DEFINICOES[PALADINO]);

#Tamanho de um quadro das folhas de sprite do Tiny Swords
const QUADRO = 192;

#Animação "parado" (primeira linha da folha, 6 quadros) para os menus
static func quadros_parado(id: String) -> SpriteFrames:
	var frames = SpriteFrames.new();
	frames.add_animation("idle");
	frames.set_animation_speed("idle", 8.0);
	var textura = load(ficha(id).textura);
	for i in 6:
		var quadro = AtlasTexture.new();
		quadro.atlas = textura;
		quadro.region = Rect2(i * QUADRO, 0, QUADRO, QUADRO);
		frames.add_frame("idle", quadro);
	return frames;

#ANIMAÇÕES DO ARQUEIRO para o AnimationPlayer do player. Linhas da folha:
#0 parado, 1 correndo, 2 tiro para cima, 3 diagonal de cima, 4 lado,
#5 diagonal de baixo, 6 baixo. Cada tiro tem 8 quadros e a flecha sai no 7º.
const QUADRO_TIRO_INICIAL = 2;
const QUADRO_FLECHA_SAI = 6;
const TEMPO_QUADRO_TIRO = 0.1;

static func animacoes_do_arqueiro() -> AnimationLibrary:
	var biblioteca = AnimationLibrary.new();
	biblioteca.add_animation("Idle", animacao(0, 0, 5, 0.15, true));
	biblioteca.add_animation("Run", animacao(1, 0, 5, 0.1, true));
	var tiros = {"Attack_up": 2, "Attack_diag_up": 3, "Attack_side": 4, "Attack_diag_down": 5, "Attack_down": 6};
	for nome in tiros:
		#Pula os primeiros quadros (pegar a flecha) para o tiro responder rápido
		var tiro = animacao(tiros[nome], QUADRO_TIRO_INICIAL, 7, TEMPO_QUADRO_TIRO, false);
		var metodo = tiro.add_track(Animation.TYPE_METHOD);
		tiro.track_set_path(metodo, NodePath("."));
		var quando = (QUADRO_FLECHA_SAI - QUADRO_TIRO_INICIAL) * TEMPO_QUADRO_TIRO;
		tiro.track_insert_key(metodo, quando, {"method": &"disparar_flecha", "args": []});
		biblioteca.add_animation(nome, tiro);
	return biblioteca;

#ANIMAÇÕES DO ARTIFICER. Linhas da folha: 0 parado, 1 correndo, 2 golpe de lado,
#3 golpe para baixo, 4 golpe para cima, 5 rola de lado, 6 rola para baixo
#(de frente), 7 rola para cima (de costas). Seis quadros cada.
const TEMPO_ROLAGEM = 0.28;

static func animacoes_do_artificer() -> AnimationLibrary:
	var biblioteca = AnimationLibrary.new();
	biblioteca.add_animation("Idle", animacao(0, 0, 5, 0.15, true));
	biblioteca.add_animation("Run", animacao(1, 0, 5, 0.09, true));
	var tempo = DEFINICOES[ARTIFICER].tempo_golpe / 6.0;
	var golpes = {"Attack_side_": 2, "Attack_down_": 3, "Attack_up_": 4};
	for nome in golpes:
		var golpe = animacao(golpes[nome], 0, 5, tempo, false);
		var metodo = golpe.add_track(Animation.TYPE_METHOD);
		golpe.track_set_path(metodo, NodePath("."));
		#Fere no quadro em que o rastro azul se abre
		golpe.track_insert_key(metodo, tempo * 2.5, {"method": &"deal_damage_to_enemies", "args": []});
		#O golpe de espada sorteia entre duas versões de cada pose
		biblioteca.add_animation(nome + "1", golpe);
		biblioteca.add_animation(nome + "2", golpe);
	var rolagens = {"Dodge_side": 5, "Dodge_down": 6, "Dodge_up": 7};
	for nome in rolagens:
		biblioteca.add_animation(nome, animacao(rolagens[nome], 0, 5, TEMPO_ROLAGEM / 6.0, false));
	return biblioteca;

static func animacao(linha: int, primeiro: int, ultimo: int, tempo: float, repete: bool) -> Animation:
	var anim = Animation.new();
	var faixa = anim.add_track(Animation.TYPE_VALUE);
	anim.track_set_path(faixa, NodePath("Sprite2D:frame_coords"));
	anim.value_track_set_update_mode(faixa, Animation.UPDATE_DISCRETE);
	for coluna in range(primeiro, ultimo + 1):
		anim.track_insert_key(faixa, (coluna - primeiro) * tempo, Vector2i(coluna, linha));
	anim.length = (ultimo - primeiro + 1) * tempo;
	anim.loop_mode = Animation.LOOP_LINEAR if repete else Animation.LOOP_NONE;
	return anim;
