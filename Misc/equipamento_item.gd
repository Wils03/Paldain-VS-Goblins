class_name EquipamentoItem
extends Node2D

#EQUIPAMENTO NO CHÃO: ao pegar, o player equipa. Se já usa outro do mesmo tipo,
#a tela da mochila pergunta se troca ou guarda.

const GRUPO = "equipamento_no_chao";

@onready var sprite: Sprite2D = $Sprite2D
@onready var area: Area2D = $Area2D

var id: String = "espada_flamejante";
var tempo: float = 0.0;
var sprite_y: float;
var flutuando: bool = false;
var pego: bool = false;

#Cria o item e faz ele saltar de um ponto até o outro
static func soltar(mundo: Node2D, id_item: String, de: Vector2, para: Vector2):
	var item = load("res://Misc/equipamento_item.tscn").instantiate();
	item.id = id_item;
	SpawnUtils.marcar_no_ar(item);
	item.position = SpawnUtils.ajustar_drop(mundo, para, de);
	mundo.add_child(item);
	SpawnUtils.animar_drop(item, de);

func _ready():
	add_to_group(GRUPO);
	sprite.texture = Equipamentos.icone(id);
	sprite_y = sprite.position.y;
	area.body_entered.connect(on_body_entered);
	if not has_meta(SpawnUtils.DROP_IN_AIR):
		flutuando = true;

func _process(delta):
	if not flutuando: return
	tempo += delta;
	sprite.position.y = sprite_y + sin(tempo * 3.0) * 3.0;

#Chamado pela animação de drop ao tocar o chão
func animar_pouso():
	SpawnUtils.quicar_sprite(sprite, sprite_y, func(): flutuando = true);

func on_body_entered(body: Node2D):
	#Ainda voando (animação de drop): não pode ser coletado
	if pego or has_meta(SpawnUtils.DROP_IN_AIR): return
	if not body.is_in_group("player"): return
	pego = true;
	#Adiado: o item antigo não pode nascer no meio do passo de física
	pegar.call_deferred(body);

func pegar(player):
	#A fase pode ter acabado neste mesmo quadro
	if not is_instance_valid(player) or is_queued_for_deletion(): return
	queue_free();
	if player.equipamentos.equipado(Equipamentos.DEFINICOES[id].tipo) != "":
		get_tree().call_group(MochilaUi.GRUPO, "perguntar", id);
		return
	player.equipamentos.equipar(id);
	Sfx.play("item_equip");
	get_tree().call_group("avisos", "avisar", Equipamentos.nome(id), Equipamentos.DEFINICOES[id].efeito, Equipamentos.icone(id));
