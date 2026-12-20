extends Node2D

@export var damage_amout: int = 1;
#Cada golpe tira entre esta fração e 100% do dano (nunca zero)
@export var dano_minimo: float = 0.5;

@onready var area_2D: Area2D = $Area2D;

func deal_damage():
	var bodies = area_2D.get_overlapping_bodies();
	for body in bodies:
		if body.is_in_group("enemies"):
			var enemy: Enemy = body;
			enemy.damage(sortear_dano());
		elif body.is_in_group("estruturas"):
			#Casas dos goblins (o corpo de colisão é filho da casa)
			body.owner.damage(sortear_dano());

func sortear_dano() -> int:
	return maxi(roundi(damage_amout * randf_range(dano_minimo, 1.0)), 1);
