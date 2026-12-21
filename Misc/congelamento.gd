class_name Congelamento
extends Node2D

#CONGELAMENTO num inimigo (arma de gelo) ou no player (golpes do yeti e do
#esqueleto de gelo): fica azulado, com flocos de neve em volta, e anda mais
#devagar. Um novo golpe renova o tempo em vez de somar outro congelamento.

const NOME = "Congelamento";
#Quanto da velocidade sobra congelado
const FATOR = 0.5;
const COR = Color(0.55, 0.8, 1.25);

var restante: float = 0.0;
var tempo: float = 0.0;
var sprite: CanvasItem;
var cor_original: Color = Color.WHITE;

static func aplicar(corpo: Node2D, segundos: float):
	if segundos <= 0.0 or corpo.is_queued_for_deletion(): return
	var gelo = corpo.get_node_or_null(NOME);
	if not gelo:
		gelo = Congelamento.new();
		gelo.name = NOME;
		corpo.add_child(gelo);
	gelo.restante = maxf(gelo.restante, segundos);

#Quanto da velocidade sobra (1 = livre)
static func fator(corpo: Node) -> float:
	return FATOR if corpo.has_node(NOME) else 1.0;

func _ready():
	var corpo = get_parent();
	sprite = corpo.get_node_or_null("AnimatedSprite2D");
	if not sprite:
		sprite = corpo.get_node_or_null("Sprite2D");
	if sprite:
		cor_original = sprite.self_modulate;
		sprite.self_modulate = COR;

func _physics_process(delta):
	restante -= delta;
	tempo += delta;
	queue_redraw();
	var corpo = get_parent();
	if corpo is Enemy:
		corpo.desacelerar(FATOR, 0.1);
	if restante > 0.0: return
	if sprite and is_instance_valid(sprite):
		sprite.self_modulate = cor_original;
	#Solta a lentidão na hora (a do óleo, que é outra, continua)
	if corpo is Enemy and corpo.fator_velocidade == FATOR:
		corpo.tempo_lento = 0.0;
	#Solta o nome: um golpe neste mesmo quadro cria um congelamento novo
	name = "CongelamentoAcabou";
	queue_free();

func _draw():
	#O tamanho não depende da escala de cada inimigo
	var escala = 1.0 / maxf(absf(get_parent().scale.x), 0.01);
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(escala, escala));
	var some = clampf(restante / 0.3, 0.0, 1.0);
	for k in 4:
		var a = tempo * 1.6 + TAU * k / 4.0;
		var ponto = Vector2(cos(a) * 20.0, -24.0 + sin(a * 1.3) * 14.0);
		floco(ponto, 4.0, Color(0.92, 0.98, 1.0, 0.9 * some));
	#Cristais de gelo no chão
	var gelo = Color(0.7, 0.9, 1.0, 0.75 * some);
	for x in [-12.0, -4.0, 6.0, 13.0]:
		var alto = 7.0 + absf(x) * 0.15;
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 12), Vector2(x, 12 - alto), Vector2(x + 3, 12)]), gelo);

func floco(centro: Vector2, raio: float, cor: Color):
	for k in 3:
		var d = Vector2.RIGHT.rotated(PI * k / 3.0 + tempo) * raio;
		draw_line(centro - d, centro + d, cor, 1.5);
