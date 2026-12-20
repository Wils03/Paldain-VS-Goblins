extends Control

#Espaços dos equipamentos (arma, anel, acessório) e o botão da mochila.
#Usado na tela de jogo e na loja. Clicar em qualquer um abre a mochila.

const GRUPO = "equip_slots";
const ICONE_MOCHILA = preload("res://UI/icons/mochila.png");

@export var tamanho: float = 42.0;
@export var espaco: float = 5.0;

var equipamentos: Equipamentos;

func _ready():
	add_to_group(GRUPO);
	size = Vector2(4 * tamanho + 3 * espaco, tamanho);

func _process(_delta):
	if equipamentos: return
	var player = GameManager.player;
	if player and is_instance_valid(player):
		equipamentos = player.equipamentos;
		equipamentos.mudou.connect(queue_redraw);
		queue_redraw();

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event();
		get_tree().call_group(MochilaUi.GRUPO, "abrir");

func desenhar_caixa(i: int) -> Rect2:
	var caixa = Rect2(i * (tamanho + espaco), 0, tamanho, tamanho);
	draw_rect(caixa, Color(0.18, 0.118, 0.07, 0.75));
	draw_rect(caixa, Color(0.65, 0.5, 0.3, 0.9), false, 2.0);
	return caixa;

func _draw():
	var ligado = is_instance_valid(equipamentos);
	for i in Equipamentos.TIPOS.size():
		var caixa = desenhar_caixa(i);
		var id = equipamentos.equipado(Equipamentos.TIPOS[i]) if ligado else "";
		if id != "":
			draw_texture_rect(Equipamentos.icone(id), caixa.grow(-3), false);
	var bolsa = desenhar_caixa(Equipamentos.TIPOS.size());
	draw_texture_rect(ICONE_MOCHILA, bolsa.grow(-3), false);
	#Quantos itens estão guardados
	var guardados = equipamentos.mochila.size() if ligado else 0;
	if guardados > 0:
		var fonte = ThemeDB.fallback_font;
		var ponto = bolsa.end - Vector2(14, 4);
		draw_string_outline(fonte, ponto, str(guardados), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.1, 0.07, 0.05));
		draw_string(fonte, ponto, str(guardados), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.84, 0.31));
