extends Panel

#Recarga da habilidade (tecla E), ao lado da do especial. No celular o próprio
#botão de toque mostra a recarga, e este painel some.

func _ready():
	$Nome.text = "%s\nCooldown" % Personagens.ficha(Settings.personagem).habilidade_curta;

func _process(_delta):
	visible = get_tree().get_first_node_in_group("touch_controls") == null;
	var player = GameManager.player;
	if player and is_instance_valid(player):
		$Recarga.text = str(ceili(player.habilidade_cooldown));
