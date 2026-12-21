class_name Atordoado
extends Node2D

#INIMIGO ATORDOADO (cortina de fumaça): fica parado, sem atacar, com estrelas
#girando na cabeça. Some sozinho e devolve tudo como estava.
#PARALISADO (arma do trovão) é o mesmo efeito, com faíscas de raio no corpo.

const NOME = "Atordoado";

var restante: float = 0.0;
var tempo: float = 0.0;
var ataque: int = 0;
var parados: Array[Node] = [];
var eletrico: bool = false;

static func aplicar(enemy: Enemy, segundos: float, paralisia: bool = false):
	if enemy.is_queued_for_deletion(): return
	var efeito = enemy.get_node_or_null(NOME);
	if not efeito:
		efeito = Atordoado.new();
		efeito.name = NOME;
		enemy.add_child(efeito);
	efeito.restante = maxf(efeito.restante, segundos);
	efeito.eletrico = paralisia;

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
	if eletrico:
		desenhar_raios();
		return
	for k in 3:
		var a = tempo * 5.0 + TAU * k / 3.0;
		var ponto = Vector2(cos(a) * 18.0, -42.0 + sin(a) * 6.0);
		draw_circle(ponto, 4.5, Color(0.09, 0.11, 0.18));
		draw_circle(ponto, 3.0, Color(1.0, 0.85, 0.35));

#Faíscas em zigue-zague que mudam de lugar várias vezes por segundo
func desenhar_raios():
	var escala = 1.0 / maxf(absf(get_parent().scale.x), 0.01);
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(escala, escala));
	var sorte = RandomNumberGenerator.new();
	sorte.seed = int(tempo * 12.0);
	for k in 3:
		var ponto = Vector2(sorte.randf_range(-16, 16), sorte.randf_range(-40, 4));
		var linha = PackedVector2Array([ponto]);
		for passo in 3:
			ponto += Vector2(sorte.randf_range(-7, 7), sorte.randf_range(4, 9));
			linha.append(ponto);
		draw_polyline(linha, Color(0.3, 0.15, 0.55, 0.9), 4.0);
		draw_polyline(linha, Color(1.0, 0.95, 0.45), 2.0);
