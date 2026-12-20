class_name Oleo
extends Node2D

#ÓLEO INFLAMÁVEL: habilidade do Artificer. O frasco voa até o lugar escolhido,
#a poça deixa os inimigos lentos e, logo depois, pega fogo e queima quem pisa.

@export var raio: float = 95.0;
@export var voo: float = 0.35;
#Segundos de poça antes de acender, e depois em chamas
@export var tempo_oleo: float = 1.3;
@export var tempo_fogo: float = 4.5;
#Velocidade dos inimigos dentro da poça
@export_range(0.1, 1.0) var lentidao: float = 0.5;
#Dano por segundo do fogo, em fração do dano do especial
@export var fracao_do_dano: float = 0.45;

const ACHATADO = 0.7;
const PE_DO_INIMIGO = Vector2(0, 17);
const FRASCO = preload("res://Misc/frasco_oleo.png");
const FOGO = preload("res://Addons/Tiny Swords/Effects/Fire/Fire.png");
const QUADROS_FOGO = 7;
#Ao cair, o nó sobe bem acima da poça: na ordem de desenho por altura (y-sort),
#a poça fica atrás de casas, inimigos e do player, que pisam nela
const RECUO_DESENHO = 4000.0;
var recuo: float = 0.0;

var damage_amout: float = 18.0;
#De onde o frasco sai, em relação à poça
var origem: Vector2 = Vector2.ZERO;
var tempo: float = 0.0;
var aceso: bool = false;
var manchas: Array = [];
var chamas: Array = [];

func _ready():
	add_to_group("projeteis");
	for i in 9:
		manchas.append({"pos": Vector2.from_angle(TAU * i / 9.0) * raio * 0.62, "raio": raio * randf_range(0.3, 0.4)});
	for i in 11:
		chamas.append({"pos": Vector2.from_angle(TAU * i / 11.0 * 3.0) * sqrt((i + 0.5) / 11.0) * raio * 0.85 * Vector2(1, ACHATADO), "fase": randf() * QUADROS_FOGO});
	chamas.sort_custom(func(a, b): return a.pos.y < b.pos.y);

func _physics_process(delta):
	var caiu = tempo >= voo;
	tempo += delta;
	queue_redraw();
	if tempo < voo: return
	if not caiu:
		Sfx.play("oil_splash");
		recuo = RECUO_DESENHO;
		position.y -= recuo;
	if not aceso and tempo >= voo + tempo_oleo:
		aceso = true;
		Sfx.play("oil_ignite");
	if tempo >= voo + tempo_oleo + tempo_fogo:
		queue_free();
		return
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var offset = (enemy.global_position + PE_DO_INIMIGO - centro()) / Vector2(1, ACHATADO);
		if offset.length() > raio: continue
		enemy.desacelerar(lentidao, 0.2);
		if aceso:
			Queimadura.aplicar(enemy, damage_amout * fracao_do_dano);

#Centro da poça no mapa
func centro() -> Vector2:
	return global_position + Vector2(0, recuo);

func _draw():
	if tempo < voo:
		var t = tempo / voo;
		draw_set_transform(origem.lerp(Vector2.ZERO, t) + Vector2(0, -sin(t * PI) * 60.0), t * TAU);
		draw_texture(FRASCO, -FRASCO.get_size() / 2.0);
		return
	var abre = clampf((tempo - voo) / 0.15, 0.0, 1.0);
	var some = clampf((voo + tempo_oleo + tempo_fogo - tempo) / 0.6, 0.0, 1.0);
	draw_set_transform(Vector2(0, recuo), 0.0, Vector2(1, ACHATADO) * maxf(abre, 0.01));
	for borda in [4.0, 0.0]:
		var cor = Color(0.09, 0.11, 0.18) if borda > 0.0 else (Color(0.42, 0.2, 0.12) if aceso else Color(0.24, 0.17, 0.2));
		#Só some no fim: meio transparente, as manchas sobrepostas apareceriam
		if some < 1.0: cor.a = some * 0.5;
		draw_circle(Vector2.ZERO, raio * 0.75 + borda, cor);
		for m in manchas: draw_circle(m.pos, m.raio + borda, cor);
	if not aceso:
		draw_arc(Vector2(-raio * 0.25, -raio * 0.2), raio * 0.3, PI, PI * 1.6, 12, Color(0.6, 0.55, 0.65, 0.7), 4.0);
		return
	draw_set_transform(Vector2(0, recuo));
	for c in chamas:
		var quadro = int(tempo * 12.0 + c.fase) % QUADROS_FOGO;
		draw_texture_rect_region(FOGO, Rect2(c.pos + Vector2(-32, -44), Vector2(64, 64)), Rect2(quadro * 128, 0, 128, 128), Color(1, 1, 1, 0.95 * some));
