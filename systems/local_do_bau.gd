class_name LocalDoBau
extends RefCounted

#Escolhe onde o baú aparece: um lugar aonde o player consegue chegar andando,
#nem perto nem longe demais, e que não fique escondido atrás de árvore ou casa.

const PASSO = 32.0;
#Camadas Mundo, Limites e Estruturas
const MASCARA = 0b11001;
#Distâncias andando a partir do início da fase
const DISTANCIA_MINIMA = 700.0;
const DISTANCIA_MAXIMA = 2400.0;
#Distância entre o baú novo e o da fase anterior
const LONGE_DO_ANTERIOR = 500.0;

#Espalha a partir do início, passo a passo, e guarda a distância andando até cada ponto
static func pontos_alcancaveis(mundo: Node2D, inicio: Vector2) -> Dictionary:
	var espaco = mundo.get_world_2d().direct_space_state;
	var circulo = CircleShape2D.new();
	circulo.radius = PASSO / 2.0;
	var consulta = PhysicsShapeQueryParameters2D.new();
	consulta.shape = circulo;
	consulta.collision_mask = MASCARA;
	#-1 = bloqueado
	var distancias = {Vector2i.ZERO: 0.0};
	var fila = [Vector2i.ZERO];
	var i = 0;
	while i < fila.size():
		var celula = fila[i];
		i += 1;
		var distancia = distancias[celula] + PASSO;
		if distancia > DISTANCIA_MAXIMA: continue
		for lado in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var vizinha = celula + lado;
			if distancias.has(vizinha): continue
			consulta.transform = Transform2D(0.0, inicio + Vector2(vizinha) * PASSO);
			if not espaco.intersect_shape(consulta, 1).is_empty():
				distancias[vizinha] = -1.0;
				continue
			distancias[vizinha] = distancia;
			fila.append(vizinha);
	var pontos = {};
	for celula in fila:
		pontos[inicio + Vector2(celula) * PASSO] = distancias[celula];
	return pontos;

#Devolve Vector2.INF se não houver lugar
static func sortear(mundo: Node2D, pontos: Dictionary, anterior: Vector2 = Vector2.INF) -> Vector2:
	var solo = SpawnUtils.find_solo(mundo.get_tree());
	var candidatos = pontos.keys();
	candidatos.shuffle();
	var reserva = Vector2.INF;
	for ponto in candidatos:
		if not serve(mundo, ponto, pontos[ponto], solo): continue
		if anterior == Vector2.INF or ponto.distance_to(anterior) >= LONGE_DO_ANTERIOR:
			return ponto;
		reserva = ponto;
	return reserva;

static func serve(mundo: Node2D, ponto: Vector2, distancia: float, solo: TileMap) -> bool:
	return (distancia >= DISTANCIA_MINIMA
		and SpawnUtils.ponto_coletavel(mundo, ponto, solo)
		and not escondido(mundo, ponto));

#Árvores e casas com a base logo abaixo do ponto cobririam o baú
static func escondido(mundo: Node2D, ponto: Vector2) -> bool:
	for nome in ["Trees", "Habitações"]:
		var grupo = mundo.get_node_or_null(nome);
		if not grupo: continue
		for objeto in grupo.get_children():
			if not objeto is Node2D: continue
			var offset = objeto.global_position - ponto;
			if absf(offset.x) < 100.0 and offset.y > -60.0 and offset.y < 180.0:
				return true;
	return false;
