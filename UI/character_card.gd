class_name CharacterCard
extends PanelContainer

#Cartão de um personagem na tela de seleção, preenchido pela ficha dele

signal escolhido(id: String);

const COR_CHEIA = Color(0.93, 0.7, 0.16);
const COR_VAZIA = Color(0.47, 0.38, 0.26, 0.55);

@onready var retrato: AnimatedSprite2D = %Retrato
@onready var nome: Label = %Nome
@onready var barras: GridContainer = %Barras
@onready var descricao: Label = %Descricao
@onready var passiva: Label = %Passiva
@onready var especial: Label = %Especial
@onready var icone_especial: TextureRect = %IconeEspecial
@onready var habilidade: Label = %Habilidade
@onready var icone_habilidade: TextureRect = %IconeHabilidade
@onready var botao: Button = %Escolher

func preencher(id: String):
	var ficha = Personagens.ficha(id);
	retrato.sprite_frames = Personagens.quadros_parado(id);
	retrato.play("idle");
	nome.text = ficha.nome;
	descricao.text = ficha.descricao;
	passiva.text = "%s: %s" % [ficha.passiva, ficha.passiva_texto];
	especial.text = "%s: %s" % [ficha.especial, ficha.especial_texto];
	habilidade.text = "%s: %s" % [ficha.habilidade, ficha.habilidade_texto];
	icone_habilidade.texture = load(ficha.icone_habilidade);
	icone_especial.texture = load(ficha.icone_especial);
	for atributo in ficha.barras:
		adicionar_barra(atributo, ficha.barras[atributo]);
	botao.pressed.connect(func(): escolhido.emit(id));
	botao.mouse_entered.connect(Sfx.play.bind("ui_click", -10.0));

func adicionar_barra(atributo: String, valor: int):
	var label = Label.new();
	label.text = atributo;
	label.add_theme_font_size_override("font_size", 17);
	barras.add_child(label);
	var pontos = HBoxContainer.new();
	pontos.add_theme_constant_override("separation", 3);
	for i in 5:
		var ponto = ColorRect.new();
		ponto.custom_minimum_size = Vector2(13, 12);
		ponto.size_flags_vertical = Control.SIZE_SHRINK_CENTER;
		ponto.color = COR_CHEIA if i < valor else COR_VAZIA;
		pontos.add_child(ponto);
	barras.add_child(pontos);
