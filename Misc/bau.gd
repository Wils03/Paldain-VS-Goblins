class_name Bau
extends Node2D

#BAÚ: um por fase, num ponto sorteado pelo PhaseManager. Abre quando o player
#encosta e solta um equipamento que ele ainda não tem (ou ouro, se já tem todos).

const GRUPO = "bau";
const OURO = preload("res://Misc/gold.tscn");
#Sacos de ouro quando não há mais item para sortear
const SACOS_DE_OURO = 3;

@onready var sprite: Sprite2D = $Sprite2D
@onready var area: Area2D = $Area2D

var aberto: bool = false;
var tempo: float = 0.0;

func _ready():
	add_to_group(GRUPO);
	area.body_entered.connect(on_body_entered);

func _process(delta):
	tempo += delta;
	queue_redraw();

#Brilho no chão para chamar atenção enquanto está fechado
func _draw():
	if aberto: return
	var pulso = 0.5 + 0.5 * sin(tempo * 3.0);
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1, 0.5));
	draw_circle(Vector2.ZERO, 40.0 + 6.0 * pulso, Color(1.0, 0.88, 0.35, 0.16 + 0.12 * pulso));

func on_body_entered(body: Node2D):
	if aberto or not body.is_in_group("player"): return
	abrir();

func abrir():
	aberto = true;
	Sfx.play("chest_open");
	var tween = create_tween();
	for quadro in [1, 2, 3]:
		tween.tween_interval(0.12);
		tween.tween_callback(sprite.set_frame.bind(quadro));
	tween.tween_callback(soltar_item);
	#Depois de aberto, some aos poucos
	tween.tween_interval(2.5);
	tween.tween_property(self, "modulate:a", 0.0, 0.6);
	tween.tween_callback(queue_free);

func soltar_item():
	var player = GameManager.player;
	if not player or not is_instance_valid(player): return
	var id = player.equipamentos.sortear();
	if id == "":
		soltar_ouro();
		return
	#Um pouco à frente do baú, para não ficar escondido atrás dele
	EquipamentoItem.soltar(get_parent(), id, position, position + Vector2(0, 46));

func soltar_ouro():
	for i in SACOS_DE_OURO:
		var saco = OURO.instantiate();
		SpawnUtils.marcar_no_ar(saco);
		saco.position = SpawnUtils.ajustar_drop(self, position + Vector2(40 * (i - 1), 46), position);
		get_parent().add_child(saco);
		SpawnUtils.animar_drop(saco, position, i * 0.1);
