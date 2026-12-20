class_name Semente
extends Node2D

#SACO DE SEMENTES no chão: cai dos goblins (raro) e do chefe. Ao pegar, a
#semente vai para a expedição; ela só é guardada de vez ao voltar ao acampamento.

const GRUPO = "sementes_no_chao";

@onready var area: Area2D = $Area2D

var id: String = "";
var tempo: float = 0.0;
var sprite: Sprite2D;

#Cria um saco e faz ele saltar de um ponto até o outro
static func soltar(mundo: Node2D, de: Vector2, para: Vector2, id_semente: String = ""):
	var item = load("res://Misc/semente.tscn").instantiate();
	item.id = id_semente;
	SpawnUtils.marcar_no_ar(item);
	item.position = SpawnUtils.ajustar_drop(mundo, para, de);
	mundo.add_child(item);
	SpawnUtils.animar_drop(item, de);

func _ready():
	add_to_group(GRUPO);
	if id == "":
		id = Progresso.sortear_semente();
	sprite = Sprite2D.new();
	sprite.texture = Progresso.icone("semente_" + id);
	sprite.offset = Vector2(0, -14);
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;
	add_child(sprite);
	area.body_entered.connect(on_body_entered);

func _process(delta):
	tempo += delta;
	sprite.position.y = sin(tempo * 3.0) * 2.0;

func on_body_entered(body: Node2D):
	#Ainda voando (animação de drop): não pode ser coletado
	if has_meta(SpawnUtils.DROP_IN_AIR): return
	if body.is_in_group("player"):
		recolher();

func recolher():
	if is_queued_for_deletion(): return
	Progresso.pegar_semente(id);
	Sfx.play("seed_pickup");
	get_tree().call_group("avisos", "avisar", "Semente de " + Progresso.SEMENTES[id].nome.to_lower(), "Plante na horta do acampamento", Progresso.icone("semente_" + id));
	queue_free();
