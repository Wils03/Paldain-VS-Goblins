class_name FundoMenu
extends Control

#FUNDO DO MENU PRINCIPAL: à esquerda o acampamento com os heróis, no meio o
#riacho com a ponte e o brasão com o nome do jogo, à direita a neve com a horda.
#A arte parada é a ilustração escolhida pelo Wilson, sem os personagens
#pintados (UI/fundo_menu.png, feita por tools/preparar_fundo_menu.py); os
#heróis, as criaturas, o fogo e a neve caindo são postos aqui, com as
#animações do próprio jogo.

const BASE = Vector2(1344, 756);
#Quando a tela é mais larga que a arte (celular), ela é ampliada e corta em
#cima e embaixo: corta menos em cima, onde fica o brasão
const CORTE_EM_CIMA = 0.35;
const FUNDO = preload("res://UI/fundo_menu.png");
const FOGO = preload("res://Addons/Tiny Swords/Effects/Fire/Fire.png");
const CORVO = preload("res://Misc/corvo_mecanico.png");
#Nas folhas de 192 px os pés ficam 37 px abaixo do centro
const PES = 37.0;

#[herói, pés na arte, escala, virado para a esquerda]
const HEROIS = [
	["paladino", Vector2(420, 468), 1.1, false],
	["arqueiro", Vector2(477, 506), 1.1, false],
	["artificer", Vector2(538, 478), 1.1, false],
];
#[cena, pés na arte, escala, virado para a esquerda]
#Em perspectiva: quem está lá atrás (mais para cima) é menor
const CRIATURAS = [
	["res://Enimes/goblin_tnt.tscn", Vector2(1140, 302), 0.8, true],
	["res://Enimes/goblin_torch.tscn", Vector2(1036, 344), 0.85, true],
	#O esqueleto em (1045, 476) é da própria arte
	["res://Enimes/goblin_torch.tscn", Vector2(1030, 568), 1.1, true],
	["res://Enimes/esqueleto_gelo.tscn", Vector2(1100, 646), 1.4, true],
	["res://Enimes/yeti.tscn", Vector2(1232, 576), 1.7, true],
];
#Corvo mecânico voando perto do Artificer e fogueira (centro do fogo)
const POS_CORVO = Vector2(585, 410);
const POS_FOGUEIRA = Vector2(349, 572);
#Onde começa a neve (para os flocos caírem só desse lado)
const INICIO_NEVE = 760.0;

var mundo: Node2D;
var corvo: Sprite2D;
var fogo: Sprite2D;
var tempo: float = 0.0;

func _ready():
	set_anchors_preset(Control.PRESET_FULL_RECT);
	mouse_filter = Control.MOUSE_FILTER_IGNORE;
	clip_contents = true;
	mundo = Node2D.new();
	mundo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;
	add_child(mundo);
	var fundo = Sprite2D.new();
	fundo.texture = FUNDO;
	fundo.centered = false;
	mundo.add_child(fundo);
	var gente = Node2D.new();
	gente.y_sort_enabled = true;
	mundo.add_child(gente);
	fogo = Sprite2D.new();
	fogo.texture = FOGO;
	fogo.hframes = 7;
	fogo.scale = Vector2(0.42, 0.42);
	fogo.position = POS_FOGUEIRA - Vector2(0, 14);
	mundo.add_child(fogo);
	for heroi in HEROIS:
		var sprite = AnimatedSprite2D.new();
		sprite.sprite_frames = Personagens.quadros_parado(heroi[0]);
		sprite.play("idle");
		colocar(gente, sprite, heroi[1], heroi[2], heroi[3]);
	for criatura in CRIATURAS:
		var sprite = sprite_da_criatura(criatura[0]);
		if sprite:
			colocar(gente, sprite, criatura[1], criatura[2], criatura[3]);
	corvo = Sprite2D.new();
	corvo.texture = CORVO;
	corvo.hframes = 6;
	corvo.scale = Vector2(0.75, 0.75);
	corvo.position = POS_CORVO;
	mundo.add_child(corvo);
	mundo.add_child(neve_caindo());
	resized.connect(ajustar);
	ajustar();

#Pés no ponto pedido; um pouco de defasagem para não andarem todos juntos
func colocar(pai: Node2D, sprite: AnimatedSprite2D, pes: Vector2, escala: float, esquerda: bool):
	sprite.scale = Vector2(escala, escala);
	sprite.flip_h = esquerda;
	sprite.position = pes - Vector2(0, PES * escala);
	sprite.frame_progress = randf();
	pai.add_child(sprite);

#Só o desenho animado da criatura (os comportamentos da cena não rodam)
func sprite_da_criatura(caminho: String) -> AnimatedSprite2D:
	var cena: PackedScene = load(caminho);
	if not cena: return null
	var inimigo = cena.instantiate();
	var original: AnimatedSprite2D = inimigo.get_node_or_null("AnimatedSprite2D");
	var sprite: AnimatedSprite2D = null;
	if original:
		sprite = AnimatedSprite2D.new();
		sprite.sprite_frames = original.sprite_frames;
		for nome in ["Idle", "Run"]:
			if sprite.sprite_frames.has_animation(nome):
				sprite.play(nome);
				#Correndo parado fica mais calmo
				sprite.speed_scale = 1.0 if nome == "Idle" else 0.6;
				break
	inimigo.free();
	return sprite;

func neve_caindo() -> CPUParticles2D:
	var flocos = CPUParticles2D.new();
	flocos.amount = 70;
	flocos.lifetime = 9.0;
	flocos.preprocess = 9.0;
	flocos.position = Vector2((INICIO_NEVE + BASE.x) / 2.0 + 40.0, -10.0);
	flocos.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE;
	flocos.emission_rect_extents = Vector2((BASE.x - INICIO_NEVE) / 2.0 + 40.0, 4.0);
	flocos.direction = Vector2(-0.25, 1.0);
	flocos.spread = 12.0;
	flocos.gravity = Vector2.ZERO;
	flocos.initial_velocity_min = 45.0;
	flocos.initial_velocity_max = 80.0;
	flocos.scale_amount_min = 1.5;
	flocos.scale_amount_max = 3.0;
	flocos.color = Color(1, 1, 1, 0.85);
	return flocos;

#Cobre a tela inteira mantendo a proporção da arte (o que sobra é cortado)
func ajustar():
	if size.x <= 0.0 or size.y <= 0.0: return
	var escala = maxf(size.y / BASE.y, size.x / BASE.x);
	mundo.scale = Vector2(escala, escala);
	var sobra = size - BASE * escala;
	mundo.position = Vector2(sobra.x / 2.0, sobra.y * CORTE_EM_CIMA);

func _process(delta):
	tempo += delta;
	fogo.frame = int(tempo * 12.0) % 7;
	corvo.frame = int(tempo * 11.0) % 4;
	corvo.position = POS_CORVO + Vector2(sin(tempo * 0.9) * 10.0, sin(tempo * 1.8) * 5.0);
