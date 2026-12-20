extends Control

#SELEÇÃO DE PERSONAGEM: aberta pelo botão "Jogar" do menu principal.
#Cria um cartão para cada personagem de Player/personagens.gd.

const GAME_SCENE = "res://main.tscn";
const MENU_SCENE = "res://UI/main_menu.tscn";

@export var card_scene: PackedScene;

@onready var cards: HBoxContainer = %Cards
@onready var back_button: Button = %BackButton

func _ready():
	back_button.pressed.connect(voltar);
	back_button.mouse_entered.connect(Sfx.play.bind("ui_click", -10.0));
	for id in Personagens.ORDEM:
		var card: CharacterCard = card_scene.instantiate();
		cards.add_child(card);
		card.preencher(id);
		card.escolhido.connect(escolher);
		#Começa no último personagem usado
		if id == Settings.personagem:
			card.botao.grab_focus();

func escolher(id: String):
	Sfx.play("ui_confirm");
	Settings.personagem = id;
	Settings.save_settings();
	#Zera tempo, ouro e abates antes de começar
	GameManager.reset();
	get_tree().change_scene_to_file(GAME_SCENE);

func voltar():
	Sfx.play("ui_click");
	get_tree().change_scene_to_file(MENU_SCENE);

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled();
		voltar();

#CELULAR: botão "voltar" do Android
func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		voltar();
