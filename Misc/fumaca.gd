class_name Fumaca
extends Node2D

#CORTINA DE FUMAÇA: habilidade do arqueiro. Abre onde ele está e atordoa, uma
#vez cada, os inimigos que estiverem ou entrarem nela (menos os chefes).

@export var raio: float = 135.0;
@export var duracao: float = 4.0;
@export var tempo_atordoado: float = 2.5;

const ACHATADO = 0.75;
const PE_DO_INIMIGO = Vector2(0, 17);
const TEMPO_ABRIR = 0.25;
const TEMPO_SUMIR = 0.9;
const TONS = [Color(0.49, 0.52, 0.6), Color(0.69, 0.72, 0.78), Color(0.87, 0.89, 0.92)];

var tempo: float = 0.0;
var ja_atordoados: Dictionary = {};
var nuvens: Array = [];

func _ready():
	add_to_group("projeteis");
	z_index = 3;
	for tom in TONS.size():
		for i in 12:
			nuvens.append({"pos": Vector2.from_angle(TAU * (i + randf()) / 12.0) * sqrt(randf()) * raio * 0.85 * Vector2(1, ACHATADO) + Vector2(0, -8.0 * tom),
				"raio": randf_range(26.0, 40.0) - tom * 6.0, "fase": randf() * TAU, "tom": tom});

func _physics_process(delta):
	tempo += delta;
	queue_redraw();
	if tempo >= duracao:
		queue_free();
		return
	if tempo > duracao - TEMPO_SUMIR: return
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if ja_atordoados.has(enemy.get_instance_id()): continue
		var offset = (enemy.global_position + PE_DO_INIMIGO - global_position) / Vector2(1, ACHATADO);
		if offset.length() > raio: continue
		ja_atordoados[enemy.get_instance_id()] = true;
		enemy.atordoar(tempo_atordoado);

func _draw():
	var abre = clampf(tempo / TEMPO_ABRIR, 0.0, 1.0);
	var some = clampf((duracao - tempo) / TEMPO_SUMIR, 0.0, 1.0);
	#Transparente o bastante para ver os inimigos dentro dela
	for n in nuvens:
		var cor: Color = TONS[n.tom];
		cor.a = 0.26 * some;
		var flutua = Vector2(sin(tempo * 1.3 + n.fase) * 7.0, cos(tempo * 1.1 + n.fase) * 4.0);
		draw_circle((n.pos + flutua) * abre, n.raio * (0.5 + 0.5 * abre) * (1.0 + 0.2 * (1.0 - some)), cor);
