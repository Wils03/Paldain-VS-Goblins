extends Node2D

@export var game_ui: CanvasLayer;
@export var game_over_ui_tamplate: PackedScene;

func _ready():
	GameManager.game_over.connect(trigger_game_over);
	Cenarios.aplicar(self, Progresso.cenario);

func trigger_game_over():
	if game_ui:
		game_ui.queue_free()
		game_ui = null;
	
	var game_over_ui: GameOverUI = game_over_ui_tamplate.instantiate();
	add_child(game_over_ui);
