class_name Atordoado
extends Node2D

#INIMIGO ATORDOADO (cortina de fumaça): fica parado, sem atacar, com estrelas
#girando na cabeça. Some sozinho e devolve tudo como estava.

const NOME = "Atordoado";

var restante: float = 0.0;
var tempo: float = 0.0;
var ataque: int = 0;
var parados: Array[Node] = [];

static func aplicar(enemy: Enemy, segundos: float):
	if enemy.is_queued_for_deletion(): return
	var efeito = enemy.get_node_or_null(NOME);
	if not efeito:
		efeito = Atordoado.new();
		efeito.name = NOME;
		enemy.add_child(efeito);
	efeito.restante = maxf(efeito.restante, segundos);

func _ready():
	var enemy: Enemy = get_parent();
	ataque = enemy.attack_enemy;
	enemy.attack_enemy = 0;
	enemy.velocity = Vector2.ZERO;
	#Só os comportamentos param: o corpo continua levando golpes
	for filho in enemy.get_children():
		if not filho is CanvasItem and filho.process_mode == Node.PROCESS_MODE_INHERIT:
			filho.process_mode = Node.PROCESS_MODE_DISABLED;
			parados.append(filho);
	enemy.get_node("AnimatedSprite2D").speed_scale = 0.0;

func _physics_process(delta):
	restante -= delta;
	tempo += delta;
	queue_redraw();
	if restante > 0.0: return
	var enemy: Enemy = get_parent();
	enemy.attack_enemy = ataque;
	for filho in parados:
		filho.process_mode = Node.PROCESS_MODE_INHERIT;
	enemy.get_node("AnimatedSprite2D").speed_scale = 1.0;
	name = "AtordoadoAcabou";
	queue_free();

func _draw():
	for k in 3:
		var a = tempo * 5.0 + TAU * k / 3.0;
		var ponto = Vector2(cos(a) * 18.0, -42.0 + sin(a) * 6.0);
		draw_circle(ponto, 4.5, Color(0.09, 0.11, 0.18));
		draw_circle(ponto, 3.0, Color(1.0, 0.85, 0.35));
