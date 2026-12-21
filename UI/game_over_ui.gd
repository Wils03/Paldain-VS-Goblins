class_name GameOverUI
extends CanvasLayer

const MENU_SCENE = "res://UI/main_menu.tscn";
const COR_TITULO = Color(0.35, 0.2, 0.08);
const COR_VALOR = Color(0.13, 0.08, 0.04);

#Sementes guardadas: perde as da fase em que morreu (na última vida, perde todas
#e o acampamento recomeça do zero)
var resultado: Dictionary = {};

@onready var grade: GridContainer = %Resultado
@onready var retry_button: Button = %RetryButton
@onready var menu_button: Button = %MenuButton

func _ready():
	var vidas_antes = Progresso.vidas;
	#O que estava na bolsa e se perde com a morte
	var ouro_perdido = GameManager.gold_counter;
	var itens_perdidos = 0;
	var player = GameManager.player;
	if player and is_instance_valid(player):
		itens_perdidos = player.equipamentos.equipados.size() + player.equipamentos.mochila.size();
	resultado = Progresso.morrer(GameManager.fase_atual);
	var vidas = "%d de %d (volta na fase %d)" % [Progresso.vidas, Progresso.VIDAS, Progresso.fase_inicial] \
		if vidas_antes > 1 else "acabaram (recomeça do zero, na fase 1)";
	#Uma linha por informação, todas no mesmo estilo
	linha("Tempo sobrevivido:", GameManager.time_elapsed_string);
	linha("Monstros derrotados:", str(GameManager.monsters_defeated_counter));
	linha("Sementes:", Progresso.texto_do_resultado(resultado));
	linha("Vidas:", vidas);
	if ouro_perdido > 0 or itens_perdidos > 0:
		var itens = "" if itens_perdidos == 0 else (" e 1 equipamento" if itens_perdidos == 1 else " e %d equipamentos" % itens_perdidos);
		linha("Perdeu:", "%d de ouro%s" % [ouro_perdido, itens]);
	retry_button.pressed.connect(restart_game);
	menu_button.pressed.connect(go_to_menu);
	retry_button.grab_focus();

func linha(titulo: String, valor: String):
	grade.add_child(rotulo(titulo, COR_TITULO, HORIZONTAL_ALIGNMENT_RIGHT));
	grade.add_child(rotulo(valor, COR_VALOR, HORIZONTAL_ALIGNMENT_LEFT));

func rotulo(texto: String, cor: Color, alinhamento: HorizontalAlignment) -> Label:
	var label = Label.new();
	label.text = texto;
	label.horizontal_alignment = alinhamento;
	label.add_theme_font_size_override("font_size", 22);
	label.add_theme_color_override("font_color", cor);
	return label;

#VOLTAR AO ACAMPAMENTO (as sementes já foram guardadas no _ready)
func restart_game():
	Sfx.play("ui_confirm");
	GameManager.reset();
	get_tree().change_scene_to_file(Acampamento.CENA);

#VOLTAR AO MENU PRINCIPAL
func go_to_menu():
	Sfx.play("ui_click");
	GameManager.reset();
	get_tree().change_scene_to_file(MENU_SCENE);
