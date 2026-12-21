class_name PainelAcampamento
extends CanvasLayer

#TELAS DO ACAMPAMENTO: a despensa no canto (sempre à vista) e a janela da casa,
#do canteiro, da cozinha ou da ponte. Com a janela aberta o jogo pausa; ESC ou o
#"voltar" do Android fecham.

signal mudou

const TEMA = preload("res://UI/ui_theme.tres");
const COR_FALTA = Color(0.62, 0.16, 0.1);
const COR_ESCOLHIDO = Color(1.0, 0.85, 0.3);
const COR_OK = Color(0.12, 0.38, 0.12);
const SELECAO = "res://UI/character_select.tscn";
const MENU = "res://UI/main_menu.tscn";

var despensa: PanelContainer;
var linhas_despensa: VBoxContainer;
var fundo: ColorRect;
var janela: PanelContainer;
var conteudo: VBoxContainer;
#Janela aberta agora ("" = nenhuma) e o canteiro dela
var atual: String = "";
var canteiro: int = 0;

#A despensa fica quase transparente quando o player passa por baixo dela
func _process(delta):
	var player = GameManager.player;
	if not despensa or not player or not is_instance_valid(player): return
	var na_tela = player.get_global_transform_with_canvas().origin;
	var embaixo = despensa.get_global_rect().grow(30).has_point(na_tela + Vector2(0, -25));
	despensa.modulate.a = move_toward(despensa.modulate.a, 0.3 if embaixo else 1.0, delta * 4.0);

func _ready():
	layer = 12;
	process_mode = Node.PROCESS_MODE_ALWAYS;
	montar_despensa();
	montar_janela();
	atualizar_despensa();

#region PEÇAS
func rotulo(texto: String, tamanho: int = 20, cor = null) -> Label:
	var l = Label.new();
	l.text = texto;
	l.add_theme_font_size_override("font_size", tamanho);
	if cor != null: l.add_theme_color_override("font_color", cor);
	return l;

func icone(nome: String, lado: float = 32.0) -> TextureRect:
	var t = TextureRect.new();
	t.texture = Progresso.icone(nome);
	t.custom_minimum_size = Vector2(lado, lado);
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED;
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;
	return t;

func botao(texto: String, acao: Callable, ativo: bool = true, tamanho: int = 20) -> Button:
	var b = Button.new();
	b.text = texto;
	b.disabled = not ativo;
	b.add_theme_font_size_override("font_size", tamanho);
	b.custom_minimum_size = Vector2(0, 44);
	b.pressed.connect(acao);
	b.mouse_entered.connect(Sfx.play.bind("ui_click", -10.0));
	return b;

func linha(filhos: Array, separacao: int = 8) -> HBoxContainer:
	var h = HBoxContainer.new();
	h.add_theme_constant_override("separation", separacao);
	h.alignment = BoxContainer.ALIGNMENT_CENTER;
	for f in filhos: h.add_child(f);
	return h;

#Ícone com a quantidade ao lado
func contador(nome: String, n: int) -> HBoxContainer:
	var h = linha([icone(nome, 28), rotulo(str(n), 18)], 2);
	h.modulate.a = 1.0 if n > 0 else 0.45;
	return h;
#endregion

#region DESPENSA
func montar_despensa():
	despensa = PanelContainer.new();
	despensa.theme = TEMA;
	linhas_despensa = VBoxContainer.new();
	linhas_despensa.add_theme_constant_override("separation", 0);
	despensa.add_child(linhas_despensa);
	add_child(despensa);

func atualizar_despensa():
	limpar(linhas_despensa);
	linhas_despensa.add_child(rotulo("Despensa", 20));
	var sementes = [];
	var colheita = [];
	for id in Progresso.ORDEM_SEMENTES:
		sementes.append(contador("semente_" + id, Progresso.quantidade(Progresso.sementes, id)));
		colheita.append(contador(id, Progresso.quantidade(Progresso.colheita, id)));
	linhas_despensa.add_child(linha(sementes, 14));
	linhas_despensa.add_child(linha(colheita, 14));
	var pratos = [];
	for id in Progresso.ORDEM_PRATOS:
		pratos.append(contador(id, Progresso.quantidade(Progresso.pratos, id)));
	linhas_despensa.add_child(linha(pratos, 10));
	var escolhido = Progresso.prato_escolhido;
	var texto = "Comeu: %s" % Progresso.PRATOS[escolhido].nome if escolhido != "" else "Sem prato para a expedição";
	var l = rotulo(texto, 16, COR_OK if escolhido != "" else null);
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
	linhas_despensa.add_child(l);
	var bolsa = rotulo(texto_da_bolsa(), 16);
	bolsa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
	linhas_despensa.add_child(bolsa);
	despensa.reset_size();
	#No canto de cima, à direita (à esquerda fica a pausa do celular)
	despensa.position = Vector2(get_viewport().get_visible_rect().size.x - despensa.size.x - 6, 6);

#Ouro e equipamentos guardados, que vão na próxima expedição
func texto_da_bolsa() -> String:
	var n = Progresso.total_de_equipamentos();
	var itens = "nenhum equipamento" if n == 0 else ("1 equipamento" if n == 1 else "%d equipamentos" % n);
	return "Bolsa: %d de ouro, %s" % [Progresso.ouro, itens];
#endregion

#region JANELA
func montar_janela():
	fundo = ColorRect.new();
	fundo.color = Color(0, 0, 0, 0.45);
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT);
	add_child(fundo);
	var centro = CenterContainer.new();
	centro.set_anchors_preset(Control.PRESET_FULL_RECT);
	centro.theme = TEMA;
	fundo.add_child(centro);
	janela = PanelContainer.new();
	centro.add_child(janela);
	conteudo = VBoxContainer.new();
	conteudo.add_theme_constant_override("separation", 8);
	janela.add_child(conteudo);
	fundo.visible = false;

func aberto() -> bool:
	return atual != "";

func abrir(nome: String):
	atual = nome;
	fundo.visible = true;
	get_tree().paused = true;
	Sfx.play("ui_click");
	redesenhar();

func fechar():
	if not aberto(): return
	atual = "";
	fundo.visible = false;
	get_tree().paused = false;
	Sfx.play("ui_click");
	#O E que fechou não deve abrir a janela de novo
	Input.action_release("habilidade");

func redesenhar():
	limpar(conteudo);
	match atual:
		"casa": desenhar_casa();
		"canteiro": desenhar_canteiro();
		"cozinha": desenhar_cozinha();
		"saida": desenhar_saida();
	atualizar_despensa();
	janela.reset_size();
	#Foco no primeiro botão ativo, para jogar só com o teclado
	for b in conteudo.find_children("*", "Button", true, false):
		if not b.disabled:
			(func(): if is_instance_valid(b) and b.is_inside_tree(): b.grab_focus()).call_deferred();
			break

#Tira e apaga no fim do quadro: o botão que foi clicado ainda está emitindo o sinal
func limpar(caixa: Node):
	for f in caixa.get_children():
		caixa.remove_child(f);
		f.queue_free();

func titulo(texto: String):
	var l = rotulo(texto, 28);
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
	conteudo.add_child(l);

func texto_livre(texto: String, tamanho: int = 18):
	var l = rotulo(texto, tamanho);
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
	l.custom_minimum_size = Vector2(500, 0);
	conteudo.add_child(l);

func mudar():
	redesenhar();
	mudou.emit();

func _unhandled_input(event):
	if aberto() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled();
		fechar();

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and aberto():
		fechar();
#endregion

#region CASA
func abrir_casa():
	abrir("casa");

func desenhar_casa():
	titulo("Casa");
	var ficha = Personagens.ficha(Settings.personagem);
	texto_livre("Personagem: %s\nExpedições: %d   Fases vencidas: %d   Melhor fase: %d\nPróxima expedição: fase %d   Vidas: %d de %d" % [ficha.nome, Progresso.expedicoes, Progresso.fases_vencidas, Progresso.melhor_fase, Progresso.fase_inicial, Progresso.vidas, Progresso.VIDAS]);
	conteudo.add_child(linha([botao("Trocar personagem", trocar_personagem), botao("Menu principal", ir_ao_menu), botao("Fechar", fechar)]));

func trocar_personagem():
	get_tree().paused = false;
	Sfx.play("ui_confirm");
	get_tree().change_scene_to_file(SELECAO);

func ir_ao_menu():
	get_tree().paused = false;
	Sfx.play("ui_confirm");
	get_tree().change_scene_to_file(MENU);
#endregion

#region HORTA
func abrir_canteiro(i: int):
	canteiro = i;
	abrir("canteiro");

func desenhar_canteiro():
	titulo("Canteiro %d" % (canteiro + 1));
	var c = Progresso.horta[canteiro];
	if c.semente == "":
		texto_livre("Escolha o que plantar. A planta cresce a cada fase vencida nas expedições.");
		for id in Progresso.ORDEM_SEMENTES:
			var s = Progresso.SEMENTES[id];
			var n = Progresso.quantidade(Progresso.sementes, id);
			var info = rotulo("%s   (%d)   %d fases, colhe %d" % [s.nome, n, s.fases, s.colheita], 18);
			info.custom_minimum_size = Vector2(330, 0);
			conteudo.add_child(linha([icone("semente_" + id), info, botao("Plantar", plantar.bind(id), n > 0, 18)]));
	elif Progresso.pronto(canteiro):
		var s = Progresso.SEMENTES[c.semente];
		conteudo.add_child(linha([icone(c.semente, 48), rotulo("%s pronto para colher!" % s.nome, 20, COR_OK)]));
		texto_livre("Rende %d de %s e devolve 1 semente." % [s.colheita, s.nome.to_lower()]);
		conteudo.add_child(linha([botao("Colher", colher), botao("Fechar", fechar)]));
		return
	else:
		var falta = Progresso.fases_para_colher(canteiro);
		conteudo.add_child(linha([icone(c.semente, 48), rotulo("%s crescendo" % Progresso.SEMENTES[c.semente].nome, 20)]));
		texto_livre("Falta%s %d fase%s vencida%s para colher." % ["m" if falta > 1 else "", falta, "s" if falta > 1 else "", "s" if falta > 1 else ""]);
	conteudo.add_child(linha([botao("Fechar", fechar)]));

func plantar(id: String):
	if Progresso.plantar(canteiro, id):
		Sfx.play("plant");
		mudar();

func colher():
	if Progresso.colher(canteiro) > 0:
		Sfx.play("harvest");
		mudar();
#endregion

#region COZINHA
func abrir_cozinha():
	abrir("cozinha");

func desenhar_cozinha():
	titulo("Cozinha");
	texto_livre("Cozinhe com a colheita e coma um prato: o bônus vale a expedição inteira. Um prato por vez.", 17);
	for id in Progresso.ORDEM_PRATOS:
		var p = Progresso.PRATOS[id];
		var textos = VBoxContainer.new();
		textos.add_theme_constant_override("separation", -4);
		textos.custom_minimum_size = Vector2(250, 0);
		var tem = Progresso.quantidade(Progresso.pratos, id);
		textos.add_child(rotulo("%s%s" % [p.nome, "  (%d)" % tem if tem > 0 else ""], 18));
		textos.add_child(rotulo(p.efeito, 15, COR_OK));
		var receita = [];
		for ing in p.receita:
			var ok = Progresso.quantidade(Progresso.colheita, ing) >= p.receita[ing];
			receita.append(linha([icone(ing, 24), rotulo(str(p.receita[ing]), 16, COR_OK if ok else COR_FALTA)], 0));
		var ingredientes = linha(receita, 2);
		ingredientes.custom_minimum_size = Vector2(130, 0);
		var comido = Progresso.prato_escolhido == id;
		var comer = botao("Comido" if comido else "Comer", comer_prato.bind(id), tem > 0 and not comido, 17);
		conteudo.add_child(linha([icone(id, 40), textos, ingredientes, botao("Cozinhar", cozinhar.bind(id), Progresso.pode_cozinhar(id), 17), comer], 6));
	conteudo.add_child(linha([botao("Fechar", fechar)]));

func cozinhar(id: String):
	if Progresso.cozinhar(id):
		Sfx.play("cook");
		mudar();

func comer_prato(id: String):
	if Progresso.comer(id):
		Sfx.play("eat");
		mudar();
#endregion

#region EXPEDIÇÃO
func abrir_saida():
	abrir("saida");

func desenhar_saida():
	titulo("Partir em expedição?");
	var escolhido = Progresso.prato_escolhido;
	if escolhido != "":
		conteudo.add_child(linha([icone(escolhido, 40), rotulo("%s: %s" % [Progresso.PRATOS[escolhido].nome, Progresso.PRATOS[escolhido].efeito], 18, COR_OK)]));
	else:
		texto_livre("Você não comeu nada. Passe na cozinha para ganhar um bônus.");
	var escolha = [rotulo("Cenário:", 18)];
	for c in Cenarios.LISTA:
		var b = botao(Cenarios.nome(c), escolher_cenario.bind(c), true, 18);
		b.name = "Cenario_" + c;
		#O escolhido fica com o texto amarelo e os outros mais apagados
		if c == Progresso.cenario:
			for estado in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(estado, COR_ESCOLHIDO);
		else:
			b.modulate = Color(1, 1, 1, 0.7);
		escolha.append(b);
	conteudo.add_child(linha(escolha));
	texto_livre(Cenarios.DESCRICOES[Progresso.cenario], 16);
	texto_livre("Começa na fase %d. Vidas: %d de %d." % [Progresso.fase_inicial, Progresso.vidas, Progresso.VIDAS], 18);
	texto_livre("%s. Voltar vencendo traz o ouro (pagando %d de taxa de retorno) e os equipamentos; morrendo, perde tudo." % [texto_da_bolsa(), Progresso.TAXA_RETORNO], 16);
	texto_livre("A cada 5 fases aparece um chefe sorteado. Morrendo, você perde o que achou na fase, volta aqui e recua uma fase; sem vidas, recomeça do zero: fase 1 e o acampamento vazio.", 16);
	conteudo.add_child(linha([botao("Partir", partir), botao("Ficar", fechar)]));

func escolher_cenario(cenario: String):
	Sfx.play("ui_click");
	Progresso.cenario = cenario;
	Progresso.salvar();
	redesenhar();
	#Volta o foco para o cenário escolhido (redesenhar o põe no primeiro botão)
	var b = conteudo.find_child("Cenario_" + cenario, true, false);
	if b: (func(): if is_instance_valid(b): b.grab_focus()).call_deferred();

func partir():
	Sfx.play("ui_confirm");
	atual = "";
	var acampamento = get_tree().get_first_node_in_group(Acampamento.GRUPO);
	if acampamento: acampamento.partir();
#endregion
