class_name GameOverUI
extends CanvasLayer

const MENU_SCENE = "res://UI/main_menu.tscn";

#Sementes guardadas: perde as da fase em que morreu (na última vida, fica a metade)
var resultado: Dictionary = {};

@onready var time_label: Label = %TimeLabel
@onready var monster_label: Label = %MonsterLabel
@onready var retry_button: Button = %RetryButton
@onready var menu_button: Button = %MenuButton

# Called when the node enters the scene tree for the first time.
func _ready():
	time_label.text = GameManager.time_elapsed_string;
	monster_label.text = str(GameManager.monsters_defeated_counter);
	var vidas_antes = Progresso.vidas;
	resultado = Progresso.morrer(GameManager.fase_atual);
	var grade = monster_label.get_parent();
	var titulo = Label.new();
	titulo.text = "Sementes:";
	titulo.theme_type_variation = grade.get_child(0).theme_type_variation;
	var valor = Label.new();
	valor.text = Progresso.texto_do_resultado(resultado);
	var titulo_vidas = Label.new();
	titulo_vidas.text = "Vidas:";
	titulo_vidas.theme_type_variation = titulo.theme_type_variation;
	var valor_vidas = Label.new();
	if vidas_antes > 1:
		valor_vidas.text = "%d de %d (volta na fase %d)" % [Progresso.vidas, Progresso.VIDAS, Progresso.fase_inicial];
	else:
		valor_vidas.text = "acabaram (volta na fase 1)";
	for label in [titulo, valor, titulo_vidas, valor_vidas]:
		label.add_theme_font_size_override("font_size", 18);
		grade.add_child(label);
	retry_button.text = "Acampamento";
	retry_button.pressed.connect(restart_game);
	menu_button.pressed.connect(go_to_menu);
	retry_button.grab_focus();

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
