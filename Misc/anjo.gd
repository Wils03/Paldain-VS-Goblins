class_name Anjo
extends CorvoMecanico

#ANJO DOURADO: habilidade do paladino. Três deles rodeiam o player por um tempo
#e mergulham nos inimigos como o corvo, com o dano vindo do ritual.

@export var duracao: float = 10.0;

const TEMPO_SURGIR = 0.35;

var damage_amout: float = 20.0;

func _ready():
	#Removido pelo PhaseManager no fim da fase
	add_to_group("projeteis");
	modulate.a = 0.0;

func _physics_process(delta):
	super(delta);
	var resta = duracao - tempo;
	modulate.a = clampf(minf(tempo, resta) / TEMPO_SURGIR, 0.0, 1.0);
	queue_redraw();
	if resta <= 0.0:
		queue_free();

func ferir(_player: Player):
	alvo.damage(maxi(roundi(damage_amout * fracao_do_dano * randf_range(0.7, 1.0)), 1));
	Sfx.play("angel_hit", -8.0);

#Brilho em volta
func _draw():
	var pulso = 0.5 + 0.5 * sin(tempo * 6.0);
	draw_circle(Vector2.ZERO, 17.0 + 2.0 * pulso, Color(1.0, 0.88, 0.45, 0.18));
	draw_circle(Vector2.ZERO, 11.0, Color(1.0, 0.95, 0.7, 0.2));
