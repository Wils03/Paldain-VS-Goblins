extends Node

signal game_over;
#Um inimigo morreu em combate
signal inimigo_derrotado;

var player: Player;
var player_position: Vector2;
var player_ritual: int;
var is_game_over: bool = false;

var time_elapsed: float = 0.0;
var time_elapsed_string: String
var gold_counter: int = 0
var monsters_defeated_counter: int = 0

#FASES: fase atual da partida e se a loja (entre fases) está aberta
var fase_atual: int = 1
var na_loja: bool = false

func _process(delta):
	#UPDATE TIMER
	time_elapsed += delta;
	var time_elapsed_seconds: int = floori(time_elapsed);
	var seconds: int = time_elapsed_seconds % 60;
	var minutes: int = time_elapsed_seconds / 60;
	time_elapsed_string = " %02d:%02d " % [minutes, seconds];

func end_game():
	if is_game_over: return
	is_game_over = true
	game_over.emit();

func reset():
	player = null;
	player_position = Vector2.ZERO;
	player_ritual = 0;
	is_game_over = false;
	
	time_elapsed = 0.0;
	time_elapsed_string = "00:00";
	gold_counter = 0
	monsters_defeated_counter = 0
	fase_atual = 1
	na_loja = false

	for connection in game_over.get_connections():
		game_over.disconnect(connection.callable);
